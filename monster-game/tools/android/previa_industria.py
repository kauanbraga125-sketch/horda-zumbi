"""Monta a prévia ARM64 em cópia privada. Mantém o ponto de entrada da campanha intacto."""
import argparse
import json
from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[2]
PACOTE = "com.kauan.noitedahorda.industria.previa"


def preparar(origem, pasta):
    if pasta.exists() and any(pasta.iterdir()):
        raise ValueError("A montagem requer uma pasta temporária vazia.")
    for nome in ("scripts", "tests", "tools", "assets", ".godot"):
        shutil.copytree(origem / nome, pasta / nome, ignore=shutil.ignore_patterns("__pycache__", "*.pem", "*.key"))
    for nome in ("boot.tscn", "project.godot", "project.binary", "export_presets.cfg", "startup_integrity.json"):
        shutil.copyfile(origem / nome, pasta / nome)
    shutil.copyfile(origem / "tests/menu_industria.tscn", pasta / "main.tscn")
    presets = pasta / "export_presets.cfg"
    texto = presets.read_text(encoding="utf-8")
    texto = texto.replace("com.kauan.noitedahorda.industria", PACOTE)
    texto = texto.replace('package/name="Horda Zumbi Indústria"', 'package/name="Horda Zumbi Cap3"')
    if PACOTE not in texto:
        raise ValueError("Verifique o identificador da prévia.")
    presets.write_text(texto, encoding="utf-8")
    # Apenas na cópia desta demonstração. A campanha completa retém as artes
    # do Vale e da Avenida. O Vulto e as civis aparecem também na fábrica.
    manifesto = pasta / "startup_integrity.json"
    indice = json.loads(manifesto.read_text(encoding="utf-8"))
    fora = set()
    for sub in ("avenida", "vale-clareira"):
        for item in (pasta / "assets/art" / sub).rglob("*"):
            if not item.is_file() or item.name.startswith(("diva-", "vulto.")):
                continue
            fora.add("res://" + item.relative_to(pasta).as_posix())
            item.unlink()
    indice["files"] = [item for item in indice["files"] if item["path"] not in fora]
    manifesto.write_text(json.dumps(indice, ensure_ascii=False, indent=2)+"\n", encoding="utf-8")
    entrada = pasta / "scripts/boot_audit.gd"
    teste = entrada.read_text(encoding="utf-8")
    original = 'if not game.has_method("start_run") or not is_instance_valid(game.sound):'
    if original not in teste:
        raise ValueError("Confira o verificador da cena inicial.")
    # A prévia inicia pelo seletor. O gerenciador de som nasce ao escolher uma fase.
    teste = teste.replace(original, 'if not game.has_method("iniciar") or not is_instance_valid(game.volta) or not game.mostrar or not game.Teste.can_instantiate():')
    entrada.write_text(teste, encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--assinatura", type=Path, required=True, help="Diretório privado da chave de teste")
    parser.add_argument("--saida", type=Path, default=ROOT / "build")
    parser.add_argument("--nova-chave", action="store_true")
    args = parser.parse_args()
    chave = args.assinatura.resolve()
    if chave.is_relative_to(ROOT):
        parser.error("Guarde a assinatura de teste fora do projeto.")
    with TemporaryDirectory() as tmp:
        pasta = Path(tmp)
        preparar(ROOT, pasta)
        cmd = [sys.executable, "-B", str(pasta / "tools/android/gerar.py"), "--atualizar",
               "--assinatura", str(chave), "--saida", str(args.saida.resolve())]
        if args.nova_chave:
            cmd.append("--nova-chave")
        subprocess.run(cmd, check=True)


if __name__ == "__main__":
    main()

