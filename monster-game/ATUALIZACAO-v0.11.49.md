# A Última Badalada · 0.11.49

Mundo 1 · Cidade em Caos · Fase 4

## Como testar

Extraia o ZIP na raiz de uma cópia do projeto completo 0.11.48. Mescle a pasta `monster-game` e substitua os arquivos correspondentes. A atualização é cumulativa. Guarde eventuais alterações locais em separado.

Abra `monster-game/project.godot` no Godot. Para começar no Pátio, abra `tests/jogar_torre.tscn` e pressione **F6**. O ensaio usa um perfil descartável. Para jogar a campanha, pressione **F5**.

## Onde observar a profundidade

| Trecho | O que observar |
| --- | --- |
| Pátio das Bobinas | A lua e a cidade passam ao longe. Na outra margem, o bueiro está embutido no muro. A calçada dos postes passa mais depressa. O letreiro e o porteiro estão na entrada do motel. |
| Píer e avenida | A placa do dia 13 e o vigia ficam na mesma doca, diante da cabana. O carro permanece estacionado entre os lampiões. Os faróis brilham sobre as pedras. |
| Casa das Turbinas | A estufa, a bancada do cientista e a área de carga se sucedem diante das turbinas. O gigante fica atrás da grade da passarela. |
| Galeria dos Relés | O escritório da máquina de escrever e a enfermaria ocupam lugares distintos. A cadeira se move dentro da enfermaria. |
| Pátio na segunda volta | A porta 237, o triciclo e as gêmeas dividem o chão do corredor. |
| Canal da torre | A cidade se estende pela encosta. O cais, os barcos e as criaturas atravessam planos diferentes. A torre continua se aproximando ou recuando conforme os desvios. |

## Como funciona

O deslocamento de cada camada segue a distância da corrida. A lua percorre 1,2% do deslocamento da pista, a cidade do Pátio percorre 9,4%, o bairro da outra margem percorre 21,4% e a rede elétrica percorre 68,6%. A grade próxima percorre 90,5%. Um objeto fixo e a estrutura que o sustenta usam a mesma origem e a mesma velocidade. A luz, a água, as máquinas e os detalhes das aparições têm animações locais.

A fase tem duas sequências de lugares. Na terceira volta, a primeira sequência retorna na mesma ordem, nas mesmas posições proporcionais ao comprimento de cada setor. A velocidade da corrida e o comprimento dos túneis seguem as regras da campanha. O desenho do cenário não cria colisões nem altera o sorteio dos obstáculos.

- `scripts/torre_panorama.gd` desenha o horizonte, as duas margens, os salões industriais e a rede elétrica.
- `scripts/torre_aparicoes.gd` define a posição de cada conjunto e os movimentos dentro dele.
- `scripts/torre_trajeto.gd` faz a transição entre os túneis e a travessia.
- `scripts/torre_oficina.gd` carrega as artes e desenha os componentes compartilhados.

## Verificações

Execute estes comandos a partir de `monster-game` para conferir as camadas, as aparições e a rota.

```sh
godot --headless --script res://tests/validar_panorama.gd
godot --headless --script res://tests/validar_aparicoes.gd
godot --headless --script res://tests/validar_torre.gd -- --leve
godot --headless --script res://tests/validar_torre.gd
godot --headless --script res://tests/validar_torre.gd -- --dificil
```

A prévia tem 90 segundos contínuos e depois três trechos da mesma partida. A captura foi feita no Godot 4.8 para Linux com comandos simulados, em 1280 × 720 a 30 quadros por segundo. O desempenho em aparelho Android ainda precisa ser medido.
