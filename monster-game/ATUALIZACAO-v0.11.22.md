# Avenida Travada · Rua do Cinema

A primeira rua da segunda fase de Cidade em Caos traz 13 cenas. Cada encontro ocupa um ponto do percurso e fica fora da área de colisão dos obstáculos.

## O que observar

| Onde | O que acontece |
| --- | --- |
| Relojoaria | O coelho de colete atravessa a calçada com um relógio de bolso. |
| Cinema | Um fantasma leva um susto e acaba com o balde de pipoca na cabeça. |
| Loja de brinquedos | Uma peça vertical completa quatro linhas de blocos coloridos. |
| Sacada do hotel | O conde abre a capa e leva um alho no nariz. |
| Toldos | Uma coruja perde a correspondência em pleno voo. |
| Quadra seguinte | Um olho aparece no televisor e uma criatura tenta sair da tela. |
| Antiquário | O baú abre a boca e morde uma bota. |
| Calçada do hotel | Uma mala cai num portal e volta pelo outro. |
| Livraria | Um livro abre sozinho e revela tentáculos e um olho. |
| Fliperama | Uma nave enfrenta invasores. |
| Loja de antiguidades | O alarme acende e o polvo de escafandro foge com o saque. |
| Última vitrine | Uma cobrinha de néon segue as maçãs. |
| Antes do túnel | Um cavaleiro sem cabeça galopa com uma abóbora em chamas. |

## Pista e bloqueio

A velocidade horizontal varia de 57% junto às lojas até 100% junto à horda. A faixa de pedestres e a pintura no asfalto compartilham a mesma projeção. Na queda, o bloqueio policial acompanha o deslocamento vertical do piso e das bordas do buraco. O teste `--vigia` mede a diferença entre as camadas durante a descida.

Os intervalos antes dos túneis 7, 8 e 9 continuam em 756,37 m, 809,31 m e 865,97 m. A galeria conserva os encontros da [versão 0.11.21](ATUALIZACAO-v0.11.21.md).

## Controles

Na rua, espere o alerta da caminhonete e salte ao ver **PULE AGORA!**. Na água, salte sobre barris e plataformas e use **Abaixar** para passar por baixo dos obstáculos suspensos.

## Instalação e testes

Use o [guia do projeto](../CONTINUAR-NO-GITHUB.md) para aplicar a atualização e preparar os recursos no Godot 4.5.1. Use um perfil separado para os testes automatizados, pois eles gravam progresso.

No Linux, a partir da raiz do repositório, execute os testes com o Godot disponível como `godot`.

```bash
export XDG_DATA_HOME="$(mktemp -d)"
for nivel in easy normal hard
do
    godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- "--$nivel"
done
godot --headless --fixed-fps 30 --path monster-game --script res://tests/preview_city_story.gd -- --vigia
```

O teste de campanha confere os recortes das folhas de sprites e verifica a distância dos túneis, a proteção por escudo, a vítima da colisão e a formação com 17, 24, 32 e 96 pilotos. O modo `--vigia` inicia com sete integrantes e deixa passar o segundo ataque para verificar a captura. A gravação vai da partida até a chegada à galeria. A simulação continua até a conclusão da fase. Para gravar a prévia com um ambiente gráfico, use o comando abaixo.

```bash
godot --resolution 1280x720 --fixed-fps 30 --write-movie "$PWD/avenida.avi" --path monster-game --script res://tests/preview_city_story.gd -- --vigia --movie
```
