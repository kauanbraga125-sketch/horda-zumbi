# A Última Badalada · 0.11.44

**Horda Zumbi · Mundo 1 · Cidade em Caos · Fase 4**

A horda precisa usar o sino para chegar à torre e devolver as descargas do Carrilhoneiro para abrir o caminho de Lia. O [roteiro do resgate](ROTEIRO-BADALADA.md) liga a perseguição nos telhados à volta das máquinas na Indústria.

## Abrir no Godot

1. Extraia a atualização na raiz de uma cópia do projeto completo 0.11.43. Mescle a pasta `monster-game` e substitua os arquivos correspondentes. A atualização também é cumulativa para as [bases anteriores](../CONTINUAR-NO-GITHUB.md). Os recursos do jogo base continuam necessários.
2. Abra `monster-game/project.godot`. O projeto tem como alvo o Godot 4.5.1. Os ensaios desta revisão usaram o Godot 4.8 em computador.
3. Para experimentar a fase com um perfil descartável, abra `tests/jogar_torre.tscn` e pressione **F6**. É possível escolher a dificuldade, o tamanho inicial da horda e a abertura no Inspetor.
4. Para jogar a campanha, use **F5**. Complete *Sinal nos Telhados* ou selecione a fase 4 já liberada no mapa da Cidade. A abertura anterior continua disponível e pode ser pulada.

## Como passar

| Trecho | O que fazer |
| --- | --- |
| Subestação | Alcance o fusível suspenso e fique no chão para virar o carro de manutenção. Os dois fusíveis ativam o martelo das horas. |
| Canal | Espere a marca ficar verde. Toque uma vez para a primeira onda e outra para a segunda. No terceiro toque do sino, salte para a janela. Quem sair do ritmo volta à margem. |
| Primeira corrente | Arraste a ponta do ponteiro até o arco azul e mantenha ali até receber a descarga. Mire na tranca dourada e solte quando o indicador ficar verde. |
| Segunda corrente | O ataque vermelho é uma finta. Procure o arco azul do outro lado e repita a devolução. |
| Terceira corrente | Acompanhe o arco enquanto o relógio gira. Depois de receber a descarga, siga a tranca móvel. O escudo abre nas extremidades. Solte quando a mira ficar verde. |
| Saída | Com as três correntes rompidas, a horda abre o ferrolho. A passagem, o reencontro e a ligação com a fábrica encerram a fase. |

Com mouse, segure o botão esquerdo e arraste. No teclado, use **Espaço** para saltar ou devolver a carga e as **setas** para girar. **Esc** pausa a ação. Se a roda parar, toque ou aperte **Enter** para recomeçar na torre. As retomadas na margem e na torre preservam a energia da campanha.

## Força da horda

A quantidade de integrantes ao chegar ao painel determina a resistência extra da roda. As cargas extras são as primeiras a absorver uma falha. A horda pequena pode concluir a luta inteira.

| Integrantes | Leve | Normal | Difícil |
| --- | ---: | ---: | ---: |
| 1 a 4 | 4 | 3 | 2 |
| 5 a 11 | 5 | 4 | 3 |
| 12 ou mais | 6 | 5 | 4 |

## Mapa do mundo 1

O caminho passa por Cemitério, Cidade, Indústria e Portão do Chefe. O Aeroporto e o Vale permanecem disponíveis no modo livre. O percurso existente do vale serve de aproximação ao portão. A batalha final contra o Vulto e o segundo mundo ainda fazem parte do planejamento.

Quem já tinha concluído o antigo Aeroporto mantém o acesso de compra no mercado e pode entrar no Portão sem nova cobrança de energia. Um perfil com os cinco capítulos da rota antiga fica com os quatro capítulos da rota revisada concluídos. Os perfis ainda na Cidade conservam a fase e a horda salvas.

## Ensaios

A prévia começa na subestação, após a abertura. Foi gravada no modo Normal com comandos de toque simulados. O piloto salta cedo na primeira passagem e segue uma finta para demonstrar o retorno à margem e a proteção da horda. O jogo calcula os impactos e o resultado. Os efeitos incluem clarões, raios e uma sirene.

A partir da pasta que contém `monster-game`, após a importação, use os testes abaixo.

```bash
godot --headless --path monster-game --script res://tests/validar_desafio_torre.gd
godot --headless --path monster-game --script res://tests/validar_mundo.gd
godot --headless --frame-delay 17 --path monster-game --script res://tests/validar_torre.gd -- --leve
godot --headless --frame-delay 17 --path monster-game --script res://tests/validar_torre.gd -- --normal
godot --headless --frame-delay 17 --path monster-game --script res://tests/validar_torre.gd -- --dificil
godot --headless --frame-delay 17 --path monster-game --script res://tests/validar_torre.gd -- --sem-fusivel
```

Os testes verificam saltos, tentativas de passar com toques repetidos, mira fixa, escudo, tamanhos de horda, pausa, retomada, falha sem os fusíveis, progresso e abertura dos capítulos. A validação em aparelho Android permanece pendente.
