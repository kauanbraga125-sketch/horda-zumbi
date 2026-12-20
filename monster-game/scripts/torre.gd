extends RefCounted
## A Última Badalada. Um único relógio de simulação para entrada, som e imagem.
## A corrida normal chega ao painel. Só o reencontro encerra a missão.
const Desenho=preload("res://scripts/torre_arte.gd")
enum Parte { RUA, PAINEL, CANAL, SALTO, ENTRADA, DUELO, QUEDA, PORTA, ABRACO, INDUSTRIA, FIM }
enum Golpe { AVISO, VINDO, CARGA, VOLTA, IMPACTO, FALHA, PAROU, BOTE }
const EIXO=Vector2(292,333)
const RAIO=178.
const Circuito=preload("res://scripts/circuito_torre.gd")
const TECLAS=[KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_W,KEY_S,KEY_A,KEY_D]
const PAUSA=Rect2(1187,13,80,69)
const SONS=["sino","eco","impulso","caldeira","trava","recebe","estilha","falha","retorno","porta","motor","sirene","chuva","oficina","reencontro"]
var arte:=Desenho.new()
var ligada:=false
var fase:=Parte.RUA
var golpe:=Golpe.AVISO
var t:=0.
var tempo:=0.
var total:=0.
var idade:=0.
var grau:=1
var rota:=Circuito.new()
var reserva:Array[int]=[]
var bloqueou:=false
var tentou:=false
var sinais:=false
var perdido:=-1
var retaliacao:=1
var aparou:=false
var contra:=0
var saida_y:=0.
var isca:=0.
var sentido:=1.
var firmou:=0.
var desarmou:=false
var atraso_escudo:=0.
var curso_giro:=1.5
var ataques_na_tranca:=0
var dano:=0.
var integridade:=3
var trancas:=0
var tentativas:=0
var ataques:=0
var frente:=0.
var angulo:=0.
var mira:=0.
var alvo:=Vector2.ZERO
var origem:=Vector2.ZERO
var destino:=Vector2.ZERO
var acertou:=false
var dedo:=-99
var eixos:={}
var motivo:=""
var espera:=0.
var nomes:Array[int]=[]
var trilha:=""
var log_som:Array=[]
var gravar:=false

func preparar(g,curso:Dictionary)->void:
	rota=Circuito.new()
	reserva.clear()
	ligada=curso.get("badalada",false)
	fase=Parte.RUA
	golpe=Golpe.AVISO
	idade=0.
	nomes.clear()
	tempo=0.
	total=0.
	t=0.
	dano=0.
	tentativas=0
	ataques=0
	perdido=-1
	trancas=0
	trilha=""
	log_som.clear()
	soltar()
	if not ligada:
		arte.limpar()
		return
	grau=clampi(int(curso.get("city_difficulty",1)),0,2)
	arte.carregar()
	rota.programar(g.runner)
	for nome in SONS:
		var id="torre_"+nome
		if g.sound.clips.has(id): continue
		var bytes:=FileAccess.get_file_as_bytes("res://assets/audio/avenida/torre-"+nome+".bin")
		var clip:=AudioStreamOggVorbis.load_from_buffer(bytes)
		clip.loop=nome in ["oficina","chuva"]
		g.sound.clips[id]=clip

func ativo()->bool:
	return ligada and fase>Parte.RUA and fase<Parte.FIM and fase!=Parte.CANAL

func soltar()->void:
	dedo=-99
	eixos.clear()

func som(g,nome:String,nivel:float=-8.)->void:
	g.sound.play("torre_"+nome,nivel)
	if gravar: log_som.append([total,nome,nivel])

func musica(g,nome:String)->void:
	trilha="torre_"+nome
	g.sound.set_music(trilha)
	if gravar:log_som.append([total,nome,1.])

func iniciar(g)->void:
	if ativo():return
	g.jump_touches.clear()
	g.jump_held=false
	g.runner.release_jump()
	g.sound.update_course(g.runner,false)
	g.sound.set_area(1,false)
	nomes.clear()
	for m in g.runner.members:
		if not m.falling and not m.get("agourinho_hidden",false):
			nomes.append(m.kind)
	troca(g,Parte.PAINEL)

func saltar_janela(g)->void:
	g.jump_touches.clear()
	g.jump_held=false
	g.runner.release_jump()
	g.sound.update_course(g.runner,false)
	g.sound.set_area(1,false)
	reserva.clear()
	for m in g.runner.members:
		if not m.falling and not m.get("agourinho_hidden",false):
			reserva.append(m.kind)
	nomes.assign(reserva)
	saida_y=g.runner.members[g.runner.leader_index()].y
	troca(g,Parte.SALTO)

func guardar_baixas(g)->void:
	# Durante o combate, nomes é a formação do checkpoint. Só se grava a tentativa vencida.
	var r=g.runner
	var n:=reserva.size()-nomes.size()
	for k in n:
		var i:int=r.leader_index()
		if i<0 or r.active_count()<=1:break
		r.members.remove_at(i)
		r.cached_active=-1
		r.losses+=1
		r.loss_causes["carrilhoneiro"]=int(r.loss_causes.get("carrilhoneiro",0))+1
	r.refresh_formation()

func janela_defesa()->float:
	return [.64,.48,.34][grau]-(.035*trancas)

func resta()->float:
	return tempo_raio()-idade

func na_batida()->bool:
	return golpe==Golpe.VINDO and resta()>=-.002 and resta()<=janela_defesa()

func bloquear(g)->void:
	if golpe!=Golpe.VINDO or tentou:return
	tentou=true
	bloqueou=na_batida() and alinhado()
	if bloqueou:
		som(g,"trava",-4.)
	else:
		motivo="Soltou cedo. Espere a faixa verde." if not na_batida() else "A ponta precisa estar no arco azul."

func troca(g,n:int)->void:
	fase=n
	t=0.
	soltar()
	match fase:
		Parte.PAINEL:
			musica(g,"chuva")
			som(g,"motor")
		Parte.CANAL:
			rota.abrir_canal(g.runner,grau)
			g.sound.update_course(g.runner,true)
			g.sound.set_area(g.runner.area(),true)
		Parte.SALTO:
			som(g,"impulso")
		Parte.ENTRADA:
			som(g,"caldeira")
			musica(g,"oficina")
		Parte.DUELO:
			nomes.assign(reserva)
			integridade=nomes.size()
			trancas=0
			# No normal, uma das duas correntes sorteada por tentativa. O difícil tem dois botes.
			retaliacao=randi_range(1,2)
			contra=0
			ataques_na_tranca=0
			ataques=0
			dano=0.
			angulo=0.
			mira=0.
			armar(g)
		Parte.QUEDA:
			guardar_baixas(g)
			som(g,"caldeira",-4.)
		Parte.PORTA:
			som(g,"porta")
			musica(g,"reencontro")
		Parte.ABRACO:som(g,"eco",-17.)
		Parte.INDUSTRIA:som(g,"sirene",-9.)
		Parte.FIM:
			g.story.reached_goal=true
			g.runner.finish()
			g.consume_run_events()

func avancar(g,dt:float)->void:
	var antes:=t
	tempo+=dt
	total+=dt
	t+=dt
	dano=maxf(0.,dano-dt)
	match fase:
		Parte.PAINEL:
			if antes<.83 and t>=.83:som(g,"trava")
			if antes<1.52 and t>=1.52:som(g,"trava")
			if antes<2.1 and t>=2.1:som(g,"motor",-10.)
			if t>=3.92:troca(g,Parte.CANAL)
		Parte.SALTO:
			if antes<1.04 and t>=1.04:som(g,"retorno")
			if t>=1.88:troca(g,Parte.ENTRADA)
		Parte.ENTRADA:
			if t>=5.34:troca(g,Parte.DUELO)
		Parte.DUELO:duelo(g,dt)
		Parte.QUEDA:
			if t>=2.13:troca(g,Parte.PORTA)
		Parte.PORTA:
			if antes<1.02 and t>=1.02:som(g,"trava",-5.)
			if t>=3.35:troca(g,Parte.ABRACO)
		Parte.ABRACO:
			if t>=4.44:troca(g,Parte.INDUSTRIA)
		Parte.INDUSTRIA:
			if t>=5.28:troca(g,Parte.FIM)

func apertar(g,p:Vector2,id:int)->void:
	if dedo!=-99:return
	if fase==Parte.DUELO:
		if golpe==Golpe.BOTE:
			if not tentou and idade<=duracao_bote():
				tentou=true
				aparou=defesa_bote()
				som(g,"trava" if aparou else "falha",-7.)
			return
		if golpe==Golpe.PAROU and idade>.46:
			tentativas+=1
			troca(g,Parte.DUELO)
			return
		dedo=id
		if id!=-2:apontar(p)
		if golpe==Golpe.VINDO and (id==-2 or (na_batida() and alinhado())):bloquear(g)
	elif fase==Parte.ABRACO or fase==Parte.INDUSTRIA:
		if t>.45 and (p.x>1100 and p.y<99 or id==-2):
			troca(g,Parte.FIM)

func apontar(p:Vector2)->void:
	var v:=p-EIXO
	if v.length()>25.:
		mira=clampf(atan2(v.y,maxf(4.,v.x)),-1.32,1.32)

func liberar(g,id:int)->void:
	if dedo!=id:return
	if fase==Parte.DUELO and golpe==Golpe.CARGA:
		disparar(g)
	elif fase==Parte.DUELO and golpe==Golpe.VINDO and id!=-2:bloquear(g)
	dedo=-99

func entrada(g,e:InputEvent)->bool:
	if e is InputEventKey:
		if e.keycode in [KEY_ESCAPE,KEY_BACK]:return false
		if e.echo:return true
		if e.keycode in TECLAS:
			if e.pressed:eixos[e.keycode]=true
			else:eixos.erase(e.keycode)
		if e.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
			if e.pressed and fase==Parte.DUELO and golpe==Golpe.CARGA and dedo==-99:disparar(g)
			elif e.pressed:apertar(g,Vector2.ZERO,-2)
			else:liberar(g,-2)
	elif e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT):
		var id:int=e.index if e is InputEventScreenTouch else -1
		var p:Vector2=g.to_local(e.position)
		if e.pressed and PAUSA.has_point(p) and fase<Parte.ABRACO:
			g.perform_action("pause")
		elif e.pressed:apertar(g,p,id)
		else:
			if dedo==id and fase==Parte.DUELO:apontar(p)
			liberar(g,id)
	elif (e is InputEventScreenDrag and dedo==e.index) or (e is InputEventMouseMotion and dedo==-1):
		apontar(g.to_local(e.position))
	return true


func estado(n:int)->void:
	golpe=n
	idade=0.

func armar(g)->void:
	estado(Golpe.AVISO)
	tentou=false
	sinais=false
	bloqueou=false
	perdido=-1
	ataques+=1
	ataques_na_tranca+=1
	firmou=0.
	desarmou=false
	# Na finta o anel vermelho se desfaz antes do aviso azul verdadeiro.
	sentido=-1. if (trancas==0 and ataques_na_tranca==1) else (1. if randf()>.5 else -1.)
	isca=-sentido*randf_range(.66,.98)
	if trancas==2:curso_giro=randf_range(1.52,1.83)
	frente=isca if trancas==1 else sentido*randf_range(.67,1.03)
	espera=[2.22,2.68,1.91][trancas]+.28*(1-grau)
	motivo=""
	som(g,"trava",-12.)

func fingindo()->bool:
	return trancas==1 and golpe==Golpe.AVISO and not desarmou

func giro()->float:
	if trancas==3 and golpe==Golpe.IMPACTO:return -sentido*curso_giro*(1.-smoothstep(.0,1.65,idade))
	if trancas!=2 or golpe==Golpe.IMPACTO:return 0.
	var r:=idade if golpe==Golpe.AVISO else espera+idade
	if golpe not in [Golpe.AVISO,Golpe.VINDO]:r=espera+tempo_raio()
	return -sentido*curso_giro*clampf(r/(espera+tempo_raio()),0.,1.)

func rumo()->float:
	return sentido*1.10+giro()

func fenda(i:int)->Vector2:
	if golpe==Golpe.VOLTA and acertou and trancas==i:return alvo
	if i==0:return Vector2(804,508)
	if i==1:return Vector2(798,178)
	if trancas<2:return Vector2(941,362)
	var r:=fase_elo()
	var lugar:=Vector2(943.+66.*cos(r),350.+146.*sin(r))
	return Vector2(941,362).lerp(lugar,smoothstep(.0,.57,idade)) if golpe==Golpe.IMPACTO else lugar

func fase_elo()->float:
	return t*(1.52+.24*grau)+atraso_escudo

func limiar_escudo()->float:
	return [.58,.59,.69][grau]

func exposta()->bool:
	# No centro, as placas da couraça voltam a cobrir a última tranca.
	return trancas!=2 or absf(sin(fase_elo()))>=limiar_escudo()

func na_mira()->bool:
	return exposta() and desvio()<=tolerancia()

func pronto()->bool:
	return golpe==Golpe.CARGA and na_mira() and firmou>=.095

func mao()->Vector2:
	return Vector2(821,265)+Vector2(6.*sin(tempo*3.),5.*cos(tempo*2.))

func ponta(a:float)->Vector2:
	return EIXO+Vector2.from_angle(a)*RAIO

func tempo_raio()->float:
	return [1.57,1.38,1.27][trancas]+.19*(1-grau)

func limite()->float:
	return [5.2,4.25,4.8][trancas]+.64*(1-grau)

func desvio()->float:
	return absf((fenda(mini(trancas,2))-EIXO).angle()-angulo)

func tolerancia()->float:
	return [.101,.081,.059][grau]

func largura_arco()->float:
	return [.38,.285,.218][grau]-(.041 if trancas==2 else 0.)

func alinhado()->bool:
	return not fingindo() and absf(angulo-frente)<=largura_arco()

func disparar(g)->void:
	# O ângulo efetivo é sempre o do ponteiro visível. Toques não o teleportam.
	origem=ponta(angulo)
	acertou=pronto()
	if not acertou:
		motivo="Espere a couraça abrir nos extremos." if not exposta() else "Mantenha a mira na tranca até ficar verde."
	alvo=fenda(trancas)
	destino=alvo if acertou else origem+Vector2.from_angle(angulo)*1024.
	estado(Golpe.VOLTA)
	som(g,"retorno")

func falhar(g,feedback:String)->void:
	dano=.7
	perdido=nomes.pop_front() if not nomes.is_empty() else -1
	integridade=nomes.size()
	motivo=feedback
	som(g,"falha")
	soltar()
	estado(Golpe.FALHA if integridade>0 else Golpe.PAROU)

func local_raio(u:float)->Vector2:
	var p:=origem.lerp(destino,u)
	if golpe==Golpe.VINDO:
		p.y+=sin(PI*u)*(-96.+trancas*71.)+sin(2.*PI*u)*trancas*20.
		p.x+=sin(PI*u)*59.
	return p

func duracao_bote()->float:
	return [2.32,1.91,1.68][grau]

func defesa_bote()->bool:
	return golpe==Golpe.BOTE and idade>=duracao_bote()-[.72,.51,.39][grau] and idade<=duracao_bote()

func duelo(g,dt:float)->void:
	idade+=dt
	var cima:=eixos.has(KEY_UP) or eixos.has(KEY_W) or eixos.has(KEY_LEFT) or eixos.has(KEY_A)
	var baixo:=eixos.has(KEY_DOWN) or eixos.has(KEY_S) or eixos.has(KEY_RIGHT) or eixos.has(KEY_D)
	if cima or baixo:
		mira=clampf(mira+(int(baixo)-int(cima))*dt*1.58,-1.32,1.32)
	angulo=move_toward(angulo,mira,dt*5.5)
	match golpe:
		Golpe.AVISO:
			if fingindo() and idade>=1.03:
				desarmou=true
				frente=sentido*randf_range(.57,1.01)
				som(g,"trava",-6.)
			if trancas==2:frente=rumo()
			if idade>=espera:
				origem=mao()
				destino=ponta(frente)
				estado(Golpe.VINDO)
				som(g,"impulso")
		Golpe.VINDO:
			if trancas==2:
				frente=rumo()
				destino=ponta(frente)
			if bloqueou:
				mira=frente
				angulo=frente
			if na_batida() and not sinais:
				sinais=true
				som(g,"eco",-14.)
			if idade>=tempo_raio():
				if bloqueou:
					estado(Golpe.CARGA)
					firmou=0.
					som(g,"recebe")
				else:falhar(g,motivo if tentou else "Solte no verde ou aperte espaço no impacto.")
		Golpe.CARGA:
			firmou=firmou+dt if na_mira() else 0.
			if idade>=limite():
				falhar(g,"A carga venceu. Mire e solte no verde.")
		Golpe.VOLTA:
			if idade>=.57:
				if acertou:
					trancas+=1
					ataques_na_tranca=0
					if trancas==2:atraso_escudo=-t*(1.52+.24*grau) + (PI if randf()>.5 else 0.)
					estado(Golpe.IMPACTO)
					som(g,"estilha",-6.)
				else:falhar(g,motivo)
		Golpe.IMPACTO:
			if idade>=1.77:
				if trancas>=3:troca(g,Parte.QUEDA)
				elif grau==2 or (grau==1 and trancas==retaliacao):
					soltar()
					contra+=1
					tentou=false
					aparou=false
					sinais=false
					estado(Golpe.BOTE)
					som(g,"caldeira",-9.)
				else:armar(g)
		Golpe.BOTE:
			if defesa_bote() and not sinais:
				sinais=true
				som(g,"eco",-13.)
			if idade>=duracao_bote():
				if not aparou:falhar(g,"Toque só no verde pra proteger a roda.")
				elif idade>=duracao_bote()+.49:armar(g)
		Golpe.FALHA:
			if idade>=1.78:armar(g)
		Golpe.PAROU:pass
