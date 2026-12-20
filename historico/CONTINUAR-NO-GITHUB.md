# Continuar o Horda Zumbi

## Usar o ZIP de atualização da 0.11.55

Se já tem o projeto 0.11.55 completo, siga direto para a abertura. Se recebeu apenas o ZIP de atualização, faça uma cópia limpa da 0.11.54, da 0.11.53, da 0.11.52, da 0.11.51, da 0.11.50, da 0.11.49, da 0.11.48, da 0.11.47, da 0.11.46, da 0.11.45, da 0.11.44, da 0.11.43, da 0.11.42, da 0.11.41, da 0.11.40, da 0.11.39, da 0.11.38, da 0.11.37, da 0.11.36, da 0.11.35, da 0.11.34, da 0.11.33, da 0.11.32, da 0.11.31, da 0.11.30, da 0.11.29, da 0.11.28, da 0.11.27, da 0.11.26, da 0.11.25, da 0.11.24, da 0.11.23, da 0.11.22, da 0.11.21, da 0.11.20, da 0.11.19, da 0.11.18 ou do commit `8020557` da 0.11.11. Extraia o ZIP na raiz dessa cópia, junto à pasta `monster-game`. Mescle as pastas e substitua os arquivos correspondentes. Preserve qualquer trabalho local em outra cópia ou branch antes de fazer a mesclagem.

Na 0.11.26, a torre voltou a mostrar só a fachada. Ao mesclar o ZIP com uma cópia da 0.11.25, o extrator pode manter o arquivo antigo `monster-game/assets/art/avenida/cartaz-azul.jpg` e o respectivo `.import`. Ambos ficam fora do jogo e podem ser removidos da cópia de trabalho.

## Jogar a quarta fase

Veja [A Última Badalada](monster-game/ATUALIZACAO-v0.11.55.md). Para começar direto nos fusíveis, abra a cena `monster-game/tests/jogar_torre.tscn` e pressione **F6**.

## Projeto Godot

Abra `monster-game/project.godot` no **Godot 4.5.1 estável**. Os scripts do jogo estão em `monster-game/scripts/`, os recursos em `monster-game/assets/` e os testes em `monster-game/tests/`. A abertura usa `city_chase.gd` e `city_chase_truck.gd`. A cena do terceiro túnel usa `city_tunnel_scene.gd` e `city_tunnel_scene_art.gd`. Consulte [A voz da torre](monster-game/ATUALIZACAO-v0.11.17.md) para ver a sequência e os encaixes dos sprites.

Para assistir à abertura de **A Última Badalada**, abra `tests/assistir_badalada.tscn` e use **F6**. Veja os [controles de revisão e os pontos de corte](monster-game/ATUALIZACAO-v0.11.42.md).

Para jogar **Sinal nos Telhados** sem alterar o progresso, abra `tests/jogar_telhados.tscn` e use **F6**. Escolha a dificuldade, o tamanho da horda e a abertura no Inspetor. Para continuar a história com seu próprio progresso, use **F5**. Veja os [objetivos e comandos da fase 3](monster-game/ATUALIZACAO-v0.11.39.md).

Para assistir apenas ao epílogo **Quem atendeu ao chamado**, abra `tests/assistir_estacao.tscn` e pressione **F6**. Use **Espaço** para pausar, **←** e **→** para voltar ou avançar cinco segundos e **R** para reiniciar. Consulte os [ajustes visuais da 0.11.34](monster-game/ATUALIZACAO-v0.11.34.md). Veja os [planos da nova montagem](monster-game/ATUALIZACAO-v0.11.33.md). O arquivo [da versão 0.11.31](monster-game/ATUALIZACAO-v0.11.31.md) descreve a integração na campanha e o teste de vitória.

Para testar a fase 2, abra `tests/jogar_avenida.tscn` no editor e pressione **F6**. Para seguir com a campanha normal, pressione **F5**.

A fase 2 usa `avenue_surprises.gd`, `avenue_breakdown.gd`, `avenue_gauntlet.gd`, `avenue_incidents.gd`, `avenue_challenges.gd`, `avenue_pursuit.gd`, `avenue_art.gd`, `avenue_street.gd`, `avenue_rooftops.gd`, `avenue_midnight.gd`, `avenue_sewer.gd` e `avenue_scene.gd`. Consulte [Avenida Travada](monster-game/ATUALIZACAO-v0.11.30.md) para ver o percurso e os testes dos obstáculos.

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

Para uma próxima release, atualize a versão nos dois arquivos de configuração, aumente o código de versão do Android e crie `monster-game/ATUALIZACAO-v<VERSÃO>.md`. O APK da edição Torre Teste usa o identificador `com.kauan.noitedahorda.cidade.torre.teste`. Para atualizar uma instalação existente, reutilize a mesma assinatura de teste.
