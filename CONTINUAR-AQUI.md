# Retomar Horda Zumbi em outra conta

## Texto pronto para uma nova conversa

> Estou desenvolvendo Horda Zumbi em Godot. Use a branch projeto-godot-0.11.58-capitulo-3 de https://github.com/kauanbraga125-sketch/horda-zumbi. Leia README.md, CONTINUAR-AQUI.md e REVISAO.md na raiz. Verifique a cópia com python3 verificar.py antes de abrir o editor. A base atual é a 0.11.58, com o Capítulo 3 e sete cenários industriais. Crie uma branch de trabalho, preserve a compatibilidade dos saves e mantenha a assinatura privada fora do Git. O próximo arco se passa no Vale, com o Vulto no Portão do Chefe. Antes de desenvolver a próxima fase, confira os testes pendentes de Android. Fale comigo em português brasileiro.

Sem acesso direto ao GitHub, extraia o backup do Drive e abra o projeto local no Godot. Em outra conta, basta fornecer o endereço da branch pública para leitura. Para enviar alterações ao repositório, use uma conta com permissão de escrita. Não é necessário acesso à conversa anterior.

## Onde continuar

| Parte | Caminho dentro de monster-game |
|---|---|
| Inicialização e auditoria | `boot.tscn`, `scripts/boot_audit.gd`, `startup_integrity.json` |
| Jogo, perfil e mercado | `scripts/game.gd`, `scripts/meta.gd`, `scripts/campaign_economy.gd`, `scripts/bird_catalog.gd` |
| Corrida, túneis e trampolim | `scripts/runner.gd`, `scripts/sewer_event.gd`, `scripts/industria/turno.gd` |
| Fases e progresso | `scripts/industria/circuito.gd`, `roteiro.gd` na mesma pasta e `scripts/story_campaign.gd` |
| Cenários e movimento | `assets/art/industria/`, `scripts/industria/arte.gd`, `movimento.gd`, `elenco.gd`, `companhia.gd` |
| Combates e encerramento | `scripts/industria/duelo.gd`, `gorila.gd`, `reator.gd`, `fundidor.gd`, `desfecho.gd` |
| Exportação | `tools/android/gerar.py`, `tools/android/modelo-arm64.zip`, `export_presets.cfg` |

Na última cena o Vulto está abrindo o portão, fora da fábrica. O Fundidor fecha o arco industrial. A batalha final do jogo ainda está por fazer. Conserve a corrida em looping quando o objetivo ficar pendente. No modo livre, mantenha túneis por distância e obstáculos sem chefes.

## Ciclo de edição

1. Verifique o backup e crie uma branch de trabalho. Preserve a branch de retomada e as versões antigas.
2. Edite na pasta `monster-game`. Os arquivos de `.godot/imported`, `.godot/global_script_class_cache.cfg`, `.godot/uid_cache.bin` e `project.binary` usados nesta entrega acompanham o arquivo. Preserve-os ao copiar a pasta. Teste outras versões do editor em uma cópia.
3. Ao criar um novo recurso, confira se precisa de entrada em `startup_integrity.json` e nas listas de importação em `tools/android/`. O gerador recalcula hashes das entradas existentes. Arquivos de leitura direta também precisam entrar no APK.
4. Revise os arquivos alterados e rode os comandos abaixo dentro de `monster-game`. Ao testar no terminal, prefira um usuário de teste. O menu industrial usa um perfil de laboratório.

```bash
python3 -B tools/android/gerar.py --so-auditoria
godot --headless --path . --script res://tests/validar_fechamento.gd
godot --headless --path . --script res://tests/validar_industria.gd
godot --headless --path . --script res://tests/validar_livre.gd
```

Para a próxima versão, ajuste `config/version` em `project.godot`, `version/name`, `version/code` e o caminho em `export_presets.cfg`. Use um código maior que 251. Preserve o identificador de pacote e a mesma assinatura se quiser atualizar esta instalação. Para mudanças em versão, classes ou recursos, gere novamente os arquivos do motor com Godot 4.5.1.

## Assinar uma atualização

Use Python 3.10 ou superior, OpenSSL e uma pasta privada **fora do repositório** com o par de arquivos PEM guardado pelo proprietário. Trabalhe em uma cópia e substitua os caminhos abaixo pelos locais reais. O modelo ARM64 está incluído.

```bash
cd monster-game
python3 -B tools/android/gerar.py --assinatura /caminho/privado --saida ../dist
# Após mudar versão ou recursos, use o comando completo em lugar do anterior
python3 -B tools/android/gerar.py --godot /caminho/godot-4.5.1 --atualizar --assinatura /caminho/privado --saida ../dist
```

A opção `--nova-chave` serve para instalações independentes. Outra chave não atualiza esta edição. Nunca envie os PEM ao chat ou ao GitHub. Ao versionar arquivos de importação novos, adicione somente os necessários. Revise `git status` e `git diff --cached --stat` antes de enviar. Não inclua configurações pessoais do editor. Os hashes e a receita da raiz são registros fixos da versão 0.11.58. Gere novos registros ao fazer outra entrega.

