# Avenida Travada · Noite de Terror

## Rua do Cinema

O coelho e o polvo desaceleram, viram e voltam correndo até atravessarem a margem esquerda. O recorte acompanha a área visível da câmera, inclusive nos saltos. A nova folha de sprites preserva as partes claras do coelho e deixa a cidade aparecer entre as patas do cavalo e nos vãos da capa e dos tentáculos. A aranha desce dois vãos mais adiante para deixar a virada do coelho livre. Os demais encontros da [Rua nas Alturas](ATUALIZACAO-v0.11.23.md) continuam na primeira rua.

## Via Expressa

As 18 cenas têm um lugar próprio entre a saída do túnel 8 e a entrada do 9. A posição da horda determina a passagem de cada cena. Os personagens são originais e as inspirações ficam neste guia. A pista, as colisões, as moedas, as investidas do Vigia e a galeria do esgoto seguem as regras da versão anterior.

| Na ordem da corrida | Inspiração | Onde olhar |
|---|---|---|
| 1. Curto-circuito na estação | Frankenstein | As antenas dão um choque no gigante e o relógio do peito acende. |
| 2. A múmia e o rolo | A Múmia | A faixa se desenrola enquanto a múmia corre pela calçada. |
| 3. Pânico ao telefone | Pânico | Um gato mascarado atende o telefone e se enrola no fio. |
| 4. O sino da abadia | A Freira | Uma morcega atravessa o vão entre os postes com um sino. |
| 5. A boneca de corda | M3GAN | Uma boneca de corda dança e vira de ponta-cabeça. |
| 6. Uivo no eclipse | O Lobisomem | O cavalheiro vira fera e uiva para a lua do eclipse. |
| 7. A fuga do ídolo | Indiana Jones | Dois esqueletos fogem da rocha com o ídolo num carrinho de mina. |
| 8. Último show do galo | Five Nights at Freddy’s | O galo mecânico perde a carcaça em pleno show. |
| 9. O exorcismo da vovó | O Exorcista | A avó levita da cama e um espirro a empurra pelo ar. |
| 10. A dentadura e o gelo | Pac-Man | Os dentes de corda devoram luzes e quebram um dente no gelo. |
| 11. O camareiro infectado | The Last of Us | O camareiro atravessa a ponte espalhando esporos. |
| 12. Pouso quadrado | Jogos de plataforma | Um bloco de pedra cai e o passageiro verde salta do topo. |
| 13. O almoço do astronauta | Alien | Um caranguejo sai da marmita e gruda no capacete do frango. |
| 14. Tatu a toda velocidade | Sonic | Um tatu de armadura vira bola e atravessa uma curva de anéis. |
| 15. O carro faminto | Christine | Um dos carros abre o capô, mostra os dentes e põe a língua para fora. |
| 16. Surpresa na caixa | Terror de brinquedos | Um bobo da corte salta da caixa e se estica na mola. |
| 17. O aspirador de fantasmas | Luigi’s Mansion | Um cavaleiro aspira três fantasmas e acaba girando no ar. |
| 18. A coisa sob o viaduto | O chamado de Cthulhu | A criatura acorda, abre a boca e agita os tentáculos junto à saída. |

## Instalação e testes

Extraia o ZIP de atualização na raiz de uma cópia do projeto 0.11.23, ao lado da pasta `monster-game`. Mescle as pastas, substitua os arquivos correspondentes e abra `monster-game/project.godot` no Godot 4.5.1. O [guia do projeto](../CONTINUAR-NO-GITHUB.md) também lista as versões anteriores compatíveis.

Os testes conferem as duas viradas, a saída pelo lado esquerdo, a transparência entre as patas do cavalo, o relógio do coelho, a ordem das cenas e os limites dos recortes. Use um perfil separado para testar, pois a campanha grava progresso.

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
