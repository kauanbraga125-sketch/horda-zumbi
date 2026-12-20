# Horda Zumbi 0.11.41 · A Última Badalada

**Cidade em Caos · Abertura da fase 4 · 2 min 24 s**

A horda viu Lia na Torre do Relógio quando saiu do túnel. Desde então, a pergunta é como entrar. A pista está no apito que a garota conseguiu jogar até a praça.

## Como assistir

1. Faça uma cópia do projeto completo da versão 0.11.40. Extraia o ZIP na raiz da cópia, junto à pasta `monster-game`. Mescle as pastas e substitua os arquivos correspondentes. A atualização é cumulativa. O [guia de instalação](../CONTINUAR-NO-GITHUB.md) lista outras bases compatíveis.
2. Abra `monster-game/project.godot` no Godot e aguarde a importação.
3. Para ver só a cena, abra `tests/assistir_badalada.tscn` e pressione **F6**. O ensaio preserva o progresso da campanha.
4. Para ver a transição durante a campanha, use **F5**. Ao vencer *Sinal nos Telhados*, escolha **Continuar**. Ao entrar na quarta fase pelo mapa, a abertura também é reproduzida. **Pular** entrega o controle à corrida.

Durante o ensaio, **Espaço** pausa ou retoma, **←** e **→** recuam ou avançam cinco segundos, **R** reinicia e **Esc** sai. Há trovões, clarões e uma aparição repentina. A cena usa legendas em português, trilha e efeitos estéreo, sem dublagem.

## Por que a horda fez esse caminho

| Momento | Pista |
| --- | --- |
| Saída do túnel | Lia avisa da janela que a voz no rádio é falsa. O pai ainda acredita que a horda levou a filha. |
| Avenida e estação | A gravação se repete. A engrenagem que Lia joga e a lembrança da feira convencem o Vigia. |
| Telhados | As antenas localizam a fonte da gravação. A corrente que volta à rede também alimenta o Vulto. |
| 00:32 | Os três sinais convergem na subestação. A fita revela de onde veio a voz que enganou o pai. |
| 00:47 | O Vulto ordena ao Carrilhoneiro que imobilize o badalo para impedir a entrada da horda. |
| 01:02 | Lia usa a engrenagem e o ritmo do apito. O pai reconhece a filha e a horda responde. |
| 01:30 | A porta está trancada por dentro. |
| 01:36 | O jogador revê a explicação de Lia na estação. A badalada aproxima a janela de quem já morreu. O apito e a engrenagem já fizeram o percurso no sentido contrário. |
| 01:49 | O Esqueleto propõe saltar antes que o eco desapareça. O Vigia está vivo e espera a horda descer com Lia e abrir a porta por dentro. |
| 02:00 | A corrente prende o badalo. O martelo das horas pode atingir o lado de fora do sino. O movimento em dourado mostra o que acontecerá depois que o motor for ligado. |
| 02:08 | A linha do relógio continua intacta. Faltam dois fusíveis para alimentar o motor. |

## O que está jogável

A horda começa o trecho de teste de 285 m quando a cena termina. Pegue o primeiro fusível no salto e vire o carro marcado para obter o segundo. A conclusão provisória desse percurso ainda conta como vitória do capítulo. O confronto com o Carrilhoneiro, o salto pela janela e o resgate jogável de Lia continuam previstos para a sequência. O Vulto permanece ativo até o final do primeiro mundo.

## Testes

O projeto tem como alvo o Godot 4.5.1. A gravação e os testes desta revisão foram feitos no computador com Godot 4.7.2. Ainda falta verificar em aparelho Android. A campanha desenha tudo em tempo real e dispensa o arquivo MP4.

A partir do diretório acima de `monster-game`, rode os comandos depois da importação. Remova `--ver-badalada` para testar a saída pelo botão **Pular**.

```bash
godot --headless --frame-delay 22 --path monster-game --script res://tests/validar_badalada.gd
godot --headless --fixed-fps 60 --frame-delay 22 --path monster-game --script res://tests/preview_city_story.gd -- --normal --ver-estacao --ver-badalada --sorteio=1 --evento=enchente
```
