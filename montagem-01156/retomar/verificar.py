"""Horda Zumbi 0.11.56 • verificação e preparação de uma cópia para edição."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import uuid

AQUI = Path(__file__).resolve().parent
SOMAS = "c6bd07d8b4e4b88a6aa0f86f14226a77fa540978711a0c9899f42d96f7caa888"
APK = "c73d7be17b64e76c78c5d8de6eee52872676e70db7812962a4f3ab5984fd95fd"

def exigir(ok, msg):
    if not ok:
        raise RuntimeError(msg)

def sha(p):
    with p.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()

def base_integra(base):
    if base.name == "project.godot":
        base = base.parent
    if (base / "project.godot").is_file():
        base = base.parent
    indice = base / "SHA256SUMS"
    exigir(indice.is_file() and sha(indice) == SOMAS, "Selecione a pasta extraída do projeto original, com SHA256SUMS.")
    linhas = indice.read_text(encoding="utf-8").splitlines()
    arquivos = {}
    ruins = []
    for linha in linhas:
        h, nome = linha.split("  ./", 1)
        p = base / nome
        if not p.is_file() or not p.resolve().is_relative_to(base) or sha(p) != h:
            ruins.append(nome)
        if nome.startswith("monster-game/"):
            arquivos[nome[13:]] = h
    exigir(not ruins, f"{len(ruins)} divergência(s). Extraia outra cópia do backup. " + ", ".join(ruins[:5]))
    print("Arquivos originais conferidos", len(linhas), flush=True)
    return base / "monster-game", arquivos

def copiar(base, arquivos, destino):
    exigir(not destino.exists(), "A pasta de destino já existe. Escolha um novo nome.")
    exigir(not destino.is_relative_to(base.parent), "Escolha uma pasta fora do backup.")
    destino.mkdir(parents=True)
    for nome, h in arquivos.items():
        alvo = destino / nome
        alvo.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(base / nome, alvo)
        exigir(sha(alvo) == h, f"Falha ao copiar {nome}")

def ler_json(p):
    return json.loads(p.read_text(encoding="utf-8"))

def conferir_auditoria(pasta):
    aud = ler_json(pasta / "startup_integrity.json")
    for item in aud["files"]:
        arquivo = pasta / item["path"].removeprefix("res://")
        exigir(arquivo.stat().st_size == item["bytes"] and sha(arquivo) == item["sha256"],
               "Divergência na inicialização de " + item["path"])
    print("Arquivos de inicialização conferidos", len(aud["files"]), flush=True)

def preservar(base, pasta):
    # Restaurar só os recursos da edição original que o gerador de APK exige.
    itens = ler_json(base / "tools/android/importados_preservados.json")
    cache = Path(".godot/imported")
    exigir(len(itens) == 18, "Lista de recursos incompleta.")
    for original in (base / "assets").rglob("*"):
        if original.is_file() and original.suffix != ".import":
            relativo = original.relative_to(base)
            exigir(sha(original) == sha(pasta / relativo), f"Fonte alterada durante a importação. Veja {relativo}")
    n = 0
    for nome, h in itens.items():
        src, dst = base / cache / nome, pasta / cache / nome
        exigir(Path(nome).name == nome and sha(src) == h, "Base de recuperação divergente.")
        if not dst.exists() or sha(dst) != h:
            shutil.copyfile(src, dst)
            n += 1
        exigir(sha(dst) == h, "Falha ao preservar " + nome)
    print(f"Importados preservados {len(itens)} de 18. Recuperados após importação {n}.", flush=True)

def rodar(argv, pasta, ambiente, marcador=""):
    p = subprocess.run(argv, cwd=pasta, capture_output=True, text=True, encoding="utf-8",
                       errors="replace", timeout=900, env=ambiente)
    saida = p.stdout + "\n" + p.stderr
    erros = [l for l in saida.splitlines() if "ERROR:" in l or "HORDA_BOOT_FAILED" in l]
    if p.returncode or erros or marcador not in saida:
        sys.stderr.write("\n".join(erros[:5]) + "\n" + saida[-1600:] + "\n")
        raise RuntimeError(f"Falha na execução de {Path(argv[0]).name} (código {p.returncode}).")
    for l in saida.splitlines():
        if "WARNING:" in l or (marcador and marcador in l):
            print(l[:115], flush=True)
    return saida

def testar(godot, pasta, temp, preparar, base, completo):
    env = dict(os.environ, PYTHONUTF8="1", XDG_DATA_HOME=str(temp/"dados"),
               XDG_CONFIG_HOME=str(temp/"config"), XDG_CACHE_HOME=str(temp/"cache"))
    cmd = [godot, "--headless", "--path", str(pasta)]
    if preparar:
        print("Importando pelo editor em uma cópia nova...", flush=True)
        rodar(cmd + ["--editor", "--import", "--quit"], pasta, env)
        preservar(base, pasta)
        rodar([sys.executable, "-B", "tools/android/gerar.py", "--so-auditoria"], pasta, env, "Auditoria atualizada")
    conferir_auditoria(pasta)
    cfg = pasta / "override.cfg"
    etiqueta = "HordaQA-" + uuid.uuid4().hex
    # O Godot no Windows também usa uma pasta de dados exclusiva, mesmo sem XDG_DATA_HOME.
    with cfg.open("x", encoding="utf-8") as f:
        f.write('[application]\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="' + etiqueta + '"\n')
    try:
        print("Testando gravação e reabertura em processos separados...", flush=True)
        for modo in ("--gravar", "--reabrir"):
            saida = rodar(cmd + ["--script", str(AQUI/"progresso.gd"), "--", modo], pasta, env, "HORDA_QA ")
            exigir(re.search(r"HORDA_QA verificacoes=[1-9][0-9]* falhas=0\b", saida), "Falha no teste de progresso.")
        casos = [
            ("validar_livre", [], "LIVRE verificações=1050 falhas=0"),
            ("verify_market_locks", [], "MARKET 114 verificações"),
            ("validar_torre", ["--dificil"], "TESTE_TORRE dificuldade=2"),
        ]
        if completo:
            casos.append(("preview_city_story", [], "CITY_STORY_OK checks=448 failed=false"))
        for teste, args, marca in casos:
            print("Executando", teste, flush=True)
            saida = rodar(cmd + ["--script", "res://tests/" + teste + ".gd", "--"] + args, pasta, env, marca)
            exigir("falhou=true" not in saida, f"Falha em {teste}.")
    finally:
        cfg.unlink(missing_ok=True)

def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("origem", type=Path, help="Pasta do projeto extraído, antes de abrir no editor.")
    ap.add_argument("--apk", type=Path, help="Instalador ARM64 da edição, já reunido.")
    ap.add_argument("--somente-arquivos", action="store_true", help="Confere o backup sem chamar o Godot.")
    ap.add_argument("--godot", default="godot", help="Executável do Godot 4. Para editar prefira o 4.5.1.")
    ap.add_argument("--preparar", type=Path, help="Cria um projeto editável em uma pasta que ainda não existe.")
    ap.add_argument("--completo", action="store_true", help="Inclui a campanha de quatro fases.")
    args = ap.parse_args()
    exigir(not args.somente_arquivos or not (args.completo or args.preparar), "Opções incompatíveis.")
    base, arquivos = base_integra(args.origem.expanduser().resolve())
    if args.apk:
        exigir(sha(args.apk) == APK, "O APK não coincide com a edição ARM64 original.")
        print("APK ARM64 idêntico ao da edição 0.11.56.")
    if args.somente_arquivos:
        conferir_auditoria(base)
        return
    exe = shutil.which(args.godot) or args.godot
    exigir(Path(exe).is_file(), "Indique o caminho do executável com --godot.")
    godot = str(Path(exe).resolve())
    v = subprocess.check_output([godot, "--version"], timeout=30, text=True).strip()
    print("Godot", v, flush=True)
    exigir(v.startswith("4."), "Use Godot 4.5.1.")
    if args.preparar and not v.startswith("4.5.1."):
        print("A cópia usará outro editor. Para exportar Android, prepare outra cópia no 4.5.1.")
    with tempfile.TemporaryDirectory(prefix="HZ-") as d:
        pasta = args.preparar.expanduser().resolve() if args.preparar else Path(d) / "teste"
        copiar(base, arquivos, pasta)
        testar(godot, pasta, Path(d), bool(args.preparar), base, args.completo)
        if args.preparar:
            print("Cópia pronta para abrir", pasta/"project.godot")

if __name__ == "__main__":
    try:
        main()
    except (OSError, RuntimeError, ValueError, subprocess.SubprocessError) as e:
        sys.exit("Verificação interrompida. " + str(e))
    print("Verificação concluída.")

