# Horda Zumbi 0.11.58 · Validação e retomada

[Baixar o APK ARM64 assinado](https://github.com/kauanbraga125-sketch/horda-zumbi/releases/download/v0.11.58/Horda-Zumbi-0.11.58-ARM64.apk) · [Código da versão publicada](https://github.com/kauanbraga125-sketch/horda-zumbi/tree/v0.11.58) · [Guia de continuidade](CONTINUAR-AQUI.md)

## O que foi conferido

- [Publicação e validação do download](https://github.com/kauanbraga125-sketch/horda-zumbi/actions/runs/50885979929/job/157069596596). O arquivo baixado sem login coincidiu byte a byte com o APK original. As ferramentas do SDK confirmaram assinatura v2, pacote, versão e arquitetura. O primeiro emulador desse fluxo falhou antes da instalação por falta de uma biblioteca de áudio.
- [Inicialização no Android 15](https://github.com/kauanbraga125-sketch/horda-zumbi/actions/runs/50888408469). O mesmo APK instalou e abriu com Godot 4.5.1 em um emulador x86_64 com tradução ARM64 e ANGLE. O aplicativo conferiu 1.512 entradas e 55 classes. A cena NoiteDaHorda entrou em primeiro plano e o processo estava ativo após a abertura do menu.
- [Teste no Android 11](https://github.com/kauanbraga125-sketch/horda-zumbi/actions/runs/50888518789). O APK instalou. O processo encerrou antes do menu com SIGILL em libndk_translation, na tradução de uma instrução SIMD de ARM64 para x86_64. Ocorreu também ao trocar SwiftShader por Mesa. Esse resultado não comprova como um celular ARM64 real com Android 11 se comporta. Falta testar nessa categoria de aparelho.
- Em computador, o projeto restaurado abriu no Godot. Os 2.629 recursos do jogo extraídos do APK coincidiram com as fontes. Os 136 arquivos Ogg passaram pela decodificação. Confira o som em um celular para avaliar o volume e a sincronia em situação real.
- [Abrir o Free Play](https://github.com/kauanbraga125-sketch/horda-zumbi/actions/runs/50889290459). Tocamos em Free Play e conferimos a mudança para Preparar a Horda, com os cinco espaços de itens. No final dessa passagem o processo ocupava 911.064 kB de PSS, cerca de 890 MiB. Essa é uma medição isolada no emulador com tradução de arquitetura. Ela não prevê o consumo em um aparelho ARM64. O próximo teste de desempenho deve medir o mesmo celular antes e depois de atravessar os sete cenários e voltar ao menu.
- [Jogar no Android 15](https://github.com/kauanbraga125-sketch/horda-zumbi/actions/runs/50890198534). Uma instalação limpa abriu o menu e entrou no Free Play. O botão Começar iniciou o tutorial no Cemitério. As nove capturas confirmaram a corrida, os saltos, a coleta de uma moeda, o ganho de uma alma, a horda crescendo de um para dois membros e a tela de pausa. O processo permaneceu ativo e o registro não apresentou erros de script. O primeiro carregamento com tradução de arquitetura foi demorado. Não extrapole esse tempo para um telefone físico.

## Testes anteriores à Zona Industrial

Além das 13 suítes descritas em [REVISAO.md](REVISAO.md), conferimos Cemitério, aparições, panorama, telhados, ecos, desafio da torre, fim da perseguição e a abertura da Badalada. O teste da torre terminou com três voltas e dois recuos. A abertura carregou 51 falas e 41 texturas.

O teste histórico `monster-game/tests/verify_awakening.gd` falhou em duas verificações de sorteio. Ele procurava o poder Despertar diretamente no chão. Hoje aparece um relicário e a recompensa é sorteada ao coletá-lo. O teste complementar em `testes/verificar_despertar.gd` exercita a coleta real e reaproveita as demais verificações. Todos os 19 casos passaram, inclusive o bloqueio sem compra e o sorteio antes e depois do primeiro túnel. A regra de jogo foi preservada.

Na pasta que contém `monster-game` e `testes`, use um perfil de teste separado. Este comando Bash cria um perfil temporário.

```bash
(
  export HOME="$(mktemp -d)"
  export XDG_DATA_HOME="$HOME/data" XDG_CONFIG_HOME="$HOME/config" XDG_CACHE_HOME="$HOME/cache"
  godot --headless --path monster-game --script "$PWD/testes/verificar_despertar.gd"
)
```

O complemento de testes fica fora de `monster-game`. Assim, o APK assinado e os 3.885 arquivos da versão publicada continuam reproduzíveis. Ao preparar a próxima versão, incorpore a função `check_bonus_draw` atualizada ao teste original, atualize a auditoria e faça uma nova assinatura.

## Contagem das verificações

| Grupo | Verificações |
|---|---:|
| Zona Industrial e regressões principais | 10.187 |
| Panorama e aparições | 24.912 |
| Ecos, desafio da torre e perseguição | 19.376 |
| Telhados | 573 |
| Cemitério | 56 |
| Despertar com coleta do relicário | 19 |
| **Total de verificações com resultado positivo** | **55.123** |

Cada caso foi contado uma vez. O total usa a verificação atualizada do Despertar e exclui as repetições, a abertura da Badalada, a comparação dos arquivos e os testes de instalação.

## Limites da verificação

As três fases e a progressão foram exercitadas por simulações no computador. A prévia de 44 segundos usa cenas controladas, com os comandos de desenho do jogo e os efeitos sonoros sincronizados na edição. Falta uma partida completa com toque em celular físico, incluindo a transferência de um progresso pessoal e a aferição de desempenho em uso prolongado.

