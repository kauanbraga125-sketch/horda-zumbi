# Avenida Travada · Cantora na Avenida

A cantora ocupa dois encontros da fase 2 da Cidade. A foto e a moldura saíram da torre da Via Expressa. As [outras cenas da ponte](ATUALIZACAO-v0.11.25.md) continuam no percurso.

| Onde encontrar | Figurino | Como reconhecer |
|---|---|---|
| Rua do Cinema, logo na largada | Prata | Franja loira curta e botas de franjas prateadas |
| Via Expressa, ao sair do túnel 8 | Ônix | Rabo de cavalo loiro, cinto dourado e franjas pretas |

Em cada trecho ela canta, se assusta e dispara para a direita. Se a horda a alcançar, ela tropeça, cai sentada e rende a mesma alma e o mesmo reforço de uma civil comum. Os demais civis, a velocidade e as colisões permanecem como antes.

## Instalar

Extraia a atualização na raiz de uma cópia do projeto, ao lado de `monster-game`. Mescle as pastas, substitua os arquivos correspondentes e abra `monster-game/project.godot` no Godot 4.5.1. Veja as versões de base e a limpeza opcional do cartaz antigo no [guia do projeto](../CONTINUAR-NO-GITHUB.md).

## Ver as animações

Execute o comando abaixo a partir da raiz do projeto com o Godot disponível como `godot`.

```bash
godot --path monster-game --script res://tests/preview_city_story.gd -- --cantora
```

O teste abre em **Cantora • Prata**. Use **Próxima animação** para percorrer canto, susto, corrida e queda. **Próximo personagem** leva ao figurino Ônix. A pausa congela o quadro atual. Em cada figurino, os quadros 1 a 4 são de canto, 5 a 8 de susto, 9 a 16 de corrida e 17 a 20 de captura.

## Testar a campanha

O teste confere os 40 recortes e seus pontos de apoio, a continuidade da corrida, uma aparição por trecho e uma única conversão por captura. Use uma pasta de dados temporária para os testes automáticos.

```bash
export XDG_DATA_HOME="$(mktemp -d)"
for nivel in easy normal hard
do
  godot --headless --fixed-fps 60 --path monster-game --script res://tests/preview_city_story.gd -- --"$nivel"
done
godot --headless --fixed-fps 30 --path monster-game --script res://tests/preview_city_story.gd -- --vigia
```
