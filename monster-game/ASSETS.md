# Arte e áudio

## Eco da Torre · 0.11.54

Os desenhos novos adaptam a arte original de Horda Zumbi com assistência de IA. O pórtico da usina serviu de referência para `assets/art/avenida/badalada-portico.webp`. A base inclui a mesma chapa usada na borda da passarela. O sino de bronze, a capa, as costelas e o núcleo do guardião vieram de `badalada-guarda.webp`. As nove poses para a janela estão reunidas em `badalada-furia.webp`. Os olhos, a roda do ombro e o núcleo usam pontos específicos para cada pose em `scripts/torre_trajeto.gd`.

## A Última Badalada · 0.11.48

As cinco folhas originais em `assets/art/avenida` foram geradas com assistência de IA para a fase 4. Cada folha contém nove recortes com transparência. Os arquivos `badalada-hotel.webp`, `badalada-laboratorio.webp`, `badalada-jogos.webp` e `badalada-porto.webp` fornecem objetos e criaturas temáticos. `badalada-atores.webp` traz as figuras que contracenam com eles. As alusões são visuais, sem fotogramas ou sprites extraídos de outras obras.

O arquivo `scripts/torre_aparicoes.gd` contém as regiões dos desenhos, o elenco, a sequência das aparições e os movimentos. As posições dependem da distância já percorrida em cada setor. `scripts/torre_oficina.gd` desenha as ferragens, as sombras e os reflexos, e `scripts/torre_trajeto.gd` organiza os planos da corrida.

## A Última Badalada · 0.11.46

Quatro folhas originais geradas com assistência de IA estão em `assets/art/avenida`. A folha `badalada-forca.webp` traz os componentes de energia e os suportes da rede. As folhas `badalada-espectros.webp` e `badalada-criaturas.webp` reúnem as 18 aparições. A folha `badalada-mare.webp` contém os seis desenhos da onda.

O desenho em `scripts/torre_oficina.gd` fixa os terminais nos isoladores e move as cargas sobre a curva dos fios. O painel usa o contorno da ferragem e os mesmos centros de encaixe nas duas vistas. No canal, a animação da crista recebe partículas, espuma e rastros. As faixas de reflexo em `scripts/torre_trajeto.gd` ficam abaixo da linha das margens.

## A Última Badalada · 0.11.45

Três folhas originais geradas com assistência de IA em `assets/art/avenida` formam a nova pista. Em `badalada-linhas.webp`, as três faixas mostram a Casa das Turbinas, a Galeria dos Relés e o canal. O Pátio das Bobinas usa a arte de `badalada-patio.webp`. Em `badalada-usina.webp` estão os isoladores, o gerador, o transformador, a alvenaria, a ponte, a iluminação, as caixas, o elo e a tranca. Em `badalada-mar.webp` estão o sino, a onda, a ilha e o barco.

O Godot usa regiões dessas folhas para desenhar as camadas. Os pulsos nos cabos acompanham a curva entre os isoladores. As duas peças do painel usam a mesma transformação da chapa de fundo. A escala da torre depende do eco. O sino e as correntes usam pivôs e elos separados.

## A Última Badalada · 0.11.43

O cenário da subestação, o canal, o campanário e os personagens usam os recursos da abertura em novas composições. As animações do mecanismo, o ponteiro, as correntes e as descargas são desenhados no Godot. A folha badalada-abraco.webp contém as duas ilustrações originais do reencontro e da fábrica, produzidas com assistência de IA a partir dos personagens do projeto.

Os 15 arquivos torre-*.bin em assets/audio/avenida são áudios Ogg Vorbis gerados por síntese para a fase. As pistas de chuva e da oficina se repetem durante a travessia e o combate. As demais acompanham as ações do jogador e o epílogo.

## A Última Badalada · 0.11.42

As novas ilustrações originais do canal e do naufrágio foram geradas com assistência de IA. Os arquivos `badalada-canal.webp` e `badalada-naufragio.webp` ficam em `assets/art/avenida/`. O Godot desenha a chuva, os reflexos do farol, a espuma e as partículas. A transmissão usa os retratos de Lia e do Vigia, com as duas engrenagens na tela.

A trilha estéreo em `assets/audio/avenida/dois-curtos.bin` usa um tom de 660 Hz para o recado. Começa em 86,800 s, com 75 ms por unidade e três unidades por traço. A luz da peça do Vigia acompanha o sinal com 170 ms de atraso. O código e as referências de tempo estão em `scripts/badalada_abertura.gd`. O som termina antes do fim dos 166 s do arquivo para preservar a margem de reprodução.

## A Última Badalada · 0.11.41

Cinco ilustrações originais assistidas por IA em `assets/art/avenida/badalada-*.webp` complementam a 0.11.40. A janela está separada da paisagem. O portão mostra a tranca por dentro. A fita corre em duas bobinas. O campanário expõe o badalo preso. A folha de peças do relógio contém o martelo, o fusível e a engrenagem. A composição e as animações são controladas pelo Godot em `scripts/badalada_abertura.gd`.

A faixa estéreo `assets/audio/avenida/dois-curtos.bin` foi recomposta para a nova duração, com a ressonância do bronze, os ruídos do aparelho de fita, as batidas no portão e o movimento do relógio. Os dois segundos finais de silêncio dão margem ao reprodutor.

## Dois curtos e um longo · 0.11.40

As sete folhas de arte em `assets/art/avenida/badalada-*.webp` foram criadas com IA para o pátio, a torre, o Carrilhoneiro, Lia, o Vigia, a dupla e o painel. A montagem usa também os personagens da estação, as lembranças e os sprites da perseguição de *Sinal nos Telhados*. A encenação, a chuva, a luz, as correntes e os diálogos são controlados em `scripts/badalada_abertura.gd`.

A faixa estéreo em `assets/audio/avenida/dois-curtos.bin` é um Ogg Vorbis com composição instrumental original, chuva, ruídos mecânicos, pulsos sintetizados e efeitos do próprio jogo. Inclui uma margem em silêncio após a última cartela. A campanha e o ensaio em F6 usam a mesma faixa.

## Sinal nos Telhados · 0.11.39

As cinco folhas de sprites `assets/art/avenida/distancia-*.webp` foram produzidas com IA para esta fase. São 30 poses com fundo transparente. As proporções, as âncoras de rotação, os efeitos e as trajetórias foram definidos no Godot em `scripts/ceu_telhados.gd`.

- `alturas` reúne o rato astrônomo e a gárgula do sino.
- `guardioes` reúne o cervo e o mergulhador com um peixe no escafandro.
- `lendas` traz o Saci e a cabana de Baba Yaga.
- `aviadores` contém o piloto de biplano e o chacal alado.
- `mares` reúne a baleia com o navio nas costas e o observatório móvel.

Os sete besouros e o Boitatá são desenhados por código. Os edifícios à frente dos gigantes e o telhado da cabana reutilizam a arquitetura do próprio jogo. Confira as [referências e distâncias](ATUALIZACAO-v0.11.39.md).

## Sinal nos Telhados · 0.11.38

As oito folhas de sprites `assets/art/avenida/bairro-*.webp` foram geradas com IA a partir dos personagens e cenários fornecidos para a fase. Foram separadas em 54 poses de personagens e seis estruturas, com transparência e margens próprias. A definição dos quadros, das trajetórias e das sombras fica em `scripts/sinal_arte.gd`.

- `sessao` reúne o espectador de óculos e o urso. `passos` reúne as caminhadas do mascarado e do homem com capacete triangular.
- `palco` traz o telefonema e a apresentação na corda. `afeto` contém a boneca e o mineiro.
- `chuvisco` inclui a assombração que sai da TV e o fotógrafo. `oficina` reúne o espantalho e o coelho mecânico.
- `colosso` reúne quatro poses de caminhada e duas de rugido para o gigante de corpo inteiro.
- `rua` reúne quatro fachadas, a cabine do elevador e o módulo vertical dos andaimes.

A versão mantém os sons da 0.11.37 e os demais recursos da fase. As folhas antigas `cidade-plateia` e `cidade-meia` permanecem no pacote cumulativo para compatibilidade com as bases anteriores. A cena deixou de carregá-las.

## Sinal nos Telhados · 0.11.37

As oito folhas de sprites `assets/art/avenida/cidade-*.webp` foram geradas com IA para esta revisão a partir do estilo e das figuras da fase. O desenho das trajetórias, a posição dos apoios e a combinação dos quadros ficam em `scripts/sinal_arte.gd`.

- `plateia`, `sotao` e `voo` contêm quatro poses por personagem. Incluem a sessão de cinema, o urso de corda, a televisão, a planta, a bicicleta e o fotógrafo.
- `meia` traz seis figuras originais inspiradas no terror de perseguição. Cinco figuras da folha `jogo` e o coração animado desenhado por código completam as novas referências.
- `fogo` traz seis quadros da fornalha. `marca` reúne o olho, os feixes e as faíscas do quadro elétrico. `choque` contém as seis poses da ejeção.
- `assets/audio/avenida/cidade-faisca.bin` é um som de descarga original sintetizado em Ogg Vorbis, mono, a 44,1 kHz.
- Os céus, a lua, o réptil mecânico, a arquitetura e as três formas do Vulto aproveitam a arte das versões anteriores.

## Sinal nos Telhados · 0.11.36

As oito ilustrações originais de `assets/art/avenida/evolucao-*.webp` foram geradas com IA para o jogo. Os recortes, os movimentos, a interação com a luz e a montagem da cena são definidos em `scripts/sinal_arte.gd`.

- `rasgo` e `abismo` trazem seis poses cada para as formas evoluídas do Vulto.
- `luar`, `noite` e `arcano` reúnem 18 aparições próprias da fase. Substituem as aparições da Avenida nos telhados.
- `galeria` e `metal` contêm a passagem de vidro, as estruturas, os suportes e o projétil.
- `maquinas` reúne a fornalha, a torre da antena, o quadro elétrico e a fita.
- Os sete arquivos `assets/audio/avenida/evolucao-*.bin` são efeitos originais sintetizados em Ogg Vorbis mono a 44,1 kHz. Cobrem a fornalha, as galerias, a transformação, a carga, o laser, a rajada e o impacto.
- Os panoramas e a forma inicial do Vulto continuam usando os recursos da 0.11.35.

## Sinal nos Telhados · 0.11.35

A arte original dos oito arquivos `assets/art/avenida/sinal-*.webp` foi gerada com IA para esta fase, a partir do universo visual do jogo.

- `telhados`, `obras` e `torres` formam os panoramas dos três trechos.
- `silhuetas`, `pisos` e `pecas` fornecem as estruturas, os objetos e as superfícies das plataformas.
- `assombro` reúne as poses do Vulto. O enquadramento de `susto` fecha a aproximação da abertura.
- A fachada da emissora e as aparições ao longe reaproveitam a arte do projeto. A composição, a chuva, os arcos elétricos e as trajetórias estão em `scripts/sinal_arte.gd`.
- Os cinco arquivos `assets/audio/avenida/sinal-*.bin` são efeitos originais sintetizados para a abertura, a fita, a aproximação do Vulto, a carga elétrica e o trovão. Usam Ogg Vorbis mono a 44,1 kHz. A música e os demais sons são do projeto.

## Plantão da meia-noite · 0.11.30

A folha transparente `assets/art/avenida/plantao.webp` reúne 12 poses originais geradas com IA para os seis encontros da pista e da água. Os recortes e as âncoras estão em `scripts/avenue_surprises.gd`. O jogo combina as poses com trajetórias, espuma, faíscas e luz calculadas durante a corrida.

## Por um parafuso · 0.11.29

A folha transparente `assets/art/avenida/pecas-vigia.webp` reúne nove ilustrações originais geradas com IA para a caminhonete desta fase. A roda dianteira usa a mesma textura do veículo. As animações de quique, voo, derrapagem e avaria são calculadas pelo jogo. A crista usa os seis quadros da folha `espumas.webp` com a esteira de `carga28.webp` e partículas.

## Avenida Travada 0.11.26

As duas folhas transparentes em `assets/art/avenida/` foram criadas para a cantora a partir das referências de figurino enviadas pelo autor. O jogo carrega as ilustrações em WebP. As fotografias ficaram fora do pacote.

- `diva-prata.webp` tem cabelo curto, botas prateadas com franjas e macacão preto.
- `diva-onix.webp` tem rabo de cavalo comprido, cinto com tachas e franjas pretas.

Cada folha tem 20 poses. Os recortes, os apoios e a ordem dos quadros ficam em `scripts/civil_diva_sprite.gd`.

## Avenida Travada 0.11.25

A folha `assets/art/avenida/apoios.webp` reúne quatro elementos de cenário criados para a Via Expressa. A cabine telefônica, o palco, a carroça e a cornija foram gerados em uma folha com fundo transparente. As áreas de recorte e os apoios de cada pose ficam em `scripts/avenue_midnight.gd`.

## Avenida Travada 0.11.24

As seis folhas de sprites da Via Expressa foram criadas para o jogo com o gerador de imagens. Cada uma tem três animações de quatro poses sobre fundo transparente em `assets/art/avenida/`. Os 72 recortes, as âncoras e os efeitos ficam em `scripts/avenue_midnight.gd`.

- `classicos.webp` reúne o monstro elétrico, o lobisomem e a múmia.
- `panico.webp` reúne o gato, a boneca e a avó na cama.
- `assombros.webp` reúne a morcega, a dentadura e o automóvel.
- `arcade.webp` reúne o galo mecânico, o camareiro e o bloco de pedra.
- `abismo.webp` reúne a criatura, o frango astronauta e os exploradores.
- `velozes.webp` reúne o cavaleiro do aspirador, o tatu e a caixa de surpresa.

A rocha usa a quarta pose de `explorador-e-rocha.webp`. A lua reaproveita `lua-do-eclipse.webp`. As duas texturas vêm dos cenários do jogo. O Godot desenha raios, faixas, partículas, anéis, braços e fantasmas.

A folha `contos.webp` foi refeita a partir da arte da rua para remover o fundo claro. Os 12 recortes estão em `scripts/avenue_street.gd`.

## Avenida Travada 0.11.23

Três folhas de sprites criadas para o jogo com o gerador de imagens foram convertidas para WebP em `assets/art/avenida/`. Cada folha contém três sequências de quatro poses. Os retângulos e pontos de apoio dos 36 quadros ficam em `scripts/avenue_rooftops.gd`.

- `fios.webp` reúne a aranha, o guaxinim e o mensageiro do hotel.
- `voos.webp` reúne o gato na vassoura, o macaco no tapete e a gansa com sombrinha.
- `resgate.webp` reúne a nave, a vaca e o pug com o gatinho. O contorno do gato usa o terceiro quadro do resgate.
- A névoa reutiliza a textura contínua de `scripts/chapel_fog.gd`. Os reflexos na joia, as asas da bolinha, as cordas, o varal, o relógio e o feixe da nave são desenhados no Godot.

## Avenida Travada 0.11.22

Os arquivos ficam em `assets/art/avenida/`. A arte foi criada para o jogo com o gerador de imagens e armazenada em WebP. A projeção da rua, os movimentos dos atores, as luzes, os fliperamas e os portais são controlados por `scripts/avenue_street.gd`.

- `asfalto.webp` contém a pista vista de cima, as pedras da sarjeta, a pintura gasta e as tampas de ferro.
- `contos.webp` contém o coelho, o cavaleiro e o polvo. A função `picture` de `avenue_art.gd` trata a cobertura alfa antes de criar os níveis de resolução da textura.
- `arrepio.webp` contém o televisor, o livro e a coruja.
- `plateia.webp` contém o vampiro, o baú e o fantasma.

Cada folha de personagens tem 12 desenhos em três linhas. Os recortes compensam as diferenças de tamanho entre poses.

## Avenida Travada 0.11.21

A galeria usa três folhas de sprites com transparência em `assets/art/avenida/`. Os desenhos foram gerados para o jogo a partir das referências da fase e preparados em WebP. Os movimentos, o recorte pela superfície da água e as interações com o cenário são feitos no Godot.

- `bichos.webp` traz quatro poses dos ratos no barco de papel, quatro do tubarão e quatro da eclosão do ovo.
- `galeria.webp` traz as poses de esquiva e mergulho do sapo, a planta, o tubo, a caixa de derivação, o balão e a pizza.
- `jacare.webp` contém seis quadros de corrida do jacaré albino com o desentupidor na cabeça.

A montagem usa as coordenadas de `scripts/avenue_sewer.gd`. A antiga folha `cinema.webp` fica no histórico de recursos e saiu da apresentação da galeria.

## Avenida Travada 0.11.20

As três texturas novas em `assets/art/avenida/` têm fundo transparente. Foram criadas para o projeto com o gerador de imagens e convertidas em WebP. A arte da fase recorta os quadros em tempo de execução.

- `postes.webp` reúne o lampião e o semáforo de ferro fundido. As luzes são animadas no jogo.
- `onda.webp` contém seis quadros em três colunas. A boia, o remo e a espuma têm movimentos próprios.
- `cinema.webp` contém seis paródias. As outras duas combinam ilustrações já usadas na introdução da Avenida.

Os sons da pancada usam efeitos que já fazem parte do jogo.

## Mercado 0.8.2

`market-art-v82.png`: atlas RGBA criado com o gerador integrado a partir do
mercado aprovado, com letreiro MERCADO, tênis, ímã, poção e igreja. Arquivo
original com alfa real preservado sem edição de pixels. Regiões e proveniência
em `market-art-v82-source.json`; recortes AtlasTexture no motor. Retratos do
zumbi e molduras existentes foram reutilizados. A interface escreve os textos,
preços e níveis e mantém as compras e animações independentes.

## Menu 0.8.1

`assets/art/menu-background-v81.png`: cenário original criado com a geração de
imagens integrada a partir da nova referência aprovada. PNG opaco preservado
sem edição de pixels; enquadramento proporcional em tempo de execução, sem
esticar a lua. Metadados em `menu-background-v81-source.json`. Lanternas têm
brilho animado nativo. Logo, painéis, ícones, personagens, ritual e textos
continuam recursos separados. Os atlas e o shader de animação do zumbi 0.8.0
foram preservados.

## Menu 0.7.9

`assets/art/zombie-menu-v79.png`: atlas RGBA de 4096 × 3072 pixels, 48 quadros completos aprovados pelo usuário. Arte gerada com imagegen e referências do próprio jogo. A preparação por `tools/normalize_menu_sprites.cjs` remove oscilações de escala, mantém o apoio dos pés e ajusta separadamente pele, cabelo, camisa e bermuda à paleta do primeiro quadro. Nenhum membro é separado ou articulado no novo personagem do menu. Metadados, referência da paleta e ajustes por quadro estão em `zombie-menu-v79.json`.

Os novos painéis, placa do título e acabamentos são desenhados pelo próprio Godot. O baú, os monstros, o caldeirão e as almas reutilizam os recursos existentes. A corrida e os estados de jogo usam os quadros completos recuperados da versão 0.7.8, com metadados `zombie-fluid-v73.json` e `zombie-run-drawn-v78.json`.

## Histórico da arte anterior

Arte bitmap criada para o projeto com o gerador de imagens integrado (modo built-in imagegen). Fontes e pixels preservados nos arquivos; recortes são regiões de AtlasTexture em tempo de execução.

## Arte nova

- `assets/art/rig-zombie.png`, `rig-skeleton.png`, `rig-masked.png` e `rig-fly.png`: quatro imagens RGBA de 1254 × 1254, com nove peças isoladas cada: cabeça, torso, braço, antebraço, mão, coxa, canela, pé e acessório.
- `assets/art/parallax-v2.png`: RGBA 1536 × 1024, três faixas independentes de cenário.
- `assets/art/rig-layout.json`: limites de transparência medidos por `tools/prepare_rigs.py`; não houve edição de imagem por Python.
- Prompts completos e modo de geração em `art-prompts-v2.json`. As imagens originais de criaturas e cenário foram usadas como referências de identidade e estilo para gerar arte nova.
- O motor articula as peças e cria as animações, poeira, brilhos, rastros e fragmentos. Os efeitos são desenho nativo do jogo.

## Recursos da alpha 0.1

`creatures.png` (folha antiga de poses), `items.png` (doze ícones/objetos) e `background.png` (cenário do menu e referência do céu). Prompts em `art-prompts.json`. A corrida agora usa os rigs novos.

Direção: cartoon de terror leve, contorno ameixa, volume suave, olhos grandes, menta, violeta, coral e dourado. Não foram extraídos sprites, música, código ou cenários dos jogos usados como referências de mecânicas.

Músicas `moon_menu.ogg` e `midnight_run.ogg`: composições originais em dó menor, sinos/sintetizador, baixo e percussão por `compose_audio.py`. Os onze efeitos foram sintetizados pelo mesmo programa. O vídeo de demonstração é uma captura do motor com entradas simuladas e a faixa `midnight_run` adicionada.

Fontes: Bungee Regular, David Jonathan Ross, Google Fonts, SIL Open Font License 1.1 em `assets/fonts/Bungee-OFL.txt`, https://github.com/google/fonts/tree/main/ofl/bungee. DejaVu Sans, Bitstream Vera/DejaVu em `assets/fonts/DejaVu-LICENSE.txt`, https://dejavu-fonts.github.io/.

Motor Godot e colaboradores: MIT, https://godotengine.org/license/.

## Alpha 0.3: mundos, NPCs, veículos e ameaças

Gerador integrado, modo **built-in imagegen**. Prompts completos em [art-prompts-v3.json](art-prompts-v3.json).

- `parallax-city.png`, `parallax-industrial.png`, `parallax-airport.png`: 1536 × 1024 RGBA, três faixas cada.
- `rig-civilian.png`, `rig-soldier.png`: 1254 × 1254 RGBA, nove peças cada. Animação pelo motor; soldado tem pose de mira e rifle genérico separado.
- `vehicles-v3.png`: 1536 × 1024 RGBA, moto, ônibus, tanque, avião, caminhão e helicóptero. Carro preservado de `items.png`.
- `props-v3.png`: 1536 × 1024 RGBA, bomba, caixão aberto, tampa, arco de túnel, brasão de game over e explosão.
- `world-layout.json`: regiões medidas por `prepare_worlds.py`, inclusive limites por linha para objetos de larguras diferentes. As imagens geradas foram copiadas sem alteração; nenhuma edição de raster por Python. Recortes feitos em AtlasTexture durante execução.

Direção visual preserva o cartoon de terror leve das alphas anteriores. Chamas, rotores, projéteis, fumaça, luzes, poeira e articulações são efeitos/animações nativos.

## Fontes de áudio novas

Amostras **CC0** obtidas diretamente dos autores no OpenGameArt e adaptadas por `tools/compose_threat_audio.py`. Metadados e arquivos de origem em `assets/audio/SOURCES-v3.json`.

| Fonte | Autor/crédito | Uso | Link |
|---|---|---|---|
| Zombies Sound Pack | artisticdude | Groans e morte do zumbi (`zombie-1`, `zombie-5`, `zombie-13`) | https://opengameart.org/content/zombies-sound-pack |
| Bones rattle | congusbongus, fonte blukotek | Voz/fragmentos do esqueleto (`0`, `2`, `4`, `6`) | https://opengameart.org/content/bones-rattle |
| High pitch scream sounds(2) | pauliuw | Grito distante da cidade | https://opengameart.org/content/high-pitch-scream-sounds2 |
| Ghost breath | qubodup | Dissolução do mascarado | https://opengameart.org/content/ghost-breath |

Na alpha 0.3, `voice_masked` era uma frase sintética original “ki ki ma ma”, produzida pelo filtro flite/voz kal do FFmpeg e transformada em sussurro com ruído/eco. Não é gravação retirada de filme. O som de ossos é uma amostra livre de chocalho, não áudio do Minecraft.

`voice_fly`, `death_fly`, `gunshot`, `explosion`, `tunnel` e `city_ambience`: síntese original de ruído, osciladores e envelopes. Áudio normalizado com pico máximo 0,70 e fades; Ogg Vorbis. Vozes têm intervalo e mixagem limitada para não tocar 24 monstros simultaneamente. Ambiência da cidade para no menu/pausa.


## Alpha 0.4: túnel percorrível, civis, veículos, almas e ritual

Gerador integrado em modo **built-in imagegen**. Prompts e referências completos em [art-prompts-v4.json](art-prompts-v4.json). PNGs originais preservados; recorte por AtlasTexture no motor. `tools/prepare_atlas_v4.py` mede limites alpha sem editar raster e salva `assets/art/atlas-v4.json`.

| Arquivo em assets/art/ | Uso |
|---|---|
| tunnel-interior-v4.png | Interior lateral contínuo do túnel, 1536 × 1024, opaco |
| tunnel-mouths-v4.png | Entrada e saída na encosta, 2172 × 724, RGBA |
| rig-civilian-woman-v4.png | Civil de cardigan coral, nove peças, 1254 × 1254 |
| rig-civilian-worker-v4.png | Civil operário com capacete, nove peças, 1254 × 1254 |
| vehicles-v4.png | Moto, carro, ônibus, caminhão, tanque e avião, 1536 × 1024 |
| ritual-v4.png | Alma, altar, baú de moedas e bomba aérea, 1536 × 1024 |
| vfx-v4.png | Três chamas de pavio e três quadros de captura, 1536 × 1024 |

Os veículos novos apontam à esquerda; a moto é espelhada em tempo de execução. O helicóptero continua usando a folha v3. Rigs v2 dos monstros recebem animações novas de captura/empurrar e corrida mais expressiva. Passageiros acenam com a parte superior dos rigs humanos. Rodas, chamas, rotores, poeira, almas em voo e barra do ritual são animados no motor.

### Áudio da alpha 0.4

**Ki Ki Ki Ma Ma Ma — alexander / Orange Free Sounds**, publicado em 11/01/2019. A página disponibiliza a amostra sob **Creative Commons Attribution 4.0**, inclusive para uso comercial. Usada como `voice_masked_v4.ogg`, substituindo o cue sintético anterior. Conversão para mono, normalização e fades; nenhuma alegação de gravação original do projeto.

- Página: https://orangefreesounds.com/ki-ki-ki-ma-ma-ma/
- Fonte: https://www.orangefreesounds.com/wp-content/uploads/2019/01/Ki-ki-ki-ma-ma-ma.mp3
- Licença: https://creativecommons.org/licenses/by/4.0/
- Crédito apresentado também no menu **Como jogar → Créditos**.

`soul_capture.ogg`, `level_up.ogg` e `ritual_fill.ogg`: composições originais com osciladores e envelopes. Processamento por `tools/compose_progress_audio.py`; hashes, origem, atribuição e modificações em `assets/audio/SOURCES-v4.json`. As fontes CC0 da versão anterior permanecem creditadas acima; a amostra nova do mascarado usa CC BY 4.0.

## Alpha 0.5: animações, metamorfose, policiais e destroços

Seis imagens geradas com **built-in imagegen**, mantendo a identidade cartoon. Prompts completos, referências e nomes originais em [art-prompts-v5.json](art-prompts-v5.json). Os PNGs foram copiados sem alterar pixels. `tools/prepare_atlas_v5.py` mede os limites das peças e escreve `assets/art/atlas-v5.json`; almas, poderes e fogo usam células fixas para evitar saltos de pivô.

| Arquivo em assets/art/ | Uso | Formato |
|---|---|---|
| rig-police-v5.png | Nove partes do policial, incluindo placa STOP | 1254 × 1254 RGBA, 3 × 3 |
| soul-frames-v5.png | Seis quadros de alma/chama | 1536 × 1024 RGBA, 3 × 2 |
| power-pickups-v5.png | Três estados do casulo e três da máscara | 1536 × 1024 RGBA, 3 × 2 |
| vehicles-damaged-v5.png | Moto, carro, ônibus, caminhão, tanque e avião amassados | 1536 × 1024 RGBA, 3 × 2 |
| vehicles-wrecks-v5.png | Mesmos seis veículos capotados | 1536 × 1024 RGBA, 3 × 2 |
| fire-frames-v5.png | Dois ciclos de três quadros de fogo/fumaça | 1536 × 1024 RGBA, 3 × 2 |

Corrida usa apoio do pé e retorno Hermite contínuo; pernas são articuladas com duas juntas. Empurrar, capturar, saltar, pousar e voar são poses combinadas com as peças. Transformação de 2,8 s usa mistura progressiva das criaturas, casulo/máscara, partículas e lettering; não é vídeo. Destroços completam uma rotação no motor e recebem emissores próprios de fogo. A placa STOP mantém a leitura ao inverter a direção do policial.

### Áudio novo e atribuição

Metadados, modificações e hashes dos arquivos de origem em `assets/audio/SOURCES-v5.json`. Notas de licença dos pacotes em `assets/audio/NPC-LICENSES-v5.txt`. Os pacotes de gritos têm licenças mistas: o jogo usa **somente as três amostras CC0 indicadas abaixo**. As demais gravações não foram incluídas.

| Uso | Autor e amostra | Licença / fonte |
|---|---|---|
| Seis colisões e esforço de metal | qubodup, Crash Collision, com novas camadas/tempos/timbres por veículo | CC0 — https://opengameart.org/content/crash-collision |
| Rotor de helicóptero | WuxiaScrub, Helicopter SFX; trecho de 3,8 s com crossfade e normalização | CC0 — https://opengameart.org/content/helicopter-sfx |
| Hélice de avião | Mish7913, Propeller (Cartoon) Loop | CC0 — https://opengameart.org/content/propeller-cartoon-loop |
| Gritos masculinos / operário | JohnsonBrandEditing, human male scream multi; `aargh3.ogg` / `aargh5.ogg`, adaptação por congusbongus | CC0 — https://opengameart.org/content/aargh-male-screams ; https://freesound.org/people/JohnsonBrandEditing/sounds/173944/ |
| Grito feminino | tcrocker68, Girl_Scream.wav; `female/2.ogg`, adaptação por congusbongus | CC0 — https://opengameart.org/content/female-screams ; https://www.freesound.org/people/tcrocker68/sounds/235592/ |

Comandos “Stop! Stop! Police!” e “Contact! Move! Hold the line!” são síntese flite kal16/rms, filtrada como voz/rádio; não são amostras retiradas de um filme ou jogo. Vidro, motor, fogo, metamorfoses e resgate são sínteses originais com osciladores, ruído e envelopes. Processamento em `tools/compose_scene_audio_v5.py`, Ogg Vorbis mono normalizado. Sons de veículos variam timbre, duração, impactos e camadas. Sons contínuos param na pausa/menu e respeitam SOM: OFF. As fontes das versões anteriores permanecem creditadas acima, incluindo o sussurro CC BY 4.0 do Mascarado.


## Menu e ícone 0.5.1

O menu usa a imagem aprovada apenas como referência de organização; todos os textos, botões, contadores, personagens, asas, almas e ritual são renderizados de forma independente pelo motor. Nenhuma imagem do menu completo é carregada.

- Luckiest Guy: Astigmatic / Brian J. Bonislawsky, Apache 2.0. Origem: https://github.com/google/fonts/tree/main/apache/luckiestguy; licença em assets/fonts/Luckiest-LICENSE.txt.
- Lilita One: Juan Montoreano, SIL OFL 1.1. Origem: https://github.com/google/fonts/tree/main/ofl/lilitaone; licença em assets/fonts/Lilita-OFL.txt.
- assets/icon-monsters-v51.png: ícone gerado com imagegen usando os sprites originais como referência de identidade; zumbi manchado, esqueleto com olhos azuis, mosca de olhos compostos magenta e máscara de hóquei. Aprovado pelo usuário.


## Atualização 0.6 — áudios fornecidos e integração

Kauan forneceu os dezesseis efeitos do pacote de 14/10/2026 e os MP3 Mischief Under Moonlight, Clockwork Ghoul’s Dash e Midnight Sprint. As gravações foram tratadas com filtros, compressão suave, normalização de energia/loudness, proteção de picos, fades e emendas de loop. O runtime faz a mixagem, atenuação musical durante vozes/impactos e crossfades. O borbulhar de fundo do ritual é síntese original. SOURCES-v6.json registra nomes originais, hashes e processamento; a autoria das gravações fornecidas não é reivindicada pelo projeto.

O sussurro existente do Mascarado e os créditos das amostras anteriores foram preservados. Artes existentes continuam intactas; mipmaps e o shader do primeiro plano ajustam sua apresentação sem alterar os pixels dos arquivos PNG.

## Atualização 0.7

Artes originais feitas com a ferramenta integrada image_gen: assets/art/passengers-v7.png (12 poses) e assets/art/soul-jar-frame-v7.png (vidro vazio). O motor compõe o líquido em assets/art/soul-jar-states-v7.png (61 níveis). Os menus mantêm controles e textos independentes. Prompts em assets/art/prompts-v7.json. Os 60 sons fornecidos por Kauan, hashes e tratamento estão em assets/audio/v7/manifest.json; sete ambiências provisórias aguardam identificação.

## Menu 0.8.0

`menu-logo-v80.png`, `menu-panel-v80.png`, `menu-play-v80.png` e `menu-missions-v80.png` são peças independentes geradas pela ferramenta integrada de imagem a partir da referência de menu aprovada pelo usuário: logo de madeira NOITE DA HORDA, moldura de pedra violeta com cantos dourados, botão dourado vazio e pergaminho com selo de missão. O motor escreve os rótulos dos botões e os contadores; a tela completa não é uma imagem estática.

`menu-zombie-source.png` preserva a arte aprovada do personagem; os renderizadores em `tools/menu_face_renderer.cjs` e `tools/bake_menu_animation.cjs` produzem a base e os atlas faciais da prévia revisada. As poses, a paleta e as proporções foram mantidas. O runtime faz a respiração e o movimento contínuo do corpo por shader. `menu-zombie-animation.json` registra os 1.920 instantes do ciclo e os 607 recortes únicos.

## Correção de articulação 0.7.1

`assets/art/rig-zombie-v71.png` foi editado pela ferramenta de geração de imagens integrada a partir de `rig-zombie.png`, preservando a aparência do personagem. Só as regiões dos membros e da mão são usadas; cabeça, camisa, short e pés continuam vindo da arte original. O arquivo mantém transparência real. O prompt completo está em `assets/art/rig-zombie-v71-source.json`; as regiões alpha medidas estão em `assets/art/zombie-rig-v71.json`.

## Gameplay 0.8.3

- `assets/art/gameplay-ground-v83.png`: textura original gerada com ImageGen para o chão de pedra das referências aprovadas de gameplay. PNG original sem edição de pixels. O recorte AtlasTexture, a repetição e o alinhamento à superfície física são feitos no motor; proveniência e região em `gameplay-ground-v83-source.json`.
- O HUD e a pausa reutilizam as fontes, molduras, almas, retratos e artes existentes. Bandeira, pausa, confirmação e navegação usam desenho vetorial nativo; o ícone de Frenesi reutiliza a animação de corrida do zumbi.


## Versão 0.8.4
Nenhuma imagem ou folha de sprites nova. As três telas reutilizam os painéis, personagens e animações aprovados. As plataformas usam recortes do chão v0.8.3; moedas e veículos mantêm suas artes e recebem apenas geometria de programação.


## Atualização 0.8.9

- `assets/art/civil-azul-v089/`: seis folhas alinhadas e 66 quadros fornecidos pelo usuário em `Civil_Casaco_Azul_Pacote_Integracao(1).zip`. Pixels dos PNGs aprovados preservados; orientação, origem e tempos seguem o prompt do pacote. Referências, prévias e quadros individuais não são incluídos no APK.
- `assets/art/terrain-v089.png`: folha original gerada pela ferramenta integrada imagegen para pedra intacta, rachaduras, desmoronamento, margens de buracos e pontas de elevações, no estilo do chão v0.8.3. Recortes e animação são feitos pelo motor.
- `assets/audio/power-warning-v089.ogg`: sinal original sintetizado com senoides, ataque curto e decaimento, para os três segundos finais dos poderes.


## Experimentos 0.10.5

A máquina vazia de bronze, 16 objetos isolados e 24 ilustrações de missões foram criados com image_gen a partir das referências aprovadas para este projeto. Originais em `art-source/v0.10.5`, derivados e manifestos em `assets/art/experiment_v105`. Extração e redução mecânicas no Godot; água, bolhas, movimento e moedas usam desenho/shaders nativos. Paletas e nomes são referências de atmosfera de terror; NPCs e monstros seguem a identidade visual existente.


## Resultados 0.10.10

`assets/art/results_v110/souls.png`: folha original RGBA 1536×1024, criada com imagegen integrado para o fim de partida aprovado. Pixels preservados, seis regiões de atlas e ciclo de cinco poses, metadados em `manifest.json`. Nova arte usada nos resultados; personagens e NPCs da corrida preservados.

`assets/audio/results_v110/`: cinco PCM derivados apenas dos sons existentes. Fontes, hashes, duração e tratamento em `manifest.json`; reprodução em `sound.gd`. Recriação por `tools/prepare_v110_audio.py`. Referências e licenças originais permanecem em `assets/audio/`.
# Esgoto vivo — 0.10.37

Quatro folhas originais criadas com ImageGen integrado, sem sprites comerciais: sobreviventes na água (9 cels), pessoas e mutante correndo (12 cels), crista da enchente (8 cels) e obstáculos (4 elementos). Fontes e prompts: `tools/art_sources/v137/`. Preparação: `tools/prepare_v137_art.py`. Uso no jogo: `assets/art/v137/` e `scripts/sewer_art.gd`. Os PNGs antigos dos personagens permanecem intactos. Efeitos novos de correnteza e metal são síntese original em `tools/generate_v137_audio.py`.


## Evento do esgoto — 0.10.38

Oito originais feitos com ImageGen integrado: duas folhas de personagens com 16 poses sentadas/abaixando/embarcando cada, enchente com 16 cels, duas pessoas com oito cels de corrida cada, três sobreviventes com quatro poses cada, jet-ski com duas selas e bomba giratória com oito cels. PNGs e proveniência em `tools/art_sources/v138/`; atlas WebP e medições em `assets/art/v138/`. Preparação por `tools/prepare_v138_art.py`. As novas poses recebem os acessórios originais por pontos medidos de cabeça, pescoço e quadril. Os sprites antigos permanecem intactos.


## Jornadas aleatórias — 0.10.39

Quatro PNGs originais criados com ImageGen integrado: zumbi com 12 poses, esqueleto com 12 poses, onda monstruosa com 16 quadros e atlas com 12 quadros de fugitivos de jet-ski (agente, jovem e dupla). As cabeças e os 35 acessórios continuam vindo das artes originais aprovadas. Fontes e prompts completos em `tools/art_sources/v139/`; atlas e medidas em `assets/art/v139/`; preparação mecânica em `tools/prepare_v139_art.py`. A referência comercial de RE4 é apenas uma referência visual externa e não entra no aplicativo.

## Artes da 0.10.40

Novas sequências de pilotos e passageiros, poses de abaixar, rampa, espinho, pedestal de bomba, comporta, ocupantes em captura e jet ski civil foram criadas com o image_gen integrado. Fontes e todos os prompts, incluindo correção de variante, ficam em tools/art_sources/v140/. PROMPTS.json registra a proveniência. prepare_v140_art.py apenas extrai componentes reais, registra os quadris e prepara texturas; nenhuma parte é redesenhada por esse script. A enchente e os fugitivos originais foram preservados e seus quadros reextraídos com limites reais em assets/art/v140/, eliminando vazamentos de células. Os NPCs de fundo usam sequências completas já presentes no projeto. Nenhuma arte comercial de Resident Evil foi distribuída.


## Transição do esgoto — 0.10.44

Parede vertical e teto de pedra originais gerados para esta revisão: `assets/art/v144/shaft_wall.webp` e `shaft_lintel.webp`. Prompts completos, origem, recorte de desenho e hashes: `assets/art/v144/manifest.json`. A entrada reaproveita o arco já aprovado dos túneis; personagens e cosméticos não foram redesenhados.

## Avenida em Colapso · 0.11.27

Os dois atlas em `assets/art/avenida/` foram criados para esta versão a partir de duas pranchas originais geradas por IA e convertidas para WebP com transparência. Os recortes usados no jogo ficam em `scripts/avenue_incidents.gd` e `scripts/avenue_challenges.gd`.

- `fauna.webp` reúne quatro poses por criatura para o jacaré, o rato da rua e a coruja Maquinista.
- `ferrovia.webp` contém locomotiva, vagão, rampa, comporta, segmento de ponte e carro virado.
- Os figurinos da cantora, os civis, o Vigia, os veículos comuns, as caixas, as músicas e os sons reutilizam as artes e gravações do projeto. A cantora recebe tratamento de borda e posicionamento em tempo de execução.

## Na cola da horda · 0.11.28

Os três atlas novos de `assets/art/avenida/` usam arte original gerada por IA para esta atualização. Os arquivos WebP preservam a transparência. Os recortes estão em `scripts/avenue_incidents.gd`.

- `disparada.webp` contém oito poses de corrida dos ratos e quatro da mordida do crocodilo.
- `espumas.webp` contém seis quadros da onda e seis da corrente circular.
- `carga28.webp` reúne a fachada, a caixa frontal, a arcada, a lâmina de água, a rampa e a boia.
- A arte da locomotiva e dos vagões vem de `ferrovia.webp`. Os carros, a roda da caminhonete, a música e os efeitos sonoros pertencem ao projeto.

## Quem atendeu ao chamado · 0.11.31

Os seis atlas e recortes WebP em `assets/art/avenida/` foram criados por IA para a sequência da estação, com os personagens e cenários originais do jogo como referências.

- `coro` tem seis poses do Zumbi e do Esqueleto. `encontro` tem oito poses de Lia e do Vigia e a engrenagem que atravessa a estação.
- `recruta` tem oito poses de um motorista, da forma humana ao zumbi de óculos.
- `memoria` contém o interior da torre, o sino, o cemitério e as mãos. O sino e os braços têm pivôs independentes na cena.
- `lembrancas` reúne o caixão e a feira. `vulto` contém a silhueta do final com canal alfa.

A música de `assets/audio/avenida/chamado.bin` é uma composição instrumental original sintetizada para o epílogo. O arquivo é Ogg Vorbis estéreo a 44,1 kHz. A mixagem inclui chuva, percussão, buzina, chiado, notas do apito e o pato, além de efeitos que já fazem parte do projeto em `bone_spring`, `cemiterio`, `torre`, `v167` e `v169`. A voz no alto-falante é representada por som de rádio e legendas. Os diálogos não têm dublagem.

A faixa, os sprites anteriores e a interface seguem a configuração de áudio e a composição da campanha. A prévia em vídeo é independente dos arquivos do jogo.

## A estação e a garagem · 0.11.33

Treze novas artes WebP em `assets/art/avenida/`, criadas com IA para esta montagem a partir dos personagens e cenários originais do projeto.

- `cena-atores`, `cena-vigia`, `cena-passos`, `cena-mudanca` e `cena-ponte` reúnem quarenta desenhos de corpo inteiro, incluindo oito posições da caminhada e oito estágios da transformação.
- `cena-praca` e `cena-garagem` são os fundos da rua e do estacionamento.
- `cena-confronto`, `cena-eco`, `cena-flagra`, `cena-transito`, `cena-batidas` e `cena-toque` contêm dois planos cada. A cena do caixão usa a arte original de `lembrancas`.
- A nova mixagem de `chamado.bin` acrescenta sons sintetizados de passos na água, chaveiro, suspensório, impactos, trânsito e ressonâncias à trilha original. O arquivo continua em Ogg Vorbis estéreo a 44,1 kHz.

## O suspensório e o cemitério · 0.11.34

As duas folhas transparentes em `assets/art/avenida/` foram geradas com IA a partir da arte dos personagens do jogo.

- `cena-captura.webp` contém quatro poses da dupla. No último quadro, o Zumbi mantém o apoio dos pés do terceiro enquanto o civil perde o equilíbrio.
- `cena-maos.webp` separa os dois braços do fundo do cemitério. O cenário e a terra em primeiro plano continuam usando `memoria.webp`.
- O tratamento da borda de `cena-passos.webp` é feito no carregamento, antes de gerar os mipmaps.

## A cidade em movimento · 0.11.53

Seis folhas originais de sprites em WebP, preparadas para esta atualização com geração de imagem. Os recortes e as poses estão em `scripts/torre_figuracao.gd`. Os arquivos ficam em `assets/art/avenida` e são lidos diretamente pelo jogo.

| Arquivo | Conteúdo |
| --- | --- |
| badalada-aeronautas.webp | Nove elementos de voo e abdução |
| badalada-multidao.webp | Três pessoas em ciclos de seis poses |
| badalada-feras.webp | Cão, réptil e aranha mecânica em quatro poses cada |
| badalada-vigias.webp | Quatro janelas, quatro assombrações e quatro objetos |
| badalada-garagens.webp | Seis veículos com pontos de luz e eixos próprios |
| badalada-titas.webp | Três criaturas grandes com quatro quadros cada |

As asas, os ciclos de corrida e os movimentos das feras usam desenhos por pose. A programação controla as trajetórias, as sombras, as hélices, as luzes, os efeitos de fliperama e a passagem da caixa pelos portais.
