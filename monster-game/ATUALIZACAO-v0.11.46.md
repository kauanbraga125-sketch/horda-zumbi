# A Última Badalada · 0.11.46

**Mundo 1 · Cidade em Caos · Fase 4**

## Como jogar

Extraia a atualização na raiz de uma cópia do projeto completo 0.11.45. Mescle a pasta `monster-game` e substitua os arquivos correspondentes. Abra `monster-game/project.godot` no Godot. Com **F5** você joga a campanha. Para começar na subestação sem usar o seu progresso, abra `tests/jogar_torre.tscn` e aperte **F6**. No Inspetor dá para ajustar a dificuldade, o tamanho da horda e a abertura.

## Quanto falta para o próximo túnel?

O contador superior mostra a distância da corrida. O contador no rodapé mostra quanto falta até a boca do túnel e, lá dentro, até a saída. A estrutura entra no campo de visão à medida que a horda se aproxima. A passagem só conta quando o líder cruza a entrada.

O capítulo chega à subestação depois do túnel 6. O jogo usa a mesma função do corredor principal para calcular a distância desde a saída anterior e o comprimento de cada túnel. A segunda volta continua a sequência. Os valores abaixo estão arredondados ao metro mais próximo.

| Volta | Setor | Túnel | Trecho ao ar livre | Entrada na corrida | Saída na corrida |
| ---: | --- | ---: | ---: | ---: | ---: |
| 1 | Pátio das Bobinas | 7 | 756 m | 756 m | 840 m |
| 1 | Casa das Turbinas | 8 | 809 m | 1.650 m | 1.739 m |
| 1 | Galeria dos Relés | 9 | 866 m | 2.605 m | 2.701 m |
| 2 | Pátio das Bobinas | 10 | 927 m | 3.628 m | 3.731 m |
| 2 | Casa das Turbinas | 11 | 991 m | 4.722 m | 4.832 m |
| 2 | Galeria dos Relés | 12 | 1.061 m | 5.893 m | 6.011 m |

## Os dois fusíveis

- Pule os transformadores com o triângulo vermelho e as caixas. Segure o toque ou a barra de espaço para prolongar o salto. Passe por baixo da descarga suspensa quando vir as duas setas apontando para o chão.
- Na Galeria dos Relés, cruze o contato azul antes do túnel. Para a primeira peça, acione o contato no chão e salte até o fusível. Para a segunda, salte até o contato e volte ao chão para apanhar o fusível.
- Se perder a oportunidade, conserve o que já pegou e corra outra volta pelos três setores. A distância continua crescendo. Na simulação com uma falha na segunda volta, a horda encontrou o painel aos 10.060 m.
- Com as duas peças, saia do terceiro túnel da volta. O Vigia espera na câmara de serviço. Os encaixes e os fusíveis usam a mesma referência no painel durante a corrida e no plano fechado.

## Canal da torre

Salte sobre a crista da onda e os caixotes. Corra por baixo das descargas altas. Cada desvio soma um ponto de eco e aproxima a torre. Um impacto tira um integrante e reduz o eco em um ponto, até o mínimo de zero. Quando a barra encher, espere a badalada longa e dê um novo salto em direção à janela.

A água tem reflexos em movimento, espuma, respingos e rastros. Procure o barqueiro, os tentáculos e o submarino entre as luzes. As aparições ao fundo são decorativas. A horda que atravessa o canal ainda precisa libertar o sino e resgatar Lia. Veja os [controles do duelo](ATUALIZACAO-v0.11.45.md#carrilhoneiro) e o [roteiro da fase](ROTEIRO-BADALADA.md).

## Verificação

Os comandos abaixo rodam a partir de `monster-game` depois da primeira importação no editor. O primeiro confere as seis entradas e saídas, a coleta e o final. O segundo perde o contato de propósito e verifica os nove túneis. Os demais exercitam os comandos de teclado nos três níveis de dificuldade.

```sh
godot --headless --script res://tests/filmar_torre.gd -- --simular --demonstrar
godot --headless --script res://tests/filmar_torre.gd -- --simular --demonstrar --repetir
godot --headless --script res://tests/validar_torre.gd -- --leve
godot --headless --script res://tests/validar_torre.gd
godot --headless --script res://tests/validar_torre.gd -- --dificil
```

A prévia em MP4 usa cortes de uma partida no Normal, com comandos simulados. Na partida sem cortes, a horda saiu da subestação em 5 min 27 s e concluiu a fase em 6 min 53 s, sem contar a abertura. O tempo depende dos erros e das novas tentativas. A revisão foi testada no Godot 4.8 para Linux. A execução em aparelho Android ainda precisa de validação.
