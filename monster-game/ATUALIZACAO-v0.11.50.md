# A Última Badalada · 0.11.50

## Como abrir

Use uma cópia do projeto completo 0.11.49. Extraia a atualização na raiz da cópia, mescle a pasta `monster-game` e substitua os arquivos correspondentes. Guarde mudanças locais em separado.

Abra `monster-game/project.godot`. Para jogar apenas a quarta fase, abra `tests/jogar_torre.tscn` e pressione **F6**. Para iniciar a campanha, use **F5**.

## O que conferir na corrida

| Local na primeira volta | Detalhes da margem |
| --- | --- |
| Largada | A grade fica recuada no arco de pedra. O cano, os degraus e a árvore pertencem à mesma margem. O balão oscila preso à grade. O barco flutua à frente. |
| Entre o poste e o motel | As torres aparecem atrás das casas. Os bairros se encontram em trechos de terreno com pedras e árvores. |
| Entrada do motel | A escada desce do porteiro até o calçamento. |
| Ponte da ferrovia | O trem atravessa os trilhos acima de três vãos. As duas extremidades do viaduto se apoiam nas encostas. A usina fica entre os armazéns. |
| Acampamento e avenida | Rochas e juncos cobrem a base das árvores. A casa das abóboras tem uma escada que chega até a rua. |
| Segunda volta | A fachada do hotel envolve os quartos. O trem faz o trajeto de volta e a bilheteria tem um palco com cortinas. |
| Canal da Torre | A margem distante usa a mesma escala em todas as casas do bairro. A cidade fica menor neste trecho porque está mais longe. |

## Para ajustar a arte

Em `scripts/torre_panorama.gd`, a escala do conjunto determina a largura de cada quarteirão e a posição da margem. Os dois tipos de quarteirão têm a mesma largura de origem e compartilham uma faixa de pedras nas extremidades. O reflexo acompanha a silhueta e preserva a transparência sob a ponte.

Em `scripts/torre_aparicoes.gd`, os detalhes da galeria usam pontos da textura original. Alterar a altura do conjunto preserva a posição relativa da grade, do cano e das luzes. O pé da escada de cada edifício chega até a faixa de calçamento. O cenário usa a distância da corrida e o relógio da partida. A câmera, os obstáculos e as distâncias dos túneis permanecem como na 0.11.49.

Os cinco recursos novos ficam em `assets/art/avenida` e constam na lista de leitura direta para a exportação Android. Os testes e a gravação usaram Godot 4.8 no Linux. O desempenho em aparelho Android ainda precisa ser medido.

## Verificação no Godot

Execute a partir de `monster-game`.

```sh
godot --headless --script res://tests/validar_panorama.gd
godot --headless --script res://tests/validar_aparicoes.gd
godot --headless --script res://tests/validar_torre.gd -- --leve
godot --headless --script res://tests/validar_torre.gd
godot --headless --script res://tests/validar_torre.gd -- --dificil
godot --headless --script res://tests/preview_city_story.gd
```

