# Horda Zumbi 0.11.6

Este backup reúne a campanha do Cemitério e da Cidade, a progressão compartilhada com o Free Play, o Mercado reformulado, os Prêmios do Cemitério, as Aves Malditas e a animação de enchimento e quebra da ampola de essência.

## Recuperar o projeto

Use Python 3.11 ou superior. O comando abaixo baixa a base pública 0.10.80 do próprio repositório, reúne as atualizações desta pasta e confere todos os arquivos. Para reaproveitar uma cópia local da base, use a opção `--base` seguida do caminho do APK público.

```sh
python3 entregas/v0.11.6/restaurar.py --saida horda-zumbi-0.11.6
```

Abra `horda-zumbi-0.11.6/project.godot` com Godot 4.5.1. A recuperação também inclui os recursos importados usados pelo jogo.

## APK para Android

A pasta `android` contém a rotina de empacotamento usada nesta versão. Ela requer Java e o Android SDK Build-Tools 35.0.0. Use o projeto recuperado e a base pública indicada em `manifesto.json`. Guarde a chave de assinatura em local privado para instalar futuras atualizações sobre a mesma edição.

```sh
python3 entregas/v0.11.6/android/pack.py apk \
  --base Horda-Zumbi-v0.10.80-Backup-Recuperado-ARM64.apk \
  --project horda-zumbi-0.11.6 \
  --tools /caminho/android-sdk/build-tools/35.0.0 \
  --signing /caminho/privado/assinatura-horda \
  --work compilacao \
  --output Horda-Zumbi-v0.11.6-Android-ARM64.apk
```

O APK é para Android 7.0 ou superior em ARM64 e usa a instalação `com.kauan.noitedahorda.progressao`. O jogo tem seu próprio recurso de backup para transferir o progresso de outra edição.
