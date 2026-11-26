"""Restaura o projeto da entrega Horda Zumbi 0.11.6."""
import argparse
import hashlib
import json
import shutil
from pathlib import Path
from tempfile import TemporaryDirectory
from urllib.request import urlopen
from zipfile import ZipFile


def checksum(path):
    with path.open("rb") as data:
        return hashlib.file_digest(data, "sha256").hexdigest()


def restore(here, base, target):
    manifest = json.loads((here / "manifesto.json").read_text())
    if target.exists():
        raise SystemExit("Escolha uma pasta de saída que ainda não exista.")
    target.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(prefix="horda-", dir=target.parent) as folder:
        work = Path(folder)
        if base is None:
            base = work / manifest["base"]["name"]
            print("Baixando a base pública do GitHub.", flush=True)
            with urlopen(manifest["base"]["url"], timeout=120) as request, base.open("wb") as file:
                shutil.copyfileobj(request, file, 1024 * 1024)
        assert checksum(base) == manifest["base"]["sha256"], "O APK-base tem outro conteúdo."
        delta = work / "recursos.zip"
        with delta.open("wb") as output:
            for part in manifest["delta"]["parts"]:
                path = here / part["file"]
                assert checksum(path) == part["sha256"], path.name
                with path.open("rb") as item:
                    shutil.copyfileobj(item, output, 1024 * 1024)
        assert checksum(delta) == manifest["delta"]["sha256"]
        restored = work / "projeto"
        restored.mkdir()
        with ZipFile(base) as resources, ZipFile(delta) as updates:
            for entry in manifest["files"]:
                name = entry["path"]
                destination = (restored / name).resolve()
                assert destination.is_relative_to(restored)
                if entry["from"] == "projeto":
                    data = (here / "projeto" / name).read_bytes()
                elif entry["from"] == "recursos":
                    data = updates.read(name)
                else:
                    data = resources.read("assets/" + name)
                assert len(data) == entry["bytes"], name
                assert hashlib.sha256(data).hexdigest() == entry["sha256"], name
                destination.parent.mkdir(parents=True, exist_ok=True)
                destination.write_bytes(data)
        restored.rename(target)
    print(f"Horda Zumbi {manifest['version']} restaurado em {target} com {len(manifest['files'])} arquivos.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base", type=Path, help="Caminho do APK-base público já baixado")
    parser.add_argument("--saida", type=Path, default=Path("horda-zumbi-0.11.6"))
    args = parser.parse_args()
    restore(Path(__file__).resolve().parent, args.base, args.saida.resolve())


if __name__ == "__main__":
    main()
