# Horda Zumbi 0.11.17 — A voz da torre

No modo História, escolha **Cidade em Caos → A Rua Sem Luz**. O Vigia tenta fechar o portão na entrada do terceiro túnel. A travessia continua jogável. Saia com pelo menos cinco integrantes para ver a cena da torre. **Pular** avança só a cena em andamento.

## O que mudou

- A caçamba tem um mostrador aparafusado entre os suportes. Os ponteiros se aproximam da meia-noite. O relógio também acompanha o carro durante a perseguição especial.
- O Vigia reage ao rádio, ergue o controle e aperta o botão com o polegar. As caixas e a corda são exclusivas da animação de carga.
- As luzes do túnel recebem o comando. A grade de ferro com o sino de bronze desce pelas guias do arco, rebate na soleira e trava.
- A horda que corre para dentro do túnel é a da partida. A cena mantém a formação, os acessórios e a quantidade de sobreviventes.

## História da Cidade

O Vigia continua caçando a horda. Pelo rádio, alguém promete soltar Lia, filha dele, se o túnel for fechado. A garota aparece na torre com o rádio quebrado. Uma frase se repete com o mesmo sinal sonoro.

O cabo da torre atravessa a Avenida Travada. Ao atingir a meta de veículos, os receptores nos postes repetem o sinal. As antenas dos telhados apontam para a subestação. Ao abrir o portão da fábrica, a horda ouve a próxima imitação.

As falas aparecem em legendas. O desenho de som usa sinais de rádio, reações dos personagens, motores, chuva, sinos e metal. Os dois planos próximos de Lia e do rádio usam ilustrações com câmera, luzes e gotas em movimento.

## Android

Edição ARM64 para Android 7 ou posterior. **Horda Zumbi Torre Teste** tem identificador próprio e pode ficar instalada junto com a edição **Vigia Teste**. Para transferir o progresso, abra **Configurações → Backup do progresso → Copiar backup** na versão antiga. Na nova, vá a **Configurações → Backup do progresso → Ler backup copiado**. Mantenha a versão anterior até conferir o progresso.

## Desenvolvimento

O projeto está em `monster-game/` e usa Godot 4.5.1 estável. O arquivo `scripts/city_tunnel_scene.gd` concentra os tempos de câmera, as legendas e os sons. O encaixe do veículo fica em `scripts/city_chase_truck.gd`. Para refazer o atlas, mantenha a grade de 2 × 2 de 1254 × 1254 pixels ou atualize os pontos de apoio e o recorte do polegar em `scripts/city_tunnel_scene_art.gd`.

O teste `tests/preview_city_story.gd` verifica o encaixe do mostrador, as posições do controle, a passagem da última fileira, o portão, as legendas, os sons, o salto da cena e o resultado da fase. A atualização inclui as alterações de 0.11.12 a 0.11.16 em relação à base 0.11.11.
