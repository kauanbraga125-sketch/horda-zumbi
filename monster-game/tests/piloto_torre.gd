extends RefCounted
## Controlador só dos testes. Usa a entrada pública do jogo, sem marcar acertos.
var toque:=false
var inicio:=0.
var demonstrar:=false
var ataque:=0
var ponto:=Vector2.ZERO
var errou:=false
var perder_peca:=false
var segurar_ate:=0.
var tecla:=false
var deixar_passar:=false

func salto(g,down:bool)->void:
	if tecla:
		var e:=InputEventKey.new()
		e.keycode=KEY_SPACE
		e.pressed=down
		g._input(e)
	else:
		if down:g.press_at(Vector2(670,343),4)
		else:g.release_touch(4)

func correr(g)->void:
	var r=g.runner
	var b=g.torre
	var percurso=b.rota
	if g.jump_held:
		if r.elapsed>=segurar_ate:salto(g,false)
		return
	if percurso.canal and percurso.fim_janela>0.:
		if deixar_passar:
			if percurso.fim_janela-b.t<.02:deixar_passar=false
			return
		if percurso.fim_janela-b.t<=[1.76,1.32,.98][b.grau]-.39:
			salto(g,true)
			segurar_ate=r.elapsed+.60
		return
	if r.leader_index()<0:return
	var m:Dictionary=r.members[r.leader_index()]
	if not HordeJump.grounded(r,m):return
	for o in percurso.objetos:
		if o.feito or not o.alto:continue
		var ate:float=(o.at-m.x)/r.speed
		if ate>.555 or ate<.06:return
		if demonstrar and percurso.canal and percurso.vindo==3:return
		if perder_peca and o.alvo=="contato" and percurso.volta==2:return
		salto(g,true)
		segurar_ate=r.elapsed+.64
		return

func tocar(g,p:Vector2,estado:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=8
	e.position=g.to_global(p)
	e.pressed=estado
	g._input(e)
	toque=estado
	ponto=p

func arrastar(g,p:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=8
	e.position=g.to_global(p)
	g._input(e)
	ponto=p

func jogar(g)->void:
	var b=g.torre
	if b.fase in [b.Parte.RUA,b.Parte.CANAL]:
		correr(g)
		return
	if b.fase!=b.Parte.DUELO:return
	if b.golpe==b.Golpe.BOTE:
		if not b.tentou and b.duracao_bote()-b.idade<=.24:
			tocar(g,Vector2(422,551),true)
			tocar(g,ponto,false)
		return
	if b.golpe==b.Golpe.PAROU:
		if b.idade>.8:
			tocar(g,Vector2(647,391),true)
			tocar(g,Vector2(647,391),false)
		return
	if b.golpe in [b.Golpe.AVISO,b.Golpe.VINDO]:
		if b.ataques!=ataque:
			inicio=b.angulo
			ataque=b.ataques
		var tempo:float=b.idade if b.golpe==b.Golpe.AVISO else b.espera+b.idade
		if tempo<.33:return
		var rumo:float=b.frente
		if b.trancas==1:
			rumo=lerpf(b.isca,b.frente,smoothstep(1.30,2.28,tempo))
		var p:Vector2=b.ponta(lerpf(inicio,rumo,smoothstep(.33,1.21,tempo)))
		if not b.tentou:
			if not toque:tocar(g,p,true)
			else:arrastar(g,p)
			if b.golpe==b.Golpe.VINDO:
				var antes:bool=demonstrar and not errou and b.trancas==1
				if b.resta()<=b.janela_defesa()*(1.69 if antes else .58):
					tocar(g,p,false)
	elif b.golpe==b.Golpe.CARGA:
		var a:float=(b.fenda(b.trancas)-b.EIXO).angle()
		var r:float=smoothstep(.43,1.66,b.idade)
		var destino:Vector2=b.ponta(lerpf(b.frente,a,r))
		if toque:arrastar(g,destino)
		else:tocar(g,destino,true)
		if b.idade>2.02 and b.pronto() and b.firmou>.25:tocar(g,ponto,false)
	else:
		if b.golpe==b.Golpe.FALHA:errou=true
		if toque:tocar(g,ponto,false)
