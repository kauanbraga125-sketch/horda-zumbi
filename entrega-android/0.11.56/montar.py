#!/usr/bin/env python3
"""Remonta o APK assinado da versão 0.11.56 a partir da versão pública anterior."""
from __future__ import annotations

import hashlib
import json
from pathlib import Path
import sys
import tempfile

HERE = Path(__file__).resolve().parent
SIZE = 640828002
SHA256 = "c73d7be17b64e76c78c5d8de6eee52872676e70db7812962a4f3ab5984fd95fd"
NAME = "Horda-Zumbi-0.11.56-ARM64.apk"


def require(condition, message):
    if not condition:
        raise ValueError(message)


def check(file, expected):
    file.seek(0)
    digest = hashlib.sha256()
    while chunk := file.read(1024 * 1024):
        digest.update(chunk)
    require(digest.hexdigest() == expected, f"SHA-256 inválido, esperado {expected}")
    file.seek(0)


def assemble(base_path: Path, destination: Path) -> None:
    meta = json.loads((HERE / "mapa.json").read_text(encoding="utf-8"))
    require((meta["apk"], meta["size"], meta["sha256"]) == (NAME, SIZE, SHA256),
            "Metadados inesperados")
    destination.mkdir(parents=True, exist_ok=True)
    target = destination / NAME
    if target.exists():
        with target.open("rb") as existing:
            check(existing, SHA256)
        print("Já verificado", target)
        return
    with base_path.open("rb") as base, tempfile.TemporaryFile() as delta:
        check(base, meta["base_sha256"])
        for i in range(meta["parts"]):
            delta.write((HERE / "blocos" / f"{i:03d}.bin").read_bytes())
        check(delta, meta["delta_sha256"])
        with tempfile.TemporaryDirectory(dir=destination) as work:
            partial = Path(work) / NAME
            with partial.open("w+b") as out:
                for offset, length in meta["ranges"]:
                    require(offset >= -1 and 0 < length <= SIZE - out.tell(), "Intervalo inválido")
                    if offset == -1:
                        block = delta.read(length)
                    else:
                        base.seek(offset)
                        block = base.read(length)
                    require(len(block) == length, "Dados incompletos")
                    out.write(block)
                require(not delta.read(1) and out.tell() == SIZE, "Tamanho final incorreto")
                check(out, SHA256)
            partial.replace(target)
    print(SHA256, target)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("Uso: python3 montar.py BASE.apk PASTA_DE_SAIDA")
    assemble(Path(sys.argv[1]), Path(sys.argv[2]))
