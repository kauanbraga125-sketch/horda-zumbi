# Horda Zumbi 0.11.19 — A investida do Vigia

Em **História → Cidade em Caos → Avenida Travada**, vire dois veículos e saia do terceiro túnel com alguém na horda.

## Na rua e na via expressa

O Vigia começa fora da tela. A buzina e o aviso **CUIDADO!** anunciam a arrancada. Toque quando aparecer **PULE AGORA!**. A última fileira salta primeiro. No avanço, uma falha custa no máximo um integrante. A caminhonete freia à frente da horda. Passe por ela sem pular de novo. O ciclo acontece três vezes na rua e três na via expressa.

Pule os carros capotados e os buracos. Use a força da horda para virar os veículos da pista. Três saltos perfeitos em sequência dão 2,85 segundos de impulso. Os carros mais escuros ao fundo circulam na faixa de trás.

## Na água

Os jet skis seguem em fileiras escalonadas com 153 unidades de distância entre veículos da mesma fileira. Pule as plataformas e os barris, use **Abaixar** para passar pelos canos e portões. O Vigia tenta acompanhar a horda numa boia de pato. A boia só faz parte da cena.

## Para continuar o projeto

Os túneis 7, 8 e 9 mantêm os intervalos de 756,37 m, 809,31 m e 865,97 m. Com os túneis, a fase tem 2.701,43 m.

- `scripts/avenue_pursuit.gd` controla o aviso, o para-choque, a freada e a volta. `scripts/horde_jump.gd` inverte a ordem de saída das fileiras durante a esquiva.
- `scripts/avenue_art.gd` posiciona os veículos, os postes, o cabo, o bloqueio, os canos e a boia. `assets/art/avenida/boia.webp` tem quatro poses. `destroco.webp` é o novo sedã capotado.
- `scripts/sewer.gd`, `scripts/game.gd` e `scripts/sewer_presentation.gd` ajustam o grupo, a câmera e as interações visuais com a água.

Use o Godot 4.5.1. Faça a preparação indicada em [Continuar o Horda Zumbi](../CONTINUAR-NO-GITHUB.md) antes dos testes. Os testes simulam toques e gravam dados de campanha. Use um perfil de teste separado. No Linux, execute a partir da raiz do repositório com o executável do Godot disponível como `godot`.

```bash
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- --normal
godot --headless --fixed-fps 30 --path monster-game --script res://tests/preview_city_story.gd -- --vigia
```

O primeiro comando percorre a campanha. Troque `--normal` por `--easy` ou `--hard` para testar as outras dificuldades. O segundo reproduz a fase 2 com sete integrantes iniciais e uma falha intencional na segunda investida. Para gravar os trechos de jogo, use um ambiente gráfico e execute o comando abaixo.

```bash
godot --resolution 1280x720 --fixed-fps 30 --write-movie "$PWD/avenida.avi" --path monster-game --script res://tests/preview_city_story.gd -- --vigia --movie
```
