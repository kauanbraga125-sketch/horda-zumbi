"""Recupera, em pasta nova, apenas os arquivos do inventário da 0.11.56."""
from pathlib import Path
from zipfile import ZipFile
import hashlib
import json
import os
import shutil
import sys

def sha(data):
    return hashlib.sha256(data).hexdigest()

def check(ok, reason):
    if not ok:
        raise SystemExit(reason)

def safe(base, name):
    path = base / name
    check(not path.is_symlink() and path.resolve().is_relative_to(base.resolve()), name)
    return path

def assemble(src, apk, extra, out, kit):
    out.mkdir()
    with ZipFile(apk) as app, ZipFile(extra) as data:
        sums = data.read("SHA256SUMS")
        check(sha(sums) == "c6bd07d8b4e4b88a6aa0f86f14226a77fa540978711a0c9899f42d96f7caa888", "Índice inválido")
        (out / "SHA256SUMS").write_bytes(sums)
        from_git = json.loads(data.read("origens.json"))
        rows = sums.decode("utf-8").splitlines()
        check(len(rows) == 3862, "Índice incompleto")
        count = 0
        for line in rows:
            h, name = line.split("  ./", 1)
            dest = safe(out, name)
            check(not dest.exists() and dest.suffix.lower() not in {".pem", ".key", ".pfx", ".jks", ".p12", ".keystore"}, name)
            if name in from_git:
                ref = from_git[name]
                check(ref.startswith("monster-game/"), ref)
                blob = safe(src, ref).read_bytes()
            elif name in data.namelist():
                blob = data.read(name)
            else:
                check(name.startswith("monster-game/"), name)
                blob = app.read("assets/" + name.removeprefix("monster-game/"))
            check(sha(blob) == h, "Divergência em " + name)
            dest.parent.mkdir(exist_ok=True, parents=True)
            dest.write_bytes(blob)
            if dest.suffix == ".sh":
                dest.chmod(0o755)
            count += 1
    for name in ("retomar/iniciar.py", "retomar/verificar.py", "retomar/progresso.gd",
                 "retomar/Preparar-no-Windows.cmd", ".github/README.md", ".gitignore", ".gitattributes"):
        dst = safe(out, name)
        dst.parent.mkdir(exist_ok=True, parents=True)
        shutil.copyfile(safe(kit, name), dst)
    check(len([f for f in out.rglob("*") if f.is_file()]) == count+8, "Arquivos inesperados")
    print("Arquivos originais verificados", count, flush=True)

if __name__ == "__main__":
    assemble(*(Path(p) for p in sys.argv[1:]))
