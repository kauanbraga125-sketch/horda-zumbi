# Horda Zumbi 0.11.56

A edição de Cidade em Caos inclui as quatro fases do capítulo 2, os novos cenários do Mercado, o Free Play e os testes. Este pacote é um projeto completo. Ele dispensa os ZIPs de atualização anteriores.

## Abrir e continuar o jogo

1. Guarde o pacote original e use uma cópia de trabalho. Se recebeu vários volumes, baixe todos para a mesma pasta, mantenha os nomes e extraia o arquivo terminado em .zip com 7-Zip ou WinRAR. Os volumes .z01, .z02 e seguintes são lidos automaticamente.
2. Entre na pasta monster-game. A pasta oculta .godot traz os recursos usados pelo APK. Preserve-a na cópia de referência.
3. Para reproduzir esta edição, use Godot 4.5.1 com o renderizador de compatibilidade. Para testar a cópia original antes de abrir o editor, execute no terminal da pasta monster-game.
   
       godot --path .

4. Para editar, importe project.godot no gerenciador do Godot. Espere a importação terminar. Alterações em scripts, recursos ou no cache podem mudar os hashes verificados na abertura. Depois de conferir as mudanças, recalcule a auditoria antes de executar o jogo.

       python3 tools/android/gerar.py --so-auditoria

No Windows, use py -3.12 no lugar de python3, quando necessário. Use perfis de teste separados dos seus dados reais. Alguns testes salvam um progresso simulado.

## Fazer outra versão para Android

O APK é ARM64. O modelo embutido em tools/android/modelo-arm64.zip contém o motor Godot 4.5.1 e a parte Android do próprio aplicativo. O script recompõe o índice de recursos, a tabela de recursos e o manifesto, assina com APK Signature Scheme v2 e verifica o arquivo final. A pasta de saída padrão é build.

Use Python 3.11 ou mais recente e OpenSSL no PATH. Guarde os dois arquivos PEM da pasta privada de assinatura fora do projeto e de qualquer repositório. Eles permitem assinar uma atualização da instalação com o identificador com.kauan.noitedahorda.cidade.livre. Para reproduzir a edição atual a partir da cópia intacta, execute em monster-game.

    python3 tools/android/gerar.py --assinatura "/caminho/privado/chave"

Se alterou apenas scripts existentes, acrescente --atualizar. Para outra versão, atualize config/version em project.godot, version/name em export_presets.cfg e aumente version/code acima de 249. Se mudou artes, classes globais ou a versão, use Godot 4.5.1 com os modelos de exportação instalados. Parta de uma cópia que ainda tenha os importados originais em .godot/imported. O processo preserva os 18 recursos históricos registrados em tools/android/importados_preservados.json.

    python3 tools/android/gerar.py --assinatura "/caminho/privado/chave" --godot "/caminho/para/godot" --atualizar

O script build_apk.py contém a rotina de uma edição de teste anterior e funções reaproveitadas por gerar.py. Use gerar.py como ponto de entrada. A opção --nova-chave cria outra identidade e não serve para atualizar instalações assinadas com a chave atual. Não coloque assinatura ou backups de jogadores no GitHub.

## Onde alterar o capítulo

- scripts/cidade_livre.gd contém a tabela de IDs permanentes, preços, fases e ordem dos trechos. Mantenha os IDs existentes para preservar as compras.
- scripts/cidade_paisagem.gd reutiliza o cenário e as animações da campanha sem ativar as batalhas. A troca de panorama ocorre no interior do túnel. Os atlas da Torre são carregados conforme a cena pede e liberados quando ficam em desuso.
- scripts/runner.gd e scripts/course.gd controlam a rota, as distâncias e os obstáculos. O gerador comum conserva os intervalos para pulo e os períodos de recuperação.
- scripts/city_story_course.gd, scripts/avenue_pursuit.gd, scripts/sinal.gd e scripts/circuito_torre.gd definem os eventos das quatro fases.
- scripts/market.gd, scripts/market_accessories.gd, scripts/meta.gd e scripts/game.gd controlam vitrine, compras e gravação. scripts/campaign_economy.gd define os requisitos de capítulo e nível.
- tests/capas_livre.gd gera as miniaturas com a própria arte do jogo. Execute em uma cópia de trabalho, em janela de 1280 por 720, e atualize a auditoria depois de rever as imagens.

## Mercado e corrida livre

A Rua Sem Luz, Beco das Oficinas e Avenida Travada acompanham Cidade em Caos. A compra dos outros cenários exige a Cidade no mapa e a conclusão da etapa indicada. Quem já terminou o capítulo pode comprar todos os cenários adicionais. A compra os inclui na rotação da próxima corrida.

| Fase concluída | Cenário | Moedas |
| --- | --- | ---: |
| 1 | Acesso aos Telhados | 800 |
| 2 | Rua do Cinema | 1.000 |
| 2 | Galerias do Esgoto | 1.150 |
| 2 | Via Expressa | 1.250 |
| 3 | Sinal nos Telhados | 1.300 |
| 3 | Canteiro de Obras | 1.350 |
| 3 | Torres de Rádio | 1.450 |
| 4 | Pátio das Bobinas | 1.500 |
| 4 | Casa das Turbinas | 1.550 |
| 4 | Galeria dos Relés | 1.600 |
| 4 | Subestação | 1.650 |
| 4 | Eco da Torre | 1.800 |
| 4 | Campanário | 2.000 |

Concluir o capítulo também libera a compra do Chapéu do Pesadelo, da Cartola Listrada, da Capa de Morcego, da Capa do Vampiro e de Titã Mascarado. Permanecem os requisitos do Esqueleto para as peças dele, nível 5 para a Capa do Vampiro, nível 7 para Titã Mascarado e os pré-requisitos do poder. As recompensas e os saldos anteriores foram mantidos.

A campanha mantém os desafios próprios, os combates, o resgate e a sequência final. Os dois túneis dos Telhados continuam a numeração do Cemitério, com os números 7 e 8. Os setores da Torre usam a contagem da volta atual. No Free Play os túneis são programados pela distância, continuam numerados quando a rota recomeça e não dependem do resultado do capítulo.

## Testes locais

Use uma pasta de dados descartável para separar gravações. No Linux, uma opção é executar antes dos testes a linha a seguir.

    export XDG_DATA_HOME="$(mktemp -d)"

Execute na pasta monster-game.

    godot --headless --path . --script res://tests/verify_market_locks.gd
    godot --headless --path . --script res://tests/validar_livre.gd
    godot --headless --path . --script res://tests/validar_telhados.gd
    godot --headless --path . --script res://tests/validar_torre.gd -- --dificil
    godot --headless --path . --script res://tests/validar_eco.gd
    godot --headless --path . --script res://tests/preview_city_story.gd

Os testes de jogo desta revisão foram executados com Godot 4.8 no Linux. A montagem do APK mantém o motor Android do modelo original. A verificação local do pacote não mede desempenho nem substitui o teste num aparelho Android.

## Arquivos e restauração

O projeto foi recomposto com os recursos do APK de teste 0.11.17, a atualização cumulativa 0.11.55 e os originais de edição recuperados do repositório horda-zumbi no commit 8020557ea5d5b2f7a41f5543087c13d88fd30766. Dezessete imagens e o áudio first_call.ogg foram recuperados dos dados internos de importação do próprio jogo. Os arquivos para edição podem ter bytes diferentes dos arquivos de criação. Os dados importados originais foram preservados para a montagem do APK. Do antigo zombie-menu-v79, substituído no jogo, foi guardada a textura importada. O PNG obsoleto estava fora do conjunto disponível.

A pasta historico guarda materiais substituídos fora do projeto e instruções antigas apenas para consulta. O APK exclui duplicatas de texturas, fontes de edição já importadas, folhas antigas e metadados dispensáveis. As listas ficam em tools/android/recursos_lidos_diretamente.txt e tools/android/originais_apenas_no_editor.txt. As artes utilizadas pelo jogo mantêm a resolução.

O projeto não contém o progresso privado do seu telefone. Na versão instalada anteriormente, abra Configurações, Backup do progresso e Copiar backup. Guarde esse texto em uma nota privada. Na nova versão, copie o texto e use Ler backup copiado. Confira moedas, corridas e recorde antes de confirmar. Mantenha a versão anterior até verificar o progresso na nova instalação.

