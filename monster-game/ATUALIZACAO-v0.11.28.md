# Horda Zumbi 0.11.28 · Na cola da horda

Na Avenida Travada, a horda corre por cima dos carros, passa por um canal elevado e encara quatro ataques extras do Vigia. A meta da campanha continua a mesma. Vire dois veículos e atravesse três túneis com pelo menos um integrante.

## Teste rápido no Godot 4.5.1

1. Extraia o ZIP na raiz de uma cópia do projeto 0.11.27. Mescle a pasta `monster-game` e substitua os arquivos de mesmo nome. Para outras versões, consulte o [guia de instalação](../CONTINUAR-NO-GITHUB.md).
2. Abra `monster-game/project.godot` e aguarde a importação.
3. Abra `tests/jogar_avenida.tscn` e pressione **F6**. Selecione o nó **JogarAvenida** no Inspetor para escolher o evento, a dificuldade e o tamanho inicial da horda. Os prêmios e as perdas do ensaio ficam fora do seu progresso.
4. Para jogar a campanha, use **F5** e entre em **História → Cidade em Caos → Avenida Travada**.

**Espaço**, clique ou toque inicia o pulo. Segure para ganhar altura e distância. Na água, use a **seta para baixo** ou **Abaixar** sob os canos e as comportas. **Esc** pausa e retoma a partida.

## Rua do Cinema

A cada partida, a primeira reta sorteia um dos seis eventos. O Inspetor permite testar cada um sem depender do sorteio.

| Evento | Como passar |
| --- | --- |
| Ratos | Os três correm contra a horda em ritmos diferentes. Passe por cima do grupo inteiro com um salto. |
| Enchente | A crista corre na direção da horda. Segure o pulo para cruzar a parte alta. |
| Terremoto | Duas luzes indicam onde a fachada vai cair. Espere o aviso de salto e passe sobre os escombros. |
| Apagão | O raio cai no carro virado. O metal espalha a descarga pelo chão, inclusive perto das rodas. Pule a área azul. Sem proteção, o choque tira um integrante. |
| Trem | Suba no teto da locomotiva e siga pelos dois vagões. |
| Multidão | Mantenha a horda no chão para capturar os civis. |

## Carros, água e Via Expressa

- **Congestionamento.** Suba no primeiro carro. Atravesse três tetos, segure o salto na borda e aterrisse no ônibus. Há mais dois carros depois dele. Se a horda cair no vão, uma chapa se fecha depois da terceira queda e serve de rampa até o ônibus. O vão mede 304, 326 ou 348 unidades conforme a dificuldade.
- **Vigia na pista.** As seis arrancadas ganham velocidade. Na segunda e na quinta, uma roda sai da caminhonete, quica e volta contra o grupo. Solte o comando após o primeiro salto e pule outra vez quando a roda se aproximar.
- **Crocodilo e redemoinho.** O focinho sobe antes da mordida. Faça um salto alto sobre a boca. No redemoinho, pule antes que a corrente puxe os jet-skis para o centro.
- **Vigia no esgoto.** Deixe a boia passar pelo alto e pule quando ela voltar pela água. Mais adiante, uma onda vem por trás. Faça um salto normal no aviso. Os jet-skis de trás sobem primeiro nesse ataque.
- **Galeria.** Segure o salto na entrada do escorrega para chegar às 12 moedas da via elevada. Se passar por baixo, procure o resgate no canal inferior.
- **Carga solta.** As caixas giram ao cair, quicam e se alinham no asfalto. Um salto passa pelas três.

Para ganhar **Intocável**, evite as seis investidas e as duas rodas. O desafio **Rei das águas** também leva em conta a boia e a onda. As medalhas anteriores, os pontos de controle e a coruja Maquinista continuam disponíveis. Veja a [tabela de prêmios](ATUALIZACAO-v0.11.27.md).

## Testes de regressão

Use dados de teste em uma pasta separada. Execute os comandos na raiz da cópia, com o Godot 4.5.1 disponível como `godot`.

```bash
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- --erros-avenida
godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- --vigia --evento=trem
godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- --normal --evento=terremoto
```

A opção `--erros-avenida` omite os saltos sobre a descarga, o vão, as duas rodas e quatro perigos na água. A opção `--vigia` deixa passar uma arrancada para verificar o dano isolado. Para jogar sem comandos automáticos, use a cena de ensaio com **F6**.
