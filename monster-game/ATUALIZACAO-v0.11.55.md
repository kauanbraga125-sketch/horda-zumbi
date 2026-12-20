# Horda Zumbi · 0.11.55

## Eco da Torre

Depois de entregar os dois fusíveis, a horda corre pela passarela do canal. Cada desvio bem-sucedido enche um segmento da barra e aproxima a torre. Cada erro tira um segmento, se houver, e consome uma chance. Os acertos recuperam a distância até a torre. O contador de erros só zera quando a tentativa recomeça.

| Dificuldade | Segmentos para abrir a janela | Primeiro poder | O guardião foge no |
| --- | ---: | ---: | ---: |
| Leve | 5 | 2º segmento | 5º erro |
| Normal | 7 | 3º segmento | 4º erro |
| Difícil | 9 | 4º segmento | 3º erro |

O guardião começa alternando poderes com obstáculos. Quando a torre se aproxima, os intervalos diminuem e ele emenda um poder no seguinte. O gesto e o som da carga antecipam a direção do golpe. Cada ataque ocupa uma passagem inteira.

- **Brasa alaranjada** — pule quando a engrenagem vier rente à pista.
- **Raio violeta** — mantenha os pés no chão e deixe a descarga passar por cima.
- **Janela acesa** — espere a badalada e dê um novo salto para entrar no campanário.

Se a janela se fechar, a horda perde um segmento e gasta uma chance. Nenhum integrante cai por perder a janela. Um impacto na pista pode derrubar um integrante, respeitando as proteções da horda.

Na última chance, o painel avisa que o próximo erro encerra a tentativa. Quando o limite é atingido, o guardião interrompe os ataques, recua e desaparece com a torre na névoa. A tela **Fase falhou** exibe a distância, o progresso e os erros. **Tentar de novo** reinicia a quarta fase com a horda que chegou a ela.

## Movimento contínuo

O céu, os barcos e as peças da passarela se repetem em distâncias diferentes. Os atores voltam por fora das bordas da câmera. A posição da horda, o relógio e a aproximação da torre continuam avançando durante as repetições. O canal termina ao entrar na torre, perder a horda ou deixar o guardião escapar.

## Como aplicar

1. Feche o Godot e faça uma cópia do projeto completo 0.11.54.
2. Extraia o ZIP cumulativo na raiz dessa cópia. Mescle a pasta `monster-game` e substitua os arquivos correspondentes.
3. Abra `monster-game/project.godot`. Para começar na quarta fase sem alterar a campanha salva, abra `tests/jogar_torre.tscn` e pressione **F6**.

## Prévia e testes

A primeira corrida mostra uma recuperação e o salto pela janela. Aos 29 segundos começa outra tentativa no normal. O quarto erro ocorre aos 43 segundos. As duas tomadas foram gravadas no Godot 4.8 para Linux com entradas simuladas e som do jogo.

Para reproduzir os testes, abra o terminal na pasta `monster-game`.

```sh
godot --headless --script res://tests/validar_eco.gd
godot --headless --script res://tests/validar_torre.gd
godot --headless --script res://tests/filmar_torre.gd -- --simular --fuga
godot --headless --script res://tests/filmar_torre.gd -- --simular --volta-longa --leve
godot --headless --script res://tests/filmar_torre.gd -- --simular --volta-longa --fuga
```

O ensaio de fuga também confere a pausa, a ausência de recompensa e o reinício. A volta longa deixa a janela fechar até a última chance. Com os dois modos de teste juntos, a horda perde todas as janelas sem tomar dano.

A versão de exportação Android é 248. A execução em aparelho Android ainda precisa de teste.
