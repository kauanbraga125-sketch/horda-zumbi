# Horda Zumbi · Android 0.11.56

[Instalador Android ARM64](https://github.com/kauanbraga125-sketch/horda-zumbi/releases/download/v0.11.56/Horda-Zumbi-0.11.56-ARM64.apk) · [Notas da versão](https://github.com/kauanbraga125-sketch/horda-zumbi/releases/tag/v0.11.56)

## Como funciona esta entrega

O GitHub Actions remonta o instalador já assinado a partir do APK público da versão 0.11.11 e dos recursos que mudaram. O arquivo `mapa.json` identifica os trechos reutilizados e os trechos novos em `blocos/`. O processo preserva a assinatura original e dispensa a chave privada no GitHub. A publicação só ocorre após a conferência do SHA-256, da assinatura e dos metadados Android. O último passo baixa o APK pelo link público e compara os arquivos byte a byte.

A branch de entrega preserva o diretório `monster-game` da versão 0.11.11. Para continuar o desenvolvimento da 0.11.56, use o backup separado do projeto Godot dessa versão.

## Reconstrução local opcional

Com Python 3.9 ou mais recente, execute estes comandos dentro desta pasta.

```sh
curl -fL -O https://github.com/kauanbraga125-sketch/horda-zumbi/releases/download/v0.11.11/Horda-Zumbi-v0.11.11-Cidade-Teste-ARM64.apk
python3 montar.py Horda-Zumbi-v0.11.11-Cidade-Teste-ARM64.apk dist
```

O APK pronto deve ter 640828002 bytes e SHA-256 `c73d7be17b64e76c78c5d8de6eee52872676e70db7812962a4f3ab5984fd95fd`.
