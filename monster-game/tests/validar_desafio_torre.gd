extends SceneTree
## Testes determinísticos do canal e do duelo sem desenho ou áudio.
const Torre=preload("res://scripts/torre.gd")
const DT=1./60.
class Audio:
	func play(_nome,_volume):pass
	func set_music(_nome):pass
var sound=Audio.new()
var falhas:=0
var checks:=0

func verificar(ok:bool,detalhe:String)->void:
	checks+=1
	if not ok:
		falhas+=1
		push_error(detalhe)

func to_local(p:Vector2)->Vector2:return p

func toque(b,p:Vector2)->void:
	var e:=InputEventScreenTouch.new()
	e.index=1
	e.position=p
	e.pressed=true
	b.entrada(self,e)
	e.pressed=false
	b.entrada(self,e)

func mira_memorizada(d:int,j:int)->bool:
	var b=Torre.new()
	b.grau=d
	b.reserva.assign([0,1,0,1])
	b.troca(self,Torre.Parte.DUELO)
	var ultimo:=0
	for i in 2200:
		if b.golpe in [Torre.Golpe.FALHA,Torre.Golpe.PAROU]:break
		if b.golpe==Torre.Golpe.AVISO and b.ataques>ultimo:
			ultimo=b.ataques
			toque(b,Vector2(415,220) if ultimo!=2 else Vector2(415,494))
		elif b.golpe==Torre.Golpe.CARGA and b.idade>=(.52 if ultimo!=3 else .10+j*.07):
			toque(b,[Vector2(804,528),Vector2(798,171),Vector2(911,355)][ultimo-1])
		b.avancar(self,DT)
		if b.trancas==3:return true
	return false

func mirar(b,p:Vector2)->void:
	var e:=InputEventMouseButton.new()
	e.position=p
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	b.entrada(self,e)

func mouse(d:int,n:int,centro:bool)->bool:
	var b=Torre.new()
	b.grau=d
	for k in n:b.reserva.append(k%2)
	b.troca(self,Torre.Parte.DUELO)
	var segurando:=false
	var lado:=0.
	var inicio:=0.
	var girou:=false
	var mudou:=false
	var fechada:=false
	for i in 2460:
		var p:Vector2=b.ponta(b.frente)
		if b.golpe==Torre.Golpe.AVISO and b.trancas==1:
			if b.fingindo():lado=b.frente
			elif lado*b.frente<0.:mudou=true
		if b.golpe==Torre.Golpe.AVISO and b.trancas==2 and b.idade<DT:inicio=b.frente
		if b.golpe==Torre.Golpe.VINDO and b.trancas==2 and inicio*b.frente<0.:girou=true
		if b.golpe==Torre.Golpe.BOTE and b.defesa_bote() and not b.tentou:toque(b,p)
		if b.golpe==Torre.Golpe.CARGA:
			p=b.fenda(b.trancas)
			if b.trancas==2:
				if not b.exposta():fechada=true
				if centro:p=Vector2(911,355)
		if b.golpe in [Torre.Golpe.AVISO,Torre.Golpe.VINDO,Torre.Golpe.CARGA] and (not b.tentou or b.golpe==Torre.Golpe.CARGA):
			if not segurando:
				mirar(b,p)
				segurando=true
			else:
				var e:=InputEventMouseMotion.new()
				e.position=p
				b.entrada(self,e)
			if (b.pronto() and b.idade>=2.1) or (b.na_batida() and b.resta()<.20):
				var soltar:=InputEventMouseButton.new()
				soltar.button_index=MOUSE_BUTTON_LEFT
				soltar.position=p
				soltar.pressed=false
				b.entrada(self,soltar)
				segurando=false
		b.avancar(self,DT)
		if b.golpe in [Torre.Golpe.FALHA,Torre.Golpe.PAROU]:
			if centro:verificar(b.trancas==2 and b.integridade==n-1,"Bloquear a mira central somente na terceira")
			return false
		if b.trancas==3:
			verificar(mudou and girou and fechada,"A segunda finta e a terceira gira e se protege")
			return true
	return false

func tempo(d:int,n:int,cedo:bool,direto:bool)->void:
	var b=Torre.new()
	b.grau=d
	for i in n:b.reserva.append(i%2)
	b.troca(self,Torre.Parte.DUELO)
	b.mira=b.frente
	while b.golpe==Torre.Golpe.AVISO:b.avancar(self,DT)
	if cedo:toque(b,b.ponta(b.frente))
	while b.golpe==Torre.Golpe.VINDO:
		if b.na_batida() and not direto:toque(b,b.ponta(b.frente))
		b.avancar(self,DT)
	if cedo or direto:
		verificar(b.nomes.size()==n-1 and b.integridade==n-1,"Esperar sem bloquear ou insistir após errar custa exatamente um")
		if n==1:
			verificar(b.golpe==Torre.Golpe.PAROU,"Último integrante encerra a tentativa")
			for k in 41:b.avancar(self,DT)
			toque(b,Vector2(616,344))
			verificar(b.tentativas==1 and b.integridade==1 and b.trancas==0 and b.golpe==Torre.Golpe.AVISO,"Checkpoint da torre")
	else:verificar(b.golpe==Torre.Golpe.CARGA and b.integridade==n,"Toque dentro da janela correta")

func reacao(d:int,n:int,modo:int)->void:
	var b=Torre.new()
	b.grau=d
	for i in n:b.reserva.append(i%2)
	b.troca(self,Torre.Parte.DUELO)
	b.trancas=1
	b.estado(Torre.Golpe.BOTE)
	if modo==1:toque(b,Vector2(355,538))
	for k in 199:
		if b.golpe!=Torre.Golpe.BOTE:break
		if b.defesa_bote() and modo>0:toque(b,Vector2(386,513))
		b.avancar(self,DT)
	verificar(b.trancas==1 and b.nomes.size()==n-int(modo!=2),"O contra-ataque não desfaz um acerto e não aceita repetição")

func _initialize()->void:
	seed(654)
	for d in 3:
		for j in 24:verificar(not mira_memorizada(d,j),"Não vencer com toques memorizados")
		for n in [1,2,4,5,8,11,12,17,40,85]:
			tempo(d,n,true,false)
			tempo(d,n,false,false)
			tempo(d,n,false,true)
			for j in 3:reacao(d,n,j)
			verificar(not mouse(d,n,true),"Escudo protege a mira fixa no centro")
			verificar(mouse(d,n,false),"Duelo vencível com mouse")
		print("MODO ",d," acumulado=",checks," falhas=",falhas)
	quit(1 if falhas else 0)
