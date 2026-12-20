# Horda Zumbi 0.11.42 · O aviso de Lia

**Cidade em Caos · A Última Badalada · Abertura da fase 4 · 2 min 44 s**

A horda sabe onde Lia está desde a praça. A ponte que ligava a cidade à ilha caiu no apagão. O resumo da primeira fase já dá essa pista. Nos telhados, o Vulto usa a voz do Vigia para atrair a horda à passarela da subestação. É ali que as três antenas localizam a gravação.

## Como assistir

1. Faça uma cópia do projeto completo da versão 0.11.41. Extraia o ZIP na raiz da cópia, junto à pasta `monster-game`. Mescle as pastas e substitua os arquivos correspondentes. A atualização é cumulativa. O [guia de instalação](../CONTINUAR-NO-GITHUB.md) lista outras bases compatíveis.
2. Abra `monster-game/project.godot` no Godot e aguarde a importação.
3. Para ver só a cena, abra `tests/assistir_badalada.tscn` e pressione **F6**. O ensaio preserva o progresso da campanha.
4. Para ver a transição durante a campanha, use **F5**. Ao vencer *Sinal nos Telhados*, escolha **Continuar**. Ao entrar na quarta fase pelo mapa, a abertura também é reproduzida. **Pular** entrega o controle à corrida.

Durante o ensaio, **Espaço** pausa ou retoma, **←** e **→** recuam ou avançam cinco segundos, **R** reinicia e **Esc** sai. Há trovões, clarões e uma aparição repentina. A cena usa legendas em português, trilha e efeitos estéreo, sem dublagem.

## A sequência

| Tempo | O que muda para a horda |
| --- | --- |
| 00:49 | O Vulto manda o Carrilhoneiro prender o badalo. Só Lia testemunha o bloqueio. |
| 01:02 | Dois toques curtos e um longo. O Vigia reconhece a chamada que a filha usava na feira. |
| 01:19 | A resposta do pai chega pela engrenagem. Lia sabe que ele está escutando. |
| 01:26 | Lia transmite **BADALO PRESO** em Morse. O Vigia ensinou o código à filha. Cada letra aparece quando o sinal chega à peça dele. |
| 01:36 | O Vigia traduz o recado para o Zumbi e o Esqueleto. |
| 01:42 | A câmera recua da torre e revela a distância entre as duas pontas da ponte. |
| 01:46 | O Vigia tentou atravessar de barco. A correnteza lançou a embarcação contra as pedras. |
| 01:50 | A tranca do túnel sob o canal fica na torre. Depois de resgatar Lia, a horda poderá abrir a passagem por dentro. |
| 01:56 | A lembrança da estação explica como entrar. Durante o eco da badalada, a torre se aproxima dos mortos. A horda pode saltar pela janela. O Vigia, vivo, precisa ficar na subestação. |
| 02:24 | O martelo das horas bate no sino por fora, mesmo com o badalo preso. Faltam dois fusíveis para ligar o motor. |

## O que está jogável

A horda começa o trecho de teste de 285 m quando a cena termina. Pegue o primeiro fusível no salto e vire o carro marcado para obter o segundo. A conclusão provisória desse percurso ainda conta como vitória do capítulo. O confronto com o Carrilhoneiro, o salto pela janela e o resgate jogável de Lia continuam previstos para a sequência. O Vulto permanece ativo até o final do primeiro mundo.

## Testes

O projeto tem como alvo o Godot 4.5.1. A gravação e os testes desta revisão foram feitos no computador com Godot 4.7.2. Ainda falta verificar em aparelho Android. A campanha desenha tudo em tempo real e dispensa o arquivo MP4.

A partir do diretório acima de `monster-game`, rode os comandos depois da importação. Remova `--ver-badalada` para testar a saída pelo botão **Pular**.

```bash
godot --headless --frame-delay 22 --path monster-game --script res://tests/validar_badalada.gd
godot --headless --fixed-fps 60 --frame-delay 22 --path monster-game --script res://tests/preview_city_story.gd -- --normal --ver-estacao --ver-badalada --sorteio=1 --evento=enchente
```
