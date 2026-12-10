"""Compila e valida o projeto Cidade com a base pública Android/Godot 4.5.1."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZIP_STORED, ZipFile, ZipInfo

from apk_format import patch_manifest, replace_pool_string, string_pool, verify_android_layout, write_entry
from apk_v2 import sign
from sparse_index import build_index, verify_index


TOOLS = Path(__file__).resolve().parent
BASE_SHA256 = "bd7581e252a8992b131e17e003feb495323a6e2637512a4a0d862b20ccaf766e"
BASE_PACKAGE = "com.kauan.noitedahorda.reconstruida"
BASE_LABEL = "Horda Esgoto R41"
APP_LABEL = "Horda Zumbi Cidade Teste"
NATIVE_LIBRARIES = {"lib/arm64-v8a/libc++_shared.so", "lib/arm64-v8a/libgodot_android.so"}


def sha(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def setting(path, key):
    match = re.search(rf"^{re.escape(key)}=([^\r\n]+)$", path.read_text(), re.M)
    if not match:
        raise ValueError(f"Configuração ausente em {path.name}: {key}")
    return match.group(1).strip('"')


def run_godot(engine, project, environment, log, *args, require=None):
    command = [engine, "--headless", "--path", project]
    if "--editor" not in args and "--export-pack" not in args:
        command.extend(("--fixed-fps", "60"))
    command.extend(args)
    with log.open("w") as stream:
        result = subprocess.run(command, env=environment, stdout=stream, stderr=subprocess.STDOUT, timeout=360)
    output = log.read_text(errors="replace")
    error = re.search(r"SCRIPT ERROR|Parse Error|HORDA_BOOT_FAILED", output)
    if result.returncode or error:
        details = output[error.start():error.start() + 2000] if error else output[-2600:]
        raise RuntimeError(f"Falha no Godot: {log.name} (código {result.returncode})\n{details}")
    if require and require not in output:
        raise RuntimeError(f"Resultado esperado ausente: {log.name}\n{output[-4000:]}")
    return output


def prepare_project(project, engine, environment, logs, temporary):
    cache = project / ".godot/imported"
    preserved = json.loads((TOOLS / "importados_preservados.json").read_text())
    fallback = {}
    for name, digest in preserved.items():
        file = cache / name
        if Path(name).name != name or sha(file) != digest:
            raise ValueError(f"Recurso importado preservado divergente: {name}")
        fallback[name] = file.read_bytes()

    binary = project / "project.binary"
    binary.unlink(missing_ok=True)
    run_godot(engine, project, environment, logs / "importacao.log", "--editor", "--import")
    for name, data in fallback.items():
        (cache / name).write_bytes(data)

    exported = temporary / "config.zip"
    run_godot(engine, project, environment, logs / "exportacao.log", "--export-pack", "Android", exported)
    with ZipFile(exported) as archive:
        config = archive.read("project.binary")
    version = setting(project / "project.godot", "config/version")
    if not config.startswith(b"ECFG") or version.encode() not in config:
        raise RuntimeError("A configuração exportada não contém a versão atual.")
    binary.write_bytes(config)

    audit_path = project / "startup_integrity.json"
    audit = json.loads(audit_path.read_text())
    audit["version"] = version
    class_cache = (project / ".godot/global_script_class_cache.cfg").read_text()
    audit["class_count"] = len(re.findall(r'^"class":', class_cache, re.M))
    for entry in audit["files"]:
        file = project / entry["path"].removeprefix("res://")
        entry["bytes"] = file.stat().st_size
        entry["sha256"] = sha(file)
    audit_path.write_text(json.dumps(audit, indent=2) + "\n")
    return len(audit["files"])


def runtime_files(project):
    excluded = set((TOOLS / "originais_apenas_no_editor.txt").read_text().splitlines())
    for name in (TOOLS / "recursos_lidos_diretamente.txt").read_text().splitlines():
        metadata = project / (name + ".import")
        if metadata.is_file():
            excluded.add(metadata.relative_to(project).as_posix())
            excluded.update(re.findall(r'res://(\.godot/imported/[^"\r\n]+)', metadata.read_text()))
    paths = [
        project / name
        for name in ("boot.tscn", "main.tscn", "project.godot", "project.binary", "startup_integrity.json",
                     ".godot/global_script_class_cache.cfg", ".godot/uid_cache.bin")
    ]
    for folder in ("assets", "scripts", "tests", ".godot/imported"):
        paths.extend(file for file in (project / folder).rglob("*") if file.is_file() and file.suffix != ".md5")
    files = {
        file.relative_to(project).as_posix(): file.read_bytes()
        for file in paths
        if file.relative_to(project).as_posix() not in excluded
    }
    return files


def android_manifest(raw, version, code, package):
    data, info = patch_manifest(raw, version, code)
    strings, _ = string_pool(data, 8)
    if info["package"] != BASE_PACKAGE or BASE_LABEL not in strings:
        raise ValueError("Identidade inesperada na base Android.")
    for index, value in enumerate(strings):
        replacement = value.replace(BASE_PACKAGE, package)
        if value == BASE_LABEL:
            replacement = APP_LABEL
        if replacement != value:
            data = bytes(replace_pool_string(bytearray(data), 8, index, replacement))
    info["package"] = package
    return data, info


def android_table(raw, package):
    data = bytearray(raw)
    position, = struct.unpack_from("<H", data, 2)
    changes = 0
    while position < len(data):
        kind, _, length = struct.unpack_from("<HHI", data, position)
        if not 8 <= length <= len(data) - position:
            raise ValueError("Tabela de recursos Android inválida.")
        if kind == 0x0200 and data[position + 12:position + 268].decode("utf-16le").split("\0", 1)[0] == BASE_PACKAGE:
            data[position + 12:position + 268] = package.encode("utf-16le").ljust(256, b"\0")
            changes += 1
        position += length
    if changes != 1:
        raise ValueError("Identidade da tabela Android não localizada.")
    return data


def package_apk(args, project, temporary, environment, audited):
    version = setting(project / "project.godot", "config/version")
    presets = project / "export_presets.cfg"
    code = int(setting(presets, "version/code"))
    package = setting(presets, "package/unique_name")
    if not re.fullmatch(r"\d+\.\d+\.\d+", version) or setting(presets, "version/name") != version:
        raise ValueError("A versão do projeto e do Android precisam coincidir.")
    if len(package.encode("utf-16le")) >= 256 or not package.endswith(".teste"):
        raise ValueError("Use o identificador Android separado da edição de teste.")
    if setting(project / "project.godot", "catalog_funds_enabled") != "false":
        raise ValueError("Desative o saldo de testes antes de gerar o APK.")
    if sha(args.base) != BASE_SHA256:
        raise ValueError("SHA-256 divergente na base Android.")

    files = runtime_files(project)

    unsigned = temporary / "unsigned.apk"
    aligned = temporary / "aligned.apk"
    apk_path = args.out / f"Horda-Zumbi-v{version}-Cidade-Teste-ARM64.apk"
    with ZipFile(args.base) as native, ZipFile(unsigned, "w", ZIP_DEFLATED, compresslevel=6) as apk:
        header, android = android_manifest(native.read("AndroidManifest.xml"), version, code, package)
        for entry in native.infolist():
            if entry.is_dir() or entry.filename.startswith(("assets/", "META-INF/")):
                continue
            data = native.read(entry)
            if entry.filename == "AndroidManifest.xml":
                data = header
            elif entry.filename == "resources.arsc":
                data = android_table(data, package)
            write_entry(apk, entry, data)
        write_entry(apk, native.getinfo("assets/_cl_"), native.read("assets/_cl_"))
        index = ZipInfo("assets/assets.sparsepck")
        index.compress_type = ZIP_STORED
        write_entry(apk, index, build_index(files))
        for name, data in sorted(files.items()):
            entry = ZipInfo("assets/" + name)
            entry.compress_type = ZIP_DEFLATED
            write_entry(apk, entry, data)

    aligner = args.sdk_tools / "zipalign"
    subprocess.run([aligner, "-P", "16", "-f", "4", unsigned, aligned], check=True)
    signature = sign(aligned, apk_path, args.signing)
    subprocess.run([aligner, "-c", "-P", "16", "4", apk_path], check=True)
    with (args.out / "assinatura.txt").open("w") as log:
        subprocess.run([args.sdk_tools / "apksigner", "verify", "--verbose", "--print-certs", apk_path], stdout=log, stderr=subprocess.STDOUT, check=True)
    badging = subprocess.check_output([args.sdk_tools / "aapt2", "dump", "badging", apk_path], text=True)
    if f"name='{package}' versionCode='{code}' versionName='{version}'" not in badging:
        raise RuntimeError("Versão ou identificador divergente no APK.")

    extracted = temporary / "apk-extraido"
    extracted.mkdir()
    with ZipFile(apk_path) as apk:
        layout = verify_android_layout(apk)
        native = {name for name in apk.namelist() if name.startswith("lib/")}
        if native != NATIVE_LIBRARIES:
            raise RuntimeError("A compilação Android deve conter apenas bibliotecas ARM64.")
        count = verify_index(apk.read("assets/assets.sparsepck"), files)
        for name, data in files.items():
            if apk.read("assets/" + name) != data:
                raise RuntimeError(f"Recurso divergente no APK: {name}")
            file = extracted / name
            file.parent.mkdir(parents=True, exist_ok=True)
            file.write_bytes(data)
        if apk.testzip() is not None:
            raise RuntimeError("APK com falha de integridade ZIP.")

    del files
    run_godot(args.engine, extracted, environment, args.out / "abertura-apk.log",
              "--quit-after", "140", require="HORDA_BOOT_READY")
    city = run_godot(args.engine, extracted, environment, args.out / "cidade.log",
                     "--script", "res://tests/preview_city_story.gd", require="CITY_STORY_OK")
    checks = re.search(r"CITY_STORY_OK checks=(\d+) failed=false", city)
    if not checks:
        raise RuntimeError("Validação da cidade incompleta.")
    digest = sha(apk_path)
    report = {
        "version": version, "version_code": code, "apk": apk_path.name, "sha256": digest,
        "bytes": apk_path.stat().st_size, "commit": os.environ.get("GITHUB_SHA"),
        "manifest": android, "layout": layout, "resources": count,
        "startup_audited": audited, "city_checks": int(checks.group(1)), "signature": signature,
    }
    (args.out / "compilacao.json").write_text(json.dumps(report, indent=2) + "\n")
    (args.out / "SHA256SUMS.txt").write_text(f"{digest}  {apk_path.name}\n")
    print(json.dumps(report))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("acao", choices=("preparar", "validar", "apk"))
    parser.add_argument("--project", type=Path, default=TOOLS.parents[1])
    parser.add_argument("--engine", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--base", type=Path)
    parser.add_argument("--sdk-tools", type=Path)
    parser.add_argument("--signing", type=Path)
    args = parser.parse_args()
    for name in ("project", "engine", "out", "base", "sdk_tools", "signing"):
        value = getattr(args, name)
        if value is not None:
            setattr(args, name, value.resolve())
    if args.acao == "apk" and not all((args.base, args.sdk_tools, args.signing)):
        parser.error("apk exige --base, --sdk-tools e --signing")
    engine_version = subprocess.check_output([args.engine, "--version"], text=True).strip()
    if not engine_version.startswith("4.5.1.stable"):
        parser.error("Use o Godot 4.5.1 estável.")
    args.out.mkdir(parents=True, exist_ok=True)

    with TemporaryDirectory(prefix="horda-") as directory:
        temporary = Path(directory)
        environment = {**os.environ, "XDG_DATA_HOME": str(temporary / "dados")}
        project = args.project
        if args.acao != "preparar":
            project = temporary / "projeto"
            shutil.copytree(args.project, project, ignore=shutil.ignore_patterns(
                ".godot", "project.binary", ".git", "build", "dist", "__pycache__"))
            preserved = json.loads((TOOLS / "importados_preservados.json").read_text())
            imported = project / ".godot/imported"
            imported.mkdir(parents=True)
            for name in preserved:
                shutil.copyfile(args.project / ".godot/imported" / name, imported / name)
        audited = prepare_project(project, args.engine, environment, args.out, temporary)
        run_godot(args.engine, project, environment, args.out / "abertura-fontes.log",
                  "--quit-after", "140", require="HORDA_BOOT_READY")
        if args.acao == "apk":
            package_apk(args, project, temporary, environment, audited)
        elif args.acao == "validar":
            result = run_godot(args.engine, project, environment, args.out / "cidade.log",
                               "--script", "res://tests/preview_city_story.gd", require="CITY_STORY_OK")
            print(next(line for line in result.splitlines() if "CITY_STORY_OK" in line))
        else:
            print(f"Projeto preparado com {audited} arquivos na auditoria de abertura.")


if __name__ == "__main__":
    main()
