# Horda Zumbi 0.11.40 · Dois curtos e um longo

**Cidade em Caos · Abertura de A Última Badalada**

A horda salta a última ponte e chega à subestação. O Vigia já desligou o rádio, mas a voz dele ainda sai da corneta. Lá no alto, Lia tem outro jeito de chamar o pai.

## Como assistir

1. Faça uma cópia do projeto completo da 0.11.39. Extraia o ZIP na raiz da cópia, junto à pasta `monster-game`, mesclando as pastas e substituindo os arquivos correspondentes. O [guia de atualização](../CONTINUAR-NO-GITHUB.md) lista as bases anteriores.
2. Abra `monster-game/project.godot` no Godot e aguarde a importação.
3. Para ver só a abertura sem alterar o progresso, abra `tests/assistir_badalada.tscn` e pressione **F6**. Use **Espaço** para pausar ou retomar, **←** e **→** para voltar ou avançar cinco segundos, **R** para reiniciar e **Esc** para sair.
4. Para ver a transição na campanha, use **F5**. Ao vencer *Sinal nos Telhados*, escolha **Continuar**. Também é possível entrar pela fase 4 no mapa depois de liberá-la. O botão **Pular** entrega o controle à corrida.

A cena dura 1 min 36 s. Há trovões, clarões e uma aparição repentina. Os diálogos são legendados em português, sem dublagem. Os pulsos de luz repetem o ritmo da trilha para quem joga sem som.

## Pontos para revisão

| Tempo | Ação |
| --- | --- |
| 00:00 | A fuga nos telhados termina no pátio da subestação. |
| 00:09 | A mesma voz que indicou a ponte volta pelo alto-falante. |
| 00:17 | O trajeto do Vulto pelos fios revela o papel das antenas. |
| 00:32 | O Vulto dá uma ordem ao Carrilhoneiro. |
| 00:42 | Três correntes prendem o sino. |
| 00:51 | Lia envia dois sinais curtos e um longo. |
| 01:04 | O Esqueleto pede ao Vigia que responda. |
| 01:19 | O painel mostra como acionar o martelo de emergência. |
| 01:32 | O Carrilhoneiro avança e entra o objetivo da corrida. |

## Limite desta entrega

O Vulto continua ativo para o fim do primeiro mundo. A cena apresenta o Carrilhoneiro como o guardião da torre. Após a abertura, o jogador assume o trecho de teste de 285 m já existente, agora com a missão de alimentar o martelo do sino. Pegue o primeiro fusível no salto e vire o carro marcado para recuperar o segundo.

A vitória nesse trecho ainda aciona a conclusão provisória do capítulo que o protótipo já tinha. As demais áreas, o enfrentamento do Carrilhoneiro e o resgate jogável de Lia ficam para a próxima etapa.

## Validação

O alvo do projeto é o Godot 4.5.1. A prévia foi gravada no Godot 4.7.2 para computador, em 1280 × 720 a 30 quadros por segundo. A versão para aparelho Android ainda precisa de teste. O jogo desenha a cena em tempo real e dispensa o MP4.

A partir do diretório acima de `monster-game`, rode os testes depois da importação. Retire `--ver-badalada` do segundo comando para verificar a saída pelo botão **Pular**.

```bash
godot --headless --frame-delay 22 --path monster-game --script res://tests/validar_badalada.gd
godot --headless --fixed-fps 60 --frame-delay 22 --path monster-game --script res://tests/preview_city_story.gd -- --normal --ver-estacao --ver-badalada --sorteio=1 --evento=enchente
```
