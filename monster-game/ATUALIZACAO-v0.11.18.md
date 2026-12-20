# Horda Zumbi 0.11.18 — Avenida Travada

Em **História → Cidade em Caos**, termine **A Rua Sem Luz** com pelo menos cinco integrantes ou use um ponto de controle que já libere a segunda fase. Selecione **Avenida Travada**. O objetivo é sair do terceiro túnel com pelo menos um sobrevivente e dois veículos virados.

## Como fugir

- Na rua do cinema, toque para saltar os carros capotados. Passe pelos destroços sem perder integrantes e aterrisse para acender um dos três losangos. Três acertos em sequência dão um impulso de 2,85 segundos.
- Deixe a horda atingir um veículo em pé quando tiver força suficiente para virá-lo. A caminhonete freia e o marcador de perigo recua. Um tropeço interrompe a sequência e aproxima o Vigia.
- Quando a buzina tocar e o aviso de captura aparecer, pule para tirar o último monstro do alcance da mão. O tempo do aviso leva em conta o atraso da última fileira. O Vigia recua depois de cada tentativa.
- No esgoto, salte a plataforma e os barris. Use **Abaixar** para passar pelos canos e pelas comportas. A correnteza acelera os encontros duas vezes. A saída usa a rampa normal dos jet skis.
- Na via expressa, o Vigia volta. Motos, carros, ônibus e caminhões se deslocam na pista. Os veículos menores e escuros ao fundo fazem parte do cenário.

## Continuidade

A abertura, o bloqueio e o encontro na estação podem ser pulados separadamente. O tempo de simulação para enquanto uma cena está na tela. Os diálogos aparecem em legendas. O fio vermelho guia a horda e conecta o rádio do Vigia à próxima fase.

O trajeto usa as mesmas entradas e comprimentos dos túneis 7, 8 e 9 de A Rua Sem Luz. Os vãos têm aproximadamente 756,37 m, 809,31 m e 865,97 m. A distância com os túneis é de 2.701,43 m. O percurso antigo de 225 m foi substituído. A meta de virar dois veículos, a energia e a transferência dos sobreviventes continuam no sistema de campanha.

## Arquivos principais

| Arquivo em `scripts/` | Responsabilidade |
| --- | --- |
| `city_story_course.gd` | Agenda os mesmos três túneis para as duas primeiras fases. |
| `avenue_pursuit.gd` | Posiciona encontros como frações do trecho aberto e controla a aproximação, o aviso, a captura e o impulso. |
| `avenue_art.gd` | Desenha os cenários, a caminhonete, o Vigia, o painel e as falas durante a corrida. |
| `avenue_scene.gd` | Anima os três momentos da história. |
| `sewer.gd` e `sewer_presentation.gd` | Aplicam os efeitos da correnteza e da plataforma somente na Avenida. |

Os recursos novos estão em `assets/art/avenida/` e `assets/audio/avenida/`. As imagens originais da abertura foram reaproveitadas. O atlas de alcance do Vigia, o bloqueio de perfil, a válvula, a via expressa e a estação foram criados para a fase. A caminhonete reutiliza o chassi, os faróis, o relógio e as rodas da primeira fase.

## Validação no computador

Prepare a auditoria conforme [Continuar o Horda Zumbi](../CONTINUAR-NO-GITHUB.md). Na raiz do repositório, com o Godot 4.5.1 disponível como `godot`, execute o teste de campanha em um perfil de teste. O teste usa o salvamento do perfil em que roda.

```bash
for dificuldade in --easy --normal --hard
do
    XDG_DATA_HOME="$(mktemp -d)" godot --headless --path monster-game --fixed-fps 60 --script res://tests/preview_city_story.gd -- "$dificuldade" || exit 1
done
```

O registro `AVENIDA` informa os encontros da segunda fase. Verifique `CITY_STORY_OK` com `failed=false` ao final de cada execução. O pacote de teste Android ARM64 usa o mesmo identificador da versão 0.11.17 e o código de versão 211.
