"""Recupera e assina os arquivos da versão 0.11.6 do Horda Zumbi."""
import argparse
import hashlib
import json
import os
import secrets
import shutil
import struct
import subprocess
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from apk_format import patch_manifest, replace_pool_string, string_pool, verify_android_layout, write_entry
from sparse_index import build_index, verify_index

VERSION = "0.11.6"
VERSION_CODE = 199
PACKAGE = "com.kauan.noitedahorda.progressao"
APP_LABEL = "Horda Zumbi 0.11.6"
BASE_DIGEST = "4ba3f5982673eeaeec04d2a5f985795c0794aeb50fba2431c5e6aa2e923485b2"
PUBLIC_BASE_DIGEST = "ae1956a470fdcd1a3ef69b838ace494c84000e8a7498f53bd0c7b77d4f33e7d9"
MARKET_ARCHIVE = "Horda-Zumbi-Atualizacao-Mercado.zip"
AUDIT = "startup_integrity.json"
PROJECT_FILES = {"project.godot", "project.binary", "boot.tscn", "main.tscn", AUDIT}


def checksum(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def digest(data):
    return hashlib.sha256(data).hexdigest()


def selected(name):
    return (name in PROJECT_FILES or name.startswith(("assets/", "scripts/", ".godot/imported/"))
            or name in {".godot/global_script_class_cache.cfg", ".godot/uid_cache.bin"})


def write_local(root, relative, data):
    path = (root / relative).resolve()
    assert path.is_relative_to(root)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)


def version_binary(raw):
    assert raw[:4] == b"ECFG"
    count, = struct.unpack_from("<I", raw, 4)
    position = 8
    changes = set()
    updated = bytearray(raw[:position])
    for _ in range(count):
        length, = struct.unpack_from("<I", raw, position)
        header_end = position + 4 + length
        key = raw[position + 4:header_end]
        size, = struct.unpack_from("<I", raw, header_end)
        position = header_end + 4 + size
        value = raw[header_end + 4:position]
        if key == b"application/config/version":
            text = VERSION.encode()
            value = struct.pack("<II", 4, len(text)) + text + bytes((-len(text)) % 4)
            changes.add(key)
        elif key == b"testing/catalog_funds_enabled":
            assert value[:4] == struct.pack("<I", 1)
            value = struct.pack("<II", 1, 0)
            changes.add(key)
        updated.extend(struct.pack("<I", length) + key + struct.pack("<I", len(value)) + value)
    assert len(changes) == 2 and position == len(raw)
    return bytes(updated)


def recover(original, patches, output):
    assert checksum(original) == BASE_DIGEST
    archive_paths = sorted(patches.glob("*.zip"))
    market = patches / MARKET_ARCHIVE
    with ZipFile(market) as current:
        record = json.loads(current.read("manifesto-mercado.json"))
        for name, value in record["sha256"].items():
            assert digest(current.read(name)) == value, name
        audit = json.loads(current.read(AUDIT))
    required = {entry["path"].removeprefix("res://"): entry for entry in audit["files"]}
    pending = dict(required)
    output.mkdir()
    with ZipFile(original) as base:
        for member in base.infolist():
            if member.is_dir() or not member.filename.startswith("assets/"):
                continue
            name = member.filename[7:]
            if not selected(name) and name not in required:
                continue
            data = base.read(member)
            if name in pending and pending[name]["sha256"] == digest(data):
                del pending[name]
            write_local(output, name, data)
    for patch in [market] + [path for path in archive_paths if path != market]:
        with ZipFile(patch) as archive:
            for name in list(pending.keys() & archive.NameToInfo.keys()):
                data = archive.read(name)
                if pending[name]["sha256"] == digest(data):
                    write_local(output, name, data)
                    del pending[name]
    assert not pending, sorted(pending)
    project = (output / "project.godot").read_text()
    assert 'config/version="0.11.5"' in project and "catalog_funds_enabled=false" in project
    (output / "project.godot").write_text(project.replace('config/version="0.11.5"', f'config/version="{VERSION}"'))
    binary = output / "project.binary"
    binary.write_bytes(version_binary(binary.read_bytes()))
    for entry in audit["files"]:
        path = output / entry["path"].removeprefix("res://")
        if path.name in {"project.godot", "project.binary"}:
            entry["sha256"] = checksum(path)
            entry["bytes"] = path.stat().st_size
        assert path.stat().st_size == entry["bytes"], path
    (output / AUDIT).write_text(json.dumps(audit, ensure_ascii=False, indent=2) + "\n")
    print(f"Recuperados todos os {len(required)} arquivos auditados.", flush=True)


def android_manifest(raw):
    manifest, info = patch_manifest(raw, VERSION, VERSION_CODE)
    previous = info["package"]
    labels = {"com.kauan.noitedahorda.previa20261124": "Horda Zumbi Prévia",
              "com.kauan.noitedahorda.backup20261123r": "Horda Zumbi Backup"}
    label = labels[previous]
    strings, _ = string_pool(manifest, 8)
    assert label in strings
    for index, value in enumerate(strings):
        changed = APP_LABEL if value == label else value.replace(previous, PACKAGE)
        if value != changed:
            manifest = bytes(replace_pool_string(bytearray(manifest), 8, index, changed))
    info["package"] = PACKAGE
    return manifest, info, previous


def android_table(raw, previous):
    data = bytearray(raw)
    position, = struct.unpack_from("<H", data, 2)
    changes = 0
    while position < len(data):
        kind, _, length = struct.unpack_from("<HHI", data, position)
        assert 8 <= length <= len(data) - position
        if kind == 0x0200:
            label = data[position + 12:position + 268].decode("utf-16le").split("\0")[0]
            if label == previous:
                data[position + 12:position + 268] = PACKAGE.encode("utf-16le").ljust(256, b"\0")
                changes += 1
        position += length
    assert changes == 1
    return bytes(data)


def sign(unsigned, output, signing, tools):
    signer = tools / "apksigner"
    alignment = tools / "zipalign"
    aligned = unsigned.with_name("aligned.apk")
    signing.mkdir(mode=0o700, exist_ok=True)
    key = signing / "progressao.p12"
    password = signing / "senha"
    if not password.exists():
        with password.open("x") as target:
            target.write(secrets.token_urlsafe(36))
        password.chmod(0o600)
    env = dict(os.environ, HORDA_BUILD_STORE_PASS=password.read_text())
    if not key.exists():
        subprocess.run(["keytool", "-genkeypair", "-noprompt", "-storetype", "PKCS12", "-keystore", key,
                        "-alias", "horda-progressao", "-storepass:env", "HORDA_BUILD_STORE_PASS",
                        "-keyalg", "RSA", "-keysize", "2048", "-validity", "10000",
                        "-dname", "CN=Horda Zumbi Progressao"],
                       env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
        key.chmod(0o600)
    subprocess.run([alignment, "-P", "16", "-f", "4", unsigned, aligned], check=True)
    subprocess.run([signer, "sign", "--v4-signing-enabled", "false", "--ks", key, "--ks-key-alias",
                    "horda-progressao", "--ks-pass", "env:HORDA_BUILD_STORE_PASS", "--out", output, aligned],
                   env=env, check=True)
    subprocess.run([alignment, "-c", "-P", "16", "4", output], check=True)
    report = subprocess.check_output([signer, "verify", "--verbose", "--print-certs", output], text=True)
    assert "Verified using v2 scheme (APK Signature Scheme v2): true" in report
    return report


def read_project(project):
    files = {path.relative_to(project).as_posix(): path.read_bytes()
             for path in project.rglob("*") if path.is_file()}
    audit = json.loads(files[AUDIT])
    for entry in audit["files"]:
        file = entry["path"].removeprefix("res://")
        assert len(files[file]) == entry["bytes"] and digest(files[file]) == entry["sha256"], file
    return files, len(audit["files"])


def package(base, project, tools, signing, work, output):
    work.mkdir(parents=True, exist_ok=True)
    base_hash = checksum(base)
    assert base_hash in {BASE_DIGEST, PUBLIC_BASE_DIGEST}
    files, audited = read_project(project)
    unsigned = work / "unsigned.apk"
    with ZipFile(base) as source, ZipFile(unsigned, "w", ZIP_DEFLATED, compresslevel=7) as apk:
        android, manifest, previous = android_manifest(source.read("AndroidManifest.xml"))
        for info in source.infolist():
            if info.is_dir() or info.filename.startswith(("assets/", "META-INF/")):
                continue
            data = source.read(info)
            if info.filename == "AndroidManifest.xml":
                data = android
            elif info.filename == "resources.arsc":
                data = android_table(data, previous)
            write_entry(apk, info, data)
        cl = source.getinfo("assets/_cl_")
        write_entry(apk, cl, source.read(cl))
        write_entry(apk, source.getinfo("assets/assets.sparsepck"), build_index(files))
        for name, data in sorted(files.items()):
            info = ZipInfo("assets/" + name)
            info.compress_type = ZIP_DEFLATED
            write_entry(apk, info, data)
    signature = sign(unsigned, output, signing, tools)
    (work / "assinatura.txt").write_text(signature)
    with ZipFile(output) as apk:
        layout = verify_android_layout(apk)
        extracted = {name: apk.read("assets/" + name) for name in files}
        assert extracted == files and apk.testzip() is None
        entries = verify_index(apk.read("assets/assets.sparsepck"), extracted)
        assert "lib/arm64-v8a/libgodot_android.so" in apk.namelist()
    unsigned.unlink()
    unsigned.with_name("aligned.apk").unlink()
    report = {"version": VERSION, "apk": output.name, "bytes": output.stat().st_size,
              "sha256": checksum(output), "base_sha256": base_hash, "manifest": manifest, "layout": layout,
              "resources": entries, "startup_audited": audited}
    (work / "compilacao.json").write_text(json.dumps(report, indent=2) + "\n")
    print(json.dumps(report), flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="action", required=True)
    restore = sub.add_parser("recuperar")
    for option in ("original", "patches", "output"):
        restore.add_argument("--" + option, required=True, type=Path)
    build = sub.add_parser("apk")
    for option in ("base", "project", "tools", "signing", "work", "output"):
        build.add_argument("--" + option, required=True, type=Path)
    args = parser.parse_args()
    if args.action == "recuperar":
        recover(args.original.resolve(), args.patches.resolve(), args.output.resolve())
    else:
        package(args.base.resolve(), args.project.resolve(), args.tools.resolve(), args.signing.resolve(),
                args.work.resolve(), args.output.resolve())


if __name__ == "__main__":
    main()
