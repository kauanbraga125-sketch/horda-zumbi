"""Compilação ARM64 com o modelo nativo do próprio jogo, sem baixar outro APK."""
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED, ZIP_STORED
import argparse, hashlib, json, re, os
import build_apk as base
from apk_format import write_entry, verify_android_layout, string_pool
from sparse_index import build_index, verify_index
from apk_v2 import sign, verify

ROOT=Path(__file__).resolve().parents[2]
MODELO=Path(__file__).with_name("modelo-arm64.zip")
HASH="bfb8ac6fe09afc529483f1e5e88780c2c0815408d5ebe7a6cc3dd90bacb3f11d"

def atualizar(versao):
    auditoria=ROOT/"startup_integrity.json"
    m=json.loads(auditoria.read_text())
    m["version"]=versao
    m["class_count"]=len(re.findall(r'^"class":', (ROOT/".godot/global_script_class_cache.cfg").read_text(), re.M))
    for item in m["files"]:
        p=ROOT/item["path"].removeprefix("res://")
        item.update(bytes=p.stat().st_size,sha256=base.sha(p))
    auditoria.write_text(json.dumps(m,ensure_ascii=False,indent=2)+"\n")

def validar(dados):
    m=json.loads(dados["startup_integrity.json"])
    for item in m["files"]:
        b=dados[item["path"].removeprefix("res://")]
        if len(b)!=item["bytes"] or hashlib.sha256(b).hexdigest()!=item["sha256"]:
            raise ValueError("Arquivo alterado, atualize a auditoria com --atualizar depois de conferir "+item["path"])
    if m["version"].encode() not in dados["project.binary"]:
        raise ValueError("Configuração binária desatualizada. Use --godot com o executável do Godot 4.5.1.")

def main():
    if not __debug__: raise RuntimeError("Use Python sem o parâmetro -O.")
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--saida",type=Path,default=ROOT/"build")
    parser.add_argument("--assinatura",type=Path,help="Pasta privada contendo o par PEM desta instalação Android")
    parser.add_argument("--sem-assinatura",action="store_true",help="Gera APK temporário para assinatura privada fora do CI")
    parser.add_argument("--nova-chave",action="store_true",help="Gera um novo par se a pasta ainda estiver vazia")
    parser.add_argument("--atualizar",action="store_true",help="Recalcula os hashes após editar o projeto")
    parser.add_argument("--so-auditoria",action="store_true",help="Atualiza a auditoria local para o editor e sai")
    parser.add_argument("--godot",help="Caminho para Godot 4.5.1 se mudou assets, classes ou versão")
    args=parser.parse_args()
    version=base.setting(ROOT/"project.godot","config/version")
    if args.so_auditoria:
        atualizar(version)
        print("Auditoria atualizada",version)
        return
    if not args.sem_assinatura and not args.assinatura:parser.error("Informe --assinatura /caminho/privado")
    if args.sem_assinatura and (args.assinatura or args.nova_chave):parser.error("Use --sem-assinatura sem opções de chave")
    if not args.sem_assinatura and not args.nova_chave and not all((args.assinatura/x).exists() for x in ["mercado-key.pem","mercado-cert.pem"]):
        parser.error("Faltam os arquivos PEM. Outra chave não atualizará a instalação existente.")
    if args.assinatura and args.assinatura.resolve().is_relative_to(ROOT):parser.error("Mantenha a chave fora do projeto")
    presets=ROOT/"export_presets.cfg"
    code=int(base.setting(presets,"version/code"))
    package=base.setting(presets,"package/unique_name")
    name=base.setting(presets,"package/name")
    assert version==base.setting(presets,"version/name")
    assert base.setting(ROOT/"project.godot","catalog_funds_enabled")=="false"
    assert base.sha(MODELO)==HASH
    args.saida.mkdir(parents=True,exist_ok=True)
    target=args.saida/(f"Horda-Zumbi-{version}-ARM64"+("-SEM-ASSINATURA" if args.sem_assinatura else "")+".apk")
    base.BASE_PACKAGE="com.kauan.noitedahorda.cidade.torre.teste"
    base.BASE_LABEL="Horda Zumbi Torre Teste"
    with TemporaryDirectory() as tmp:
        tmp=Path(tmp)
        if args.godot:
            base.prepare_project(ROOT,args.godot,os.environ.copy(),args.saida,tmp)
        if args.atualizar:atualizar(version)
        files=base.runtime_files(ROOT)
        validar(files)
        un=tmp/"base.apk"
        with ZipFile(MODELO) as native,ZipFile(un,"w",ZIP_DEFLATED,compresslevel=9) as archive:
            header,info=base.android_manifest(native.read("AndroidManifest.xml"),version,code,package,name)
            assert info["versionCode"]==code
            for i in native.infolist():
                blob=native.read(i)
                if i.filename=="AndroidManifest.xml":blob=header
                if i.filename=="resources.arsc":
                    blob=base.android_table(blob,package)
                    i.compress_type=ZIP_STORED
                write_entry(archive,i,blob)
            write_entry(archive,ZipInfo("assets/assets.sparsepck"),build_index(files))
            for path,data in sorted(files.items()):
                entry=ZipInfo("assets/"+path)
                entry.compress_type=ZIP_DEFLATED
                entry._compresslevel=9
                write_entry(archive,entry,data)
        signed=tmp/"assinado.apk"
        if args.sem_assinatura:
            signed=un
        else:
            sign(un,signed,args.assinatura)
            print(verify(signed),flush=True)
        with ZipFile(signed) as apk:
            assert {n for n in apk.namelist() if n.startswith("lib/")}==base.NATIVE_LIBRARIES
            print(verify_android_layout(apk))
            strings=string_pool(apk.read("AndroidManifest.xml"),8)[0]
            assert package in strings and name in strings and version in strings
            assert base.BASE_PACKAGE not in strings
            n=verify_index(apk.read("assets/assets.sparsepck"),files)
            for path,data in files.items():
                assert apk.read("assets/"+path)==data,path
            assert apk.testzip() is None
        import shutil
        shutil.copyfile(signed,target)
        print(target.name,info,"Arquivos",n,"Bytes",target.stat().st_size,"SHA-256",base.sha(target))
if __name__=="__main__":main()
