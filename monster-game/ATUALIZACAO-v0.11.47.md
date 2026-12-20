# Horda Zumbi · 0.11.47

## Câmera da corrida

A fase 4 de Cidade em Caos voltou a usar a câmera padrão. A versão 0.11.46 iniciava a corrida da subestação em 1,10× e aplicava um limite de zoom ligado à velocidade. A 0.11.47 remove as duas alterações. O arquivo `scripts/game.gd` é idêntico, byte por byte, ao da versão 0.11.45.

O zoom de referência da corrida é de 1,389×. Os ajustes automáticos que já existiam no jogo para saltos e transformações foram preservados. A distância dos túneis, os obstáculos, a arte, os fusíveis, a aproximação da torre pelo eco e o duelo seguem a [versão 0.11.46](ATUALIZACAO-v0.11.46.md).

## Instalação

Extraia o ZIP na raiz de uma cópia do projeto completo 0.11.45 ou 0.11.46. Mescle a pasta `monster-game` e substitua os arquivos correspondentes. Abra `monster-game/project.godot` no Godot. Para testar só a fase, abra `tests/jogar_torre.tscn` e pressione **F6**. Use **F5** para jogar a campanha.

## Conferência

A gravação compara o mesmo início de corrida nas versões 0.11.46 e 0.11.47, com o mesmo tamanho de tela e comandos simulados. Na versão corrigida, a partida de teste chegou ao resgate e passou por 130 verificações. Foram conferidos 44 quadros da fase no Godot 4.8 para Linux. O teste em aparelho Android segue pendente.
