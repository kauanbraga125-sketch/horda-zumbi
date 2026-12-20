# Horda Zumbi 0.11.29 · Por um parafuso

A caminhonete do Vigia perde uma peça depois de cada arrancada. As três primeiras avarias continuam visíveis quando a perseguição recomeça depois do esgoto. A sequência de peças é fixa. A trajetória do escapamento, do farol e do capô pode mudar a cada partida.

## Jogar a Avenida Travada

1. Extraia o ZIP na raiz de uma cópia do projeto 0.11.28, ao lado de `monster-game`. Mescle as pastas e substitua os arquivos correspondentes. O pacote é cumulativo. Veja as outras bases compatíveis no [guia de instalação](../CONTINUAR-NO-GITHUB.md).
2. Abra `monster-game/project.godot` no Godot 4.5.1 e espere a importação terminar.
3. Para testar sem gravar progresso, abra `tests/jogar_avenida.tscn`. No Inspetor, selecione **JogarAvenida** e escolha **Enchente** para ver a onda na rua. Pressione **F6**.
4. Para jogar na campanha, pressione **F5** e abra **História → Cidade em Caos → Avenida Travada**.

## Duas decisões por arrancada

Pule o carro quando aparecer **PULE AGORA!** Use um toque, clique ou a barra de espaço. Solte o botão para preparar o próximo comando. A peça ganha velocidade na volta e o aviso mostra o que fazer.

| Ordem | Peça | Como desviar |
| --- | --- | --- |
| 1 | Calota | Fique no chão. Ela volta pelo alto. |
| 2 | Estepe | Pule de novo quando o aviso ficar verde. |
| 3 | Escapamento | Se vier por baixo e quicar para o alto, fique no chão. Se começar por cima e cair, pule. |
| 4 | Farol | Faz a finta oposta à do escapamento. Espere a mudança de altura. |
| 5 | Roda dianteira | Pule a roda. A frente do carro baixa e o eixo raspa no chão. |
| 6 | Capô | Ele pode voar por cima ou deslizar na sua direção. Azul pede chão. Verde pede salto. |

Cada peça tira no máximo um integrante. Para ganhar **Intocável**, passe pelas seis arrancadas e pelas peças sem perder ninguém para o Vigia na pista. As regras do esgoto e os demais desafios estão no [guia da Avenida](ATUALIZACAO-v0.11.28.md).

## Água e recuperação da horda

Na rua, segure o pulo para passar pela crista. A espuma que se espalha pelo chão é o rastro da onda. No esgoto, pule a onda que vem por trás. A espuma se mistura à correnteza nos dois sentidos.

Se um civil entrar no grupo depois que você apertou o pulo sobre o asfalto que cede, ele pode acompanhar o salto já iniciado pela horda. A chapa do vão entre os carros continua fechando após a terceira queda.

## Repetir os testes no Linux

Na raiz do projeto com o executável do Godot 4.5.1 disponível como `godot`, use uma pasta temporária de dados.

```bash
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- --vigia --evento=enchente
godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- --erros-avenida
godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- --normal --evento=enchente
```

O primeiro teste deixa uma arrancada acertar a horda e desvia das peças. O segundo inverte as fintas, escolhe o capô rasteiro e força os seis impactos, além de erros no vão e na água. O terceiro percorre a campanha da Cidade. Use `--easy` ou `--hard` para mudar a dificuldade.
