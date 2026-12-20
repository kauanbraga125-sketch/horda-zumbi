extends "res://scripts/torre_panorama.gd"
## Aparições de fundo da fase 4. Nenhum efeito altera a corrida ou consome o gerador de obstáculos.
const FOLHAS=["espectros","criaturas","hotel","laboratorio","jogos","porto","atores"]
const REGIOES=[
	Rect2(44,8,303,390),Rect2(500,4,278,396),Rect2(846,81,394,247),
	Rect2(81,408,245,415),Rect2(472,419,276,404),Rect2(897,407,246,419),
	Rect2(56,829,321,406),Rect2(426,872,368,333),Rect2(816,929,415,296),
	Rect2(49,10,337,401),Rect2(428,17,381,396),Rect2(914,5,219,407),
	Rect2(10,425,379,403),Rect2(464,431,345,396),Rect2(829,426,421,404),
	Rect2(27,858,355,358),Rect2(400,913,430,232),Rect2(851,858,384,327),
	Rect2(106,6,211,406),Rect2(427,57,400,339),Rect2(911,10,292,405),
	Rect2(43,431,345,398),Rect2(453,440,319,382),Rect2(841,425,408,406),
	Rect2(3,954,407,221),Rect2(445,887,370,343),Rect2(852,881,402,327),
	Rect2(11,8,383,389),Rect2(444,0,369,395),Rect2(846,7,396,388),
	Rect2(8,436,368,368),Rect2(426,419,394,380),Rect2(848,423,402,375),
	Rect2(3,855,411,324),Rect2(420,852,409,375),Rect2(831,846,422,381),
	Rect2(3,25,400,376),Rect2(461,11,333,392),Rect2(853,2,399,403),
	Rect2(3,437,412,369),Rect2(429,417,399,403),Rect2(896,421,297,398),
	Rect2(56,844,310,397),Rect2(414,872,410,370),Rect2(836,837,414,407),
	Rect2(24,27,379,357),Rect2(429,98,390,278),Rect2(844,6,408,369),
	Rect2(6,450,407,321),Rect2(430,434,406,327),Rect2(893,406,318,375),
	Rect2(11,823,398,368),Rect2(418,818,411,395),Rect2(814,940,435,251),
	Rect2(30,12,356,374),Rect2(487,3,254,385),Rect2(866,4,336,382),
	Rect2(47,405,326,404),Rect2(471,399,287,410),Rect2(849,399,373,411),
	Rect2(8,819,394,427),Rect2(430,820,355,426),Rect2(849,817,359,429)
]

# Uma visita por ponto. Cada ficha contém índice da figura, plano de profundidade e altura.
# O roteiro percorre todos os personagens antes de qualquer reprise no mesmo setor.
enum Ator { FANTASMA, PORTEIRO, BESOURO, ORACULO, MERGULHADOR, DAMA, USINA, PROJETOR, BARQUEIRO,
	PIPOCA, FLIPERAMA, FAROLEIRO, DIRIGIVEL, GATO, MARIPOSA, POLVO, ENGUIA, SUBMARINO,
	MOTEL, BUEIRO, QUARTO, TELEFONE, ACAMPAMENTO, VARANDA, CARRO, FITA, CAMA,
	TOMATE, PLANTA, GELATINA, MOSCA, CEREBRO, CABINES, DISCO, OVO, GORILA,
	ESCRITA, NEVOA, MASCOTE, PORTAIS, FOGUEIRA, GARRA, OLHO, TERMINAL, TESOURO,
	TUBARAO, BARRIS, NAVIO, ABISMO, LAGO, FAROL, VELEIRO, CICLONE, JACARE,
	CONDE, LENHADOR, GEMEAS, PALHACO, INVISIVEL, LOBO, ENFERMEIRA, ROBO, MEDICO, INVASAO }

## Cada par de voltas tem duas ruas fixas por setor. Os índices não rodam.
## [objeto, planta de profundidade, altura]. Objetos de uma mesma fachada
## são compostos em uma só passagem, a partir de um único apoio no mapa.
const AGENDA=[
	[[19,1,211],[18,1,172],[1,1,84],[22,1,77],[24,2,92],[14,3,115],[23,1,111],[54,0,82],
	 [20,1,145],[56,1,80],[21,2,102],[9,1,127],[26,0,121],[5,3,134],[25,2,115],[12,3,118]],
	[[28,1,175],[30,2,134],[32,1,164],[2,3,84],[35,0,278],[29,1,108],[57,2,127],[27,1,105],
	 [33,3,110],[58,1,119],[6,0,256],[7,3,121],[34,1,128],[59,2,160],[0,1,175],[31,0,163]],
	[[36,2,104],[37,0,144],[60,1,129],[39,1,152],[10,3,135],[38,0,161],[40,1,134],[42,3,97],
	 [41,1,160],[13,2,133],[62,0,124],[43,1,115],[3,0,151],[61,2,131],[44,1,116],[63,3,90]]
]
const PLANOS=[.312,.404,.506,.345]
const ALTURA=[107.,87.,65.,245.]
const LUZ_CENA=[Color("dbd5fa"),Color("f5d1c1"),Color("d4d4fc")]
const GRUPOS={22:55,50:11}
const VIZINHOS={1:18,56:20}

static func roteiro(tipo:int,volta:int,indice:int)->Array:
	return AGENDA[tipo][indice+8*posmod(volta-1,2)]

static func origem_lugar(tipo:int,volta:int,indice:int,tamanho:float)->float:
	var id:int=roteiro(tipo,volta,indice)[0]
	var j:=indice-1 if VIZINHOS.has(id) else indice
	return tamanho*(j+.315)/8.

func rua_assombrada(area:Rect2,r,d:float,pe:float,tipo:int)->void:
	var inicio:float=r.inicio
	var entrada:float=r.entrada
	var volta:int=r.volta
	if tipo!=r.trecho():
		inicio=r.saida
		entrada=inicio+HordeRun.tunnel_spacing(int(r.setores[r.setor].number)+1)
		if tipo==0:volta+=1
	var local:=d-inicio
	var tamanho:=entrada-inicio
	bairro_livre(area,local,tamanho,pe,tipo,volta,d)

func bairro_livre(area:Rect2,local:float,tamanho:float,pe:float,tipo:int,volta:int,d:float)->void:
	panorama(area,tipo,local,tamanho,volta)
	if tipo==0:
		bando(area,pe,local)
		cortejo(area,marca(local,tamanho),pe-113.,volta-1)
		var segunda:=posmod(volta,2)==0
		var indice:=1 if segunda else 2
		var bx:=projetar(tamanho*(indice+.315)/8.,local,RITMO_PONTE)
		if bx>area.position.x-1060. and bx<area.end.x+1060.:
			viaduto(Vector2(bx,pe-109.),segunda)
		patio_lateral(area,local,tamanho,volta)
	for plano in [0,3,1,2]:
		if tipo==0 and plano==2:
			avenida(area,local,PLANOS[2])
			evacuacao(area,marca(local,tamanho),MEIO_FIO-4.,volta)
		for j in 8:
			var ficha:=roteiro(tipo,volta,j)
			if int(ficha[1])!=plano:continue
			var id:=int(ficha[0])
			if VIZINHOS.has(id):continue
			var x:=projetar(origem_lugar(tipo,volta,j,tamanho),local,PLANOS[plano])
			var limite:=742. if id==Ator.CARRO else 537.
			if x<area.position.x-limite or x>area.end.x+limite:continue
			var raiz:=Vector2(x,pe-float(ALTURA[plano]))
			var luz_local:Color=LUZ_CENA[tipo]*[Color("d7d4e5"),Color("ece8fa"),Color("fbf4fc"),Color("dfd9f4")][plano]
			if plano==3:
				voar(id,raiz,ficha[2],luz_local)
			elif tipo==0:
				quarteirao(raiz,id,ficha[2],luz_local)
			else:
				bancada(raiz,id,ficha[2],tipo,luz_local)
	if tipo==0:desfile(area,marca(local,tamanho),PISTA,volta)
	faixa_servico(area,local,tamanho,pe,tipo)
	tempo_externo(area,d,pe,tipo)

func lampada_local(p:Vector2,h:float,cor:Color)->void:
	peca("usina",LAMPIAO,p,h,0.,false,Color("c3acbc"),Vector2(.5,1.))
	var q:=p-Vector2(0,h*.814)
	luz(q,h*.39,cor,.42+.09*cos(3.*rel))
	estrela(q,h*.101,cor,.8)
	luz(p,h*.38,cor,.21,.12)

# Os pontos móveis são definidos em pixels do próprio desenho antes da
# projeção. Uma troca de tamanho mantém os olhos, as luzes e a saída do cano.
static func no_muro(uv:Rect2,p:Vector2,h:float,x:float,y:float)->Vector2:
	return p+Vector2(x-uv.get_center().x,y-uv.end.y)*(h/uv.size.y)

func galeria_pluvial(p:Vector2,h:float)->void:
	var tom:=Color("c4badd")
	var t:=rel
	var r:=h/DRENO.size.y
	var base:=p-Vector2(0,10.)
	var w:=r*DRENO.size.x
	# A arcada, a reentrância e as pedras do talude são uma única peça.
	sombra_piso(base,w*.89)
	# A única água do Pátio é o escorrimento na depressão do dreno.
	luz(base+Vector2(0,5.),136.,Color("244570"),.89,.091)
	luz(base+Vector2(20.,6.),83.,Color("268398"),.50,.09)
	margem_refletida("galeria",DRENO,base,h,12.,tom)
	peca("galeria",DRENO,base,h,0.,false,tom,Vector2(.5,1))
	for x in [541.,1560.]:
		var foco:=no_muro(DRENO,base,h,x,117.)
		luz(foco,48.,MEL,.29+.05*sin(5.*t+x))
		luz(Vector2(foco.x,base.y),28.,MEL,.25,.18)
	# Pingo de escoamento e pequenas ondas de superfície sobre a junção.
	var cano:=no_muro(DRENO,base,h,640.,610.)
	for k in 7:
		var u:=fposmod(t*1.63+.143*k,1.)
		var gotejo:=cano+Vector2(1.2*sin(2.*k)+4.2*u,(base.y-cano.y)*u*u)
		linha(gotejo,gotejo+Vector2(.13,2.+4.*u),Color(AZUL,.23+.18*u),1.07)
	var agua:=Vector2(cano.x+3.,base.y)
	brilho_rio(agua,31.,13.,AZUL,4.)
	# A abertura entre os dois ferros avariados fica livre para o olhar.
	var encarar:=1.-smoothstep(.87,.995,sin(3.76*t-1.1))
	for lado in [-1,1]:
		var olho:=no_muro(DRENO,base,h,1077.+16.*lado,565.)
		olho.x+=sin(2.6*t)*.84
		luz(olho,7.,Color("ff9022"),.64*encarar,.67)
		linha(olho-Vector2(2.1,-encarar*.93*lado),olho+Vector2(2.1,-encarar*.93*lado),Color(MEL,.97*encarar),1.8)
		disco(olho,.8,Color(NEVE,encarar))
	# Fio preso à barra exterior. O barquinho, solto, flutua em primeiro plano.
	var no:=no_muro(DRENO,base,h,1169.,642.)
	var vento:=sin(t*1.37+.47)
	var fim:=no+Vector2((116.+49.*vento)*r,(-369.+15.*cos(t*2.5)+14.*vento)*r)
	var cordao:=PackedVector2Array()
	for k in 20:
		var u:=k/19.
		cordao.append(no.lerp(fim,u)+Vector2(9.*sin(PI*u)*sin(4.*u-2.*t),0.))
	c.draw_polyline(cordao,Color("291633",.91),2.25,true)
	c.draw_polyline(cordao,Color("ecd1bd",.8),1.01,true)
	luz(fim-Vector2(0,19.),36.,Color("c20532"),.21)
	peca("ribanceira",BEXIGA,fim,151.*r,vento*.14,false,Color("ffe2f2"),Vector2(.5,1.))
	var barco:=base+Vector2((99.+42.*sin(t*.97-.1))*r,6.5+1.1*sin(t*4.3))
	luz(barco,24.,BREU,.85,.16)
	margem_refletida("ribanceira",BARQUINHO,barco,58.*r,11.,tom)
	peca("ribanceira",BARQUINHO,barco,58.*r,.055*cos(t*4.3),false,Color("d6d1ed"),Vector2(.5,1.))
	brilho_rio(barco,46.,8.,AZUL,1.)
	# Os juncos recobrem a borda das pedras junto à água.
	for lado in [-1,1]:
		var q:=base+Vector2(w*.437*lado,1.)
		pedras(JUNCO if lado==1 else MOITA,q,36.,Color("a9a2ca"),lado==1)
		sombra_piso(q,49.)
	pedras(AMARRA,base+Vector2(-w*.283,4.),30.,Color("9288b1"))
	brilho_rio(base,79.,12.,Color("7a9fc1"),3.)

# A linha é contínua de uma gare à outra. Só se recorta a região coberta pelas portas.
const BOCA=Rect2(76,3,984,1215)
const ALTURA_TREM=86.
const VAO_FERREO=434.
const RITMO_PONTE=.303
const RODAS_TREM=[835.,899.,962.]

static func frente_trem(x:float,volta:bool)->float:
	return 140.+(CENTRO_MAPA-x)*(2.02 if volta else 2.08)

static func janela_trem(frente:float)->Rect2:
	var escala:=ALTURA_TREM/COMBOIO.size.y
	var fim:=clampf(COMBOIO.end.x+(VAO_FERREO+6.-frente)/escala,COMBOIO.position.x,COMBOIO.end.x)
	var ini:=clampf(COMBOIO.end.x-(VAO_FERREO+6.+frente)/escala,COMBOIO.position.x,fim)
	return Rect2(ini,COMBOIO.position.y,fim-ini,COMBOIO.size.y)

func expresso(trilho:Vector2,volta:bool)->void:
	var frente:=frente_trem(trilho.x,volta)
	var rec:=janela_trem(frente)
	if rec.size.x<.1:return
	var s:=ALTURA_TREM/COMBOIO.size.y
	# Coordenadas locais, x crescente no sentido da marcha em ambas as voltas.
	var k:=ALTURA_TREM/143.6
	var esq:=frente-COMBOIO.size.x*s
	c.draw_set_transform(trilho,0.,Vector2.ONE)
	var x:=frente-(COMBOIO.end.x-rec.position.x)*s
	c.draw_texture_rect_region(tex.ribanceira,Rect2(x,-ALTURA_TREM,rec.size.x*s,ALTURA_TREM),rec,Color("d5cddd"))
	# Mesma fase de giro nos três eixos ligados pela biela.
	var fase:=frente/(25.4*k)
	var manivela:=Vector2.from_angle(fase)*12.7*k
	if esq+993.*k>-VAO_FERREO and esq+827.*k<VAO_FERREO:
		linha(Vector2(esq+827.*k,-26.*k),Vector2(esq+993.*k,-31.*k),Color("291d25"),4.)
	for eixo in RODAS_TREM:
		var eixo_roda:=Vector2(esq+eixo*k,-27.*k)
		if absf(eixo_roda.x)>VAO_FERREO+13.:continue
		for j in 4:
			var raio:=Vector2.from_angle(fase+PI*.25*j)*20.*k
			linha(eixo_roda-raio,eixo_roda+raio,Color("ad8466",.68),1.)
		disco(eixo_roda+manivela,2.,Color("dac1a2"))
	var a:=Vector2(esq+RODAS_TREM[0]*k,-27.*k)+manivela
	var b:=a+Vector2((RODAS_TREM[2]-RODAS_TREM[0])*k,0.)
	if b.x>-VAO_FERREO and a.x<VAO_FERREO:
		linha(a,b,Color("371e23"),3.4)
		linha(a,b,Color("d8b592"),1.32)
		linha(b,Vector2(esq+1009.*k,-27.*k),Color("d9b991"),2.)
	for fanal in [77.,138.,179.,220.,261.,298.,418.,481.,520.,560.,600.,639.,758.,784.]:
		var q:=Vector2(esq+fanal*k,-76.*k)
		if absf(q.x)<VAO_FERREO:luz(q,13.,MEL,.24+.11*sin(rel*6.+fanal))
	var cume:=Vector2(esq+1021.*k,-ALTURA_TREM+3.)
	# A fumaça continua subindo depois de a chaminé entrar no túnel.
	for j in 23:
		var u:=fposmod(rel*.81+j/23.,1.)
		var fumo:=cume+Vector2(-u*190.,-u*(74.+13.*sin(11.*u+rel*2.7)))
		if absf(fumo.x)>VAO_FERREO+11.:continue
		luz(fumo,9.+27.*u,Color("bbb7d5"),.44*(1.-u),.82)
	var foco:=Vector2(esq+1054.*k,-104.*k)
	if absf(foco.x)<VAO_FERREO+1.:
		var alcance:=minf(138.,VAO_FERREO+11.-foco.x)
		feixe(foco,.136,alcance,MEL,alcance*.18,.39)
		estrela(foco,15.,MEL,.9)
	c.draw_set_transform(Vector2.ZERO)
	passageiros(trilho,esq,frente,volta,VAO_FERREO)

const ESTACAO=Rect2(0,0,1774,852)
const USINA_FERREA=Rect2(0,0,1730,895)
const ARCOS=Rect2(0,0,2172,719)
const ALTURA_VIA=96.

# A tangente do trilho, o soleiro e a fachada compartilham a mesma cota.
# A parte frontal do vão cobre a primeira e a última roda durante a passagem.
func terminal(trilho:Vector2,direita:bool,fabrica:bool,frente:bool)->void:
	var lado:=1. if direita else -1.
	var porta:=1373. if fabrica else 1356.
	var piso:=651. if fabrica else 586.
	var uv:=USINA_FERREA if fabrica else ESTACAO
	var k:=ALTURA_VIA/(uv.end.y-piso)
	var q:=trilho+Vector2(lado*VAO_FERREO,0.)
	var tom:=Color("8983b0") if fabrica else Color("9185a9")
	var origem:=q+Vector2(lado*porta,-piso)*k
	var imagem:Texture2D=tex.usinaferrea if fabrica else tex.estacao
	if not frente:
		sombra_piso(q+Vector2(lado*165.,ALTURA_VIA),389.)
		# Escuridão da gare por trás das janelas e das rodas.
		c.draw_rect(Rect2(q.x-(61. if direita else 5.),q.y-68.,66.,70.),Color("0a0716"))
		if fabrica:
			for x in [326.,530.,720.]:
				vapor(origem+Vector2(-lado*x,16.)*k,13,.37,109.,Color("8684a1"))
	else:
		uv.size.x=porta+2.
	c.draw_set_transform(origem,0.,Vector2(-lado,1.))
	c.draw_texture_rect_region(imagem,Rect2(Vector2.ZERO,uv.size*k),uv,tom)
	c.draw_set_transform(Vector2.ZERO)
	if not frente:return
	luz(q+Vector2(-lado*2.,-42.),31.,BREU,.75,2.3)
	if fabrica:
		var a:=origem+Vector2(-lado*983.,28.)*k
		var b:=origem+Vector2(-lado*1229.,44.)*k
		descarga(a,b,rel+.2,AZUL,.59)
		luz(origem+Vector2(-lado*1077.,486.)*k,30.,MEL,.31+.25*sin(6.*rel))
		estrela(origem+Vector2(-lado*1670.,530.)*k,10.,MUSGO,.9)
	else:
		var relogio:=origem+Vector2(-lado*469.,270.)*k
		luz(relogio,35.,MEL,.32)
		linha(relogio,relogio+Vector2.from_angle(rel*.69)*14.,Color("4a191a"),.84)
		estrela(origem+Vector2(-lado*1300.,460.)*k,10.,RUBI,.76+.2*sin(rel*3.))
	pedras(MOITA,q+Vector2(lado*21.,ALTURA_VIA+3.),21.,Color("656289"),direita)

func viaduto(p:Vector2,noite:bool)->void:
	var trilho:=p-Vector2(0.,ALTURA_VIA)
	terminal(trilho,false,noite,false)
	terminal(trilho,true,not noite,false)
	var x:=trilho.x-VAO_FERREO
	c.draw_rect(Rect2(x,trilho.y-1.,2.*VAO_FERREO,4.),Color("181329"))
	expresso(trilho,noite)
	# O parapeito de ferro está à frente dos rodados.
	for j in 2:
		var topo:=Vector2(x+j*VAO_FERREO,trilho.y-11.)
		var tam:=Vector2(VAO_FERREO+.34,ALTURA_VIA+11.)
		c.draw_texture_rect_region(tex.arcos,Rect2(topo,tam),ARCOS,Color("9f97bf"))
		for i in 4:
			var sapata:=topo+Vector2((i+.04)*VAO_FERREO*.25,tam.y)
			sombra_piso(sapata,46.)
			luz(sapata-Vector2(0,46.),21.,MEL,.37+.1*sin(4.*rel+i))
	terminal(trilho,false,noite,true)
	terminal(trilho,true,not noite,true)


const CABANA=Rect2(0,0,1942,790)
const ALTURA_BOSQUE=345.
const ALTURA_VIGIA=82.
const MARCHA=[
	Rect2(31,4,413,432),Rect2(516,9,324,427),Rect2(1008,5,228,431),Rect2(1451,0,234,436),
	Rect2(25,450,416,434),Rect2(526,450,328,434),Rect2(988,447,281,437),Rect2(1423,447,301,437)
]
const EIXO_MARCHA=[215.,678.,1113.,1549.,213.,665.,1101.,1543.]
const LAMPIAO_MAO=[
	Vector2(89,317),Vector2(564,327),Vector2(1056,324),Vector2(1514,319),
	Vector2(358,721),Vector2(803,723),Vector2(1219,716),Vector2(1671,695)
]
const CORRIDA=[
	Rect2(0,3,437,334),Rect2(471,7,260,359),Rect2(782,1,239,365),
	Rect2(1040,3,483,319),Rect2(1543,10,208,356),Rect2(1836,3,222,363),
	Rect2(0,383,445,346),Rect2(466,390,269,368),Rect2(766,383,247,375),
	Rect2(1020,384,498,316),Rect2(1535,395,230,365),Rect2(1823,386,236,375)
]
const EIXO_CORRIDA=[213.,585.,888.,1270.,1632.,1921.,211.,579.,870.,1246.,1638.,1912.]
const PASSADAS=[.90,.99,1.,.86,.98,1.]
const RAIO_CLAREIRA=349.

# O deslocamento de cada passada determina a pose. Ao pausar a corrida
# nenhum dos três personagens continua andando sobre o mesmo pedaço de chão.
static func pos_bosque(avanco:float,quem:int)->float:
	if quem==0:return .84*avanco-68.-37.*(1.-smoothstep(-263.,-61.,avanco))
	if quem==1:return 1.21*avanco+120.
	return 1.134*avanco+39.

static func indice_passo(x:float,quem:int)->int:
	if quem==0:return posmod(floori((x+390.)*8./91.),8)
	return posmod(floori((x+387.)*6./(105. if quem==1 else 111.)),6)

func perseguicao(p:Vector2,quem:int)->void:
	var x:=pos_bosque(CENTRO_MAPA-p.x,quem)
	var alpha:=1.-smoothstep(RAIO_CLAREIRA-47.,RAIO_CLAREIRA+9.,absf(x))
	if alpha<=0.:return
	var f:=indice_passo(x,quem)
	var pe:=Vector2(p.x+x,TRILHA_BOSQUE+(3. if quem==1 else 0.))
	if quem==0:
		var r:Rect2=MARCHA[f]
		var a:=ALTURA_VIGIA*r.size.y/435.
		var ancora:=Vector2((EIXO_MARCHA[f]-r.position.x)/r.size.x,1.)
		sombra_piso(pe,64.,alpha)
		peca("perseguidor",r,pe,a,0.,false,Color("fff1fa",alpha),ancora)
		var foco:Vector2=pe+(LAMPIAO_MAO[f]-Vector2(EIXO_MARCHA[f],r.end.y))*a/r.size.y
		estrela(foco,9.,MEL,alpha)
		luz(foco,33.,Color("ff9931"),.53*alpha)
		feixe(foco,PI*.5+.21*sin(TAU*x/91.),pe.y-foco.y+9.,MEL,21.,.41*alpha)
		luz(Vector2(foco.x,pe.y),22.,MEL,.52*alpha,.178)
	else:
		var j:=f+(6 if quem==2 else 0)
		var r:Rect2=CORRIDA[j]
		var tam:=67. if quem==1 else 72.
		var a:float=tam*PASSADAS[f]
		var altura:=tam-a
		var ancora:=Vector2((EIXO_CORRIDA[j]-r.position.x)/r.size.x,1.)
		sombra_piso(pe,47.,alpha*(1.-altura*.034))
		peca("fugitivos",r,pe-Vector2(0,altura),a,0.,false,Color("f6e2fa",alpha),ancora)
		# Há duas aterrissagens por ciclo. A poeira fica no lugar da passada.
		for i in 5:
			var u:=fposmod((x+387.)*2./(105. if quem==1 else 111.)-.35+i*.073,1.)
			var q:=pe-Vector2(53.*u+4.*i,2.+13.*u*sin(i*1.74+.9))
			luz(q,4.+u*5.,Color("dfb78c"),alpha*(1.-u)*.27,.58)

func acampamento(p:Vector2,h:float,cor:Color)->void:
	var base:=Vector2(p.x,TRILHA_BOSQUE-8.)
	sombra_piso(base,524.)
	peca("clareira",CABANA,base,ALTURA_BOSQUE,0.,false,Color("9086ae"),Vector2(.5,1))
	var ch:=no_muro(CABANA,base,ALTURA_BOSQUE,1202.,141.)
	vapor(ch,15,.38,82.,Color("877fa5"))
	for x in [694.,1244.]:
		var janela:=no_muro(CABANA,base,ALTURA_BOSQUE,x,533.)
		luz(janela,54.,MEL,.26+.055*sin(5.*rel+x))
	var fogo:=no_muro(CABANA,base,ALTURA_BOSQUE,1074.,505.)
	luz(fogo,40.,MEL,.35+.10*cos(8.*rel))
	estrela(fogo,10.,MEL,.78)
	luz(Vector2(fogo.x,base.y),62.,MEL,.21,.19)
	presenca(Ator.ACAMPAMENTO,base+Vector2(-274.,4.),h,cor,base.y+6.)
	for quem in [0,2,1]:perseguicao(p,quem)
	# A trilha segue entre dois grupos de árvores. Os troncos ocultam
	# entradas e saídas em momentos distintos, sem cortar a silhueta.
	for lado in [-1,1]:
		var arvore:=p+Vector2(369.*lado,7.)
		estrutura(8,arvore,204. if lado==1 else 174.,Color("625f8b"),lado==1)
		pedras(MOITA,arvore,39.,Color("9587b2"),lado==-1)
		pedras(JUNCO,arvore-Vector2(68.*lado,3.),22.,Color("978eac"),lado==1)


# Mesma escala nos dois eixos. Os pneus tocam o piso em y=983.
const OFICINA=Rect2(8,4,1571,534)
const CUPE=Rect2(8,580,1571,403)
const ALTURA_POSTO=263.
const EIXOS=[Vector2(292,879),Vector2(1192,879)]
const RAIO_PNEU=104.

static func percurso_cupe(x:float)->float:
	# Acelera ao passar pela baia de serviço, uma vez por visita.
	var dx:=x-CENTRO_MAPA
	return dx*.26+42.*tanh(dx/170.)+45.

func calota(centro:Vector2,uv:Vector2,escala:float,giro:float)->void:
	# O cromado gira em torno do cubo. A banda inferior permanece sobre o
	# asfalto. O reflexo superior acompanha a fonte de luz, sem girar.
	var pontos:=PackedVector2Array()
	var mapa:=PackedVector2Array()
	for j in 20:
		var a:=TAU*j/20.
		pontos.append(centro+Vector2.from_angle(a)*61.*escala)
		mapa.append((uv+Vector2.from_angle(a-giro)*61.)/tex.garagem.get_size())
	c.draw_colored_polygon(pontos,Color("d2ccdf"),mapa,tex.garagem)
	for i in 5:
		var raio:=Vector2.from_angle(giro+TAU*i/5.)*escala
		linha(centro+raio*21.,centro+raio*55.,Color("bfbeda",.73),1.18)
	arco(centro,57.*escala,-2.5,-1.47,Color("e7e6ff",.72),1.11)

func posto(p:Vector2,h:float)->void:
	var base:=Vector2(p.x,MEIO_FIO+1.)
	var tam:=ALTURA_POSTO
	sombra_piso(base,679.)
	peca("garagem",OFICINA,base,tam,0.,false,Color("a699b7"),Vector2(.5,1.))
	sombras_oficina(base,tam)
	var pulso:=.75+.25*sin(3.17*rel)
	if sin(5.32*rel)>.81 and sin(39.*rel)>.2:pulso*=.29
	for x in [179.,1427.]:
		var bomba:=no_muro(OFICINA,base,tam,x,302.)
		luz(bomba,40.,MEL,.28+.23*pulso)
		estrela(bomba,9.,MEL,.66)
		sombra_piso(Vector2(bomba.x,base.y),54.)
	for x in [488.,1064.]:
		var teto:=no_muro(OFICINA,base,tam,x,230.)
		feixe(teto,PI/2.,base.y-teto.y+13.,MEL,55.,.16*pulso)
		luz(teto,29.,MEL,.42*pulso)
	var emblema:=no_muro(OFICINA,base,tam,800.,105.)
	luz(emblema,57.,Color("ff511d"),.42*pulso)
	for lado in [-1,1]:
		var neon:=no_muro(OFICINA,base,tam,800.+lado*450.,145.)
		luz(neon,202.,Color("fd1942"),.49*pulso,.084)
		pedras(MOITA,base+Vector2(373.*lado,0.),28.,Color("796e87"),lado==1)
	# A distância percorrida dá a rotação das calotas. A referência
	# horizontal é a oficina, no mesmo plano da textura do asfalto.
	var rota:=percurso_cupe(p.x)
	var lugar:=Vector2(p.x+rota,PISTA)
	var esc:=h/CUPE.size.y
	var giro:=rota/(RAIO_PNEU*esc)
	var luz_frente:=no_muro(CUPE,lugar,h,53.,773.)
	var lanterna:=no_muro(CUPE,lugar,h,1541.,796.)
	var farol:=.86+.12*sin(4.76*rel)
	feixe(luz_frente,PI-.185,204.,MEL,35.,.52*farol)
	luz(luz_frente+Vector2(-166.,PISTA-luz_frente.y),104.,MEL,.37*farol,.052)
	luz(lanterna+Vector2(33.,0),66.,RUBI,.49,.073)
	var cano:=no_muro(CUPE,lugar,h,1555.,907.)
	for j in 15:
		var u:=fposmod(rel*1.63+j/15.,1.)
		var q:=cano+Vector2(114.*u,5.*sin(5.*u+rel*9.)-26.*u*u)
		luz(q,4.+19.*u,Color("b3a5bf"),.38*(1.-u),.77)
	sombra_piso(lugar,310.)
	peca("garagem",CUPE,lugar,h,0.,false,Color("e6cfe2"),Vector2(.5,1.))
	for eixo in EIXOS:
		var roda:=no_muro(CUPE,lugar,h,eixo.x,eixo.y)
		calota(roda,eixo,esc,giro)
		sombra_piso(Vector2(roda.x,PISTA+.5),49.)
	estrela(luz_frente,19.,MEL,farol)
	estrela(lanterna,13.,Color("ff1034"),.86)
	luz(lanterna+Vector2(12.,PISTA-lanterna.y),56.,RUBI,.37,.088)


const CAPELA=Rect2(0,0,1728,884)
const ALTURA_CAPELA=319.
const FORMAS=[
	Rect2(39,112,414,349),Rect2(511,51,447,412),Rect2(1068,4,408,463),
	Rect2(3,506,443,511),Rect2(415,537,520,485),Rect2(934,560,602,352)]
const OLHOS=[
	[Vector2(158,183)],[Vector2(662,109)],[Vector2(1197,68),Vector2(1221,61)],
	[Vector2(190,566),Vector2(218,558)],[Vector2(632,647)],[Vector2(1226,749),Vector2(1259,749)]]
const MUDANCAS=[-226.,-148.,-72.,4.,81.]
static func forma_conde(dist:float)->int:
	var i:=0
	while i<MUDANCAS.size() and dist>=MUDANCAS[i]:i+=1
	return i

func conde(pos:Vector2,id:int,tam:float,op:float,angulo:float)->void:
	var uv:Rect2=FORMAS[id]
	var s:=tam/uv.size.y
	var pivo:=Vector2(uv.get_center().x,uv.end.y)
	c.draw_set_transform(pos,angulo)
	if id==3 or id==4:
		# Os dois recortes dividem uma faixa vazia entre a capa e a asa.
		var a:=uv
		var b:=uv
		a.end.y=765.
		b.position.y=765.
		b.size.y=uv.end.y-765.
		if id==3:a.end.x=414.
		else:
			b.position.x=450.
			b.size.x=uv.end.x-450.
		for rec in [a,b]:
			c.draw_texture_rect_region(tex.metamorfose,Rect2((rec.position-pivo)*s,rec.size*s),rec,Color("d5bddb",op))
	else:
		c.draw_texture_rect_region(tex.metamorfose,Rect2((uv.position-pivo)*s,uv.size*s),uv,Color("d5bddb",op))
	for olho in OLHOS[id]:
		var foco:Vector2=(olho-pivo)*s
		estrela(foco,4.7+id*.76+sin(9.*rel),Color("ff0d32"),op)
	c.draw_set_transform(Vector2.ZERO)

func cemiterio(p:Vector2,h:float,_cor:Color)->void:
	var base:=p+Vector2(0.,9.)
	var altura:=ALTURA_CAPELA
	sombra_piso(base,518.)
	peca("cripta",CAPELA,base,altura,0.,false,Color("9389af"),Vector2(.5,1.))
	var dist:=CENTRO_MAPA-p.x
	var id:=forma_conde(dist)
	var acordar:=smoothstep(-359.,-294.,dist)
	var grito:=smoothstep(-128.,-59.,dist)*(1.-smoothstep(15.,82.,dist))
	var salto:=smoothstep(4.,136.,dist)
	var ataque:=smoothstep(81.,191.,dist)
	var voo:=smoothstep(102.,304.,dist)
	var op:=acordar*(1.-smoothstep(161.,219.,dist))
	for x in [632.,1099.]:
		var vitral:=no_muro(CAPELA,base,altura,x,544.)
		luz(vitral,34.,Color("dd153f"),.29+.48*grito+.09*sin(3.8*rel),1.9)
	var rosacea:=no_muro(CAPELA,base,altura,865.,250.)
	luz(rosacea,62.,Color("db1635"),.19+.13*sin(3.4*rel)+.54*grito)
	var umbral:=no_muro(CAPELA,base,altura,865.,814.)
	var avancar:=smoothstep(-313.,-88.,dist)
	var pos:=umbral+Vector2(11.-23.*avancar+49.*ataque,11.*avancar-3.+1.48*sin(4.*rel)-71.*salto+17.*ataque)
	var tam:=h*float([.7,.9,.99,1.12,1.22,.93][id])*(.90+.12*avancar)+64.*ataque
	var rasgo:=1.-smoothstep(0.,29.,absf(dist-81.))
	if id==5:pos.y-=17.*(1.-ataque)
	var origem:=pos-Vector2(0.,tam*.53)
	if op>.01:
		luz(origem,62.+grito*28.,Color("b11a42"),(.31+.31*grito)*op,1.3)
		sombra_piso(Vector2(pos.x,base.y-9.),86.,op*(1.-salto))
		for j in 19:
			var u:=fposmod(j*.618+rel*.61,1.)
			var cinza:=umbral+Vector2((48.+52.*salto)*cos(5.*u+j*7.),12.-u*(110.+128.*salto))
			luz(cinza,2.7+3.*sin(u*PI),RUBI,sin(PI*u)*op*.72)
			disco(cinza,.74,Color("ff9380",op*sin(PI*u)))
		conde(pos,id,tam,op,sin(5.*rel)*.016+ataque*.24)
		if rasgo>.0:
			luz(origem,93.,Color("93114e"),.61*rasgo)
			estrela(origem,29.,Color("fc327b"),.87*rasgo)
		for j in 10:
			var u:=fposmod(j*.1+rel*.4,1.)
			luz(umbral+Vector2(124.*u-62.,9.+4.*sin(u*TAU)),22.,FRIO,.36*op*sin(PI*u),.32)

	if voo>0. and voo<1.:
		var nevoa:=sin(PI*voo)
		luz(umbral-Vector2(0,53.),73.,Color("bd255d"),.49*nevoa,1.29)
		luz(origem-Vector2(0,44.*voo),54.,Color("ff7650"),.44*nevoa)
		for i in 23:
			var u:=clampf(voo*1.30-i*.013,0.,1.)
			var q:=origem+Vector2(21.*cos(5.*i),18.*sin(3.*i))+Vector2((43.+218.*sin(8.7*i)+98.*u)*u,(-119.-87.*cos(17.87*i))*u)
			var a:=cos(18.*rel+i)
			var asa:=PackedVector2Array()
			for v in [Vector2(-11,-7*a),Vector2(-4,-3*a-1),Vector2(-1,0),Vector2(0,-2),Vector2(1,0),Vector2(4,-3*a-1),Vector2(11,-7*a),Vector2(6,2.-4.*a),Vector2(0,4),Vector2(-6,2.-4.*a)]:
				asa.append(q+v*(.65+.14*(i%4)+.44*u))
			var alfa:=smoothstep(0.,.18,u)*(1.-smoothstep(.73,1.,u))
			c.draw_colored_polygon(asa,Color("0c0417",alfa))
			c.draw_polyline(asa.slice(0,7),Color("d496e2",.71*alfa),1.,true)
			disco(q+Vector2(1.,-1.),.83,Color("ff254e",alfa))
	for lado in [-1,1]:
		pedras(MOITA,base+Vector2(213.*lado,2.),23.,Color("8077a6"),lado==-1)


const DORMITORIO=Rect2(0,0,1774,887)

func pesadelo(x:float)->void:
	# Um único piso contínuo da soleira até o tapete. Nenhum elemento
	# da fachada passa pelo colchão ou pelo interior do quarto.
	var base:=Vector2(x,MEIO_FIO-1.)
	var h:=298.
	sombra_piso(base,545.)
	peca("dormida",DORMITORIO,base,h,0.,false,Color("c8bdd7"),Vector2(.5,1))
	var abajur:=no_muro(DORMITORIO,base,h,1097.,531.)
	var alarme:=no_muro(DORMITORIO,base,h,1142.,591.)
	var fresta:=no_muro(DORMITORIO,base,h,895.,788.)
	var t:=fposmod(rel,3.7)
	var susto:=smoothstep(1.04,1.31,t)*(1.-smoothstep(1.85,2.01,t))
	luz(abajur,71.,MEL,(.49+.12*sin(7.*rel))*(1.-susto))
	luz(abajur,119.,Color("230a24"),.58*susto)
	luz(fresta,42.,Color("da1233"),.16+.57*susto,.41)
	linha(alarme,alarme+Vector2.from_angle(rel*3.)*4.5,Color("510620"),1.)
	estrela(alarme,5.9,RUBI,.36+.55*susto)
	for lado in [-1,1]:
		var folha:=base+Vector2(254.*lado,1.)
		pedras(MOITA,folha,29.,Color("8381a0"),lado==1)
		var olho:=fresta+Vector2(-33.+lado*3.6,-2.)
		estrela(olho,3.8,RUBI,susto)


const PISO_ESCADAS=Rect2(4,529,2164,187)
const PAVILHAO_E=Rect2(5,4,554,494)
const PAVILHAO_D=Rect2(1613,4,554,494)
const FRONTISPICIO=Rect2(553,4,1066,179)

func escada(p:Vector2,w:float,cor:Color)->void:
	# O degrau superior está 44 px abaixo do alto da textura. A rua
	# encobre a última fiada de pedras, em qualquer profundidade da fachada.
	var h:=(MEIO_FIO+2.-p.y)*187./143.
	c.draw_texture_rect_region(tex.escadaria,Rect2(p.x-w*.5,p.y-h*44./187.,w,h),PISO_ESCADAS,cor)
	for lado in [-1,1]:
		var ponta:=p+Vector2(lado*w*.445,h*.73)
		pedras(MOITA if lado==1 else JUNCO,ponta,h*.69,cor,lado==1)

func ala_hotel(p:Vector2,altura:float,larg:float,cor:Color)->void:
	var a:=altura*1.23
	var w:=altura*.92
	var y:=p.y-a+1.
	var vao:=larg-26.
	var tom:=Color("988eb4")*cor
	var x:=p.x-vao*.5
	escada(p,vao+2.*w+22.,Color("b4afc9"))
	c.draw_texture_rect_region(tex.escadaria,Rect2(x-w,y,w+1.,a),PAVILHAO_E,tom)
	c.draw_texture_rect_region(tex.escadaria,Rect2(x+vao-1.,y,w+1.,a),PAVILHAO_D,tom)
	c.draw_texture_rect_region(tex.escadaria,Rect2(x-1.,y,vao+2.,a*.33),FRONTISPICIO,tom)
	for lado in [-1,1]:
		var q:=p+Vector2(lado*(vao*.5+w*.384),-a*.456)
		luz(q,w*.446,MEL,.16+.04*sin(4.*rel+lado))
		trecho_cais(GRADE,p.x+lado*(vao*.5+w*.53)-w*.393,p.y-34.,w*.786,36.,tom)
		pedras(MOITA,p+Vector2(lado*(vao*.5+w*.68),6.),37.,tom,lado<0)

func teatro(p:Vector2,tam:float,tom:Color)->void:
	# O vão do palco olha para um fundo de veludo em vez do rio.
	var h:=tam*.963
	escada(p,581.,tom)
	for lado in [-1,1]:
		estrutura(8,p+Vector2(lado*147.,-3.),h*.88,Color("635773"),lado==1)
		lampada_local(p+Vector2(lado*193.,0.),129.,MEL)
		pedras(MOITA,p+Vector2(lado*209.,5.),37.,Color("8d89aa"))
	var f:=Color("270e21")
	c.draw_rect(Rect2(p.x-h*.413,p.y-h*.61,h*.826,h*.6),f)
	c.draw_colored_polygon(PackedVector2Array([p+Vector2(-h*.39,-h*.6),p+Vector2(-h*.31,-h*.68),p+Vector2(0,-h*.786),p+Vector2(h*.31,-h*.68),p+Vector2(h*.39,-h*.6)]),f)
	for i in range(-7,8):
		luz(p+Vector2(i*h*.053,-h*.31),h*.039,Color("ac3457"),.25,7.)


func quarteirao(p:Vector2,id:int,h:float,cor:Color)->void:
	if id in [Ator.MOTEL,Ator.VARANDA,Ator.QUARTO,Ator.TELEFONE,Ator.FITA,Ator.PIPOCA]:
		p.y=MEIO_FIO-37.
	var tom:=Color("c3badd")
	match id:
		Ator.BUEIRO:
			galeria_pluvial(p,h)
		Ator.MOTEL:
			escada(p+Vector2(47.,0),808.,tom)
			var portao:=p+Vector2(47.,1.)
			peca("locais",LOCAIS[1],portao,293.,0.,false,Color("beb4d5"),Vector2(.5,1))
			for lado in [-1,1]:
				luz(portao+Vector2(lado*67.,-70.),47.,MEL,.21)
			luzes_casa(portao,293.,true)
			presenca(Ator.PORTEIRO,portao+Vector2(4.,-3.),AGENDA[0][2][2],cor,p.y+9.)
			presenca(id,p+Vector2(-229.,4.),h,cor,p.y+10.)
		Ator.ACAMPAMENTO:
			acampamento(p,h,cor)
		Ator.CARRO:
			posto(p,h)
		Ator.VARANDA:
			escada(p,633.,tom)
			peca("locais",LOCAIS[3],p,273.,0.,false,Color("bbb2dd"),Vector2(.5,1.))
			luzes_casa(p,273.,false)
			presenca(id,p+Vector2(1.,5.),h,cor,p.y+10.)
		Ator.CONDE:
			cemiterio(p,h,cor)
		Ator.CAMA:
			pesadelo(p.x)
		Ator.QUARTO,Ator.TELEFONE,Ator.FITA:
			var meio:=p-Vector2(0,8.)
			var altura:=217. if id==Ator.QUARTO else 196.
			var tam:=(ANEXOS[4] if id==Ator.FITA else SALAS[0]).size.aspect()*altura
			# Interior iluminado, vigas e sacada do lado de fora.
			ala_hotel(p,altura,tam,Color.WHITE)
			if id==Ator.FITA:
				trecho_cais(MURO,p.x-86.,p.y-altura*.80,172.,altura*.8,Color("554b67"))
				peca("anexos",ANEXOS[4],p,altura,0.,false,Color("bfa8c0"),Vector2(.5,1.))
				luz(p-Vector2(-108.,86.),85.,MEL,.21)
			else:
				peca("salas",SALAS[0],p,altura,0.,id==Ator.TELEFONE,Color("b592ad"),Vector2(.5,1.))
			if id==Ator.QUARTO:
				presenca(id,meio-Vector2(59.,-1.),h,cor,p.y+2.)
				presenca(Ator.GEMEAS,meio+Vector2(64.,1.),AGENDA[0][9][2],cor,p.y+2.)
			else:
				presenca(id,meio-Vector2(13.,0),h,cor,p.y+2.)
				if id==Ator.FITA:
					luz(meio-Vector2(18.,62.),143.,AZUL,.18+.16*sin(31.*rel))
			for lado in [-1,1]:
				trecho_cais(GRADE,p.x+lado*(tam*.5-31)-47.,p.y-37.,94.,41.,tom)
		Ator.PIPOCA:
			# A bilheteria tem seu próprio letreiro de lâmpadas.
			teatro(p,217.,tom)
			peca("anexos",ANEXOS[5],p,217.,0.,false,Color("c8a6ba"),Vector2(.5,1.))
			for i in 17:
				var q:=p+Vector2(-87.+10.9*i,-162.+pow((i-8.)/8.,2.)*24.)
				disco(q,2.6,MEL)
				luz(q,11.,MEL,.61+.27*sin(i*3.+rel*6.))
			presenca(id,p,h,cor,p.y+10.)
			trecho_cais(TUBOS,p.x-99.,p.y-26.,198.,32.,tom)

func bancada(p:Vector2,id:int,h:float,tipo:int,cor:Color)->void:
	var suporte:Color=CORES[tipo]
	var sala:=-1
	var tam:=206.
	var anexo:=-1
	match id:
		Ator.MOSCA,Ator.CEREBRO:
			sala=1
			tam=213.
		Ator.PLANTA,Ator.OVO:
			anexo=0
			tam=252. if id==Ator.PLANTA else 216.
		Ator.CABINES,Ator.GELATINA:
			anexo=3
			tam=242. if id==Ator.CABINES else 175.
		Ator.ESCRITA:
			anexo=1
			tam=211.
		Ator.MEDICO,Ator.ENFERMEIRA:sala=2
		Ator.GARRA,Ator.MASCOTE:sala=3
		Ator.ORACULO:
			anexo=5
			tam=238.
		Ator.TERMINAL:anexo=2
	var grande:=id in [Ator.USINA,Ator.GORILA]
	var w:=519. if grande else (tam*1.73+21. if sala>=0 else 337.)
	if anexo>=0:w=tam*ANEXOS[anexo].size.aspect()+24.
	var l:=p.x-w*.5
	var base:=p+Vector2(0,4.)
	# A passarela sustenta o piso da sala e continua embaixo dele.
	trecho_cais(VIGA,l,p.y,w,50.,suporte)
	trecho_cais(TUBOS,l+13.,p.y+34.,w-26.,46.,suporte)
	trecho_cais(PEDRA,l,p.y-12.,w,22.,suporte)
	if anexo>=0:
		var tinta:Color=[Color("b2a7bc"),Color("aaa6ca"),Color("b4aac5"),Color("987b8d"),Color("bfabb1"),Color("bfabb3")][anexo]
		if anexo in [1,2,5]:
			trecho_cais(MURO,p.x-w*.31,p.y-tam*.57,w*.62,tam*.57,Color("60516c"))
		peca("anexos",ANEXOS[anexo],base,tam,0.,false,tinta,Vector2(.5,1.))
		if anexo==3:
			estrela(p-Vector2(0,tam*.83),19.,RUBI,.64+.34*sin(9.*rel))
		if anexo==2:
			for k in 5:estrela(p+Vector2((k-2)*18.,-tam*.56),6.,AZUL if k%2 else MEL,.51+.46*cos(rel*5.+k))
		if anexo==1:
			for lado in [-1,1]:luz(p+Vector2(72.*lado,-tam*.50),55.,MEL,.46)
		if anexo==0:
			luz(p-Vector2(0,45.),114.,MUSGO,.16)
	elif sala>=0:
		peca("salas",SALAS[sala],base,tam,0.,false,suporte*Color("d8cee4"),Vector2(.5,1.))
		for lado in [-1,1]:
			var lam:=base+Vector2(lado*tam*.425,-tam*.723)
			luz(lam,45.,MEL if tipo==1 else AZUL,.34+.08*cos(5.*rel+lado))
			var cabo:=base+Vector2(lado*w*.4,-tam*.923)
			fio(cabo-Vector2(33.*lado,254.),cabo,21.*lado,lado,AZUL,.5)
	elif grande:
		# A grade da galeria passa na frente das patas do gigante.
		for lado in [-1,1]:
			estrutura(3,p+Vector2(203.*lado,-7.),157.,suporte*Color("b5b1c5"))
			vapor(p+Vector2(185.*lado,-139.),11,.34,135.,Color("bb9ea0"))
		luz(p-Vector2(0,h*.5),227.,MEL,.39)
	elif id==Ator.NEVOA:
		for lado in [-1.,1.]:estrutura(8,p+Vector2(129.*lado,-3.),189.,Color("5c638a"),lado<0)
		luz(p-Vector2(0,56),175.,Color("b3ced2"),.48)
	elif id in [Ator.PALHACO,Ator.GATO,Ator.TOMATE,Ator.ROBO]:
		trecho_cais(GRADE,l,p.y-58.,w,58.,suporte)
		for lado in [-1.,1.]:lampada_local(p+Vector2(lado*145.,-4.),131.,MEL if tipo==1 else AZUL)
	elif id==Ator.PORTAIS:
		estrutura(7,p,207.,suporte)
	elif id in [Ator.TESOURO,Ator.FOGUEIRA,Ator.LOBO]:
		peca("usina",PORTAL,p,229.,0.,false,suporte,Vector2(.5,1.))
		luz(p-Vector2(0,57),145.,RUBI if id==Ator.FOGUEIRA else FRIO,.35)
	else:
		estrutura(3,p-Vector2(52.,6.),167.,suporte*Color("b0b0d7"))
		trecho_cais(GRADE,l,p.y-54.,w,53.,suporte)
		lampada_local(p+Vector2(141.,-3.),132.,MEL)
	var origem:=p-Vector2(0,3.)
	if id==Ator.GELATINA:origem.x-=24.
	if id==Ator.ESCRITA:origem.x+=2.
	if id==Ator.TERMINAL:origem.y+=4.
	if id==Ator.MEDICO:origem.x+=33.
	presenca(id,origem,h,cor,p.y+8.)
	if grande:
		trecho_cais(GRADE,l,p.y-53.,w,60.,suporte)
		for k in [-1,1]:vapor(p+Vector2(120.*k,2.),13,.5,74.,Color("9588ae"))
	elif id not in [Ator.PALHACO,Ator.GATO,Ator.TOMATE,Ator.ROBO]:
		for lado in [-1,1]:trecho_cais(GRADE,p.x+lado*(w*.5-42.)-45.,p.y-35.,90.,40.,suporte)


func bando(area:Rect2,pe:float,d:float)->void:
	# Silhuetas que atravessam os intervalos da rede.
	var x:=fposmod(-d*.31+rel*28.,3250.)-520.+area.position.x
	if x>area.end.x+160.:return
	for i in 9:
		var p:=Vector2(x+sin(34.65*i)*103.,pe-259.+51.*cos(i*23.26+rel*.94)+sin(i*8.+rel*3.)*11.)
		var bat:=Vector2(1.+(i%4)*.23,1.)
		var levantar:=cos(i*7.+rel*(11.+i*.22))
		var asa:=PackedVector2Array()
		for v in [Vector2(-10,-7*levantar),Vector2(-6,-2-levantar*3.),Vector2(-1,0),Vector2(0,-2),Vector2(1,0),Vector2(6,-2-levantar*3.),Vector2(10,-7*levantar),Vector2(6,1.-levantar*2),Vector2(0,3),Vector2(-6,1.-levantar*2)]:asa.append(p+v*bat)
		c.draw_colored_polygon(asa,Color("0e0b25",.88))

func feixe(origem:Vector2,direcao:float,l:float,cor:Color,largura:float,op:float)->void:
	# A ponta do cone se dissipa antes do fim do facho.
	var v:=Vector2.from_angle(direcao)
	var n:=v.orthogonal()*largura
	var fim:=origem+v*l
	var forte:=Color(cor,op)
	var some:=Color(cor,0)
	c.draw_polygon(PackedVector2Array([origem+n*.042,origem-n*.042,fim-n,fim+n]),PackedColorArray([forte,forte,some,some]))

func voar(id:int,p:Vector2,h:float,cor:Color)->void:
	var t:=rel+id*4.
	p.y+=sin(1.71*t)*11.
	var a:=cos(2.*t)*.039
	if id==Ator.INVASAO:
		invasao(p,t)
		return
	if id==Ator.DAMA:
		p.y+=66.+31.*sin(t*.9)
		for i in 10:
			var u:=fposmod(i*.1+rel*.54,1.)
			var q:=p+Vector2(137.*u,53.+31.*u+18.*sin(t*.73+i*23.))
			luz(q,8.*(1.-u),ROXO,.83*(1.-u))
	if id==Ator.FLIPERAMA:
		p.y+=45.+sin(2.*t)*16.
		a=sin(t*3.)*.11
		sombra_piso(p+Vector2(0,163.-20.*sin(t)),h*.71,.65)
	if id==Ator.MARIPOSA:
		p.y+=43.+38.*cos(t*1.3)
		a=.23*sin(3.4*t)
	if id==Ator.DISCO:
		p.y+=22.
		feixe(p+Vector2(0,h*.37),PI*.5+.38*sin(t*2.28),254.,AZUL,89.,.55)
		for k in 22:
			var u:=fposmod(k*.03971+t*.6,1.)
			var q:=p+Vector2.from_angle(PI*.5+.38*sin(t*2.28)+.22*cos(k*2.19))*(230.-u*181.)
			disco(q,1.5+sin(t+k),Color(MUSGO,sin(PI*u)*.7))
	peca(FOLHAS[id/9],REGIOES[id],p,h,a,false,cor)
	match id:
		Ator.DIRIGIVEL:
			estrela(p+Vector2(3.,20.),25.+cos(t*6.)*4.,AZUL,.81)
			vapor(p+Vector2(37.,47.),9,.62,57.,Color("b09dba"))
		Ator.MARIPOSA:
			for k in [-1,1]:estrela(p+Vector2(4.*k,-31.).rotated(a),8.,RUBI)
			for k in 17:
				var q:=p+Vector2(42.+k*7.,sin(t*4.+k)*22.)
				disco(q,1.6,Color(ROXO,.5-k*.027))
		Ator.BESOURO:
			estrela(p+Vector2(1,-3),16.,ROXO)
			for k in 11:luz(p+Vector2(12.*k,5.*sin(rel*7.+k)),7.,AZUL,.55-.047*k)
		Ator.PROJETOR:
			var q:=p+Vector2(-46.,-7.).rotated(a)
			feixe(q,PI+.24*cos(t*1.16),326.,AZUL,89.,.46)
			estrela(q,26.,AZUL)
			for eixo in [Vector2(-7.,-32.),Vector2(23.,-30.)]:
				for i in 4:linha(p+eixo,p+eixo+Vector2.from_angle(rel*5.+i*PI*.5)*11.,Color(MEL,.66),1.62)
		Ator.FLIPERAMA:
			var q:=p+Vector2(0,-19.).rotated(a)
			luz(q,38.,MUSGO,.34+.28*cos(t*5.))
			linha(q+Vector2(-21,sin(t*9.)*14.),q+Vector2(21,sin(t*9.)*14.),Color(MUSGO,.64),1.3)
		Ator.DISCO:
			estrela(p+Vector2(0,h*.35),19.,NEVE)
			for k in 7:disco(p+Vector2(k*19.-57.,15.-.006*pow(3.-k,2.)),1.8,Color(MEL,.55+.44*sin(t*8.+k)))
		Ator.OLHO:
			var q:=p+Vector2(-6,6)
			var de:=PI*.5+.71*cos(t*1.71)
			feixe(q,de,241.,RUBI,69.,.39)
			estrela(q,17.,RUBI)
			var marca:=q+Vector2.from_angle(de)*217.
			luz(marca,32.,RUBI,.42,.24)

func invasao(p:Vector2,t:float)->void:
	# Pequena formação de besouros de oito bits. O sprite alterna as duas fases do voo.
	var asas:=[0b1001001,0b0111110,0b1101011,0b1111111,0b0111110,0b0100010]
	p.y+=30.
	for y in 2:
		for i in 5:
			var q:=p+Vector2((i-2)*52.,y*49.+sin(t*2.+i)*5.)
			luz(q,23.,FRIO,.37)
			var tinta:=Color(MUSGO if y else ROXO,.71+.13*cos(i+t*3.))
			for l in 6:
				var n:int=asas[l]
				if int(t*5.+i)%2==0:
					if l==0:n=0b0010100
					if l==5:n=0b1000001
				for k in 7:
					if n&(1<<k):c.draw_rect(Rect2(q+Vector2(k-3,l-3)*4.,Vector2(4.,4.)),tinta)


func no_corpo(p:Vector2,w:float,h:float,u:float,v:float)->Vector2:
	return p+Vector2(w*(u-.5),h*(v-1.))

func eco(q:Vector2,t:float,r:float,tom:Color)->void:
	for i in 3:
		var u:=fposmod(t+i*.333,1.)
		arco(q,9.+u*r,-.74,.74,Color(tom,.72*(1.-u)),1.5)
		arco(q,9.+u*r,PI-.74,PI+.74,Color(tom,.72*(1.-u)),1.5)

func roda_pequena(q:Vector2,r:float,t:float)->void:
	for k in 6:
		var v:=Vector2.from_angle(t+k*TAU/6.)
		linha(q+v*2.,q+v*r,Color(MEL,.63),1.1)
	disco(q,2.3,Color("bd8358"))

func presenca(id:int,base:Vector2,h:float,cor:Color,pe:float)->void:
	var p:=base
	var uv:Rect2=REGIOES[id]
	var folha:String=FOLHAS[id/9]
	var t:=rel+id*1.77
	var ritmo:=.5+.5*cos(4.35*t)
	var w:=uv.size.x*h/uv.size.y
	var giro:=0.
	var rota:=0.
	if id in [Ator.PALHACO,Ator.GATO,Ator.ROBO,Ator.ENFERMEIRA]:
		# Distância realmente percorrida sobre a passarela para as rodas.
		var dir:float=-1. if id in [Ator.ENFERMEIRA,Ator.ROBO] else 1.
		rota=sin(t*.80)*(35. if id==Ator.ENFERMEIRA else 49.)*dir
		p.x+=rota
	if id in [Ator.PORTEIRO,Ator.MOSCA,Ator.LOBO,Ator.PLANTA,Ator.GORILA,Ator.GATO]:giro=.009*sin(2.75*t)
	if id==Ator.TOMATE:
		var u:=fposmod(t*.81,1.)
		p.y-=4.*u*(1.-u)*31.
		giro=.16*sin(TAU*u)
	if id==Ator.GEMEAS:cor.a*=.53+.45*smoothstep(-.71,.04,sin(t*3.42))
	var apoio:=Vector2(p.x,base.y)
	if id in [Ator.CABINES,Ator.PORTAIS,Ator.CEREBRO,Ator.GARRA,Ator.ORACULO]:
		fundacao(apoio,w*1.05,cor)
		apoio.y+=7.
	else:sombra_piso(apoio,w*.92)
	if id not in [Ator.ACAMPAMENTO,Ator.MOTEL,Ator.PORTEIRO,Ator.GEMEAS,Ator.QUARTO]:
		reflexo_molhado(folha,uv,apoio,h,maxf(1.,pe-apoio.y-3.),.40*cor.a)
	peca(folha,uv,p,h,giro,false,cor,Vector2(.5,1.))
	match id:
		Ator.MOTEL:
			var falha:=sin(t*2.5)>.57 and cos(t*36.)>.13
			for i in 5:
				var q:=no_corpo(p,w,h,.515,.235+.101*i)
				luz(q,23.,RUBI,(.04 if falha and i!=3 else .32)+.04*sin(t*7.))
			for i in 5:
				if int(t*9.)%5==i:estrela(no_corpo(p,w,h,.40+.082*i,.717),13.,MEL)
			luz(no_corpo(p,w,h,.50,.458),66.,RUBI,.12 if falha else .29)
			luz(p,67.,RUBI,.17 if falha else .43,.09)
		Ator.PORTEIRO:
			var q:=no_corpo(p,w,h,.767,.40)
			estrela(q,13.+3.*sin(t*9.),MEL)
			if ritmo>.14:eco(q,t*1.5,34.,MEL)
		Ator.ACAMPAMENTO:
			var q:=no_corpo(p,w,h,.898,.31)
			estrela(q,13.+sin(t*7.)*3.,MEL)
			luz(no_corpo(p,w,h,.31,.45),46.,Color("ff6525"),.14*ritmo)
		Ator.MEDICO:
			var q:=no_corpo(p,w,h,.90,.557)
			var f:=MUSGO
			estrela(q,h*.136+cos(t*11.)*2.,f)
			feixe(q,1.63+.33*sin(t*2.8),p.y-q.y+14.,f,39.,.33)
			luz(Vector2(q.x,p.y),41.,f,.45,.13)
		Ator.VARANDA:
			luz(no_corpo(p,w,h,.56,.429),39.,MEL,.35+.2*ritmo)
			for i in 2:luz(no_corpo(p,w,h,.45,.595+.132*i),19.,MEL,.31+.17*sin(t*9.+i))
			estrela(no_corpo(p,w,h,.612,.24),14.,MEL)
		Ator.QUARTO:
			estrela(no_corpo(p,w,h,.488,.231),14.,MEL,.25+.22*ritmo)
			var q:=no_corpo(p,w,h,.197,.518)
			disco(q,3.9,MEL)
			linha(q,q+Vector2.from_angle(sin(t*12.)*.8)*9.,Color("d3a145"),2.9)
			luz(p,72.,Color("fb782a"),.26+.17*cos(t*7.),.078)
		Ator.GEMEAS:
			for i in 2:
				var q:=no_corpo(p,w,h,.247+.522*i,.174)
				if sin(t*3.42)>.45:luz(q,20.,ROXO,.4*ritmo)
			estrela(no_corpo(p,w,h,.51,.623),12.,MEL,ritmo)
		Ator.TELEFONE:
			if sin(t*3.2)>.02:eco(no_corpo(p,w,h,.486,.135),t*3.,59.,MEL)
			estrela(no_corpo(p,w,h,.594,.428),10.,RUBI,ritmo)
		Ator.PIPOCA:
			for i in 11:
				var u:=fposmod(t*.68+i*.091,1.)
				var q:=no_corpo(p,w,h,.5,.167)+Vector2(81.*u*(1. if i%2 else -1.),89.*u*u-150.*u*(.88+.07*(i%5)))
				disco(q,2.6+i%2,Color(MEL,1.-u))
				disco(q-Vector2(1,1),1.7,Color(NEVE,1.-u))
		Ator.FITA,Ator.ROBO:
			var q:=no_corpo(p,w,h,.441,.36) if id==Ator.FITA else no_corpo(p,w,h,.48,.214)
			var escala:=w*(.218 if id==Ator.FITA else .162)
			for i in 8:
				var y:=escala*(fposmod(i*.125+t*.62,1.)*1.33-.66)
				linha(q+Vector2(-escala,y),q+Vector2(escala,y),Color(AZUL,.34+.21*sin(i*2.73+t*31.)),1.3)
			luz(q,escala*2.,AZUL,.23+.11*sin(t*28.))
			if id==Ator.FITA:
				arco(q,escala*.40,-t,-t+TAU-.15,Color(NEVE,.32+.49*ritmo),2.)
			else:
				for i in [.23,.72]:roda_pequena(no_corpo(p,w,h,i,.89),12.,rota/17.)
		Ator.PLANTA:
			var q:=no_corpo(p,w,h,.295,.336)
			for k in 7:
				var u:=fposmod(t*.9+k*.143,1.)
				var a:=q+Vector2((k-3)*6.,u*67.)
				linha(a,a+Vector2(0,7.*u),Color(MUSGO,(1.-u)*.81),1.5)
			luz(q,46.,RUBI,.16+.18*ritmo)
		Ator.MOSCA:
			var q:=no_corpo(p,w,h,.902,.267)
			estrela(q,21.,MUSGO,.65+.28*sin(7.*t))
			vapor(q-Vector2(0,9.),9,.74,64.,MUSGO)
		Ator.CABINES:
			for i in 2:
				var q:=no_corpo(p,w,h,.283+.48*i,.49)
				var u:=fposmod(t*.56+i*.5,1.)
				luz(q,67.,MUSGO,.54*u)
				linha(q+Vector2(-22.,78.*u-39.),q+Vector2(22.,78.*u-39.),Color(MUSGO,.8*sin(u*PI)),2.2)
			if ritmo>.90:arco_vivo(no_corpo(p,w,h,.335,.16),no_corpo(p,w,h,.717,.16),MUSGO,.39,8.)
		Ator.GELATINA,Ator.CEREBRO:
			var q:=no_corpo(p,w,h,.464,.467)
			var f:=MUSGO if id==Ator.GELATINA else ROXO
			for i in 14:
				var u:=fposmod(t*.4+i*.083,1.)
				var b:=q+Vector2(26.*cos(i*12.2+u*3.),53.-102.*u)
				arco(b,2.+i%4,0.,TAU,Color(f,.67*sin(u*PI)),1.)
			luz(q,66.,f,.18+.17*ritmo)
		Ator.PALHACO:
			roda_pequena(no_corpo(p,w,h,.276,.857),17.,rota/18.)
			roda_pequena(no_corpo(p,w,h,.82,.88),10.,rota/10.)
			luz(no_corpo(p,w,h,.15,.202),36.,ROXO,.38*ritmo)
		Ator.GORILA,Ator.LOBO,Ator.OVO,Ator.TOMATE:
			var q:=no_corpo(p,w,h,.71,.14)
			if id==Ator.LOBO:q=no_corpo(p,w,h,.462,.084)
			if id==Ator.OVO:q=no_corpo(p,w,h,.29,.172)
			if id==Ator.TOMATE:q=no_corpo(p,w,h,.457,.39)
			estrela(q,11.,RUBI,.38+.48*ritmo)
			if id==Ator.OVO:luz(p-Vector2(0,h*.38),81.,MEL,.49*ritmo)
			if id==Ator.LOBO or id==Ator.GORILA:
				vapor(q,8,.81,69.,Color("dec5cf"))
		Ator.INVISIVEL:
			vapor(no_corpo(p,w,h,.235,.111),13,.43,85.,Color("dbccd2"))
			luz(no_corpo(p,w,h,.23,.34),36.,MEL,.26*ritmo)
		Ator.USINA:
			for i in 3:vapor(no_corpo(p,w,h,.35+.15*i,.117),11,.42,94.,Color("caa4b9"))
			estrela(no_corpo(p,w,h,.239,.482),22.,MEL,.53+ritmo*.3)
		Ator.FANTASMA:
			for i in 2:estrela(no_corpo(p,w,h,.748+.065*i,.152),9.,MUSGO,.9)
			arco_vivo(no_corpo(p,w,h,.644,.892),no_corpo(p,w,h,.814,.862),MEL,.28,8.)
		Ator.ESCRITA:
			estrela(no_corpo(p,w,h,.306,.189),21.,MEL)
			feixe(no_corpo(p,w,h,.33,.18),1.16,84.,MEL,48.,.38)
			var q:=no_corpo(p,w,h,.465,.244)
			for k in 4:linha(q+Vector2(-13.,k*4.),q+Vector2(-12.+fposmod(t*25.-k*8.,24.),k*4.),Color(BREU,.62),.82)
		Ator.NEVOA:
			var q:=no_corpo(p,w,h,.55,.116)
			eco(q,t*.77,87.,Color("e1bf9d"))
			for i in 12:
				var u:=fposmod(i*.19+t*.19,1.)
				luz(p+Vector2((u-.5)*347.,-14.-11.*sin(i+.14*t)),87.,Color("aecacb"),.33*sin(PI*u),.44)
		Ator.ENFERMEIRA:
			roda_pequena(no_corpo(p,w,h,.592,.823),h*.123,rota/17.)
			estrela(no_corpo(p,w,h,.206,.165),8.,RUBI,.38+ritmo*.41)
		Ator.PORTAIS:
			for i in 2:
				var q:=no_corpo(p,w,h,.297+i*.42,.436)
				var f:=AZUL if i==0 else MEL
				luz(q,43.,f,.54+.19*sin(t*5.+PI*i),1.42)
				for k in 11:
					var a:=t*(3. if i==0 else -3.)+k*.5712
					var u:=fposmod(k*.23+t*.65,1.)
					disco(q+Vector2(17.*cos(a),38.*sin(a))*u,1.9,Color(f,1.-u*.5))
		Ator.MASCOTE:
			estrela(no_corpo(p,w,h,.438,.306),15.,AZUL,.43+.55*ritmo)
			for k in 3:luz(no_corpo(p,w,h,.669+.044*k,.466),12.+sin(t*11.+k)*4.,MEL,.7)
		Ator.FOGUEIRA:
			for i in 19:
				var u:=fposmod(.113*i+t*.61,1.)
				var q:=p+Vector2(sin(12.*i+t+u)*u*33.,-35.-103.*u)
				luz(q,6.*(1.-u),MEL,.72)
				disco(q,1.68,Color(MEL,1.-u))
			luz(p-Vector2(0,41),65.+sin(t*10.)*5.,Color("ff690f"),.45)
		Ator.GARRA:
			luz(no_corpo(p,w,h,.51,.394),38.,RUBI,.29+.25*ritmo)
			estrela(no_corpo(p,w,h,.301,.176),11.,MEL,.82)
		Ator.GATO:roda_pequena(no_corpo(p,w,h,.435,.812),19.,rota/21.)
		Ator.TERMINAL:
			var q:=no_corpo(p,w,h,.483,.24)
			for j in 8:
				var u:=fposmod(j*.24+t*(.76+.08*(j%4)),1.)
				linha(q+Vector2(6.*j-20.,u*29.-17.),q+Vector2(6.*j-20.,u*29.-12.),Color(MUSGO,.8),1.8)
			luz(q,41.,MUSGO,.41*ritmo)
		Ator.ORACULO:
			var q:=no_corpo(p,w,h,.58,.549)
			estrela(q,26.+6.*ritmo,AZUL)
			for i in 4:luz(q+Vector2.from_angle(t*2.+i*PI*.5)*22.,8.,NEVE,.75)
		Ator.TESOURO:
			for i in 7:
				var brilho:=maxf(0.,sin(i*13.2+t*5.2))
				estrela(no_corpo(p,w,h,.105+.109*i,.884+.047*cos(i*15.)),9.,MEL,brilho*brilho)



# As distâncias abaixo são relativas à margem do canal. Só os desenhos da camada
# de fundo consultam esse roteiro. O eco e as colisões continuam em CircuitoTorre.
# [figura, distância até passar pelo centro, altura, fração emersa]
const CANAL=[
	[[50,1190.,211.,1.],[47,5260.,153.,.918],[52,10160.,241.,1.],[49,15600.,126.,.973]],
	[[46,1050.,61.,.884],[45,2860.,152.,.91],[51,7170.,128.,.877],[48,11800.,143.,.956],[17,16650.,109.,.791]],
	[[8,-91.,109.,.829],[15,3100.,131.,.919],[4,5510.,204.,.522],[53,9180.,87.,.942],[16,14250.,82.,1.]]
]
const CORRENTE=[.141,.247,.364]
const PROFUNDIDADE=[.18,.444,.74]
const REFLUXO=19400.

# A origem de cada ator volta para a direita apenas quando toda a sua
# silhueta já saiu à esquerda. A ilha permanece independente dessa troca.
static func primeira_mare(local:float,marca:float,vel:float,borda:float)->float:
	return fposmod(HordeRun.ANCHOR+185.-(local-marca)*vel-borda,REFLUXO*vel)+borda

const MOLHE=Rect2(4,5,1626,941)

static func apoio_farol(delta:float,agua:float)->Vector2:
	return Vector2(HordeRun.ANCHOR+185.-delta*float(BAIRRO[3]),agua+15.)

func posto_costeiro(p:Vector2,h:float)->void:
	var tom:=Color("a5acc8")
	var w:=MOLHE.size.aspect()*h
	var lamp:=no_muro(MOLHE,p,h,979.,140.)
	margem_refletida("sentinela",MOLHE,p,h,47.,Color("9699c4"))
	peca("sentinela",MOLHE,p,h,0.,false,tom,Vector2(.5,1))
	var terra:=no_muro(MOLHE,p,h,465.,727.)
	peca("criaturas",REGIOES[Ator.FAROLEIRO],terra,h*.159,0.,false,tom,Vector2(.5,1))
	estrela(terra+Vector2(-1.,-h*.124),6.,MEL,.7)
	var a:=rel*.91
	var giro:=cos(a)
	var frente:=maxf(0.,sin(a))
	var comprimento:=386.*absf(giro)
	if comprimento>1.:
		var ang:=atan2(.094*absf(giro)+.13*frente,giro)
		for j in 6:
			var alcance:=comprimento*(.84+j*.042)
			feixe(lamp,ang,alcance,MEL,alcance*(.055+j*.026),.098*smoothstep(.0,.26,absf(giro)))
	estrela(lamp,14.+16.*pow(frente,8.),MEL,.94)
	luz(lamp,52.,MEL,.33+.21*frente)
	for i in 6:
		var v:=float(i)/6.
		var q:=Vector2(lamp.x+sin(i*3.+2.79*rel)*8.,p.y+4.+31.*v)
		cintilar(q,23.+32.*v,4.,rel+i,MEL,(.32+.56*frente)*(1.-v))
	for i in 4:
		var q:=p+Vector2((i-1.5)*w*.24,1.+1.1*sin(2.61*rel+i))
		espuma(q,w*.37,8.+3.1*sin(i+rel*3.7),rel*1.62+i,.61+.21*sin(i*5.+rel*2.1))

func spray(p:Vector2,tempo:float,r:float,dir:=0.,intensidade:=1.)->void:
	# Cada gota percorre uma parábola e cai antes do reinício.
	for i in 23:
		var u:=fposmod(tempo*(.96+.13*(i%5))+i*.618,1.)
		var lado:=dir if dir!=0. else (1. if i%2 else -1.)
		var v:=Vector2(lado*r*(.26+.11*(i%6)),0.)
		var g:=r*(.21+.13*(i%7))
		var q:=p+Vector2(lado*r*(.02+.097*(i%4)),0.)+v*u-Vector2(0.,g*u*(1.-u))
		var f:=(v+Vector2(0.,g*(2.*u-1.)))*.037
		linha(q-f,q,Color("c6ebff",sin(PI*u)*.74*intensidade),.68+i%3*.28)

static func oscilacao(t:float)->float:
	return sin(2.16*t)+.42*sin(3.68*t+.84)

func navegar(id:int,p:Vector2,h:float,fracao:float,t:float,cor:Color,pe:float)->void:
	var uv:Rect2=REGIOES[id]
	var atlas:String=FOLHAS[id/9]
	var w:=h*uv.size.aspect()
	var proa:=oscilacao(t+.34)
	var popa:=oscilacao(t-.34)
	var giro:=atan2((proa-popa)*2.68,w*.8)
	p.y+=1.59*(popa+proa)
	uv.size.y*=fracao
	reflexo_molhado(atlas,uv,p,h*fracao,minf(31.,pe-p.y-1.),.58,true)
	luz(p,w*.53,Color("071632"),.81,.085)
	peca(atlas,uv,p,h*fracao,giro,false,cor,Vector2(.5,1))
	var bico:=p+Vector2(w*.356,0.).rotated(giro)
	var cauda:=p+Vector2(-w*.36,0.).rotated(giro)
	# Lanternas, linha de flutuação e onda de proa partem do mesmo pivô.
	if id==Ator.NAVIO:
		for lado in [-1.,1.]:
			var q:=p+Vector2(w*lado*.401,h*(.624-fracao)).rotated(giro)
			estrela(q,11.,MUSGO,.74+.15*sin(t*5.1+lado))
			luz(Vector2(q.x,p.y+5.),17.,MUSGO,.3,.15)
	else:
		var q:=p+Vector2(-.357*w,h*((.341 if id==Ator.BARQUEIRO else .706)-fracao)).rotated(giro)
		estrela(q,11.+2.*cos(t*3.),MEL)
		luz(Vector2(q.x,p.y+4.),23.,MEL,.29,.13)
	var forca:=.5-.5*cos(t*2.16+.68)
	for j in 5:
		var u:=fposmod(j*.2+rel*.57,1.)
		var q:=cauda+Vector2(-u*w*.86,1.+u*(6.+5.*sin(3.6*j)))
		cintilar(q,w*(.38+u*.46),3.+5.*u,u*2.+j,Color("9cceed"),sin(PI*u)*.56)
	espuma(p+Vector2(0,1.4),w*.93,7.+sin(3.4*t)*1.2,t,.63,giro)
	espuma(cauda,w*.43,7.3,t*2.,.63)
	espuma(bico,w*.34,8.+10.*forca,t*2.+.5,.87,giro)
	if forca>.17:spray(bico,t*1.7,24.,1.,forca*.86)


const RAJADA=Rect2(8,9,2041,350)
const TUBAROES=[
	Rect2(10,0,719,288),Rect2(763,4,760,270),Rect2(14,312,712,367),
	Rect2(818,298,671,366),Rect2(34,663,636,361),Rect2(792,671,678,346)]

func eixo_vento(p:Vector2,u:float,h:float)->Vector2:
	var deslocamento:=sin(1.83*rel-u*3.3)*.092+cos(2.34*rel-u*8.)*.046
	return p+Vector2(h*u*deslocamento,-h*u)

static func largura_vento(u:float,h:float)->float:
	return h*(.055+.478*pow(u,1.33))*(.975+.067*sin(18.7*u))

func espiral(p:Vector2,u:float,h:float)->void:
	var q:=eixo_vento(p,u,h)
	var r:=largura_vento(u,h)
	var cor:=Color("9eaccf").lerp(Color("c3c7f9"),u)
	var op:=smoothstep(.0,.081,u)*(1.-smoothstep(.84,1.,u))
	var meio:=Vector2(1028.+544.*cos(7.*u+rel*3.6),RAJADA.position.y)
	var texel:Vector2=tex.mareta.get_size()
	var altura:=h*(.091+.164*u)
	var caimento:=.13*sin(u*5.8+rel*.81)-.247
	var a:=Vector2.ZERO
	var uv_a:=Vector2.ZERO
	var cor_a:=Color.TRANSPARENT
	var descer:=Vector2(0.,altura)
	var delta:=Vector2(0.,RAJADA.size.y)/texel
	# Cada espira sobe, engorda, dobra e desaparece dentro da seguinte.
	# A luz e a inclinação variam ao longo do contorno, inclusive nas bordas.
	for i in 13:
		var ang:=PI*(float(i)/12.-.5)
		var x:=sin(ang)
		var z:=cos(ang)
		var b:=q+Vector2(r*x,r*(x*caimento+z*.16+.054*sin(3.*ang-3.*rel+u*7.))-altura*.5)
		var uv_b:=(meio+Vector2(ang*295.,0.))/texel
		var cor_b:=Color(cor*(.45+.54*z),op*smoothstep(.0,.39,z))
		if i>0:
			c.draw_polygon(PackedVector2Array([a,b,b+descer,a+descer]),PackedColorArray([cor_a,cor_b,cor_b,cor_a]),PackedVector2Array([uv_a,uv_b,uv_b+delta,uv_a+delta]),tex.mareta)
		a=b
		uv_a=uv_b
		cor_a=cor_b

func orbita(p:Vector2,h:float,frente:bool)->void:
	for j in 5:
		var fase:=rel*2.21+j*2.513+.18*sin(rel*1.37+j*3.)
		var z:=cos(fase)
		if (z>=0.)!=frente:continue
		var u:=.22+j*.153+.068*sin(1.72*rel+j*3.8)
		var r:=largura_vento(u,h)
		var q:=eixo_vento(p,u,h)+Vector2(r*1.04*sin(fase),.148*r*z-.19*r*sin(fase))
		var lado:=absf(z)
		var id:=4 if frente else 5
		if lado>.54:id=[3,0,2,1,0][j]
		var uv:Rect2=TUBAROES[id]
		var w:=h*(.295+.397*u)*(.83+.17*z)*(.74+.26*lado)
		var tom:=Color("777d9e").lerp(Color("fff2ef"),(.5+.5*z))
		var giro:=.23*sin(fase)-.195+.17*cos(3.32*rel+j)
		var flip:=not frente
		luz(q,w*.67,Color("14112c"),.48,.54)
		peca("predadores",uv,q,w/uv.size.aspect(),giro,flip,tom)
		if frente and z>.62:
			var olho:Vector2=[Vector2(.842,.32),Vector2(.867,.302),Vector2(.819,.283),Vector2(.86,.13)][id]
			var foco:=q+((olho-Vector2(.5,.5))*Vector2(w,w/uv.size.aspect())).rotated(giro)
			luz(foco,3.1,MEL,.56)

func tromba(p:Vector2,h:float)->void:
	p.x+=7.*sin(2.5*rel)
	luz(p+Vector2(0.,1.),89.,Color("061632"),.94,.15)
	for j in 5:
		var u:=fposmod(rel*.68+j*.2,1.)
		cintilar(p+Vector2(sin(j*4.+u*3.)*u*19.,u*16.),h*(.29+u*.76),4.+u*6.,j+rel,AZUL,.73*(1.-u))
	orbita(p,h,false)
	for i in 9:
		var u:=.05+.1*i
		luz(eixo_vento(p,u,h),1.15*largura_vento(u,h),Color("0d0c29"),.95,.81)
	for j in 13:
		espiral(p,(j+fposmod(rel*2.43,1.))/13.,h)
	for i in 37:
		var u:=fposmod(.618*i+rel*.173,1.)
		var a:=rel*3.64+u*4.6+i*2.41
		if cos(a)<-.1:continue
		var r:=largura_vento(u,h)*1.21
		var q:=eixo_vento(p,u,h)+Vector2(sin(a)*r,r*.13*cos(a)-.216*r*sin(a))
		var v:=Vector2(cos(a)*r*.27,-1.6-.054*r*sin(a))
		linha(q-v,q,Color("9cbdfc",sin(PI*u)*.41),.84+i%3*.32)
		if i%5==0:linha(q,q+Vector2.from_angle(rel*7.+i)*(3.+u*7.),Color("352843",sin(PI*u)),3.)
	orbita(p,h,true)
	for lado in [-1.,1.]:
		var q:=p+Vector2(14.*lado,3.)
		espuma(q,98.,22.+4.*sin(5.*rel+lado),rel*2.+lado,.83)
		spray(q,rel*1.2+lado,72.,lado,.9)
	vapor(p-Vector2(8.,0.),9,1.5,26.,Color("b5eaff"))


func emergir(id:int,p:Vector2,h:float,parte:float,t:float,tonalidade:Color,pe:float)->Vector2:
	# Nunca desenhe o corpo inteiro para depois cobri-lo com uma linha.
	# A região visível termina na lâmina móvel da água. A faixa debaixo é uma reflexão invertida.
	var uv:Rect2=REGIOES[id]
	var atlas:String=FOLHAS[id/9]
	var w:=h*uv.size.x/uv.size.y
	var q:=p-Vector2(0.,h*parte)
	if parte<=.004:return q
	var visivel:=Rect2(uv.position,Vector2(uv.size.x,uv.size.y*parte))
	reflexo_molhado(atlas,visivel,p,h*parte,minf(34.,pe-p.y-2.),.51,true)
	luz(p,w*.61,Color("060c29"),.77,.082)
	# Uma pequena borda irregular recorta a parte submersa da criatura.
	var margem:=minf(4.,h*parte)
	var passo:=margem*uv.size.y/h
	if h*parte>margem:
		var de:=Rect2(uv.position,Vector2(uv.size.x,visivel.size.y-passo))
		c.draw_texture_rect_region(tex[atlas],Rect2(q.x-w*.5,q.y,w,h*parte-margem+.35),de,tonalidade)
	for i in 16:
		var y:=clampf(.72+.26*cos(t*4.+i*1.44),.05,1.)
		var parte_uv:=Rect2(uv.position.x+uv.size.x*i/16.,visivel.end.y-passo,uv.size.x/16.,y*passo)
		var alvo:=Rect2(p.x+w*(i/16.-.5),p.y-margem,w/16.+.12,margem*y)
		c.draw_texture_rect_region(tex[atlas],alvo,parte_uv,tonalidade*Color("7799c6"))
	estela(p,w*.88,AZUL)
	espuma(p,w*.69,5.+h*.025,t*2.1,.58)
	return q

func passagem_marinha(id:int,p:Vector2,h:float,fracao:float,delta:float,pe:float,plano:int,op:float)->void:
	var t:=rel+id*2.51
	var fase:=delta/689.
	var cor:Color=[Color("999cc8"),Color("b3bde0"),Color("ccd3f3")][plano]
	cor.a=op
	var w:float=h*REGIOES[id].size.x/REGIOES[id].size.y
	if id in [Ator.NAVIO,Ator.VELEIRO,Ator.BARQUEIRO]:
		navegar(id,p,h,fracao,t,cor,pe)
		return
	if id==Ator.CICLONE:
		tromba(p,h)
		return
	p.y+=2.*sin(t*2.42)
	fracao+=.016*sin(3.33*t)
	var subida:=0.
	match id:
		Ator.MERGULHADOR:
			subida=smoothstep(-1.82,-.29,fase)*(1.-smoothstep(.51,1.62,fase))
			fracao=clampf(.045+.495*subida+.033*sin(t*3.82),.0,.57)
			for i in 16:
				var u:=fposmod(.162*i+t*(.57+.024*(i%4)),1.)
				var q:=p+Vector2(-41.+sin(i*5.76-u*4.)*20.,4.-u*(34.+88.*subida))
				arco(q,1.8+i%4,0.,TAU,Color(AZUL,(1.-u)*.88),1.)
				disco(q-Vector2(.72,.95),.9,Color(NEVE,1.-u))
		Ator.TUBARAO:
			subida=smoothstep(-1.03,-.14,fase)*(1.-smoothstep(.08,1.03,fase))
			fracao=.005+.91*subida
			p.x-=62.*subida
			if subida<.05:
				estela(p,89.,NEVE)
				return
		Ator.ABISMO:
			fracao=.04+.88*smoothstep(-1.92,-.27,fase)*(1.-smoothstep(.8,1.97,fase))
		Ator.POLVO,Ator.LAGO,Ator.JACARE:fracao-=.18+.13*cos(t*2.57)
		Ator.SUBMARINO:fracao=.59+.23*sin(t*2.)
		Ator.ENGUIA:
			var salto:=clampf((fase+.61)/1.39,0.,1.)
			var v:=sin(salto*PI)
			p.x-=37.*v
			var elevacao:float=1.73*v
			if elevacao>=1.:
				var altura:=h*(elevacao-1.)
				var pos:=p-Vector2(0,altura)
				var giro:=cos(salto*PI)*.44*minf(1.,altura/21.)
				peca("criaturas",REGIOES[16],pos,h,giro,false,cor,Vector2(.5,1.))
				var meio:=pos-Vector2(0,h*.52)
				luz(meio,w*.46,AZUL,.22)
				if sin(t*21.)>0.:arco_vivo(meio-Vector2(27.,-14.),meio+Vector2(53.,-22.),MUSGO,.4,6.)
				estela(p,w,AZUL)
				return
			fracao=elevacao
			if elevacao<.005:
				estela(p,w*.83,AZUL)
				return
			spray(p,t,57.)
	var topo:=emergir(id,p,h,clampf(fracao,.0,1.),t,cor,pe)
	match id:
		Ator.MERGULHADOR:
			# Visor, cone de luz e bolhas seguem o próprio escafandro.
			var visor:=topo+Vector2(1.,h*.175)
			var intensidade:=smoothstep(.20,.31,fracao)
			if intensidade>.0:
				feixe(visor,PI+.28*sin(t*1.88),202.*intensidade,MEL,48.,.29*intensidade)
				estrela(visor,31.+3.*sin(t*7.),MEL,intensidade*.79)
				luz(p,53.,MEL,.34*intensidade,.103)
			if subida>.05 and subida<.79:spray(p,t,51.)
		Ator.TUBARAO:
			spray(p,t*1.86,w*.7)
			if fracao>.21:disco(topo+Vector2(-w*.214,h*.133),1.7,NEVE)
		Ator.BARRIS:
			estela(p+Vector2(40.,0),118.,NEVE)
		Ator.ABISMO:
			if fracao>.55:
				var olho:=topo+Vector2(-.074*w,.329*h)
				luz(olho,29.,MEL,.39)
				disco(olho+Vector2(4.*sin(t*2.),-3.),2.2,NEVE)
		Ator.SUBMARINO:
			var q:=topo+Vector2(w*.025,h*.081)
			estrela(q,11.,MEL)
			feixe(q,PI+.28*sin(t*1.65),131.,MEL,36.,.21)
		Ator.POLVO,Ator.JACARE:
			spray(p,t*.66,w*.43)

func canal_vivo(area:Rect2,local:float,agua:float,pe:float)->void:
	var fundo:=maxf(45.,pe-agua)
	for i in 58:
		var v:=fposmod(.51298*i+.061,1.)
		var y:=agua+fundo*v
		var x:=fposmod(178.341*i-local*(.112+.146*v)-rel*(6.+9.*v)-189.-area.position.x+110.,1497.)+area.position.x-110.
		while x<=area.end.x+110.:
			var q:=Vector2(x,y+sin(i+rel*2.43)*v*2.8)
			var op:=.12+.26*(.5+.5*cos(i+rel*2.63))
			cintilar(q,48.+111.*v,2.+5.*v,rel+i,Color("a8e7ff"),op)
			x+=1497.
	for plano in 3:
		for info in CANAL[plano]:
			var farol:bool=info[0]==Ator.FAROL
			var vel:float=BAIRRO[3] if farol else CORRENTE[plano]
			var margem:=615. if farol else 536.
			var x:=primeira_mare(local,info[1],vel,area.position.x-margem)
			while x<area.end.x+margem:
				var delta:float=(HordeRun.ANCHOR+185.-x)/vel
				if farol:posto_costeiro(apoio_farol(delta,agua),info[2])
				else:
					var p:=Vector2(x,agua+fundo*float(PROFUNDIDADE[plano]))
					passagem_marinha(info[0],p,info[2],info[3],delta,pe,plano,1.)
				x+=REFLUXO*vel


