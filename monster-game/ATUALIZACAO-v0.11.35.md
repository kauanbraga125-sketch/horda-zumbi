# Horda Zumbi 0.11.35 · Sinal nos Telhados

**Cidade em Caos, fase 3 de 4.** Após a cena *Quem atendeu ao chamado*, o Vigia tenta rastrear a voz que a horda recebeu. O rádio começa a dar instruções contraditórias. Observe o piso antes de confiar na voz.

## Como jogar

Extraia a atualização cumulativa na raiz de uma cópia da versão 0.11.34, ao lado de `monster-game`. Mescle as pastas e substitua os arquivos correspondentes. O [guia](../CONTINUAR-NO-GITHUB.md) descreve as bases compatíveis e a abertura do projeto.

Abra `monster-game/project.godot` e aguarde a importação. Para começar direto na fase, abra `tests/jogar_telhados.tscn` e pressione **F6**. O ensaio começa no normal com dez integrantes e ignora o progresso salvo. No Inspetor do nó JogarTelhados você pode alterar a dificuldade, o tamanho da horda e a exibição do susto. **F5** inicia o jogo com a campanha normal.

Toque na tela, clique ou pressione **Espaço** para pular a abertura de cerca de cinco segundos. Durante a corrida, use o mesmo comando para saltar. Segure para prolongar o salto e solte para cair mais cedo. Há uma aparição repentina do Vulto, trovões e clarões na tempestade.

**Acenda três das quatro antenas e cruze a saída com pelo menos cinco integrantes.** Toque as esferas azuis com a horda. Elas ficam verdes quando captam o sinal. Se uma das três primeiras escapar, a última fica ao alcance de quem segue pelo chão. A quarta ativação rende 40 moedas.

| Trecho | Distância | O que observar |
| --- | --- | --- |
| Telhados da Cidade | 0 a 350 m | Chaminés, desníveis e vãos. Siga os arcos de moedas e salte para ligar a primeira antena. |
| Obra nas Alturas | 350 a 700 m | Cargas descem pelos cabos. Passarelas com bordas vermelhas tremem antes de cair. O Vulto começa a atacar. |
| Torres de Transmissão | 700 a 1.110 m | Um círculo e uma faixa no chão avisam onde o raio ou as garras vão atingir. Pule antes do impacto. |

As antenas ficam nos metros 169, 504, 792 e 1.014. As fitas ficam nos metros 112, 471 e 885. Cada fita revela uma frase pelo rádio. As falas aparecem em texto com efeitos sonoros.

Quatro desafios são opcionais. A tela de resultado marca quais você cumpriu naquela tentativa.

- Ativar as quatro antenas.
- Terminar com pelo menos vinte integrantes.
- Evitar que o Vulto pegue alguém nos três ataques.
- Recolher as três fitas.

Na campanha, concluir o percurso pela primeira vez salva a formação que chega à subestação e dá acesso a **O Portão Industrial**. O epílogo anterior foi preservado.

## Conferência da versão

A prévia foi gravada no Godot com comandos de salto automatizados, na dificuldade normal. Na corrida filmada, 25 chegaram ao fim com as quatro antenas e as três fitas. A versão foi testada no computador com Godot 4.7.2. O alvo do projeto continua sendo Godot 4.5.1. O pacote contém a atualização dos fontes e dos recursos. Esta entrega não inclui APK nem validação em aparelho Android.

Para repetir os testes, execute na raiz do projeto após a importação.

```bash
godot --headless --path monster-game --script res://tests/validar_telhados.gd
godot --headless --fixed-fps 60 --frame-delay 22 --path monster-game --script res://tests/preview_city_story.gd -- --normal --ver-estacao --sorteio=1 --evento=enchente
```

O primeiro teste percorre as três dificuldades e verifica os requisitos, as quatro combinações de três antenas, a pontuação e a reinicialização. O segundo acompanha a campanha da cidade, inclusive a passagem do fim da Avenida para os telhados.

## Onde ajustar

- `scripts/sinal.gd` define as distâncias, a sequência pelo rádio e os objetivos.
- `scripts/sinal_arte.gd` monta a abertura, os panoramas, os efeitos, as superfícies e os avisos.
- `scripts/runner.gd` compartilha a física de salto com o restante do jogo. Nos telhados, limita a 0,20 s o atraso adicional de reação das últimas fileiras.
- `scripts/city_story_course.gd`, `scripts/story_campaign.gd`, `scripts/story_view.gd` e `scripts/game.gd` integram a fase à campanha e ao resultado.

