# Horda Zumbi 0.11.43 · A Última Badalada

**Mundo 1 · Capítulo 2 · Fase 4**

A horda precisa atravessar o canal, abrir as três trancas do Carrilhoneiro e tirar Lia da torre. O resgate libera a continuação da campanha. O Vulto segue pelos cabos até a fábrica.

## Jogar agora

1. Faça uma cópia da pasta do projeto completo 0.11.42. Extraia o ZIP na raiz dessa cópia, onde já existe a pasta `monster-game`. Mescle os diretórios e substitua os arquivos correspondentes. Este pacote é uma atualização cumulativa. As outras bases estão no [guia](../CONTINUAR-NO-GITHUB.md).
2. Abra `monster-game/project.godot` no Godot. Aguarde o fim da importação.
3. Para jogar só a fase, abra **`tests/jogar_torre.tscn`** e pressione **F6**. O ensaio começa na corrida e preserva o perfil da campanha. O nó principal permite escolher dificuldade, quantidade de membros e se a abertura deve tocar.
4. Para seguir a história, use **F5**, vença *Sinal nos Telhados* e escolha **Continuar**. Também é possível escolher a fase 4 no mapa já desbloqueado. A abertura da 0.11.42 permanece disponível e pode ser pulada.

## Como jogar

| Lugar | Toque ou mouse | Teclado |
| --- | --- | --- |
| Subestação | Salte para o fusível suspenso. Fique no chão para a horda virar o carro marcado. Segure o salto sobre o vão. | Use espaço para saltar e segure para prolongar o salto. |
| Canal | Toque para saltar as duas ondas. Quando a janela vier até a horda, toque de novo no terceiro sinal. | Use espaço em cada salto. |
| Torre | Arraste o ponteiro até o arco azul. Quando a carga chegar, aponte para a tranca dourada e solte com a mira verde. | Use as setas ou W e S para girar. Aperte espaço com a mira verde. |
| Pausa | Toque em pausa no alto da tela. | Pressione Esc. |

A descarga é capturada pelo alinhamento da ponta do ponteiro com o arco. Para mirar, você também pode encostar diretamente sobre a tranca e soltar. Se o alvo sair da mira e o tempo acabar, o relógio perde uma carga. O alvo final se move até o instante do disparo.

O modo leve dá quatro cargas, o normal dá três e o difícil dá duas. Se perder a janela, espere o próximo ciclo na margem. Se o relógio parar, toque para reiniciar o duelo na torre. Essas retomadas valem durante a tentativa e preservam a energia da campanha. Para recomeçar a partir da subestação, saia pelo menu de pausa.

## História e testes

O [roteiro](ROTEIRO-BADALADA.md) registra a sequência das ações e falas. Os dois fusíveis liberam a travessia. A vitória só é contabilizada depois da luta e da abertura do túnel. O botão de pular no reencontro avança até o resultado.

A prévia usa as cenas e o áudio do jogo com comandos simulados de toque. Há raios, clarões, trovões e uma sirene no fim. O projeto tem como alvo o Godot 4.5.1. Esta revisão foi ensaiada no Godot 4.8 em computador. O funcionamento em Android ainda precisa ser verificado.

Depois da importação, rode os comandos a partir da pasta que contém `monster-game`.

```bash
godot --headless --path monster-game --script res://tests/validar_torre.gd -- --leve
godot --headless --path monster-game --script res://tests/validar_torre.gd -- --dificil
godot --headless --path monster-game --script res://tests/validar_torre.gd -- --sem-fusivel
godot --headless --fixed-fps 60 --frame-delay 18 --path monster-game --script res://tests/preview_city_story.gd -- --normal --ver-estacao --ver-badalada --sorteio=1 --evento=enchente
```

