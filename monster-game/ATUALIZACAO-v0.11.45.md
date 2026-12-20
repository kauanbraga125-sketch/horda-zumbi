# Horda Zumbi · A Última Badalada

**Versão 0.11.45 · Mundo 1 · Cidade em Caos · Fase 4**

## Abrir a atualização

Extraia o ZIP sobre uma cópia do **projeto completo 0.11.44**, na raiz que contém a pasta `monster-game`. Mescle as pastas e substitua os arquivos correspondentes. O ZIP é cumulativo para as [bases anteriores](../CONTINUAR-NO-GITHUB.md) e precisa dos recursos do jogo base.

Abra `monster-game/project.godot` no Godot. Para experimentar só a fase, abra `tests/jogar_torre.tscn` e pressione **F6**. A dificuldade, a quantidade inicial de integrantes e a exibição da abertura podem ser alteradas no Inspetor. O ensaio usa um perfil descartável. Para jogar a campanha, use **F5**.

A abertura pode ser pulada. O [roteiro](ROTEIRO-BADALADA.md) continua a história de *Sinal nos Telhados*. A horda tem que tirar Lia da torre. O Vulto segue para a Indústria.

## Subestação

Uma volta tem 456 m. As passarelas ligam o Pátio das Bobinas, a Casa das Turbinas e a Galeria dos Relés. Dentro dos túneis ainda há obstáculos.

- Pule sobre caixas e transformadores. Espere o sinal junto ao chão chegar à horda. Segure para saltar mais alto.
- Duas setas para baixo indicam uma descarga alta. Solte o comando de salto e permaneça no chão.
- Na galeria, cruze o contato azul para desligar o campo protetor. Passe pela peça com o primeiro integrante da horda.
- Com zero fusíveis, ative o contato no chão e salte até a peça. Com um fusível, salte no contato e apanhe a peça no chão.
- Cada volta oferece uma peça. A falha mantém o que foi coletado e abre outra volta enquanto a horda sobreviver. As moedas da pista se limitam às duas primeiras voltas.
- Com os dois fusíveis, passe pelo túnel do painel para ligar o martelo das horas.

## Canal

A corrida continua com a mesma horda. Salte sobre ondas e destroços e passe sob os cabos energizados. Cada acerto soma um ponto de eco. Um erro tira um ponto, até o limite de zero, e causa um impacto na horda. A torre se aproxima e recua junto com a barra.

Quando a barra encher, **espere a badalada longa**. Faça um novo salto com o aviso de entrada aceso. Se a janela fechar, recupere um ponto e tente novamente.

## Carrilhoneiro

A vida do grupo é a quantidade de integrantes que chegou ao relógio. Não há bônus abstrato de resistência. Cada falha tira um integrante. A última baixa reinicia a tentativa na torre após um toque, com a formação que entrou e as três correntes inteiras.

| Ação | Tela ou mouse | Teclado |
| --- | --- | --- |
| Correr e saltar | Toque e segure para prolongar | Espaço |
| Apontar | Arraste para o arco azul | Setas |
| Bloquear a descarga | Solte na faixa verde | Pressione Espaço na faixa verde |
| Devolver a energia | Arraste de novo, mire na tranca e solte no verde | Ajuste a mira e pressione Espaço no verde |
| Proteger a roda de um contra-ataque | Toque quando o anel ficar verde | Pressione Espaço quando o anel ficar verde |
| Pausar | Botão no canto superior direito | Esc |

A primeira tranca ensina a devolução. Na segunda, siga o azul depois da finta vermelha. Na terceira, acompanhe o giro e mire na tranca enquanto o escudo abre nas extremidades. A roda pode ser atacada entre duas trancas. Errar a defesa custa um integrante. As correntes já rompidas continuam abertas durante a tentativa.

| Dificuldade | Eco necessário | Janela de entrada | Tempo de bloqueio nas três trancas | Contra-ataques à roda |
| --- | ---: | ---: | --- | --- |
| Leve | 5 | 1,76 s | 640 / 605 / 570 ms | Nenhum |
| Normal | 7 | 1,32 s | 480 / 445 / 410 ms | Um, após a primeira ou a segunda |
| Difícil | 9 | 0,98 s | 340 / 305 / 270 ms | Dois |

## Testes

No diretório que contém o projeto importado, execute os comandos abaixo com o Godot no PATH.

```bash
godot --headless --path monster-game --script res://tests/validar_desafio_torre.gd
godot --headless --path monster-game --script res://tests/validar_torre.gd -- --leve
godot --headless --path monster-game --script res://tests/validar_torre.gd -- --normal
godot --headless --path monster-game --script res://tests/validar_torre.gd -- --dificil
godot --headless --path monster-game --script res://tests/validar_torre.gd -- --sem-fusivel
```

O projeto tem como alvo o Godot 4.5.1. A verificação desta versão usa Godot 4.8 em computador. Falta aferir o conforto dos gestos e o desempenho em Android.

