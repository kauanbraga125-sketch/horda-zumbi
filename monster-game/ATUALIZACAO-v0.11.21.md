# Avenida Travada · Vida nos esgotos

A fase 2 de Cidade em Caos tem 2.701,43 m. Os intervalos antes dos túneis 7, 8 e 9 seguem em 756,37 m, 809,31 m e 865,97 m.

## Rua e via expressa

O asfalto cobre as marcações antigas da imagem de fundo e se desloca com o piso. As fachadas mantêm a profundidade nas mudanças de câmera. A fiação atravessa a tela presa aos postes, e na galeria cada conexão tem uma caixa de metal com luz de sinalização.

O alerta **CUIDADO!** anuncia a caminhonete. Salte no **PULE AGORA!** para evitar o impacto. É seguro ultrapassar o Vigia depois da freada.

## Galeria inundada

Cada encontro ocupa um trecho do percurso. A parede pode se repetir, mas os personagens não voltam em cada arco. Quem quiser descobrir as cenas durante a partida pode pular esta lista.

- Os ratos se equilibram no barco de papel. Uma barbatana se aproxima, o tubarão salta e a marola joga o barco para cima.
- Um ovo no musgo começa a tremer. O filhote empurra a casca e põe a cabeça para fora.
- Dois olhos piscam na grade e soltam um balão vermelho.
- O sapo desvia de três jatos e mergulha no canal.
- Uma planta sai do cano e abocanha uma bota que cai do teto.
- Quatro pares de olhos espiam pela grade antes que uma mão puxe a pizza para dentro.
- Um civil dispara pela passarela, seguido por um jacaré de desentupidor na cabeça.

A onda maior envolve a boia do Vigia. Os pilotos continuam em fileiras compactas. Salte sobre as plataformas e os barris e use **Abaixar** nos portões e canos. Os encontros ao fundo são decorativos e ficam fora da simulação dos obstáculos.

## Como ajustar as cenas

Em `scripts/avenue_sewer.gd`, as posições usam a distância percorrida pela parede. A animação usa o relógio da travessia e continua durante a entrada e a saída. Use `scripts/avenue_art.gd` para ajustar a onda e a fiação e `scripts/sewer_life.gd` para os corredores da passarela. O desenho dos encontros é separado do controle de resgates e do posicionamento dos túneis.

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

O teste de campanha confere os recortes das folhas de sprites e verifica a distância dos túneis, a proteção por escudo, a vítima da colisão e a formação com 17, 24, 32 e 96 pilotos. O modo `--vigia` inicia com sete integrantes e deixa passar o segundo ataque para verificar a captura. A gravação mantém a simulação entre os cortes e mostra a travessia inteira da galeria. Para gravar a prévia com um ambiente gráfico, use o comando abaixo.

```bash
godot --resolution 1280x720 --fixed-fps 30 --write-movie "$PWD/avenida.avi" --path monster-game --script res://tests/preview_city_story.gd -- --vigia --movie
```
