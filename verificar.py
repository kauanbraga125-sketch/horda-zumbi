"""Execute antes de abrir a cópia restaurada no editor. Usa a biblioteca padrão."""
import hashlib
from pathlib import Path
pasta = Path(__file__).resolve().parent
falhas = []
arquivos = (pasta/"SHA256SUMS.txt").read_text(encoding="utf-8").splitlines()
if len(arquivos) != 3885:
    raise SystemExit("Lista de arquivos incompleta ou de outra versão.")
for linha in arquivos:
    esperado, nome = linha.split("  ",1)
    arquivo = pasta/nome
    if arquivo.is_symlink() or not arquivo.is_file() or not arquivo.resolve().is_relative_to((pasta/"monster-game").resolve()):
        falhas.append(nome)
        continue
    calculado = hashlib.sha256()
    with arquivo.open("rb") as f:
        for bloco in iter(lambda: f.read(2**20), b""):
            calculado.update(bloco)
    if calculado.hexdigest() != esperado:
        falhas.append(nome)
if falhas:
    print("\n".join(falhas[:30]))
    raise SystemExit(f"{len(falhas)} arquivos ausentes ou diferentes do original. Use uma cópia limpa para comparar.")
print(f"Horda Zumbi 0.11.58 | {len(arquivos)} arquivos do Godot conferidos.")

