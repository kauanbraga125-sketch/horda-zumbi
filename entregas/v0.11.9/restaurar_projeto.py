"""Restaura a 0.11.9 a partir do backup de base e do arquivo de atualização."""
from argparse import ArgumentParser
from hashlib import file_digest, sha256
import json
from pathlib import Path, PurePosixPath
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parent


def check_archive(path, entry):
    with path.open("rb") as stream:
        if file_digest(stream, "sha256").hexdigest() != entry["sha256"]:
            raise ValueError(f"O arquivo {path.name} difere de {entry['filename']}.")


def write_file(destination, name, data):
    target = destination / name
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(data)


def restore(base, update, destination):
    index = json.loads((ROOT / "recuperacao.json").read_text(encoding="utf-8"))
    check_archive(base, index["base"])
    check_archive(update, index["overlay"])
    if destination is not None:
        destination.mkdir(parents=True, exist_ok=False)
    with ZipFile(base) as original, ZipFile(update) as patch:
        manifest = json.loads(patch.read("manifesto.json"))
        updated = set(patch.namelist())
        for entry in manifest["files"]:
            relative = PurePosixPath(entry["path"])
            if relative.is_absolute() or ".." in relative.parts:
                raise ValueError(f"Caminho fora do projeto: {relative}")
            name = f"projeto/{relative}"
            data = (patch if name in updated else original).read(name)
            if len(data) != entry["bytes"] or sha256(data).hexdigest() != entry["sha256"]:
                raise ValueError(f"Arquivo inválido: {name}")
            if destination is not None:
                write_file(destination, name, data)
        if destination is not None:
            for name in ("manifesto.json", "LEIA-ME.md", "android/pack.py", "android/apk_format.py",
                         "android/sparse_index.py", "android/apk_v2.py"):
                write_file(destination, name, patch.read(name))
    print(f"{len(manifest['files'])} arquivos da versão 0.11.9 verificados.")


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("backup_0_11_8", type=Path)
    parser.add_argument("atualizacao_0_11_9", type=Path)
    parser.add_argument("destino", type=Path, nargs="?", help="Omitir para conferir sem extrair.")
    args = parser.parse_args()
    restore(args.backup_0_11_8, args.atualizacao_0_11_9, args.destino)
