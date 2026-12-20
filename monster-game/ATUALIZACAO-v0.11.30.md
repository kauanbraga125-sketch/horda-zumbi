# Horda Zumbi 0.11.30 · Plantão da meia-noite

A Avenida Travada agora sorteia **quatro encontros extras** ao iniciar a fase. Um aparece na rua do cinema, dois na galeria inundada e outro na via expressa. Cada trecho tem três possibilidades e recebe duas diferentes. Isso dá 36 sequências ordenadas. O evento da avenida, como o trem ou a enchente, continua com seu próprio sorteio.

## Como jogar

1. Faça uma cópia do projeto 0.11.29. Extraia o ZIP na raiz da cópia, junto à pasta `monster-game`, mesclando as pastas e substituindo os arquivos correspondentes. Outras bases compatíveis estão no [guia de instalação](../CONTINUAR-NO-GITHUB.md).
2. Abra `monster-game/project.godot` no Godot 4.5.1. Aguarde a importação.
3. Para jogar só essa fase, abra `tests/jogar_avenida.tscn` e pressione **F6**. O ensaio usa um perfil temporário. Para jogar com o seu progresso, use **F5 → História → Cidade em Caos → Avenida Travada**.

## Como passar

O aviso em dourado antecipa o comando. Quando ficar verde, faça a manobra. Cada um dos seis novos encontros pode tirar **um integrante** no máximo. No esgoto, erros também aproximam a onda.

| Trecho | Encontro | Manobra |
| --- | --- | --- |
| Pista | Matilha a vapor | Salte os dois cães de uma vez. |
| Pista | Revoada | Dê um toque curto e solte para passar entre os morcegos. Segurar demais faz a horda bater no grupo de cima. |
| Pista | Cortejo fúnebre | A tampa abre perto da horda. Segure o salto para passar sobre o esqueleto. |
| Esgoto | Tentáculos | Mantenha o salto para ganhar altura sobre o braço maior. |
| Esgoto | Águas-vivas | Use **Abaixar** quando elas descerem. |
| Esgoto | Piranhas | Salte o cardume quando os peixes saírem da água. |

O piloto resgatado perto da primeira comporta entra mais cedo na formação. Se outra moto se juntar durante o salto, ela acompanha a fileira. A rota secreta, as medalhas e as seis investidas do Vigia continuam disponíveis.

## Como repetir uma sequência

No Inspetor de **JogarAvenida**, deixe **Sorteio** em **0** para variar a cada tentativa ou selecione um número de **1 a 36**. O número fixa os quatro encontros extras. O campo **Evento** controla o incidente clássico separadamente. O console imprime o número e as duplas escolhidas.

| Sorteio | Rua do cinema | Primeiro na água | Segundo na água | Via expressa |
| --- | --- | --- | --- | --- |
| 1 | Matilha | Tentáculos | Águas-vivas | Revoada |
| 30 | Cortejo | Piranhas | Tentáculos | Revoada |
| 33 | Revoada | Piranhas | Águas-vivas | Cortejo |

## Testes reproduzíveis

No Linux, parta da pasta que contém `monster-game`, com o executável Godot 4.5.1 disponível como `godot`. O primeiro teste simula 54 travessias. O segundo desvia das quatro surpresas e erra uma investida do Vigia. O terceiro deixa os quatro desafios atingirem a horda. O último percorre a campanha.

```bash
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- --matriz-esgoto
godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- --vigia --sorteio=1 --evento=enchente
godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- --vigia --errar-sorteio --sorteio=25 --evento=enchente
godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- --hard --sorteio=16 --evento=enchente
```
