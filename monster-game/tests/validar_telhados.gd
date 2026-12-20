extends SceneTree
## Execute com godot --headless --path . --script res://tests/validar_telhados.gd
const Cidade = preload("res://scripts/city_story_course.gd")
const Rota = preload("res://scripts/sinal.gd")
var erros:=0
var testes:=0

func verificar(ok:bool,texto:String) -> void:
	testes+=1
	if not ok:
		push_error(texto)
		erros+=1

func iniciar(r:HordeRun,integrantes:int,fase:=Cidade.ROOFS,dificuldade:=1) -> void:
	var rota:=Cidade.load_course(fase,dificuldade)
	r.start({"horde":integrantes-1},rota.seed,0,[0,1],[0,1],[3],{},1,rota)

func _initialize() -> void:
	var r:=HordeRun.new()
	for ausente in 4:
		iniciar(r,5)
		verificar(r.sinal.ativo and r.sinal.abertura>0. and r.city_signals.is_empty(),"Reinício da fase")
		for i in 4:
			if i==ausente:continue
			Cidade.collect(r,i,Vector2.ZERO)
			verificar(r.sinal.completo(r)==(r.city_signals.size()==3),"São necessárias três antenas diferentes")
		verificar(not r.sinal.extra,"Substituir uma antena não dá bônus")
		var antes:=int(r.coins)
		Cidade.collect(r,ausente,Vector2.ZERO)
		Cidade.collect(r,ausente,Vector2.ZERO)
		verificar(r.coins==antes+40 and r.sinal.extra,"Os 40 são creditados uma única vez")
	iniciar(r,4)
	for i in 4:Cidade.collect(r,i,Vector2.ZERO)
	verificar(not r.sinal.completo(r),"Quatro integrantes não bastam")
	iniciar(r,20)
	for i in 4:Cidade.collect(r,i,Vector2.ZERO)
	r.sinal.fitas=3
	verificar(r.sinal.metas(r)==15,"Quatro extras independentes")
	r.sinal.tocado=true
	verificar(r.sinal.metas(r)==11,"Perder um integrante para o Vulto retira apenas o extra correspondente")
	var alvo:={"tel":"duplo","x":340.,"y":574.}
	var corpo:={"x":340.,"y":574.}
	verificar(r.sinal.acerta(alvo,corpo),"No chão há contato com o feixe de baixo")
	corpo.y=574.-HordeBalance.jump_profile(.085).height
	verificar(not r.sinal.acerta(alvo,corpo),"O toque curto passa no meio")
	corpo.y=574.-HordeBalance.jump_profile(.65).height
	verificar(r.sinal.acerta(alvo,corpo),"O salto longo encontra o feixe de cima")
	for tipo in ["alto","baixo","rajada"]:
		alvo.tel=tipo
		corpo.y=574.
		verificar(r.sinal.acerta(alvo,corpo)==(tipo!="alto"),"No piso com "+tipo)
		corpo.y=574.-HordeBalance.jump_profile(.65).height
		verificar(r.sinal.acerta(alvo,corpo)==(tipo=="alto"),"No ápice com "+tipo)
	alvo.atingiu=true
	verificar(not r.sinal.acerta(alvo,corpo),"Um disparo não desconta dois integrantes")
	var ocorrencias:=[0,0,0]
	for hit in Rota.PERIGOS:
		if hit[1] in Rota.SOMBRA:
			ocorrencias[r.sinal.forma(hit[0])]+=1
			verificar(r.sinal.galeria(hit[0])==-1,"Sem ataque no interior de uma galeria")
	verificar(ocorrencias==[2,4,7],"O Vulto ganha ataques em cada mudança")
	for idx in Rota.GALERIAS.size():
		var g:Array=Rota.GALERIAS[idx]
		verificar(r.sinal.galeria(g[0])==idx and r.sinal.galeria(g[1])==-1,"Limites da galeria")
		verificar(r.sinal.forma(g[1]-.1)==idx and r.sinal.forma(g[1])==idx+1,"Revelação na saída")
	# As margens transparentes evitam que o filtro traga a cor de um quadro vizinho.
	var arte=preload("res://scripts/sinal_arte.gd")
	var atlas:Dictionary=arte.CELULAS
	verificar(atlas.size()==8,"Oito folhas do bairro")
	var total:=0
	for nome in atlas:
		var img:=Image.new()
		var arq:="res://assets/art/avenida/bairro-"+str(nome)+".webp"
		var ok:=img.load_webp_from_buffer(FileAccess.get_file_as_bytes(arq))==OK
		verificar(ok and img.detect_alpha()!=Image.ALPHA_NONE,"Imagem com transparência em "+arq)
		if not ok:continue
		var limites:=Rect2i(Vector2i.ZERO,img.get_size())
		verificar(atlas[nome].size()==(6 if nome in ["colosso","rua"] else 8),"Quantidade de quadros em "+arq)
		for uv in atlas[nome]:
			total+=1
			var ret:=Rect2i(uv)
			var borda:=ret.grow(2)
			verificar(limites.encloses(borda),"Margem interna da folha "+arq)
			if not limites.encloses(borda):continue
			var usado:=img.get_region(borda).get_used_rect()
			var rotulo:=str(nome)+" "+str(uv)
			verificar(Rect2i(2,2,ret.size.x,ret.size.y).encloses(usado),"Contorno isolado em "+rotulo)
			verificar(usado.size.y>ret.size.y*.92 and usado.size.x>ret.size.x*.9,"Desenho presente em "+rotulo)
	var distante:bool=arte.GIGANTE[5]==0
	for caso in arte.FIGURAS:
		if caso[1] not in [0,9]:
			distante=distante and arte.GIGANTE[4]<caso[4] and arte.GIGANTE[3]>caso[3]
	verificar(total==60 and distante and arte.FIGURAS.count(arte.GIGANTE)==1,"Colosso único, maior e mais distante")

	var ceu=preload("res://scripts/ceu_telhados.gd")
	var indice:Dictionary=ceu.DISTANTES
	var desenhos:=0
	verificar(indice.size()==5,"Cinco folhas novas para o céu")
	for chave in indice:
		var img:=Image.new()
		var webp:="res://assets/art/avenida/distancia-"+str(chave)+".webp"
		var lida:=img.load_webp_from_buffer(FileAccess.get_file_as_bytes(webp))==OK
		verificar(lida and img.detect_alpha()!=Image.ALPHA_NONE,"Transparência de "+webp)
		if not lida:continue
		verificar(indice[chave].size()==6,"Duas sequências com três poses em "+webp)
		var limites:=Rect2i(Vector2i.ZERO,img.get_size())
		for recorte in indice[chave]:
			desenhos+=1
			var r0:=Rect2i(recorte)
			var borda:=r0.grow(3)
			verificar(limites.encloses(borda),"Respiro entre poses de "+webp)
			if not limites.encloses(borda):continue
			var u:=img.get_region(borda).get_used_rect()
			verificar(Rect2i(Vector2i(3,3),r0.size).encloses(u),"Margem transparente de "+webp)
			verificar(u.size.x>=.92*r0.size.x and u.size.y>=.92*r0.size.y,"Desenho completo em "+webp)
	verificar(desenhos==30,"Trinta poses na camada distante")
	var novos:={}
	var trechos:=[0,0,0]
	var anterior:=-1
	for e in ceu.ENCONTROS:
		var m:int=e[0]
		var id:String=e[1]
		verificar(not novos.has(id) and m>anterior,"Ordem única no céu para "+id)
		anterior=m
		novos[id]=true
		trechos[r.sinal.forma(m)]+=1
		verificar(0<=e[2] and e[2]<m and m<e[3] and e[3]<=Rota.TOTAL,"Intervalo de "+id)
		verificar(ceu.nevoa(e[2],e)==0. and ceu.nevoa(e[3],e)==0. and ceu.nevoa(m,e)>.99,"Entrada e saída de "+id)
		for gal in Rota.GALERIAS:
			verificar(e[3]<=gal[0] or e[2]>=gal[1],"Galerias livres de "+id)
		for largura in [921.2121,1151.515]:
			var tela:=Rect2(541.5-largura*.5,135.,largura,518.18)
			var centro:Vector2=ceu.ponto(tela,m,e)
			var frente:Vector2=ceu.ponto(tela,m+1,e)
			verificar(tela.has_point(centro) and (frente.x-centro.x)*e[6]>0.,"Presença e direção de "+id)
	verificar(trechos==[4,3,5] and novos.size()==12 and novos.size()+arte.FIGURAS.size()==42,"Distribuição do horizonte")

	var vistos:={}
	var planos:=[0,0,0]
	var grupos:=[0,0,0]
	var ultimo:=-1
	for figura in preload("res://scripts/sinal_arte.gd").FIGURAS:
		var id:int=figura[1]
		var m:int=figura[0]
		var plano:int=figura[5]
		verificar(id>=0 and id<30 and not vistos.has(id),"Cada aparição tem uma única marca")
		verificar(m>ultimo and m<Rota.TOTAL and r.sinal.galeria(m)==-1,"Ordem do percurso fora das galerias")
		verificar(plano>=0 and plano<=2 and figura[3]>0 and (figura[4]>0. or id==0),"Tamanho e plano da figura "+str(id))
		ultimo=m
		vistos[id]=true
		planos[plano]+=1
		grupos[r.sinal.forma(m)]+=1
	verificar(vistos.size()==30,"Trinta aparições distintas")
	verificar(planos.min()>=5,"Os três planos da cidade estão ocupados")
	verificar(grupos==[9,10,11],"Distribuição entre os três cenários")
	for escudo in [true,false]:
		iniciar(r,8)
		r.sinal.abertura=0.
		r.shields=1 if escudo else 0
		r.hit_grace=0.
		var caixa:={"tel":"quadro","x":340.,"y":574.,"atingiu":false,"taken":false}
		var i:=r.leader_index()
		var pe:=Vector2(r.members[i].x+r.world_px,r.members[i].y)
		var perdas:int=r.losses
		r.sinal.contato(r,caixa,i,false)
		var im:Dictionary=r.sinal.choque
		verificar(caixa.taken and caixa.atingiu and im.get("quadro",false),"Descarga única no quadro")
		verificar(im.pe==pe and im.origem==r.world_px and im.solo==caixa.y,"Posição do choque antes da remoção")
		verificar(im.baixa==(not escudo) and r.losses-perdas==int(not escudo),"O escudo evita a ejeção e a perda")
		var som:=0
		for evento in r.events:
			verificar(evento.type!="smash","O quadro não usa o efeito de caixote")
			if evento.get("clip","")=="faisca":som+=1
		verificar(som==1,"Um único som de descarga")

	for nivel in 3:
		iniciar(r,9,Cidade.ROOFS,nivel)
		verificar(r.sinal.fitas==0 and not r.sinal.tocado and not r.sinal.extra and r.sinal.passagens==0 and r.sinal.disparos==0,"Zera os colecionáveis e os ataques")
		var pontes:=0
		var vaos:=0
		for e in r.entities:
			if e.kind!="gap": continue
			vaos+=1
			if e.ponte:
				pontes+=1
				verificar(e.shut,"Passarela inteira antes do aviso")
		verificar(pontes==4 and vaos==10,"Vãos e passarelas")
		atravessar(r,nivel)
	iniciar(r,9,Cidade.FINAL)
	verificar(not r.sinal.ativo and r.sinal.abertura==0. and r.city_signals.is_empty(),"Não leva a perseguição para a fábrica")
	print("TELHADOS ",testes," verificações, ",erros," erros")
	quit(1 if erros else 0)

# Percorre o mesmo terreno do jogo. Usa apenas pressionar e soltar o pulo.
func atravessar(r:HordeRun,nivel:int) -> void:
	var piloto:=Piloto.new()
	r.sinal.abertura=0.
	var quebras:=0
	for frame in 8300:
		if r.dead or r.distance()>=Rota.TOTAL:break
		match piloto.decidir(r):
			1:r.jump()
			-1:r.release_jump()
		r.advance(1./60.,piloto.segurado)
		for evento in r.drain_events():
			if evento.type=="collapse":quebras+=1
	verificar(r.distance()>=Rota.TOTAL and not r.dead and r.sinal.completo(r),"Chegada à subestação")
	verificar(r.city_signals.size()==4 and r.sinal.fitas==3,"Todas as antenas e fitas são alcançáveis")
	verificar(r.sinal.ataques==13 and r.sinal.disparos==10 and r.sinal.passagens==2 and quebras==4,"Duas galerias, dez disparos, três botes e quatro quedas")
	print("Dificuldade ",nivel," · ",r.distance()," m · ",r.active_count()," na horda · ",r.sinal.fitas," fitas · ",r.city_signals.size()," antenas")

class Piloto:
	var segurado:=false
	var soltar:=0.
	var usados:={}
	var fitas:=true
	func decidir(r:HordeRun) -> int:
		if r.sinal.abertura>0.:return 0
		if segurado:
			if r.elapsed>=soltar:
				segurado=false
				return -1
			return 0
		var i:=r.leader_index()
		if i<0 or not HordeJump.grounded(r,r.members[i]):return 0
		var x:=float(r.members[i].x)
		var v:=float(r.speed)
		var alvo:=-1
		var dist:=INF
		var tempo:=.0
		for e in r.entities:
			if e.taken or usados.has(e.id): continue
			var d:float=e.x-x
			if d<5 or d>=dist:continue
			var espera:=0.
			var seg:=0.
			if e.kind=="gap":
				espera=v*.36+18.;seg=.86
			elif e.kind=="bomb" or (e.kind=="crate" and not e.has("tel")):
				espera=v*.46+18.;seg=.53
			elif e.kind=="crate":
				if e.tel=="alto":continue
				espera=v*.45+24.;seg=.60
				if e.tel=="duplo":espera=v*.405;seg=.084
				elif e.tel=="rajada":espera=v*.59;seg=.75
				elif e.tel in ["quadro","chamine"]:espera=v*.56;seg=.66
			elif (e.kind=="city_relay" or (e.kind=="fita" and fitas)) and r.ground_y(e.x)-e.y>120:
				espera=v*.30+21.;seg=.32
			if d<espera:
				alvo=e.id;dist=d;tempo=seg
		for j in range(1,r.terrain.segments.size()):
			var seg:Dictionary=r.terrain.segments[j]
			if seg.height<=r.terrain.segments[j-1].height:continue
			var d:float=seg.start-r.world_px-x
			if d>8. and d<minf(dist,v*.54+22.) and not usados.has(10000+j):
				alvo=10000+j;dist=d;tempo=.6
		if alvo<0:return 0
		usados[alvo]=true
		soltar=r.elapsed+tempo
		segurado=true
		return 1

