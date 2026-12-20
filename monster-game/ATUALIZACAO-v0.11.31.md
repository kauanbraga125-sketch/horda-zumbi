# Horda Zumbi 0.11.31 · Quem atendeu ao chamado

A horda chega à estação com o apito. O Vigia quer saber duas coisas. Como o apito atravessou a cidade? E por que uma equipe de resgate precisou virar dois carros?

## Instalação

1. Faça uma cópia do projeto 0.11.30. As demais bases cumulativas estão no [guia do projeto](../CONTINUAR-NO-GITHUB.md).
2. Extraia o ZIP na raiz da cópia, junto à pasta `monster-game`. Mescle as pastas e substitua os arquivos correspondentes.
3. Abra `monster-game/project.godot` no Godot 4.5.1 e aguarde a importação.

## Como assistir

**Só a cena** — Abra `tests/assistir_estacao.tscn` e pressione **F6**. Esse ensaio não abre o perfil da campanha. O som e as animações acompanham os controles de tempo.

| Tecla | Ação |
| --- | --- |
| Espaço | Pausa ou continua |
| ← ou → | Volta ou avança cinco segundos |
| R | Retorna ao início |
| Esc | Sai do ensaio |

**Na campanha** — Pressione **F5** e entre em História → Cidade em Caos → Avenida Travada. A vitória inicia o epílogo. **Pular** ou **Voltar** leva ao resultado com as medalhas e a horda daquela partida. A próxima fase é **Sinal nos Telhados**.

**Na pista de teste** — Para jogar a Avenida com um perfil temporário, abra `tests/jogar_avenida.tscn` e pressione **F6**.

## Pontos de revisão

| Tempo aproximado | Plano |
| --- | --- |
| 00:00 | A chegada da caminhonete à estação |
| 00:29 | O novo integrante da equipe de busca |
| 00:43 | O objetivo da missão |
| 00:52 | As três batidas |
| 01:10 | O relógio e os dois pontos de vista |
| 01:26 | A engrenagem e o apito |
| 01:46 | A badalada e o cemitério |
| 01:57 | A lembrança da feira |
| 02:06 | O alto-falante, a sombra e os telhados |

## Para ajustar

O roteiro, as durações das legendas em segundos, os recortes e as animações ficam em `scripts/estacao_final.gd`. O script estende o compositor de cenas da Avenida. A abertura do apito e o bloqueio mantêm o script e os tempos anteriores. As artes e os créditos estão em [ASSETS.md](ASSETS.md).

A cena usa o relógio da trilha quando o áudio está ativo. Com som desativado, a cena avança pelo tempo do jogo. A faixa contém dois segundos de silêncio após o fim visual para impedir que a transição automática da música repita o início. Os diálogos têm legendas em português, sem dublagem.

Para validar a sequência completa a partir da pasta `monster-game`, execute os comandos abaixo com o Godot 4.5.1. O primeiro percorre a campanha e deixa o epílogo terminar. O segundo testa o atalho de pular a cena na Avenida.

```sh
godot --headless --fixed-fps 60 --script res://tests/preview_city_story.gd -- --normal --ver-estacao --sorteio=1 --evento=enchente
godot --headless --fixed-fps 60 --script res://tests/preview_city_story.gd -- --vigia --sorteio=1 --evento=enchente
```
