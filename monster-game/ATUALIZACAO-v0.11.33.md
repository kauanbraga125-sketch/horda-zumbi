# Horda Zumbi 0.11.33 · Quem atendeu ao chamado

A horda chegou à estação. O Vigia perdeu uma roda. E alguém está tentando achar o carro no pior lugar possível.

## Como usar a atualização

O ZIP é cumulativo. Faça uma cópia do projeto 0.11.32 e extraia o conteúdo ao lado da pasta `monster-game` dessa cópia. Mescle as pastas e substitua os arquivos correspondentes. As demais bases compatíveis estão no [guia do projeto](../CONTINUAR-NO-GITHUB.md).

Abra `monster-game/project.godot` no Godot e aguarde a importação. Para ver o epílogo sem jogar a fase, abra `tests/assistir_estacao.tscn` e pressione **F6**. O ensaio não grava na campanha. **Espaço** pausa, **←** e **→** voltam ou avançam cinco segundos, **R** reinicia e **Esc** encerra.

Na campanha, vença a **Avenida Travada**. Tanto o final natural quanto **Pular** levam ao resultado da partida. As duas cenas anteriores continuam como estavam.

## O que conferir

| Tempo | Plano |
| --- | --- |
| 00:00 | Corrida na praça, roda solta, queda do Vigia e reação da dupla |
| 00:06 | Discussão vista dos dois lados e distância até a torre |
| 00:25 | Caminhada do civil, chave, puxão no suspensório e transformação |
| 00:34 | Pisca dos faróis do carro capotado e resposta do Esqueleto |
| 00:39 | Reforços, carros e a missão que denuncia o jogador |
| 00:52 | Batidas na madeira, lembrança do caixão e volta à praça |
| 01:07 | O trânsito do recruta |
| 01:15 | A mesma praça com e sem a presença da Lia |
| 01:20 | A tentativa de tocar o rosto do pai |
| 01:26 | A engrenagem sai da torre e chega às luvas do Vigia |
| 02:11 | A indicação das antenas nos telhados |

## Manutenção

A cena dura 146 segundos, com as 49 falas originais em português e sem dublagem. O relógio da música continua guiando a reprodução. Todos os movimentos usam o tempo absoluto da cena, inclusive o salto, o voo da chave e a trajetória da roda.

Em `scripts/estacao_final.gd`, `CELS` delimita as poses, `_corpo` apoia os pés no piso e `_plano` enquadra as ilustrações. Os reflexos usam o mesmo ponto de apoio dos personagens. O carregador em `scripts/avenue_art.gd` trata a transparência dos novos sprites antes de reduzir as texturas. A lista de arquivos para Android e a verificação de integridade incluem as novas artes.

Os controles do ensaio e os comandos dos testes de campanha estão no [guia do epílogo](ATUALIZACAO-v0.11.31.md).
