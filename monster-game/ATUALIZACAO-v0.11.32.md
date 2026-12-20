# Horda Zumbi 0.11.32 · Contorno dos retratos

Extraia este ZIP cumulativo sobre uma cópia do projeto 0.11.31, na pasta que contém `monster-game`. Mescle as pastas e substitua os arquivos correspondentes. Para outras bases, veja o [guia do projeto](../CONTINUAR-NO-GITHUB.md).

## Conferir a correção

Abra `monster-game/project.godot` no Godot e rode `tests/assistir_estacao.tscn` com **F6**. Use **Espaço** para pausar e **←** ou **→** para voltar ou avançar cinco segundos.

- **00:04** — Confira as janelas entre as pontas do cabelo e em volta do dedo do Zumbi.
- **00:18** — Observe o contorno na aproximação da câmera.
- **00:45** — Confira os retratos lado a lado quando o grupo olha para o jogador.

## O que mudou

O carregador em `scripts/avenue_art.gd` corrige a transparência das seis poses do Zumbi e do Esqueleto em `coro.webp` antes de gerar as versões em menor resolução. A faixa de transição conserva a suavidade do recorte. O desenho original foi preservado.

Em `scripts/estacao_final.gd`, os retratos do epílogo passaram a ser desenhados uma só vez. A cópia escura que aparecia deslocada atrás deles foi retirada. A transparência da aparição de Lia continua sob controle da cena. O roteiro, os tempos, o áudio e as fases permanecem iguais.
