extends RefCounted
## A Última Badalada. As peças e os perigos usam a coordenada da rua, em pixels.
## Só se agenda uma volta de cada vez. A pista segue viva quando se erra.
# Cada setor guarda referências ao túnel real do corredor. Não há outro relógio para a arte.
var setores:Array[Dictionary]=[]
var fim:=0.
var entrada:=0.
var saida:=0.
var inicio:=0.
var setor:=0
var proxima_peca:=0.
var numero_inicial:=0
var reservas:Array[Dictionary]=[]
var fila:=0
const NOMES=["Pátio das Bobinas","Casa das Turbinas","Galeria dos Relés"]
const CICLO=["onda","arco","caixa","onda","arco","onda","caixa","arco","onda","arco","caixa","onda"]
var objetos:Array[Dictionary]=[]
var volta:=0
var passagem:=0
var alimentado:=false
var tem_fusivel:=false
var contato_lido:=false
var fusiveis_vistos:=0
var trilho:=0.
var canal:=false
var origem:=0.
var marco:=0
var meta:=6
var proximidade:=0.
var vindo:=0
var falhas:=0
var fim_janela:=-1.
var disponivel:=-1.
var aviso:=""
var aviso_fim:=0.
var brilho:=-4.
var centro:=Vector2.ZERO
var positivo:=true
var toque_antes:=0
var som_curto:=0
var no_canal:=0.
var distancia_antes:=0.
var proximo:=0.
var tom:=0

func trecho()->int:
	return setor

func criar(r,base:float,alvo:String,altura:bool)->void:
	objetos.append({"alvo":alvo,"base":base,"alto":altura,"feito":false,"ok":false,
		"disse":false,"instante":-10.,"at":r.ANCHOR+base-r.world_px})

func moeda(r,dist:float,n:int,alt:float=54.)->void:
	var linha:int=r.new_coin_row(n)
	for i in n:
		var p:float=dist+i*HordeBalance.COIN_SPACING
		r.add_entity("coin",r.ANCHOR+p-r.world_px,r.FLOOR-alt).coin_row=linha

func abastecer(r)->void:
	# Só materializa a janela visível e uma margem à frente. Não acumular civis a quilômetros da câmera.
	while fila<reservas.size() and reservas[fila].x<r.world_px+maxf(2250.,r.view_right+640.):
		var item:Dictionary=reservas[fila]
		if item.has("obstaculo"):
			var x:float=r.ANCHOR+item.x-r.world_px
			if item.obstaculo=="gap":
				var largura:float=149.+13.*r.story_course.city_difficulty
				r.add_entity("gap",x-largura*.5,r.FLOOR,0,largura)
			else:r.add_entity(item.obstaculo,x,r.FLOOR)
		elif item.n>0:moeda(r,item.x,item.n,item.y)
		elif volta<=2 or r.active_count()<5:
			var vizinho=r.add_entity("civilian",r.ANCHOR+item.x-r.world_px,r.FLOOR,item.tipo,70.,true)
			vizinho.vx=0.
		fila+=1

func tracar_setor(r,t:Dictionary,j:int,grau:int)->void:
	var v:float=HordeDirector.stage_speed(t.number-1)
	var segmento:float=t.entry-t.inicio
	var rng:RandomNumberGenerator=r.course_rng
	var segunda:bool=r.city_signals.size()==1
	# Ritmos diferentes por setor. O último reserva espaço para as duas leituras do circuito.
	var quantidade:int=[12,15,18][grau]+j+(1 if segunda else 0)
	var espaco:float=(segmento-v*(7.6 if j==2 else 4.55))/(quantidade-1)
	var anterior:=""
	var serie:=0
	reservas.append({"x":t.inicio+v*1.13,"n":0,"tipo":(j+volta)%3})
	for i in quantidade:
		var base:float=t.inicio+v*3.03+i*espaco+rng.randf_range(-.06,.06)*espaco
		var tipo:String=["caixa","arco","bobina","arco","bobina","caixa","arco","bobina"][posmod(i+j+volta,8)]
		if i>1 and rng.randf()<.46:tipo=["caixa","bobina","arco"][rng.randi_range(0,2)]
		if i==0 and j==0:tipo="bobina" if volta%2 else "arco"
		if tipo==anterior or (serie>=2 and tipo!="arco"):tipo="arco" if anterior!="arco" else "bobina"
		# Um perigo por posição. Mantém o ritmo e reserva as janelas do fusível.
		if i in [2,5,9]:
			tipo=["gap","bomb","crate"][posmod([2,5,9].find(i)+j+volta-1,3)]
			reservas.append({"x":base,"obstaculo":tipo})
		serie=0 if tipo=="arco" else serie+1
		anterior=tipo
		criar(r,base,tipo,tipo!="arco")
		if i==6:
			reservas.append({"x":base+espaco*.44,"n":0,"tipo":(j+volta+1)%3})
		elif volta<=2 and i%4==1:
			reservas.append({"x":base+espaco*.42-78.,"n":4,"y":57.})
	if j==2:
		criar(r,t.entry-1.91*v,"contato",segunda)
		proxima_peca=t.entry+t.length*.34
		criar(r,proxima_peca,"fusivel",not segunda)
	else:
		var alto:bool=(volta+j)%2==0
		criar(r,t.entry+t.length*.46,"bobina" if alto else "arco",alto)
		if volta<=2:reservas.append({"x":t.entry+t.length*.74,"n":4,"y":55.})

func programar(r)->void:
	volta+=1
	alimentado=false
	contato_lido=false
	tem_fusivel=false
	aviso=""
	setor=0
	reservas.clear()
	fila=0
	# A posição inicial vem da saída anterior, nunca do quadro de renderização que a ultrapassou.
	if volta==1:
		numero_inicial=r.completed_tunnels
		fim=0.
	if r.tunnels.size()>3:
		r.tunnels=r.tunnels.slice(-1)
	setores.clear()
	for j in 3:
		var numero:int=numero_inicial+3*(volta-1)+1+j
		var antes:=fim
		r.schedule_tunnel(numero,antes+HordeRun.tunnel_spacing(numero))
		var t:Dictionary=r.tunnels.back()
		t.inicio=antes
		t.setor=j
		t.volta=volta
		t.saida=t.entry+t.length
		# As recompensas são distribuídas manualmente e não podem cobrir o contato ou o painel.
		t.rewards_spawned=true
		fim=t.saida
		setores.append(t)
		tracar_setor(r,t,j,int(r.story_course.city_difficulty))
	r.story_course.meters=maxi(r.story_course.meters,ceili(fim/30.))
	atualizar_trecho(r)

func atualizar_trecho(r)->void:
	while setor<2 and r.world_px>=setores[setor].saida:setor+=1
	var t:Dictionary=setores[setor]
	entrada=t.entry
	saida=t.saida
	inicio=t.inicio
	trilho=r.world_px-inicio
	passagem=3*(volta-1)+setor+int(r.world_px>=entrada)
	abastecer(r)

func altura_minima(alvo:String,grau:int)->float:
	match alvo:
		"brasa":return 102.+grau*10.
		"onda":return 114.+grau*10.
		"bobina":return 137.+grau*7.
		"caixa":return 88.+grau*9.
		_:return 112.+grau*11.

func analisar(g,b)->void:
	var r=g.runner
	if r.dead or r.leader_index()<0:return
	var d:float=r.world_px
	var delta:float=maxf(.0,d-distancia_antes)
	distancia_antes=d
	var dt:=delta/maxf(1.,r.speed)
	var lider:Dictionary=r.members[r.leader_index()]
	var h:float=r.FLOOR-lider.y
	
	if canal:
		no_canal=d-origem
		preparar_ponte(r)
		if fugindo():
			var sumir:=forca_fuga(r.elapsed)
			proximidade=nivel_na_fuga*(1.-smoothstep(.07,.77,sumir))
			if sumir>=1.:
				g.story.reached_goal=false
				r.finish()
			return
		proximidade=move_toward(proximidade,float(marco)/float(meta),dt*.28)
		if som_curto<2 and b.t>=.36+som_curto*.60:
			b.som(g,"sino",-10.)
			som_curto+=1
		if disponivel>=0.:
			if b.t>=disponivel and fim_janela<0.:
				b.som(g,"eco",-3.)
				fim_janela=b.t+[1.76,1.32,.98][b.grau]
				toque_antes=r.jump_sequence
			if fim_janela>=0.:
				if b.t<=fim_janela and r.jump_sequence>toque_antes and h>=26. and lider.vy<0.:
					b.saltar_janela(g)
					return
				if b.t>fim_janela:
					fim_janela=-1.
					disponivel=-1.
					marco=meta-1
					brilho=r.elapsed
					b.som(g,"falha",-9.)
					if contar_erro(g,b):return
					feedback(r,"Janela perdida! Mais um desvio.",false)
					programar_onda(r,b.grau)
	else:
		if d>=fim:
			if r.city_signals.size()==2:
				b.iniciar(g)
				return
			programar(r)
		else:atualizar_trecho(r)
	for o in objetos:
		o.at=r.ANCHOR+o.base-d
		if o.feito:continue
		if canal and o.has("voo"):
			if not o.disse and o.at<=r.ANCHOR+o.voo+o.carga:
				o.disse=true
				b.som(g,"impulso",-8.)
			if not o.lancado and o.at<=r.ANCHOR+o.voo:
				o.lancado=true
				b.som(g,"estilha" if o.alto else "caldeira",-11.)
		elif canal and o.at<r.ANCHOR+r.speed*1.43 and not o.disse:
			o.disse=true
			b.som(g,"impulso",-16.)
		# A posição do líder e a altitude no mesmo passo da física decidem o contato.
		if o.at>lider.x:continue
		o.feito=true
		o.instante=r.elapsed
		var a:String=o.alvo
		# O dano e as perdas são tratados pela colisão comum de cada integrante.
		if a in ["gap","bomb","crate"]:
			o.ok=h>0.
			continue
		var ok:bool=h>=altura_minima(a,b.grau) if o.alto else h<=([59.,38.,25.][b.grau] if a in ["arco","fulgor"] else 44.)
		centro=Vector2(o.at,r.FLOOR-(227. if o.alto else 68.))
		brilho=r.elapsed
		o.ok=ok
		if a=="contato":
			contato_lido=true
			alimentado=ok
			feedback(r,("Contato feito! " + ("Fique no chão." if o.alto else "Salte até o fusível.")) if ok else "Sem contato. Tente na próxima volta.",ok)
			b.som(g,"trava" if ok else "falha",-8.)
		elif a=="fusivel":
			fusiveis_vistos+=1
			o.ok=ok and alimentado
			tem_fusivel=o.ok
			if not tem_fusivel or r.city_signals.is_empty():
				criar(r,entrada+(saida-entrada)*.81,"bobina",true)
			if tem_fusivel:
				preload("res://scripts/city_story_course.gd").collect(r,r.city_signals.size(),centro)
				b.som(g,"recebe",-5.)
				feedback(r,"Dois fusíveis! Vá ao painel." if r.city_signals.size()==2 else "Primeiro fusível! Inverta a altura na volta.",true,2.6)
			else:
				b.som(g,"falha",-10.)
				feedback(r,"Fusível perdido. Outra volta!" if alimentado else "Campo ativo! Repita o circuito.",false,2.5)
		else:
			if canal:
				marco=clampi(marco+(1 if ok else -1),0,meta)
				if marco==meta:disponivel=b.t+1.86
			if ok:
				b.som(g,"recebe",-18.)
				feedback(r,"A torre se aproxima!" if canal else "Passagem livre!",true,.86)
			else:
				var tamanho:int=r.active_count()
				r.damage(r.leader_index(),"canal" if canal else "circuito")
				var perdeu:bool=r.active_count()<tamanho
				b.dano=.55
				b.som(g,"falha",-10.)
				feedback(r,("−1 na horda. " if perdeu else "Impacto! ")+("A torre recuou." if canal else ("Fique no chão." if a=="arco" else "Pule mais alto.")),false,1.32)
			if canal:
				if not ok and contar_erro(g,b):return
				if marco<meta:programar_onda(r,b.grau)
		break
	while not objetos.is_empty() and objetos.front().at<r.view_left-470.:objetos.pop_front()

func feedback(r,msg:String,bom:bool,duracao:=1.44)->void:
	aviso=msg
	positivo=bom
	aviso_fim=r.elapsed+duracao

# A fuga depende dos erros deste canal. A distância percorrida nunca força
# a vitória, a volta à subestação ou uma tela de transição.
const LIMITE_ERROS=[5,4,3]
const DURACAO_FUGA=2.38
const PODERES=["brasa","fulgor"]
var limite_erros:=4
var fuga_em:=-1.
var nivel_na_fuga:=0.
var disparos:=0
var ultimo_poder:=false
var ultimo_alvo:=""
var porticos:Array[int]=[]
var proximo_portico:=0
const VAO=372.

func fugindo()->bool:
	return fuga_em>=.0

func forca_fuga(agora:float)->float:
	return clampf((agora-fuga_em)/DURACAO_FUGA,.0,1.) if fugindo() else .0

func erros_restantes()->int:
	return maxi(0,limite_erros-falhas)

func contar_erro(g,b)->bool:
	if fugindo():return true
	falhas+=1
	if erros_restantes()>0 or g.runner.dead or g.runner.leader_index()<0:return false
	var r=g.runner
	fuga_em=r.elapsed
	nivel_na_fuga=proximidade
	fim_janela=-1.
	disponivel=-1.
	positivo=false
	objetos.clear()
	b.som(g,"retorno",-5.)
	feedback(r,"O guardião está fugindo!",false,DURACAO_FUGA)
	return true

func abrir_canal(r,grau:int)->void:
	canal=true
	aviso=""
	origem=r.world_px
	distancia_antes=origem
	no_canal=0.
	centro=Vector2.ZERO
	brilho=-10.
	objetos.clear()
	meta=[5,7,9][grau]
	limite_erros=LIMITE_ERROS[grau]
	marco=0
	proximidade=0.
	falhas=0
	fuga_em=-1.
	nivel_na_fuga=.0
	vindo=0
	tom=0
	positivo=true
	disparos=0
	ultimo_poder=false
	ultimo_alvo=""
	disponivel=-1.
	fim_janela=-1.
	som_curto=0
	aviso_fim=0.
	porticos.assign([0,10])
	proximo_portico=20
	programar_onda(r,grau)

# Só decidir se haverá pórtico antes de ele entrar na tela. Os arcos
# já visíveis não somem ao mudar a intensidade e nunca tapam um disparo.
func preparar_ponte(r)->void:
	var x0:float=ceilf((origem+1210.)/VAO)*VAO-r.world_px
	while not porticos.is_empty() and x0+porticos.front()*VAO<r.view_left-VAO-250.:
		porticos.pop_front()
	while x0+proximo_portico*VAO<maxf(2100.,r.view_right+VAO+360.):
		if marco==0 and not fugindo():porticos.append(proximo_portico)
		proximo_portico+=10

static func ritmo(grau:int,n:float)->float:
	return lerpf([3.24,2.78,2.44][grau],[2.20,1.91,1.73][grau],smoothstep(.0,1.,n))

func programar_onda(r,grau:int)->void:
	if fugindo() or disponivel>=0. or r.dead:return
	var n:=float(marco)/float(meta)
	var variante:String=CICLO[vindo%CICLO.size()]
	# Um feitiço ocupa o lugar do obstáculo. Nunca exigir pulo e chão juntos.
	var poder:=n>=.36 and (not ultimo_poder or n>=.67)
	if poder:
		variante=PODERES[disparos%2]
		disparos+=1
	elif vindo>=3:
		variante=["onda","arco","caixa"][r.course_rng.randi_range(0,2)]
		if variante==ultimo_alvo:variante="arco" if variante!="arco" else "onda"
		if tom==2 and variante=="arco":variante="caixa"
	var subir:=variante not in ["arco","fulgor"]
	ultimo_poder=poder
	ultimo_alvo=variante
	tom=1 if subir else 2
	var intervalo:float=ritmo(grau,n)+r.course_rng.randf_range(-.055,.055) if vindo>0 else 3.36
	proximo=r.world_px+maxf(1000.,r.speed*intervalo)
	criar(r,proximo,variante,subir)
	if poder:
		var o:Dictionary=objetos.back()
		# Do primeiro brilho até tocar o líder, tudo segue a mesma medida
		# em pixels da pista. A pausa e as mudanças de velocidade valem para o tiro.
		o.voo=r.speed*lerpf(1.24,.88,n)
		o.carga=r.speed*lerpf(.66,.51,n)
		o.lancado=false
	elif vindo<meta and vindo%2==1:
		moeda(r,proximo-645.,4,54.)
	vindo+=1
	r.story_course.meters=ceili(proximo/30.)+126

func poder_atual()->Dictionary:
	if objetos.is_empty():return {}
	var o:Dictionary=objetos.back()
	if o.feito or not o.has("voo") or o.at-HordeRun.ANCHOR>o.voo+o.carga:return {}
	return o

static func etapa_tiro(o:Dictionary)->float:
	# -1 a 0 carrega na mão, de 0 a 1 viaja até o líder.
	var falta:float=o.at-HordeRun.ANCHOR
	if falta>o.voo:return clampf((o.voo-falta)/o.carga,-1.,.0)
	return clampf(1.-falta/o.voo,.0,1.)

