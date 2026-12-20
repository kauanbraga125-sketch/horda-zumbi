# Horda Zumbi · Projeto Godot 0.11.56

[Baixar projeto editável em ZIP](https://github.com/kauanbraga125-sketch/horda-zumbi/archive/refs/heads/projeto-godot-0.11.56.zip) · [Instalar o APK ARM64](https://github.com/kauanbraga125-sketch/horda-zumbi/releases/download/v0.11.56/Horda-Zumbi-0.11.56-ARM64.apk) · [Guia de compilação](../README.md)

Esta é a cópia de desenvolvimento da edição Cidade em Caos. A branch `projeto-godot-0.11.56` inclui o código, as cenas, as artes, o áudio, os recursos importados, os testes e o modelo Android. O projeto funciona localmente, sem precisar de uma conta do ChatGPT.

## Retomar no Windows

1. Baixe o ZIP pelo link acima e extraia em um caminho curto, como `C:\Jogos\Horda`. Guarde uma cópia intacta da pasta que contém `SHA256SUMS`.
2. Instale o Python 3.11 ou mais recente e separe o executável padrão do Godot 4.5.1 para GDScript. Deixe pelo menos 2 GB livres além do projeto extraído.
3. Abra `retomar\Preparar-no-Windows.cmd`. Arraste a pasta com `SHA256SUMS` para a janela e pressione Enter. A opção 1 confere a cópia. A opção 2 cria uma pasta editável, reimporta os recursos e testa a gravação do progresso, o Mercado, a corrida livre e a Torre.
4. Na opção 2, indique o executável do Godot, de preferência o que termina em `_console.exe`. Aguarde a confirmação e abra no Godot o arquivo `project.godot` da nova pasta exibida no fim do teste. Reserve essa pasta para as suas alterações.

## Retomar pelo terminal

Para baixar apenas esta branch, use o comando abaixo. Se já tiver extraído o ZIP, abra o terminal na pasta com `SHA256SUMS` e pule a clonagem.

```sh
git clone --branch projeto-godot-0.11.56 --single-branch --depth 1 https://github.com/kauanbraga125-sketch/horda-zumbi.git Horda-0.11.56
cd Horda-0.11.56
```

Os comandos a seguir verificam o backup e preparam uma cópia para edição. Substitua o caminho do Godot pelo do seu computador.

```sh
python3 retomar/verificar.py . --somente-arquivos
python3 retomar/verificar.py . --godot "/caminho/para/godot" --preparar ../Horda-Edicao
```

O assistente trabalha a partir do backup original. Para continuar um projeto já modificado, abra a pasta que você editou. Salve as alterações em uma nova branch ou cópia de trabalho antes de trocar de computador.

## Próximas alterações

- Abra `monster-game/project.godot` na cópia original somente se quiser trabalhar diretamente nela. A importação do editor pode atualizar arquivos que o inventário verifica. A pasta oculta `.godot` faz parte deste backup.
- Depois de editar e conferir as mudanças, execute `python3 tools/android/gerar.py --so-auditoria` na pasta que contém `project.godot`. O jogo usa essa auditoria na inicialização.
- Para gerar um APK, consulte a seção **Fazer outra versão para Android** do arquivo `README.md` da raiz. O ponto de entrada é `tools/android/gerar.py`. A versão atual usa o código 249.
- A chave de assinatura para atualizar instalações existentes fica fora do repositório. Mantenha os dois arquivos PEM em uma pasta privada, separada da cópia do jogo. O progresso dos jogadores também fica fora do projeto.

## Conteúdo da Cidade

As quatro fases incluem A Rua Sem Luz, Avenida Travada, Sinal nos Telhados e A Última Badalada. Os preços e os requisitos dos 16 cenários estão em `monster-game/scripts/cidade_livre.gd`. Preserve os IDs para manter as compras dos jogadores. Os materiais substituídos ficam em `historico/`, fora da pasta executada pelo Godot.
