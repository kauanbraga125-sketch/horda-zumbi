# A Última Badalada · 0.11.48

Mundo 1 · Cidade em Caos · Fase 4

## Abrir no Godot

Extraia este ZIP na raiz de uma cópia do projeto completo 0.11.47. Também pode usar a base completa 0.11.45 ou 0.11.46 porque a atualização é cumulativa. Mescle a pasta `monster-game` e substitua os arquivos correspondentes.

Abra `monster-game/project.godot`. Use **F5** para jogar a campanha. Para testar diretamente a subestação, abra `tests/jogar_torre.tscn` e pressione **F6**. O ensaio usa um perfil descartável. Dificuldade, horda inicial e exibição da abertura ficam no Inspetor.

## O que mudou

O poste e o motor se apoiam sobre o próprio pavimento molhado. A antiga barra que atravessava as bases foi retirada. Cada sapata tem sombra, rebites e reflexo no chão. Os cabos passam atrás das figuras aéreas, e os obstáculos de jogo continuam à frente.

O mergulhador fica no canal. Primeiro vêm as bolhas. O capacete rompe a superfície, o facho acompanha o visor e o personagem afunda de novo. A linha d’água recorta o traje e os cascos dos barcos. As pernas ficam submersas.

A câmera conserva o comportamento da 0.11.47. O código da câmera em `scripts/game.gd` coincide com o da 0.11.45. Permanecem as [distâncias e regras dos túneis](ATUALIZACAO-v0.11.46.md), os dois fusíveis, os pontos de eco, o duelo e o [roteiro do resgate](ROTEIRO-BADALADA.md).

## Onde procurar

Os indicadores de pulo e os perigos iluminados pertencem à pista. As figuras descritas aqui ficam ao fundo. Elas não provocam dano, bloqueiam a passagem ou concedem itens.

| Lugar | Aparições | Pistas para encontrar |
| --- | ---: | --- |
| Pátio das Bobinas | 17 | Siga o balão no bueiro, o letreiro do motel e a lanterna do acampamento. Na volta, procure o quarto 237, as gêmeas, o telefone e a TV. |
| Casa das Turbinas | 16 | Procure a planta carnívora, as cabines do laboratório, o gorila e o tomate. Depois, olhe para cima quando o disco voador iluminar a fábrica. |
| Galeria dos Relés | 16 | A máquina de escrever, a sirene, os dois portais, a fogueira e as máquinas de fliperama ficam em diferentes planos. Na volta aparece uma formação de invasores. |
| Canal da torre | 15 | Acompanhe o facho do farol. Procure os barris, o tubarão, o navio fantasma, o capacete na água, o ciclone e o olho gigante. |

As 64 aparições correspondem a 45 ilustrações novas, 18 figuras reaproveitadas e uma formação animada desenhada em código. A contagem considera uma dupla ou conjunto que divide um único sprite como uma aparição. A lanterna do lenhador acompanha o calendário, e o faroleiro divide a margem com o farol.

As duas primeiras voltas usam sequências distintas. Se faltar uma peça, uma volta extra pode trazer referências do mesmo setor em outra ordem. O canal também pode repetir a sequência se a travessia se prolongar.

## Verificar a distribuição

Depois da importação, execute na pasta `monster-game` para validar o elenco, as regiões transparentes, a exclusividade entre áreas e as voltas extras.

```sh
godot --headless --script res://tests/validar_aparicoes.gd
godot --headless --script res://tests/filmar_torre.gd -- --simular --demonstrar
```

A prévia foi gravada no Godot 4.8 para Linux com comandos simulados e cortes em velocidade normal. Não inclui todas as aparições. A versão para aparelho Android ainda precisa ser testada.
