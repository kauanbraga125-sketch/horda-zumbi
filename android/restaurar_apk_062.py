"""Reconstitui o APK publicado utilizando somente dados públicos da assinatura v2."""
from pathlib import Path
import sys, hashlib, base64, shutil, struct
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"monster-game/tools/android"))
import apk_v2, apk_format
from zipfile import ZipFile
UNSIGNED="2b7ca468a2b382ca659244b08fec568baca0ad56e826ac0a4a5316dbbe1f6405"
SIGNED="5a0fe43418524f6846f4fbb559d1925a8154b671b7fd81647e25cdd3b3852ec2"
CERT="41f8860f09c7689690e869132a8a2c540e088d3086da29a63fa8c8b7a7619c98"
PUBLIC_BLOCK=base64.b64decode("5wUAAAAAAADHBQAAAAAAABqHCXG/BQAAuwUAAH0DAAAsAAAAKAAAAAMBAAAgAAAA5Fh0ocmQzCJ9ZmRko7A+C8sQveVgT/XbG67RkOkuJB9FAwAAQQMAADCCAz0wggIloAMCAQICFESNFkJckRuflg3o2yJRSAaUo8XFMA0GCSqGSIb3DQEBCwUAMC0xKzApBgNVBAMMIkhvcmRhIFp1bWJpIEluZHVzdHJpYSBBbmRyb2lkIDIwMjYwIBcNMjYxMjIxMTkzOTU2WhgPMjA1NDA1MDgxOTM5NTZaMC0xKzApBgNVBAMMIkhvcmRhIFp1bWJpIEluZHVzdHJpYSBBbmRyb2lkIDIwMjYwggEiMA0GCSqGSIb3DQEBAQUAA4IBDwAwggEKAoIBAQC3rrwvBYgATYjmLins/EGbvLt1XL0VWhlTP7ra/QkkV5kCTywhAODtSywk2YypNjSsN/My61TeRN2YUZ1uOoGYdJ7+BW8FWdZJOm5M4vZD4g1FZq1YDtTvgmgWQ0TsNAuVOm4p1ZQyQJ4QDX6IfFhb0pWkRSPZmZRs5hch8tpqlkaUm+G+fytCUhNS59TGeH1JV8scc/tKJSGbErX6lbevFedEHhQ3I515E3u1AARlaUT+2EG4/HZj7ops9K55N49ntF/kv9grqBp3l8/K5RCzGdEP0t6tfV3ZdEn/43QLix823H5LP4rE6HdIar7QLExSxg186dwg2NTXxIS30o7HAgMBAAGjUzBRMB0GA1UdDgQWBBRyZt/KAVG9/ge6M57QGpybzxrWXzAfBgNVHSMEGDAWgBRyZt/KAVG9/ge6M57QGpybzxrWXzAPBgNVHRMBAf8EBTADAQH/MA0GCSqGSIb3DQEBCwUAA4IBAQAGDTdkaI+w0ihK7QqLbCD1PhlaHVeoCzLJoRdu+ZhUrec+XSwwClSL3Nh0fVSvfWRSBfTxfBcECSbT3o1GPB6385NBUoVFwysAGLTns9jbFRZNgLzugMhmiuB5kY73yVbYopLc4Mh34jxb6RjgfiSPJOZ5E/69MYt4PYPlm1yy5VvZIGKU2iJA7pWS1DyfWn0SISQFq1bsr0x1cCIZmFSoNPVIOd8FTqcIZgpIgWbVkvGo8aea6+smsSNTKz5n0kzh4Usqxpysc7tRwPKXgDPZjsqkc+HSrw7BsaWj/0Ss/KAL0ZHTGIWbl+eiDk1T+Z4Nq+uNhXTLsotkKkSwMPD1AAAAAAwBAAAIAQAAAwEAAAABAACSGM/E6Z0mg76LxhJuL8cK516emw7G9g/4R/vaa6KKwX8PCWyh0/5nnj1htqOZRe81n8GVrx6d8iMDztaOT1kGE44TibeqrBBMnMdXmxqOh9m/T/HgXLhnLGFQSDdy4gKfQbN1wAL7S8P3fMrGgJbUKHihEOD6tk2bu26gcCWyW4NyMUsFlJleqtZdhsDl9DvyTIgWVIX3zXUqwaP5aaKzm80y6599ZezdnFUqP7si3iRjgztLthEEXtuG4OYNCP/g1QRaZEogWvg6e+Awn+j9TwjM/0PV772BA2TNFzHaZx2gnB2WC5gnVbXaOJ6cPcpewHhdRag7mvjZbIx4Nh7FJgEAADCCASIwDQYJKoZIhvcNAQEBBQADggEPADCCAQoCggEBALeuvC8FiABNiOYuKez8QZu8u3VcvRVaGVM/utr9CSRXmQJPLCEA4O1LLCTZjKk2NKw38zLrVN5E3ZhRnW46gZh0nv4FbwVZ1kk6bkzi9kPiDUVmrVgO1O+CaBZDROw0C5U6binVlDJAnhANfoh8WFvSlaRFI9mZlGzmFyHy2mqWRpSb4b5/K0JSE1Ln1MZ4fUlXyxxz+0olIZsStfqVt68V50QeFDcjnXkTe7UABGVpRP7YQbj8dmPuimz0rnk3j2e0X+S/2CuoGneXz8rlELMZ0Q/S3q19Xdl0Sf/jdAuLHzbcfks/isTod0hqvtAsTFLGDXzp3CDY1NfEhLfSjscCAwEAAecFAAAAAAAAQVBLIFNpZyBCbG9jayA0Mg==")
def sha(p):
    with p.open("rb") as f:return hashlib.file_digest(f,"sha256").hexdigest()
def restore(source,target):
    if target.exists():raise FileExistsError(target)
    if sha(source)!=UNSIGNED:raise ValueError("Bytes sem assinatura divergentes da compilação oficial.")
    temp=target.with_name(target.name+".tmp")
    try:
        with source.open("rb") as f,temp.open("xb") as out:
            directory,size,eocd=apk_v2.eocd(f)
            f.seek(0)
            remaining=directory
            while remaining:
                chunk=f.read(min(remaining,4194304))
                if not chunk:raise ValueError("APK incompleto")
                out.write(chunk);remaining-=len(chunk)
            out.write(PUBLIC_BLOCK)
            out.write(f.read(size))
            out.write(eocd[:16]+struct.pack("<I",directory+len(PUBLIC_BLOCK))+eocd[20:])
        result=apk_v2.verify(temp)
        assert result["certificate_sha256"]==CERT
        assert sha(temp)==SIGNED
        with ZipFile(temp) as z:
            print(apk_format.verify_android_layout(z))
            assert z.testzip() is None
        temp.rename(target)
        print("APK publicado recomposto",SIGNED,result)
    finally:
        if temp.exists():temp.unlink()
if __name__=="__main__":
    restore(Path(sys.argv[1]),Path(sys.argv[2]))
