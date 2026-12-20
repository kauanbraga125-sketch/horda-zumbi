# Avenida Travada · Segredos da Ponte

A Via Expressa fica entre os túneis 8 e 9, depois da galeria inundada. A revisão preserva as [18 cenas da versão anterior](ATUALIZACAO-v0.11.24.md) e acrescenta um pôster escondido. As mudanças são visuais. O percurso, as recompensas e as colisões permanecem iguais.

## Seis cenas revistas

| Cena | Encaixe na cidade |
|---|---|
| Frankenstein | O gigante fica entre as antenas. A barra da camisa se esconde atrás do guarda-corpo e os dedos avançam sobre o ferro quando ele se apoia. |
| Gato mascarado | O gato encolheu para caber numa cabine. A base do telefone continua no balcão durante as quatro poses. |
| Lobisomem | A transformação acontece sobre uma cornija de pedra. O eclipse cobre a lua da própria paisagem. |
| Fuga dos esqueletos | O carrinho e a rocha ocupam uma vaga no trânsito ao fundo. A rotação da pedra leva em conta o movimento do asfalto. |
| Galo mecânico | Os pés ficam no piso de um palco com cortinas, lâmpadas e dois focos de luz. |
| Palhaço de mola | A caixa se apoia na carroça. Só a parte acima da borda acompanha o impulso da mola. |

## Um detalhe escondido

Há um pôster em um único prédio. A imagem acompanha a fachada e conserva a proporção da foto. O cartaz fica no fundo, sem texto, indicação ou efeito de coleta.

## Instalação e testes

Extraia o ZIP de atualização na raiz de uma cópia do projeto 0.11.24, ao lado da pasta `monster-game`. Mescle as pastas, substitua os arquivos correspondentes e abra `monster-game/project.godot` no Godot 4.5.1. O [guia do projeto](../CONTINUAR-NO-GITHUB.md) também lista as versões anteriores compatíveis.

Os testes adicionais verificam a posição dos quatro elementos da ponte, os pontos de apoio nas 20 poses, a escala do pôster, o deslocamento em relação à fachada e a separação dos veículos especiais. Use um perfil separado para testar, pois a campanha grava progresso.

No Linux, a partir da raiz do repositório, execute os testes com o Godot disponível como `godot`.

```bash
export XDG_DATA_HOME="$(mktemp -d)"
for nivel in easy normal hard
do
    godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- "--$nivel"
done
godot --headless --fixed-fps 30 --path monster-game --script res://tests/preview_city_story.gd -- --vigia
```

O teste de campanha confere os recortes das folhas de sprites e verifica a distância dos túneis, a proteção por escudo, a vítima da colisão e a formação com 17, 24, 32 e 96 pilotos. O modo `--vigia` inicia com sete integrantes e deixa passar o segundo ataque para verificar a captura. A gravação começa no túnel 8 e termina no túnel 9. A simulação continua até a conclusão da fase. Para gravar a prévia com um ambiente gráfico, use o comando abaixo.

```bash
godot --resolution 1280x720 --fixed-fps 30 --write-movie "$PWD/avenida.avi" --path monster-game --script res://tests/preview_city_story.gd -- --vigia --movie
```
