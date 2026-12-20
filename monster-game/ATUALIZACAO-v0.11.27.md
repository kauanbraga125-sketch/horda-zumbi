# Horda Zumbi 0.11.27 · Avenida em Colapso

A fase 2 de **Cidade em Caos** continua com o objetivo de virar dois veículos e atravessar três túneis com pelo menos um integrante. As seis medalhas são opcionais. A campanha mantém as distâncias entre túneis, os pontos de controle e a formação que veio da fase anterior.

## Jogar agora

1. Extraia a atualização na raiz de uma cópia da 0.11.26. A pasta `monster-game` deve se juntar à que já existe. Substitua os arquivos de mesmo nome. Há outras bases compatíveis no [guia de instalação](../CONTINUAR-NO-GITHUB.md).
2. Abra `monster-game/project.godot` no **Godot 4.5.1** e aguarde a primeira importação.
3. **Para testar a fase**, abra `tests/jogar_avenida.tscn` no editor e pressione **F6**. A partida começa com 15 integrantes. Selecione o nó JogarAvenida no Inspetor para escolher evento, dificuldade, tamanho inicial da horda, abertura e companhia da Maquinista. Essa cena usa um perfil temporário. Ao fechar, você perde os prêmios do ensaio e mantém a campanha como estava.
4. **Para jogar valendo**, use **F5** e entre em História → Cidade em Caos → Avenida Travada. Os prêmios ficam registrados ao completar a fase. A pausa permite alternar entre os desafios da Avenida e as missões da fuga.

Toque ou clique para pular. Segure para alongar o salto. No computador, use **Espaço**. No esgoto, pressione **Abaixar** ou a **seta para baixo** sob os canos e as comportas. **Esc** pausa e retoma a partida.

## Onde prestar atenção

| Trecho | O que muda | Como passar |
| --- | --- | --- |
| Rua do Cinema | A cantora de botas prateadas aparece na largada. Um evento muda a primeira reta. | Alcance a cantora no chão e use o aviso que precede o evento. |
| Cruzamento e asfalto | O sinal muda, os carros cruzam e uma batida espalha sucata. O asfalto racha e cede. | Espere o aviso de salto. Segure para atravessar o piso rachado ou passar pelo teto do ônibus na contramão. |
| Galeria inundada | A onda com o Vigia avança quando a horda bate. As passagens limpas abrem distância. | Alterne saltos e mergulhos. Os olhos na superfície anunciam a mordida. Pule antes de chegar ao centro do redemoinho. |
| Rampa com setas verdes | O caminho se divide em dois. | Segure o pulo pouco antes de alcançar a rampa. A galeria de cima tem 12 moedas extras. O canal de baixo oferece o resgate de dois fugitivos. |
| Via Expressa | A cantora reaparece de preto. Um caminhão perde as caixas e o Vigia volta a atacar. | Evite o salto sobre a cantora. Observe a queda das caixas e espere as três novas investidas. |
| Ponte | A pista desaba atrás da horda. O Vigia bate e a caçamba vira uma rampa. | Salte pelos vãos junto ao carro virado e ao ônibus. Guarde o salto longo para a última rampa. |

Há **um evento por tentativa** na Rua do Cinema. O sorteio é independente do restante da campanha e pode repetir de uma tentativa para outra. Apagão, ratos, enxurrada e terremoto pedem um salto. O trem fantasma tem teto transitável. Na fuga em massa, corra pelo chão para recrutar os cinco civis.

## Medalhas e prêmios

| Desafio | Meta nesta partida | Diamantes | Essência |
| --- | --- | ---: | ---: |
| Sobreviventes | Termine com pelo menos 30 integrantes | 2 | 35 |
| Intocável | Evite as seis investidas do Vigia | 3 | 50 |
| Rei das águas | Atravesse o esgoto sem sofrer uma batida | 3 | 50 |
| Bis! | Capture a cantora nos dois figurinos | 2 | 25 |
| Caçador de segredos | Entre na galeria superior | 2 | 40 |
| Apocalipse perfeito | Cumpra os três primeiros desafios na mesma partida | 5 | 100 |

Cada medalha paga **uma vez por perfil**. Ao conquistar todas, você recebe, no total, **17 diamantes e 300 de essência** para a ampola. Apocalipse perfeito libera o aviário e a coruja lendária **Maquinista**, exclusiva da fase. Equipe-a em um ninho para ganhar três moedas extras por fileira perfeita. Ela não participa do sorteio de aves.

## Animação e ajustes

A altura de referência da cantora passou de 104 para 119 unidades, com contorno mais limpo e pontos de apoio alinhados à grade. Os dois figurinos mantêm as 40 poses de canto, susto, corrida e captura. As últimas fileiras da horda agora esperam no máximo 185 milissegundos além do deslocamento físico até o ponto do salto na Avenida.

Os desenhos do jacaré, dos ratos e da coruja têm quatro poses por criatura. As rodas do trem, as correntes da comporta, a espuma, o giro do redemoinho e os destroços acompanham o movimento dos objetos na partida.

## Para reproduzir um teste

No terminal, a partir da raiz do projeto, substitua `godot` pelo caminho do Godot 4.5.1 se necessário. O primeiro comando abre o ensaio para você jogar com a coruja. Os demais executam simulações. Use dados temporários para os testes automáticos.

```bash
godot --path monster-game res://tests/jogar_avenida.tscn -- --evento=trem --coruja

export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- --easy --evento=multidao
godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- --normal --evento=enchente
godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- --hard --evento=terremoto
godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- --vigia --evento=blecaute
```

O parâmetro `--evento=` aceita `blecaute`, `ratos`, `trem`, `enchente`, `multidao` ou `terremoto`. O teste `--vigia` deixa passar uma investida de propósito para conferir a perda de um integrante. Na [sala de animação](ATUALIZACAO-v0.11.26.md) é possível inspecionar os figurinos separadamente.

O ZIP contém a atualização dos fontes para Godot. Para gerar o APK, siga o [guia de compilação](../CONTINUAR-NO-GITHUB.md).
