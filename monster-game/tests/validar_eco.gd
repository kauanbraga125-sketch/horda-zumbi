extends SceneTree
## Valida o desenho do Canal sem precisar de perfil, áudio ou tela.
const Arte=preload("res://scripts/torre_trajeto.gd")
const Circuito=preload("res://scripts/circuito_torre.gd")

func testar_canal()->void:
	conferir(Circuito.LIMITE_ERROS==[5,4,3],"Margem de erro da campanha")
	for grau in 3:
		var ultimo:=10.
		for i in 21:
			var intervalo:=Circuito.ritmo(grau,i/20.)
			conferir(intervalo<ultimo and intervalo>=1.72,"Ritmo crescente")
			if grau>0:conferir(intervalo<Circuito.ritmo(grau-1,i/20.),"Dificuldade entre modos")
			ultimo=intervalo
	for velocidade in [400.,695.,875.]:
		var tiro:={"at":.0,"voo":1.1*velocidade,"carga":.51*velocidade}
		for k in range(-10,11):
			var t:=k/10.
			tiro.at=HordeRun.ANCHOR+tiro.voo-t*(tiro.carga if t<0. else tiro.voo)
			conferir(absf(Circuito.etapa_tiro(tiro)-t)<.0001,"Carga e voo pelo deslocamento real")
	for rasteiro in [true,false]:
		var janela:=Vector2(961.,205.)
		var alvo:=Vector2(HordeRun.ANCHOR,532. if rasteiro else 374.)
		conferir(Arte.trajeto_magia(janela,alvo,.0,rasteiro)==janela,"Lançamento na mão")
		conferir(Arte.trajeto_magia(janela,alvo,1.,rasteiro)==alvo,"Contato no líder")
		conferir(Arte.trajeto_magia(janela,alvo,.7,rasteiro).y==alvo.y,"Altura definida antes do contato")
	# Verificar todas as velocidades, inclusive trajetos que vêm da esquerda.
	for largura in [1280.,1680.,2240.]:
		for item in Arte.PORTO_AEREO:
			var v:float=item[2]
			var margem:float=largura*.5+(484. if item[1]==9 else 280.)
			for u in [-.025,123.53,1047.99,17836.1]:
				var x:=Arte.primeiro_voo(u,item[0],v,margem)
				var dx:=Arte.primeiro_voo(u+.05,item[0],v,margem)-x
				var resto:=Arte.primeiro_voo(u+7.*Arte.CICLO_AEREO,item[0],v,margem)-x
				conferir(absf(resto)<.0001,"Continuidade dos voos")
				conferir(absf(dx-v*.05)<.0001 or absf(x)>=margem-1.,"Nenhum voo cortado")
		for v in [Arte.BAIRRO[3],Arte.CORRENTE[0],Arte.CORRENTE[1],Arte.CORRENTE[2]]:
			var margem:float=-largura*.5-615.
			for d in [.0,19400.-.01,24510.,35177.,95011.]:
				var x:=Arte.primeira_mare(d,223.,v,margem)
				var dx:=Arte.primeira_mare(d+1.,223.,v,margem)-x
				var resto:=Arte.primeira_mare(d+9.*Arte.REFLUXO,223.,v,margem)-x
				conferir(absf(resto)<.0001,"Repetição dos barcos")
				conferir(absf(dx+v)<.0001 or x<=margem+1.,"Reposição fora do campo de visão")
	var a:=Circuito.new()
	var r:={"world_px":.0,"view_left":-190.,"view_right":1480.}
	for d in range(0,500000,70):
		r.world_px=float(d)
		a.preparar_ponte(r)
		conferir(a.porticos.size()<4,"Memória da ponte limitada ao campo de visão")
		for j in a.porticos:
			var x:float=Arte.primeiro_portico(a.origem)+j*Arte.VAO_ECO-r.world_px
			conferir(x>=r.view_left-Arte.VAO_ECO-250.,"Remover vãos atrás da câmera")


var total:=0
var erros:=0

func conferir(ok:bool,nome:String)->void:
	total+=1
	if not ok:
		erros+=1
		push_error(nome)

func _initialize()->void:
	var folha:=Image.new()
	for nome in ["furia","portico"]:
		var arq:String="res://assets/art/avenida/badalada-"+nome+".webp"
		conferir(folha.load_webp_from_buffer(FileAccess.get_file_as_bytes(arq))==OK,arq)
		var limites:=Rect2(Vector2.ZERO,folha.get_size())
		if nome=="portico":
			conferir(limites.encloses(Arte.PORTICO_ECO) and limites.encloses(Arte.TRILHO_ECO),"Recortes do pórtico")
			continue
		for i in Arte.POSES_ECO.size():
			var uv:Rect2=Arte.POSES_ECO[i]
			conferir(limites.encloses(uv),"Recorte da pose")
			conferir(uv.has_point(Arte.EIXOS_ECO[i]),"Engrenagem na pose")
			conferir(uv.has_point(Arte.NUCLEOS_ECO[i]),"Núcleo na pose")
			conferir(i==0 or uv.has_point(Arte.OLHOS_ECO[i]),"Olhos na pose")
			conferir(folha.get_pixelv(Vector2i(Arte.NUCLEOS_ECO[i])).a>.7,"Núcleo em metal opaco")
			for j in i:conferir(not uv.intersects(Arte.POSES_ECO[j]),"Gestos sem vizinhos no recorte")
	for inicio in [0.,1023.5,180315.,299781.7]:
		var marco:=Arte.primeiro_portico(inicio)
		for j in 2:
			for d in [inicio,inicio+530.,inicio+5000.4]:
				var x:float=marco+j*10.*Arte.VAO_ECO-d
				conferir(is_zero_approx(fposmod(x+d,Arte.VAO_ECO)),"Pé e trilho na mesma coordenada")
	conferir(Arte.gesto_eco(0.,10.,true,0.)==0,"Sino adormecido")
	conferir(Arte.gesto_eco(.36,.37,false,0.)==0,"Recuo ao errar")
	conferir(Arte.gesto_eco(.67,.55,true,0.)==4,"Pancada no batente")
	conferir(Arte.gesto_eco(.71,1.56,true,0.)==4,"Segunda pancada com fúria alta")
	conferir(Arte.gesto_eco(1.,.78,true,0.)==7,"Investida ao completar o eco")
	conferir(Arte.gesto_eco(1.,2.,true,.41)==0,"Descer para liberar a entrada")
	for meta in [5,7,9]:
		var usadas:={}
		var n:=.0
		for marco in range(1,meta+1):
			for quadro in 123:
				n=move_toward(n,float(marco)/meta,.28/60.)
				var pose:=Arte.gesto_eco(n,quadro/60.,true,.0)
				usadas[pose]=true
				conferir(pose>=0 and pose<Arte.POSES_ECO.size(),"Índice de gesto")
				conferir(n>=.91 or pose!=7,"Sem investida na distância errada")
		conferir(usadas.has(7) and usadas.has(4) and usadas.has(1),"Escalada de fúria por dificuldade")
	testar_canal()
	print("TESTE_ECO verificações=",total," erros=",erros)
	quit(1 if erros else 0)
