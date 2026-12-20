# Horda Zumbi · 0.11.54

## Eco da Torre

A atualização muda a passagem pelo Canal na quarta fase de **Cidade em Caos**, entre o painel dos dois fusíveis e a entrada no campanário. A sequência de obstáculos, os comandos, o dano e o tempo disponível para saltar permanecem iguais.

## Como aplicar

1. Com o Godot fechado, faça uma cópia do projeto completo 0.11.53.
2. Extraia o ZIP cumulativo na raiz da cópia e mescle a pasta `monster-game`, substituindo os arquivos correspondentes.
3. Abra `monster-game/project.godot`. Para começar na quarta fase, abra `tests/jogar_torre.tscn` e pressione **F6**. Passe pelos túneis e entregue os dois fusíveis no painel.

## Onde olhar na prévia

| Tempo | O que acontece |
| --- | --- |
| 00:01 | As duas colunas se apoiam nas chapas de aço da ponte. Procure as correntes e o pequeno sino no alto do arco. |
| 00:06 | Depois do segundo acerto, o navio aparece entre as colunas. Na janela, o guardião já levanta a cabeça. |
| 00:09 | A horda bate na caixa. A torre se afasta e a criatura se abaixa. |
| 00:16 | O punho desce no peitoril e solta faíscas. Na aproximação seguinte, o guardião golpeia duas vezes. |
| 00:24 | O sino se inclina e a mão avança para fora da janela. O brilho azul indica a hora de saltar. |
| 00:26 | O guardião recua atrás da pedra e a horda passa pela janela. A água continua sob a ponta da passarela. |

A animação acompanha a distância real até a torre. Na dificuldade leve, a meta é de cinco acertos. Na normal, são sete, e na difícil, nove. O guardião na janela é uma reação visual. Ele só enfrenta a horda no duelo seguinte.

## Conferência

O arquivo `tests/validar_eco.gd` confere os limites dos desenhos, o apoio dos pórticos e a sequência de gestos em cada dificuldade. Para executar a verificação, abra um terminal em `monster-game` e rode `godot --headless --script res://tests/validar_eco.gd`.

A prévia foi gravada no Godot 4.8 em Linux com comandos simulados, a 30 quadros por segundo. O pacote atualiza o projeto Godot e usa o código de versão Android 247. A execução no aparelho ainda precisa de validação.
