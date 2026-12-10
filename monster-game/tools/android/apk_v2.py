"""APK Signature Scheme v2 for the ARM64 template with minSdk 24.

OpenSSL supplies RSA signing, certificate parsing and signature verification.
This module builds and checks the Android container and its chunk digests.
"""
import hashlib
import os
import struct
import subprocess
from tempfile import TemporaryDirectory


MAGIC = b"APK Sig Block 42"
V2_BLOCK_ID = 0x7109871A
RSA_PKCS1_SHA256 = 0x0103
CHUNK_SIZE = 1024 * 1024


def le32(value):
    return struct.pack("<I", value)


def le64(value):
    return struct.pack("<Q", value)


def field(data):
    return le32(len(data)) + data


def take(data):
    size, = struct.unpack_from("<I", data)
    assert size <= len(data) - 4, "Truncated APK signature field"
    return data[4:4 + size], data[4 + size:]


def only(data):
    result, tail = take(data)
    assert not tail, "Unexpected data after APK signature field"
    return result


def eocd(stream):
    size = stream.seek(0, os.SEEK_END)
    stream.seek(max(0, size - 65557))
    tail = stream.read()
    for position in range(len(tail) - 22, -1, -1):
        if tail[position:position + 4] != b"PK\x05\x06":
            continue
        record = tail[position:]
        _, disk, directory_disk, entries_disk, entries_total, width, offset, comment = struct.unpack_from("<4s4H2IH", record)
        if 22 + comment != len(record):
            continue
        assert disk == directory_disk == 0 and entries_disk == entries_total
        assert offset + width + len(record) == size, "Invalid ZIP central directory"
        return offset, width, record
    raise ValueError("APK ZIP end record missing")


def v2_digest(stream, content_end, directory, dir_size, record):
    digests = bytearray()
    for offset, remaining in ((0, content_end), (directory, dir_size)):
        stream.seek(offset)
        while remaining:
            chunk = stream.read(min(CHUNK_SIZE, remaining))
            assert chunk
            digests.extend(hashlib.sha256(b"\xa5" + le32(len(chunk)) + chunk).digest())
            remaining -= len(chunk)
    digests.extend(hashlib.sha256(b"\xa5" + le32(len(record)) + record).digest())
    return hashlib.sha256(b"\x5a" + le32(len(digests) // 32) + digests).digest()


def openssl(*args, payload=None):
    return subprocess.run(["openssl", *args], input=payload, stdout=subprocess.PIPE, check=True).stdout


def public_key(certificate):
    pem = openssl("x509", "-inform", "DER", "-pubkey", "-noout", payload=certificate)
    return openssl("pkey", "-pubin", "-outform", "DER", payload=pem)


def signing_identity(directory):
    directory.mkdir(mode=0o700, parents=True, exist_ok=True)
    key = directory / "mercado-key.pem"
    cert = directory / "mercado-cert.pem"
    assert key.exists() == cert.exists(), "Incomplete signing identity"
    if not key.exists():
        with TemporaryDirectory(dir=directory) as temporary:
            new_key = os.path.join(temporary, "key.pem")
            new_cert = os.path.join(temporary, "cert.pem")
            subprocess.run([
                "openssl", "req", "-new", "-newkey", "rsa:2048", "-x509", "-sha256", "-nodes",
                "-days", "10000", "-subj", "/CN=Horda Zumbi Poderes",
                "-keyout", new_key, "-out", new_cert,
            ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
            os.replace(new_key, key)
            os.replace(new_cert, cert)
            key.chmod(0o600)
    return key, openssl("x509", "-in", str(cert), "-outform", "DER")


def sign(unsigned, output, signing):
    key, certificate = signing_identity(signing)
    with unsigned.open("rb") as source:
        directory, dir_size, record = eocd(source)
        digest = v2_digest(source, directory, directory, dir_size, record)
        algorithm = le32(RSA_PKCS1_SHA256)
        data = field(field(algorithm + field(digest))) + field(field(certificate)) + field(b"")
        signature = openssl("dgst", "-sha256", "-sign", str(key), payload=data)
        recovery = field(data) + field(field(algorithm + field(signature))) + field(public_key(certificate))
        v2 = le32(V2_BLOCK_ID) + field(field(recovery))
        pair = le64(len(v2)) + v2
        block_size = le64(len(pair) + 24)
        block = block_size + pair + block_size + MAGIC
        with output.open("wb") as signed:
            source.seek(0)
            remaining = directory
            while remaining:
                chunk = source.read(min(8 * CHUNK_SIZE, remaining))
                assert chunk
                signed.write(chunk)
                remaining -= len(chunk)
            signed.write(block)
            signed.write(source.read(dir_size))
            signed.write(record[:16] + le32(directory + len(block)) + record[20:])
    return verify(output)


def verify(apk):
    with apk.open("rb") as source:
        directory, dir_size, record = eocd(source)
        source.seek(directory - 24)
        size, = struct.unpack("<Q", source.read(8))
        assert source.read(16) == MAGIC and 24 <= size < directory, "Invalid APK signing block"
        start = directory - size - 8
        source.seek(start)
        assert source.read(8) == le64(size)
        pairs = source.read(size - 24)
        v2 = b""
        while pairs:
            count, block_id = struct.unpack_from("<QI", pairs)
            assert 4 <= count <= len(pairs) - 8
            if block_id == V2_BLOCK_ID:
                assert not v2
                v2 = pairs[12:8 + count]
            pairs = pairs[8 + count:]
        assert v2, "APK v2 signature missing"
        signer = only(only(v2))
        data, tail = take(signer)
        signatures, tail = take(tail)
        key = only(tail)
        digests, tail = take(data)
        certificates, tail = take(tail)
        _, unused = take(tail)
        assert not unused or not any(unused), "Unexpected APK signed data"
        signing_algorithm = le32(RSA_PKCS1_SHA256)
        certificate = only(certificates)
        assert key == public_key(certificate), "Public key differs from the signer certificate"
        digest = only(digests)
        signature = only(signatures)
        assert digest[:4] == signature[:4] == signing_algorithm, "Unexpected APK signature algorithm"
        normalized = record[:16] + le32(start) + record[20:]
        assert only(digest[4:]) == v2_digest(source, start, directory, dir_size, normalized), "APK v2 content digest differs"
    with TemporaryDirectory() as folder:
        public = os.path.join(folder, "cert-key.der")
        signature_path = os.path.join(folder, "signature")
        with open(public, "wb") as stream:
            stream.write(key)
        with open(signature_path, "wb") as stream:
            stream.write(only(signature[4:]))
        openssl("dgst", "-sha256", "-verify", public, "-keyform", "DER", "-signature", signature_path, payload=data)
    return {
        "v2": True,
        "algorithm": "RSA PKCS1 SHA-256",
        "certificate_sha256": hashlib.sha256(certificate).hexdigest(),
    }
