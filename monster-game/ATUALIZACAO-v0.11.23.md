# Avenida Travada · Rua nas Alturas

A Rua do Cinema ganhou oito paródias animadas entre as 13 cenas da [0.11.22](ATUALIZACAO-v0.11.22.md). A primeira rua tem agora 21 cenas. Cada uma ocupa um trecho único. A névoa acompanha as fachadas em três alturas e deixa o primeiro plano livre.

## As oito cenas novas

Os tempos são aproximados e correspondem ao vídeo da corrida. A posição no percurso determina o início de cada cena. Os impulsos podem adiantar a passagem.

| Tempo | Onde olhar | O que acontece |
| --- | --- | --- |
| 00:03 | Fio vermelho | Uma aranha de tênis desce de cabeça para baixo, oferece uma rosa e manda um beijo. |
| 00:10 | Relojoaria ao lado do cinema | Um esqueleto de uniforme se segura no ponteiro até o relógio ceder. |
| 00:12 | Acima da loja de brinquedos | Um macaco esfrega a lâmpada e quase cai do tapete voador. |
| 00:19 | Sobre os toldos | Um gato na vassoura tenta agarrar uma bolinha dourada com asas. |
| 00:24 | Vitrine da joalheria | Um guaxinim desce por um cabo, pega a joia e dispara o alarme. |
| 00:28 | Entre o hotel e o café | A ventania vira a sombrinha de uma gansa que atravessa a avenida pelo ar. |
| 00:36 | Calçada do café | Um piloto de três olhos leva uma vaca no disco voador e foge assustado. |
| 00:44 | Varal ao lado da marquise | Um gatinho solta as patas do fio e um pug de capa mergulha para salvá-lo. |

Os personagens fazem parte do cenário. As colisões, recompensas e investidas do Vigia continuam iguais. Os intervalos até os túneis 7, 8 e 9 permanecem em 756,37 m, 809,31 m e 865,97 m.

## Instalação e testes

Extraia o ZIP de atualização na raiz de uma cópia do projeto 0.11.22, ao lado da pasta `monster-game`. Mescle as pastas, substitua os arquivos correspondentes e abra `monster-game/project.godot` no Godot 4.5.1. O [guia do projeto](../CONTINUAR-NO-GITHUB.md) também lista as versões anteriores compatíveis.

Os testes conferem a posição da teia no cabo, o encaixe dos pontos de apoio, os recortes dos sprites e a geometria do gato durante a queda. Use um perfil separado para testar, pois a campanha grava progresso.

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
