"""Recupera o APK público 0.11.58 byte a byte. Não assina arquivos novos."""
import base64, hashlib, json, os, sys, tempfile, zlib
from pathlib import Path
from zipfile import ZipFile

AQUI=Path(__file__).resolve().parent
NOME="Horda-Zumbi-0.11.58-ARM64.apk"
SHA="3787d4292dc62aabf625cbd3f341f7a0412f210d08ca8c7e9d5b8ebbbd8f4200"

def restaurar(jogo, pasta):
    receita=json.loads(zlib.decompress((AQUI/'receita-058.z').read_bytes()))
    if receita['sha256']!=SHA or receita['arquivo']!=NOME:
        raise SystemExit("Receita de outra versão.")
    pasta.mkdir(exist_ok=True,parents=True)
    final=pasta/NOME
    if final.exists():
        raise SystemExit("O APK já existe. Use uma pasta vazia para evitar substituição.")
    dec=base64.b64decode
    with tempfile.TemporaryDirectory(dir=pasta) as temp:
        saida=Path(temp)/NOME
        with ZipFile(jogo/'tools/android/modelo-arm64.zip') as modelo, saida.open('wb') as f:
            for nome,origem,nivel,cabecalho,resto in receita['entradas']:
                f.write(dec(cabecalho))
                if origem=='extra':
                    f.write(dec(resto))
                    continue
                if origem=='modelo':
                    bloco=modelo.read(nome)
                else:
                    caminho=(jogo/nome.removeprefix("assets/")).resolve()
                    if not caminho.is_relative_to(jogo):
                        raise SystemExit("Caminho inválido na receita.")
                    bloco=caminho.read_bytes()
                if nivel!=-1:
                    compressor=zlib.compressobj(nivel,zlib.DEFLATED,-15)
                    bloco=compressor.compress(bloco)+compressor.flush()
                f.write(bloco)
            f.write(dec(receita['fim']))
        h=hashlib.sha256()
        with saida.open("rb") as f:
            for b in iter(lambda:f.read(4194304),b''):
                h.update(b)
        if h.hexdigest()!=SHA:
            raise SystemExit("APK divergente. Confira o projeto original sem modificações e a versão da zlib. Validado com zlib 1.3.1.")
        with ZipFile(saida) as z:
            if z.testzip() is not None:
                raise SystemExit("Falha na leitura do APK.")
        saida.rename(final)
    print(SHA,final)

if __name__=="__main__":
    destino=Path(sys.argv[1]) if len(sys.argv)>1 else AQUI.parent/"dist"
    restaurar((AQUI.parent/"monster-game").resolve(),destino)

