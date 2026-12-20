"""Assistente de terminal para preparar a primeira cópia de trabalho."""
import sys
from pathlib import Path
import subprocess

def caminho(msg):
    texto = input(msg + "\n> ").strip().strip('"')
    if not texto:
        sys.exit("Operação cancelada.")
    return Path(texto).expanduser().resolve()

def iniciar():
    if sys.version_info < (3, 11):
        sys.exit("Instale o Python 3.11 ou mais recente.")
    print("Horda Zumbi 0.11.56\nColoque aqui os caminhos sem alterar a pasta original.")
    base = caminho("Arraste a pasta extraída que contém SHA256SUMS ou monster-game e aperte Enter.")
    if base.is_file() and base.name == "project.godot":
        base = base.parent
    if (base / "project.godot").is_file():
        base = base.parent
    if not (base / "SHA256SUMS").is_file():
        sys.exit("Não encontrei SHA256SUMS. Extraia o projeto completo e selecione a pasta com o arquivo.")
    cmd = [sys.executable, "-X", "utf8", str(Path(__file__).with_name("verificar.py")), str(base)]
    modo = input("\n1. Conferir os arquivos\n2. Preparar uma cópia editável e testar\nEscolha 1 ou 2 e aperte Enter\n> ").strip()
    if modo == "1":
        cmd += ["--somente-arquivos"]
    elif modo == "2":
        engine = caminho("Arraste o executável do Godot 4.5.1 para cá. No Windows prefira o que termina em _console.exe.")
        if not engine.is_file():
            sys.exit("Executável do Godot não encontrado.")
        alvo = base.parent / "Horda-Zumbi-0.11.56-Edicao"
        i = 1
        while alvo.exists():
            i += 1
            alvo = base.parent / ("Horda-Zumbi-0.11.56-Edicao-" + str(i))
        print("Nova pasta", alvo, flush=True)
        cmd += ["--godot", str(engine), "--preparar", str(alvo)]
    else:
        sys.exit("Operação cancelada.")
    return subprocess.call(cmd)

if __name__ == "__main__":
    sys.exit(iniciar())
