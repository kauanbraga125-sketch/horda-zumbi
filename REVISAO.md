# Revisão da Zona Industrial · 0.11.58

## O que acontece na campanha

| Fase | Cenários | Objetivo e recompensa |
|---|---|---|
| 1 · Asas de Ferro | Pátio dos Guindastes e Galpão das Gaiolas | Abra três gaiolas. A reforçada cobra dois zumbis. Acerte a janela verde. Salve Ferrugem e libere o acesso à área industrial. |
| 2 · Acima da Fumaça | Linha de Montagem, Mar de Chaminés e Laboratório dos Esquecidos | Toque nos dois relés durante o voo. No normal ficam a 30 e 41 metros. Um erro permite tentar no próximo trampolim. Cada três desvios devolvem uma caixa. Quatro acertos soltam a coleira do gorila. |
| 3 · O Coração da Fábrica | Fundição Infernal e O Núcleo | Complete as sequências de 2, 3 e 4 golpes do Fundidor. A última descarga de cada série volta ao peito. Ao vencer o capítulo pela primeira vez, receba 2.700 moedas e 8 diamantes. |

Ao concluir a fase 2, uma conta nova pode encontrar trampolins no Free Play. O Ninho passa a ser vendido por 30 diamantes. O voo independe da compra. Perfis anteriores com histórico de corrida preservam o acesso ao migrar. O mercado libera os sete cenários em grupos de 2, 3 e 2. São vendidos por 950, 1.050, 1.200, 1.350, 1.500, 1.650 e 1.800 moedas, na ordem da história.

## Ajustes desta versão

- A dificuldade leve reduz a velocidade em 4% e amplia o intervalo de obstáculos em 9%. O normal preserva a velocidade de referência. O difícil aumenta a velocidade em 3,5% e reduz o intervalo em 4%. Os limites são 305 a 1.350 pixels por segundo. As lutas concedem mais 9% de intervalo aos obstáculos comuns.
- Há espaço adicional na aterrissagem e mais oportunidades de recrutar antes da gaiola reforçada. O voo, as caixas e os projéteis continuam exigindo ações distintas.
- A fala sobre a coleira explica os três desvios. A do Fundidor indica quando o golpe volta. O toque para pular a cena tem rótulo próprio. A abertura e o resgate usam efeitos de áudio do jogo.
- As camadas de fundo deixam de ser desenhadas quando o túnel cobre a tela inteira. As texturas de cena são liberadas após o uso. A arte substituída dos vigias saiu desta versão, com redução de 586.690 bytes nos originais. Os recursos usados no restante do jogo foram preservados.

## Testes reproduzíveis

Na raiz, rode `python3 verificar.py` em uma cópia limpa. A auditoria de inicialização leu 1.512 entradas e 55 classes. A cena principal chegou a `HORDA_BOOT_READY scene=NoiteDaHorda` no Godot 4.8 sem interface gráfica. O modelo Android é o do projeto, preparado para Godot 4.5.1.

O APK gerado passou por verificação v2, leitura de ZIP, índice de recursos, alinhamento de recursos e comparação de 2.629 arquivos com os originais. Em seguida, os arquivos do APK foram extraídos para um diretório separado e testados no Godot. Foram **10.187 verificações em 13 suítes, sem falhas de asserção**.

| Suíte | Verificações | Suíte | Verificações |
|---|---:|---|---:|
| Indústria | 3.203 | Movimento | 1.952 |
| Fechamento e perfis | 1.262 | Modo livre | 1.050 |
| Aves do pátio | 652 | Piso | 551 |
| Gorila | 538 | Fundidor | 481 |
| Travas | 235 | Mercado | 115 |
| Gaiola | 60 | Voo e Ninho | 57 |
| Mundo | 31 | | |

Uma execução concorrente do teste de piso emitiu avisos sobre recursos de áudio ao encerrar. Três repetições isoladas concluíram sem esses avisos. Para repetir as suítes, abra um terminal Bash em uma cópia de teste na raiz.

```bash
set -e
cd monster-game
for t in piso voo fechamento gaiola industria gorila fundidor livre travas movimento aves_patio mundo
do
  godot --headless --path . --script "res://tests/validar_$t.gd"
done
godot --headless --path . --script res://tests/verify_market_locks.gd
```

## Conferência no Android

A bateria acima verifica o conteúdo do jogo no computador. Para confirmar a execução nativa em um Android ARM64 de teste, conecte um aparelho autorizado no ADB ou inicie um emulador compatível. Da raiz, use `bash android/testar_aparelho.sh dist/Horda-Zumbi-0.11.58-ARM64.apk`. O script instala a edição Indústria, abre a atividade e procura a confirmação de chegada ao menu. Ele não apaga dados.

No celular, confira o volume dos efeitos e a sincronia das falas, o salto entre caixas, a passagem pelo meio da onda dupla, a pausa e a retomada. Observe fluidez, uso de memória e toque durante o voo. Confira a importação do progresso comparando os dois jogos antes de remover qualquer versão.

