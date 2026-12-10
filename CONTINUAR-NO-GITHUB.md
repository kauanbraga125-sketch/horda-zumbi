# Continuar o Horda Zumbi

Abra `monster-game/project.godot` no **Godot 4.5.1 estável**. Os scripts do jogo estão em `monster-game/scripts/`, os recursos em `monster-game/assets/` e os testes em `monster-game/tests/`. A cutscene usa `city_chase.gd` e `city_chase_truck.gd`.

O Godot importa os recursos originais no primeiro acesso. A pasta `monster-game/.godot/imported/` inclui 18 recursos do backup cujos originais ficaram indisponíveis. Mantenha esses arquivos no projeto. As demais importações são regeneradas a partir dos originais.

## Abertura no computador

Depois de editar os arquivos do jogo, regenere a auditoria de abertura com o comando abaixo. O comando usa o Godot 4.5.1 e grava os logs na pasta indicada.

```bash
python3 monster-game/tools/android/build_apk.py preparar \
  --engine /caminho/para/Godot_v4.5.1-stable_linux.x86_64 \
  --out dist/preparo
```

Use `validar` para testar também a rota da cidade em uma cópia temporária.

## APK Android

No GitHub, abra **Actions → Horda Zumbi — compilar APK dos fontes → Run workflow** e escolha a branch. O APK verificado fica em **Artifacts**. A opção **Publicar a versão verificada em Releases** cria a release para a versão indicada em `project.godot` e `export_presets.cfg`.

No Linux, o mesmo pacote pode ser gerado com Python 3.11 ou superior, Java 17, OpenSSL, curl e unzip. Escolha uma pasta privada fora do repositório para a assinatura de teste.

```bash
bash monster-game/tools/android/baixar_ferramentas.sh /caminho/para/ferramentas
python3 monster-game/tools/android/build_apk.py apk \
  --engine /caminho/para/ferramentas/Godot_v4.5.1-stable_linux.x86_64 \
  --base /caminho/para/ferramentas/base-0.10.41.apk \
  --sdk-tools /caminho/para/ferramentas/sdk/android-15 \
  --signing /caminho/privado/assinatura-teste --out dist/android
```

Para uma próxima release, atualize a versão nos dois arquivos de configuração, aumente o código de versão do Android e crie `monster-game/ATUALIZACAO-v<VERSÃO>.md`. O APK da edição Cidade Teste usa o identificador `com.kauan.noitedahorda.cidade.teste`.
