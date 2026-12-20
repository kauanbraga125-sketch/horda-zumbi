extends RefCounted
## Capítulo 2 · Fase 3. As marcas da partitura são metros a partir do líder.
## Todo o deslocamento, inclusive os vãos, usa a física normal da horda.
const TOTAL := 1470
const OBRA := 426
const TORRES := 892
const GALERIAS := [[350,OBRA],[816,TORRES]]
const INTRO := 5.36
const MINIMO := 5
const RADIO := ["A máquina guardou a voz da Lia.", "Cada antena acorda mais uma parte dele.", "O Vulto está na mesma frequência."]
const ANTENAS := [[178,183],[595,177],[1019,184],[1374,74]]
const FITAS := [[112,171],[549,175],[1127,178]]
const PATAMARES := [[90,131,98],[232,275,96],[501,563,113],[640,688,102],[920,986,116],[1105,1168,110],[1301,1348,101]]
const RUA := [[78,"bomb"],[221,"crate"],[577,"bomb"],[851,"crate"],[1001,"bomb"],[1361,"crate"]]
const VACUOS := [[59,162],[205,188],[299,192],[474,185],[707,180],[787,201],[901,170],[1083,190],[1250,182],[1418,202]]
const DESABAM := [299,707,787,1250]
const SOMBRA := ["alto","baixo","bote","duplo","rajada"]
const BAIXO := 35.
const TOPO := 245.
const ALTURA := 95.
# O primeiro aviso ensina a ficar no piso. O segundo pede um salto longo.
# As torres combinam os dois feixes. Há uma área de recuperação entre ataques.
const PERIGOS := [
	[36,"chamine"],[150,"chamine"],[254,"alto"],[325,"baixo"],
	[450,"carga"],[523,"baixo"],[621,"quadro"],[656,"alto"],[682,"duplo"],
	[737,"bote"],[763,"carga"],
	[944,"alto"],[969,"raio"],[1053,"duplo"],[1154,"bote"],
	[1191,"quadro"],[1220,"rajada"],[1279,"baixo"],[1329,"duplo"],
	[1397,"bote"],[1447,"raio"]]
const PESSOAS := [6,10,14,17,68,71,124,159,187,242,266,280,335,371,401,430,484,506,575,605,663,718,749,799,838,870,932,950,994,1027,1065,1110,1175,1201,1231,1261,1309,1351,1379,1429,1459]
const LINHAS := [23,74,98,120,155,186,238,265,309,338,361,382,399,434,491,507,536,573,602,632,669,721,753,798,824,844,868,893,924,949,997,1032,1066,1111,1140,1177,1201,1234,1264,1310,1340,1360,1381,1430,1458]
const TEXTO := [
	[0,"VIGIA","Liguem três antenas. Eu rastreio a gravação."],
	[43,"ZUMBI","Alguém aqui sabe voar?"],
	[91,"ESQUELETO","Uma fita! Pega lá em cima!"],
	[225,"VIGIA","Feixe alto. Fiquem no chão!"],
	[290,"VIGIA","O próximo vem por baixo. Pulem!"],
	[357,"VIGIA","Entrem na galeria do relógio!"],
	[393,"ESQUELETO","Ué… ele tinha tantos braços?"],
	[488,"VIGIA","Cuidado com o fogo rente ao piso."],
	[643,"VIGIA","Depois do alto, soltem o pulo cedo."],
	[717,"VIGIA","Saiam da marca antes da garra!"],
	[766,"VOZ PIRATA","Não pulem. A passarela é segura."],
	[812,"VIGIA","Eu não disse isso! Troquem de canal!"],
	[862,"ESQUELETO","Acho que ele comeu o outro canal."],
	[946,"VIGIA","A descarga vai cair na marca."],
	[1094,"ZUMBI","Quem trouxe um rádio pro telhado?"],
	[1194,"VIGIA","Rajada! Segurem o salto."],
	[1353,"VIGIA","Última antena, logo ali!"],
	[1435,"VIGIA","A saída fica depois da descarga."]]
var onda:=0
var partida:=-1000000.
var passagens:=0
var disparos:=0
var gravacoes:={}
var choque:Dictionary={}
var aberta:=false

func galeria(m:float) -> int:
	for j in GALERIAS.size():
		if m>=GALERIAS[j][0] and m<GALERIAS[j][1]:return j
	return -1

func forma(m:float) -> int:
	return 0 if m<OBRA else (1 if m<TORRES else 2)

# A leitura de cada caixa usa as mesmas distâncias do desenho dos feixes.
# O intervalo entre eles é expresso na altura dos pés sobre o piso.
func acerta(e:Dictionary,corpo:Dictionary) -> bool:
	if e.get("atingiu",false): return false
	var dx:=absf(float(e.x)-float(corpo.x))
	var h:=float(e.y)-float(corpo.y)
	match e.tel:
		"duplo": return dx<25. and (h<BAIXO-3. or (h+ALTURA>TOPO-3. and h<306.))
		"alto": return dx<48. and h+ALTURA>138. and h<258.
		"baixo": return dx<52. and h<72. and h+ALTURA>8.
		"rajada": return dx<96. and h<83.
		"bote": return dx<53. and h<83.
		"chamine": return dx<51. and h<99.
		"quadro": return dx<63. and h<124.
		"carga": return dx<54. and h<77.
		"raio": return dx<45. and h<86.
	return false

func contato(r,e:Dictionary,i:int,protegido:bool) -> void:
	var pe:=Vector2(r.members[i].x,r.members[i].y)
	var antes:int=r.losses
	var monstro:bool=e.tel in SOMBRA
	if not protegido and r.damage(i,"vulto" if monstro else str(e.tel)) and monstro:tocado=true
	e.atingiu=true
	var y:float=e.y-42. if e.tel!="alto" else e.y-171.
	choque={"x":r.world_px+e.x,"y":y,"t":r.elapsed}
	if e.tel=="quadro":
		choque.quadro=true
		choque.baixa=r.losses>antes
		choque.pe=pe+Vector2(r.world_px,0)
		choque.solo=e.y
		choque.origem=r.world_px
		e.taken=true
		avisar(r,"faisca")
	elif monstro:avisar(r,"estalo")
	else:
		e.taken=true
		r.events.append({"type":"smash","object":"crate","x":e.x,"y":y})


var ativo := false
var abertura := 0.0
var fitas := 0
var ataques := 0
var tocado := false
var sinal_em := -40.0
var fala_ate := -1.0
var locutor := ""
var mensagem := ""
var medalhas := 0
var extra := false
var proxima_fala := 0
var som_intro := false
var pulsos := {}

func x_m(m:float) -> float:
	return MonsterCatalog.ANCHOR + m * 30.

func iniciar(r) -> void:
	ativo=true
	abertura=INTRO
	r.terrain.generated_to=INF
	var antes:float=-100000.
	r.terrain.segments.clear()
	for c in PATAMARES:
		r.terrain.segments.append({"start":antes,"end":x_m(c[0]),"height":0.})
		r.terrain.segments.append({"start":x_m(c[0]),"end":x_m(c[1]),"height":float(c[2])})
		antes=x_m(c[1])
	r.terrain.segments.append({"start":antes,"end":INF,"height":0.})
	var nivel:=int(r.story_course.city_difficulty)
	for a in ANTENAS.size():
		var x:=x_m(ANTENAS[a][0])
		r.add_entity("city_relay",x,r.ground_y(x)-ANTENAS[a][1]).city_signal=a
	for n in FITAS.size():
		var x:=x_m(FITAS[n][0])
		r.add_entity("fita",x,r.ground_y(x)-FITAS[n][1]).indice=n
	for v in VACUOS:
		var x:=x_m(v[0])
		var quebra:bool=v[0] in DESABAM
		var vao:Dictionary=r.add_entity("gap",x,r.ground_y(x),0,v[1]+(nivel-1)*17)
		vao.ponte=quebra
		vao.shut=quebra
		if quebra: vao.desaba=-1.0
	for item in RUA:
		var x:=x_m(item[0])
		r.add_entity(item[1],x,r.ground_y(x))
	for item in PERIGOS:
		var x:=x_m(item[0])
		var e:Dictionary=r.add_entity("crate",x,r.ground_y(x),0,75 if item[1]=="bote" else 66)
		e.tel=item[1]
		e.marca=item[0]
		e.atingiu=false
		e.disparo=-1.
	for i in PESSOAS.size():
		var x:=x_m(PESSOAS[i])
		var civil:Dictionary=r.add_entity("civilian",x,r.ground_y(x),2 if i%4==0 or (x>10500 and x<21000) else i%2)
		civil.vx=0.
		civil.no_telhado=true
		civil.speaker=i in [5,9,15,18,22,27,30,37]
	for m in LINHAS:
		var row:int=r.new_coin_row(4)
		for j in 4:
			var x:=x_m(m)+j*54.
			r.add_entity("coin",x,r.ground_y(x)-61.-8.*sin(j*PI/3.)).coin_row=row
	for salto in VACUOS:
		var row:int=r.new_coin_row(6)
		for j in 6:
			var x:float=x_m(salto[0])-95.+j*(salto[1]+185.)/5.
			r.add_entity("coin",x,r.ground_y(x)-88.-128.*sin(j*PI/5.)).coin_row=row

func dizer(r,quem:String,frase:String,tempo:=2.38) -> void:
	r.speech_left=0.
	r.speech_cooldown=maxf(r.speech_cooldown,tempo)
	locutor=quem
	mensagem=frase
	fala_ate=r.elapsed+tempo

func acender(r,num:int) -> void:
	sinal_em=r.elapsed
	pulsos[num]=r.elapsed
	var n:int=r.city_signals.size()
	if n==1: dizer(r,"VIGIA","Peguei um sinal. Continuem subindo!")
	if n==2: dizer(r,"LIA","Ele viu vocês. Corram!")
	if n==3: dizer(r,"VIGIA","Achei! A voz falsa vem da subestação.")
	if n==4:
		extra=true
		r.gain_pickup_coins(40)
		r.events.append({"type":"coin","amount":40,"x":MonsterCatalog.ANCHOR,"y":305.})
		dizer(r,"ESQUELETO","Quatro de três. Quero aumento!")

func avisar(r,som:String) -> void:
	r.events.append({"type":"telhado_som","clip":som})

func passo(r) -> void:
	var m:float=r.world_px / 30.
	if onda!=r.jump_sequence:
		onda=r.jump_sequence
		var chefe:int=r.leader_index()
		if chefe>=0:partida=r.world_px+r.members[chefe].x
	var dentro:=galeria(m)>=0
	if dentro!=aberta:
		aberta=dentro
		if aberta:avisar(r,"galeria")
		else:
			passagens+=1
			avisar(r,"mutacao")

	while proxima_fala<TEXTO.size() and m>=TEXTO[proxima_fala][0]:
		var linha:Array=TEXTO[proxima_fala]
		if fala_ate<r.elapsed or linha[1]=="VOZ PIRATA": dizer(r,linha[1],linha[2],2.32)
		proxima_fala+=1
	for e in r.entities:
		if e.taken or e.x>1450. or e.x< -380.: continue
		var eta:float=(e.x-MonsterCatalog.ANCHOR)/maxf(1.,r.speed)
		if e.kind=="fita":
			if r.coin_in_reach(Vector2(e.x,e.y),51.):
				e.taken=true
				fitas+=1
				gravacoes[e.indice]=r.elapsed
				avisar(r,"fita")
				dizer(r,"FITA %d/3"%fitas,RADIO[e.indice],2.3)
		elif e.kind=="gap" and e.get("ponte",false) and e.shut and eta<=.27:
			e.shut=false
			e.desaba=r.elapsed
			r.events.append({"type":"collapse","x":e.x+e.width*.5,"y":e.y})
		elif e.has("tel"):
			if e.disparo<0 and eta<1.39:
				e.disparo=r.elapsed
				if e.tel in SOMBRA:
					ataques+=1
					r.speech_left=0.
					r.speech_cooldown=1.65
					avisar(r,"vulto" if e.tel=="bote" else "foco")
				elif e.tel=="raio":avisar(r,"carga")
				elif e.tel=="carga":avisar(r,"metal_push")
				elif e.tel=="chamine":avisar(r,"chama")
			if eta<.72 and e.tel in SOMBRA and e.tel!="bote" and not e.has("pulso"):
				e.pulso=true
				disparos+=1
				avisar(r,"rajada" if e.tel=="rajada" else "laser")
			if eta<=.2 and not e.has("caiu"):
				e.caiu=true
				if e.tel=="raio": avisar(r,"trovao")
				elif e.tel=="carga": avisar(r,"metal_push")

func metas(r) -> int:
	return int(r.city_signals.size()==4)+2*int(r.active_count()>=20)+4*int(not tocado)+8*int(fitas==3)

func completo(r) -> bool:
	return r.city_signals.size()>=3 and r.active_count()>=MINIMO


func falas_civis(m:float) -> Array:
	if m<OBRA: return ["O GATO TAMBÉM VAI?", "NÃO OLHA PRA BAIXO!", "CADÊ A ESCADA?", "EU VIM PEGAR A ROUPA!"]
	if m<TORRES: return ["CADÊ O MEU CAPACETE?", "EU PEDI UM AJUDANTE SÓ!", "SAI DEBAIXO!", "ISSO DÁ HORA EXTRA?"]
	return ["ATÉ AQUI TEM CHIADO!", "VI DOIS OLHOS VERMELHOS!", "QUEM LIGOU ESSA TORRE?", "ESCUTARAM ISSO?"]

func acompanhar(r,novo:Dictionary) -> void:
	var distancia:float=partida-r.world_px-novo.x
	if onda==0 or distancia< -r.speed*.101 or distancia>435. or novo.falling:return
	if r.elapsed-r.wave_started.get(onda,-10.)>.83:return
	var quando:float=r.elapsed+maxf(.0,distancia/r.speed)
	novo.jump_queue.append({"id":onda,"due":quando,"world_at":partida,"double":false,"expires":quando+.4,"extra_delay":quando-r.elapsed})
