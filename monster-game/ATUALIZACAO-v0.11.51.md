# A Última Badalada · 0.11.51

## Como testar a fase

A atualização é cumulativa. Extraia o ZIP na raiz de uma cópia do projeto completo 0.11.50, mescle a pasta `monster-game` e substitua os arquivos correspondentes. Preserve alterações locais em separado.

Abra `monster-game/project.godot` no Godot e execute `tests/jogar_torre.tscn` com **F6** para entrar na quarta fase. Use **F5** para iniciar a campanha.

## Onde olhar na prévia

| Tempo aproximado | Trecho | O que mudou |
| --- | --- | --- |
| 00:00 | Galeria | O barquinho flutua numa poça junto ao bueiro. A rua passa em frente à galeria e continua até o fim do Pátio. |
| 00:13 | Ferrovia | O trem sai de uma encosta e entra na outra. Os três eixos movem a biela e as janelas passam atrás da grade. Na volta seguinte o sentido se inverte. |
| 00:19 | Cabana 13 | Dois campistas originais fogem pela trilha enquanto o perseguidor avança com a lanterna na mão. Os três passam entre os pinheiros em momentos diferentes. |
| 00:25 | Oficina | O cupê passa em frente às bombas. Os pneus encostam no asfalto e as calotas giram conforme o carro avança. |
| 00:43 | Capela | O vampiro sai do portal, desce os degraus e se desfaz em morcegos. |
| 00:49 | Hotel | A escadaria liga a entrada do quarto 237 à rua e a altura das gêmeas acompanha a da porta. |
| 01:09 | Canal da Torre | A travessia conserva a superfície de água, a margem distante e o mergulhador. |

A prévia foi capturada em 1280 × 720 a 30 quadros por segundo, com comandos simulados. A primeira passagem pelo Pátio segue em tempo real. Há cortes para a segunda volta e a travessia.

## Como ajustar as proporções

O arquivo `scripts/torre_panorama.gd` desenha a base de terra, a cerca, a trilha e o asfalto. As alturas `TRILHA_BOSQUE`, `MEIO_FIO` e `PISTA` medem onde os pés e os pneus encostam no piso. O Pátio usa o alto do panorama da cidade. Só o Canal desenha a água sob o horizonte.

Em `scripts/torre_aparicoes.gd`, as figuras usam a posição projetada de cada lugar. As rodas giram pelo deslocamento relativo ao trilho ou à rua. A animação da caminhada usa oito poses e a corrida usa seis por campista. A posição da lanterna e o eixo do corpo são definidos por pose. As referências mantêm pontos fixos entre as voltas de mesmo roteiro.

A locomotiva passou de 33 para 86 unidades de altura. A porta da cabana mede cerca de 95 e o perseguidor mede 82. O vão da oficina mede cerca de 113 e o carro mede 92. A entrada da capela mede cerca de 150 e o vampiro mede 82. Todas as medidas usam as coordenadas do cenário antes da câmera.

Os sete arquivos novos de arte têm nomes iniciados em `badalada-` e ficam em `assets/art/avenida`. A lista de leitura direta do Android e o manifesto de integridade incluem os sete. A câmera, as colisões, os colecionáveis, os intervalos e a extensão dos túneis permanecem iguais aos da 0.11.50.

## Verificações

Os testes e a gravação usaram Godot 4.8 no Linux. A execução em aparelho Android continua pendente. Para repetir os testes, abra um terminal em `monster-game`.

```sh
godot --headless --script res://tests/validar_panorama.gd
godot --headless --script res://tests/validar_aparicoes.gd
godot --headless --script res://tests/validar_torre.gd -- --leve
godot --headless --script res://tests/validar_torre.gd
godot --headless --script res://tests/validar_torre.gd -- --dificil
godot --headless --script res://tests/preview_city_story.gd
```
