# Avenida Travada · Cinema na galeria

A segunda fase de Cidade em Caos tem 2.701,43 m. Os intervalos antes dos túneis 7, 8 e 9 continuam em 756,37 m, 809,31 m e 865,97 m.

## Na rua

Os lampiões e semáforos têm a base no passeio e o cabo preso no topo. A pista ao fundo ficou mais fosca. Os carros da faixa de trás fazem parte do cenário.

O aviso **CUIDADO!** vem antes da arrancada do Vigia. Salte quando aparecer **PULE AGORA!**. Se a caminhonete alcançar a horda, um escudo disponível absorve o impacto. Se um monstro for atingido, ele gira pelo ar e quica na pista. A ultrapassagem de volta é segura.

## No esgoto

Os pilotos entram em fileiras intercaladas. A formação usa a capacidade da corrida, com até oito ou dez colunas conforme o tamanho da horda na entrada. Com 17 membros, o espaço horizontal entre os centros dos pilotos das extremidades passou de 612 para 298,7 unidades. Os comandos de salto e de abaixar se propagam conforme a distância percorrida pela água. A largura da formação tem um limite que continua valendo depois dos resgates.

Pule as plataformas e os barris. Use **Abaixar** para passar sob os canos e os portões. Na saída, cada fileira tem espaço próprio na rampa.

O Vigia tenta remar atrás do grupo numa boia de pato. A correnteza muda a altura da onda e assusta o Vigia. A boia e as oito paródias nas galerias são elementos de cenário. Os obstáculos e os resgates continuam em primeiro plano.

## Instalação e testes

Use o [guia do projeto](../CONTINUAR-NO-GITHUB.md) para aplicar a atualização e preparar os recursos no Godot 4.5.1. Use um perfil separado para os testes automatizados, pois eles gravam progresso.

No Linux, a partir da raiz do repositório, execute os testes com o Godot disponível como `godot`.

```bash
export XDG_DATA_HOME="$(mktemp -d)"
for nivel in easy normal hard
do
    godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- "--$nivel"
done
godot --headless --fixed-fps 30 --path monster-game --script res://tests/preview_city_story.gd -- --vigia
```

O teste de campanha verifica a distância dos túneis, a proteção por escudo, a vítima da colisão e a formação com 17, 24, 32 e 96 pilotos. O modo `--vigia` inicia com sete integrantes e deixa passar o segundo ataque para mostrar a batida. Para gravar a prévia com um ambiente gráfico, use o comando abaixo.

```bash
godot --resolution 1280x720 --fixed-fps 30 --write-movie "$PWD/avenida.avi" --path monster-game --script res://tests/preview_city_story.gd -- --vigia --movie
```
