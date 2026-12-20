# Horda Zumbi 0.11.36 · Sinal nos Telhados

**Cidade em Caos · Fase 3 de 4**

O Vigia tenta rastrear a voz de Lia. No caminho até a subestação, alguém imita a voz dele pelo rádio e garante que uma das pontes é segura. Se as chapas começarem a tremer, confie no que você vê.

## Instalação

1. Faça uma cópia do projeto completo da 0.11.35. O [guia de atualização](../CONTINUAR-NO-GITHUB.md) lista as bases anteriores compatíveis.
2. Extraia o ZIP na raiz dessa cópia, ao lado da pasta `monster-game`. Mescle as pastas e substitua os arquivos correspondentes. O pacote é uma atualização cumulativa de código e recursos.
3. Abra `monster-game/project.godot` no Godot e aguarde a importação.
4. Para testar só os telhados, abra `tests/jogar_telhados.tscn` e pressione **F6**. O ensaio começa com dez integrantes na dificuldade normal e preserva o progresso da campanha. No Inspetor, ajuste a dificuldade, a formação inicial e a abertura. Use **F5** para jogar a campanha.

## Como vencer

Ative **três das quatro antenas** e termine com **pelo menos cinco integrantes**. Toque a esfera azul com a horda para fazê-la ficar verde. A última antena fica baixa para dar uma segunda chance a quem perdeu uma das anteriores. Ligar todas rende 40 moedas extras.

Toque na tela, clique ou use **Espaço**. O primeiro comando durante a abertura pula a cena. Na corrida, a duração do toque determina a altura do salto. Há uma aparição repentina, trovões e clarões.

| Sinal na tela | O que fazer |
| --- | --- |
| Fique no chão | Deixe o feixe violeta atravessar por cima. |
| Pule | Saia do chão antes do projétil vermelho. |
| Toque curto | Toque e solte logo em seguida. Passe entre os feixes, seguindo as setas verdes. Segurar até o alto leva a horda contra o feixe superior. |
| Pule a garra | Espere a marca de impacto e salte antes de o círculo fechar. |
| Segure o pulo | Mantenha o comando pressionado para atravessar a rajada de três projéteis. |

## Percurso

A fase passou de 1.110 para 1.470 m. As galerias cobrem a troca de panorama e dão uma pausa entre os confrontos. O Vulto se transforma no vidro e sai de cada galeria com outra silhueta.

| Trecho | Distância | O que muda |
| --- | --- | --- |
| Telhados da Cidade | 0 a 350 m | Duas fornalhas, desníveis e os dois primeiros ataques. A fumaça e a brasa marcam onde saltar. |
| Galeria do Relógio | 350 a 426 m | Primeira transformação sob a luz âmbar. |
| Obra nas Alturas | 426 a 816 m | Quatro ataques, incluindo o primeiro feixe duplo e o mergulho. Salte sobre o quadro elétrico e observe os cabos das cargas. |
| Galeria das Bobinas | 816 a 892 m | O clarão violeta revela a terceira forma. |
| Torres de Transmissão | 892 a 1.470 m | Sete ataques, incluindo a rajada tripla. Observe as descargas e a última passarela que desaba. |

- **Antenas** nos metros 178, 595, 1.019 e 1.374.
- **Fitas** nos metros 112, 549 e 1.127. Cada uma libera uma pista pelo rádio. Os carretéis giram e a fita deixa um clarão dourado ao ser recolhida.
- **Desafios opcionais** incluem ligar as quatro antenas, terminar com vinte integrantes ou mais, evitar baixas para o Vulto e recolher as três fitas. O resultado marca cada desafio separadamente.
- **Cenário** com 18 aparições novas distribuídas entre o céu, os prédios e as estruturas da obra. São homenagens originais a filmes, quadrinhos, jogos e histórias de terror. Elas ficam fora da colisão.

A vitória na campanha libera *O Portão Industrial*. A cena anterior, *Quem atendeu ao chamado*, permanece intacta.

<details>
<summary>Guia das 18 aparições para conferir a arte</summary>

A distância indica onde procurar a figura no fundo. A câmera, a proporção da tela e a velocidade de cada camada alteram o instante em que ela fica mais visível.

| Perto de | Onde olhar | Aparição |
| ---: | --- | --- |
| 13 m | Janela | Criatura do lago com pipoca e óculos 3D |
| 63 m | Lua | Carteiro esqueleto na bicicleta voadora com um cogumelo na cesta |
| 105 m | Céu | Máscara de bico sob uma sombrinha vermelha |
| 151 m | Telhado | Planta dentada saindo de um cano enferrujado |
| 203 m | Janela | Visitante atravessando uma TV de tubo |
| 257 m | Céu | Bruxa de óculos pilotando uma vassoura a jato |
| 304 m | Sótão | Urso de corda com sorriso costurado |
| 460 m | Guindastes | Super-herói de ossos e capa dourada |
| 511 m | Trapézio | Palhaço pendurado de cabeça para baixo |
| 560 m | Andaime | Fotógrafo fantasma com flash |
| 612 m | Céu | Baú alado que tenta morder |
| 669 m | Edifício da obra | Réptil mecânico gigante com espinhos azuis |
| 734 m | Cabos | Projetor de cinema com asas de morcego |
| 771 m | Estrutura de aço | Fliperama com garras e uma caveira na tela |
| 936 m | Céu | Olho no disco voador |
| 1.005 m | Antenas | Invasores de fliperama em forma de águas-vivas |
| 1.086 m | Cobertura | Livro de feitiços faminto |
| 1.234 m | Céu | Cavalo alado de ossos e engrenagens |

</details>

## Para quem vai ajustar o jogo

| Arquivo | O que editar |
| --- | --- |
| `scripts/sinal.gd` | Distâncias, ataques, alturas de colisão, desníveis, falas e objetivos. |
| `scripts/sinal_arte.gd` | Sprites, avisos, encaixe das estruturas, aparições, galerias e efeitos. |
| `scripts/runner.gd` | Contato com os perigos e sincronização de novos integrantes durante o salto. |
| `scripts/game.gd` | Prioridade de exibição dos avisos e das mensagens da fase. |
| `ASSETS.md` | Origem das ilustrações e dos efeitos sonoros. |

## Validação

A prévia usa a cena de ensaio na dificuldade normal, com pressionamento e soltura do salto automatizados. O projeto tem como alvo Godot 4.5.1. A gravação e os testes desta revisão foram feitos no computador com Godot 4.7.2. A versão para Android ainda precisa de teste em aparelho.

Para repetir os testes após importar o projeto, execute na pasta que contém `monster-game`.

```bash
godot --headless --path monster-game --script res://tests/validar_telhados.gd
godot --headless --fixed-fps 60 --frame-delay 22 --path monster-game --script res://tests/preview_city_story.gd -- --normal --ver-estacao --sorteio=1 --evento=enchente
```

O primeiro comando percorre as três dificuldades e confere as respostas aos feixes, as galerias, as antenas, as fitas, as passarelas e as condições de vitória. O segundo acompanha a campanha da cidade, incluindo a passagem da estação para os telhados.

