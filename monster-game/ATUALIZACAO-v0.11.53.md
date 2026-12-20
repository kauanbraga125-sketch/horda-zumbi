# Horda Zumbi · 0.11.53

## A cidade em movimento

A atualização enche o fundo da fase **A Última Badalada**, no capítulo **Cidade em Caos**. O Pátio das Bobinas, a Casa das Turbinas, a Galeria dos Relés e o Canal ganharam pequenas histórias simultâneas. As aparições são decorativas. As regras, os controles, a câmera, o tamanho da horda e as colisões seguem como na versão 0.11.52.

## Como abrir

1. Feche o Godot. Use uma cópia do projeto completo 0.11.52 e preserve os ajustes locais em outra pasta.
2. Extraia o ZIP cumulativo na raiz da cópia. Mescle a pasta `monster-game` e substitua os arquivos correspondentes.
3. Abra `monster-game/project.godot` no Godot. Para entrar direto na quarta fase, abra `tests/jogar_torre.tscn` e pressione **F6**.

O pacote contém os arquivos de atualização do projeto. A versão para Android está configurada com o código 246. A execução em aparelho ainda precisa de validação.

## Onde olhar

| Prévia | Lugar | Detalhe |
| --- | --- | --- |
| 00:00–00:03 | Pátio, 12 m | A vaca sobe pelo feixe do disco voador. Abaixo, a bruxa cruza o céu e um velho projetor ilumina um fantasma. |
| 00:04–00:06 | Galpões, 74 m | O monstro de cristais se ergue atrás dos telhados, um carro cruza as nuvens e o pessoal da rua foge da aranha. |
| 00:06–00:09 | Hotel | As silhuetas trocam de janela. Procure o gato e a pequena batalha de fliperama junto ao letreiro. |
| 00:13–00:16 | Expresso, cerca de 203 m | Há uma perseguição por cima dos vagões e outras sob os arcos. A dupla salta o engate e desaparece no túnel com o trem. |
| 00:23–00:28 | Posto | Procure movimento na baia de serviço atrás do carro vermelho. |
| 00:29–00:35 | Bobinas | Um dirigível, um dragão e luzes de emergência passam em alturas diferentes. |
| 00:37–00:42 | Casarão | As silhuetas surgem nos vitrais, enquanto o carro voador cruza o bairro. |
| 00:49–00:55 | Casa das Turbinas | Procure os corredores nas duas passarelas e siga a caixa que salta de um portal para o outro. |
| 00:55–01:01 | Galeria dos Relés | As fileiras de invasores e o olho mecânico dividem espaço com os operários em fuga. |
| 01:01–01:13 | Segunda volta | A ordem dos veículos e o sentido das rotas no céu mudam. O trem volta da usina. |
| 01:13–01:31 | Canal | A serpente turquesa cruza o farol. Há gente no cais distante, blocos em queda e um disco voador acima da tempestade. |

O comparativo abre localmente no navegador. Use **Sobrepor** para arrastar a divisória, ou **Ver trecho em movimento** para reproduzir as duas versões juntas. A opção **0,25×** ajuda a seguir o movimento entre as colunas. A prévia em MP4 traz som e 14 capítulos.

## Como ajustar os encontros

Em `scripts/torre_figuracao.gd`, as listas `ROTAS` e `PORTO_AEREO` definem onde as aparições cruzam o céu. O deslocamento acompanha a distância do corredor e as poses usam o relógio da fase. `DESFILE` organiza os seis veículos. `EVACUACAO` coloca grupos nas aberturas entre as fachadas. As posições nos telhados, nas janelas e nas passarelas usam as coordenadas dos respectivos desenhos.

Em `scripts/torre_panorama.gd`, o céu passa atrás dos edifícios, a margem recebe os moradores e o interior recebe operários nas passarelas e no mezanino. Em `scripts/torre_aparicoes.gd`, o trem leva seus passageiros, as fachadas acendem e a calçada recebe os fugitivos à frente dos arcos.

## Conferência

Testado em Linux com Godot 4.8. Na captura final, os registros dos 56 eventos e das 174 marcações de áudio coincidiram com os da 0.11.52. A prévia usa a mesma rota com comandos simulados, em 1280 × 720 a 30 quadros por segundo.

Para conferir o projeto a partir da pasta `monster-game`, execute os testes individualmente.

```sh
godot --headless --script res://tests/validar_panorama.gd
godot --headless --script res://tests/validar_aparicoes.gd
godot --headless --script res://tests/validar_torre.gd -- --leve
godot --headless --script res://tests/validar_torre.gd
godot --headless --script res://tests/validar_torre.gd -- --dificil
godot --headless --script res://tests/preview_city_story.gd
```

