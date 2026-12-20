# A Última Badalada · 0.11.52

## Como jogar

Feche o Godot e extraia o ZIP da atualização na raiz de uma cópia do projeto completo 0.11.51. Mescle a pasta `monster-game` e substitua os arquivos correspondentes. Preserve seu trabalho local em separado. A atualização é cumulativa.

Abra `monster-game/project.godot`. Para testar a quarta fase diretamente, abra `tests/jogar_torre.tscn` e pressione **F6**. O controle da horda continua igual.

## Onde olhar na prévia

| Tempo | Trecho | O que acompanhar |
| --- | --- | --- |
| 00:10 | Estação | Observe o sinal vermelho no portal e a locomotiva saindo por baixo da cobertura. |
| 00:14 | Viaduto | As rodas passam atrás do guarda-corpo. A usina recebe a composição pela arcada dos vitrais verdes. |
| 00:30 | Pátio das Bobinas | As descargas violetas fazem a ligação entre as esferas. Acompanhe a lua e uma nuvem durante o salto da horda. |
| 00:43 | Capela | A figura abre a capa, mostra as presas, ganha asas e investe na direção da câmera. |
| 00:49 | Segunda volta | Depois do hotel, o trem parte da usina e retorna à estação. |
| 01:05 | Quarto | As paredes laterais enquadram o tapete e a cama. Observe a fresta quando o abajur apaga. |
| 01:10 | Molhe | O farol fica na margem oposta. A casa do faroleiro, o parapeito e os degraus de pedra se movem junto com a torre. |
| 01:16 | Navio | Compare os pontos de apoio da proa e da popa. A inclinação das lanternas acompanha o balanço do casco. |
| 01:22 | Tromba-d’água | Os tubarões passam por trás e pela frente do funil. A espuma se abre para os dois lados na base. |

A prévia mostra uma partida com comandos simulados em velocidade normal, a 30 quadros por segundo, em 1280 × 720. Inclui todo o primeiro Pátio e trechos da segunda volta e do Canal. O HTML permite rever as duas versões em paralelo e reduzir a velocidade para 0,5× ou 0,25×.

## Manutenção da cena

- Em `scripts/torre_panorama.gd`, a largura do céu depende do tamanho da tela. A fase horizontal vem da distância percorrida e o topo da câmera serve para posicionar o desenho. As cópias adjacentes se sobrepõem em 72 pixels. Os telhados, o piso e os obstáculos continuam no espaço do jogo.
- Ainda no panorama, `subestacao` usa os terminais das máquinas como pontos de conexão. A rede ao fundo corre com o bairro e os pares de bobinas acompanham a faixa de terra.
- Em `scripts/torre_aparicoes.gd`, `terminal` usa o trilho para posicionar a soleira e a parede que encobre as rodas. Na segunda volta, os edifícios trocam de lado. A locomotiva segue para a direita na tela nas duas passagens.
- Nesse mesmo arquivo, `forma_conde` seleciona uma das seis poses pela posição da capela. A torre do farol acompanha a velocidade da margem. O barco recebe duas alturas de onda e calcula a inclinação a partir delas. O vento e os cinco tubarões têm trajetórias próprias.
- Em `scripts/torre_oficina.gd`, as cristas de espuma têm bordas suaves. A queda da onda acompanha a altura do desenho. As novas texturas estão em `assets/art/avenida` e constam na lista de leitura direta do Android e no manifesto de integridade.

## Conferência local

O ambiente de teste usa Godot 4.8 no Linux. A execução em aparelho Android ainda precisa de validação. A partir de `monster-game`, execute um comando por vez.

```sh
godot --headless --script res://tests/validar_panorama.gd
godot --headless --script res://tests/validar_aparicoes.gd
godot --headless --script res://tests/validar_torre.gd -- --leve
godot --headless --script res://tests/validar_torre.gd
godot --headless --script res://tests/validar_torre.gd -- --dificil
godot --headless --script res://tests/preview_city_story.gd
```

