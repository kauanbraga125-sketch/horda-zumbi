extends SceneTree
## Valida o mapa de desenho sem inicializar uma partida ou carregar um perfil.
const Arte=preload("res://scripts/torre_aparicoes.gd")
const Circuito=preload("res://scripts/city_story_course.gd")
var erros:=0
var total:=0

func verificar(ok:bool,rotulo:String)->void:
	total+=1
	if not ok:
		erros+=1
		push_error(rotulo)

func _initialize()->void:
	# Proibir o fundo imóvel e inversões de velocidade nos planos de solo.
	for tipo in 4:
		var planos:=[Arte.LONGE[tipo],Arte.BAIRRO[tipo],Arte.PLANOS[0],Arte.PLANOS[1],Arte.PLANOS[2],Arte.REDE,Arte.CALCADA,1.]
		var antes:=0.
		for vel in planos:
			var dx:=Arte.projetar(742.,0.,vel)-Arte.projetar(742.,900.,vel)
			verificar(is_equal_approx(dx,900.*vel) and dx>antes,"Ordem de paralaxe")
			antes=dx
	for tipo in 3:
		for volta in range(1,9):
			var idx:=Circuito.ARRIVAL_TUNNEL+3*(volta-1)+tipo+1
			var tam:float=HordeRun.tunnel_spacing(idx)
			var locais:={}
			for j in 8:
				var ficha:=Arte.roteiro(tipo,volta,j)
				var id:int=ficha[0]
				var u:=Arte.origem_lugar(tipo,volta,j,tam)
				var v:float=Arte.PLANOS[ficha[1]]
				verificar(u>0. and u<tam,"Lugar fora do trecho")
				verificar(Arte.roteiro(tipo,volta+2,j)==ficha,"Posição mudou ao repetir a rua")
				verificar(is_equal_approx(Arte.projetar(u,u,v),Arte.CENTRO_MAPA),"Desvio no marco")
				verificar(is_equal_approx(Arte.origem_lugar(tipo,volta+2,j,tam*1.2),u*1.2),"Escala do trajeto")
				if Arte.VIZINHOS.has(id):
					var chave:int=Arte.VIZINHOS[id]
					verificar(locais.has(chave) and locais[chave]==Vector2(u,v),"Objeto e prédio se separam")
				locais[id]=Vector2(u,v)
				var inicio:=Arte.projetar(u,u-372.,v)
				var fim:=Arte.projetar(u,u+372.,v)
				verificar(is_equal_approx(inicio-fim,744.*v),"Velocidade do local")
	# Testar a faixa inteira de alvenaria e a relação com o nível de água.
	for tipo in [0,3]:
		var largura:float=Arte.CASARIO.size.x*float(Arte.ESCALA_ORLA[tipo])
		var passo:float=Arte.extensao_bairro(tipo)
		var nivel:float=Arte.nivel_agua(Rect2(0,0,1280,720),tipo)
		var pe:float=Arte.cota_margem(tipo,nivel)
		verificar(pe>nivel and pe<HordeRun.FLOOR-36.,"Limite da outra margem")
		verificar(Arte.ARMAZENS.size.x==Arte.CASARIO.size.x,"Largura dos quarteirões")
		for tela in [860.,1280.,1720.]:
			for j in range(-45,242):
				var origem:float=j*103.4*Arte.BAIRRO[tipo]
				var esquerda:=floori(origem/passo)
				var direita:=ceili((tela+origem)/passo)
				var x:float=(esquerda+.5)*passo-origem
				var fim:float=(direita-.5)*passo-origem
				verificar(x-largura*.5<=.01 and fim+largura*.5>=tela-.01 and passo<=largura-12.,"Abertura entre as casas da margem")
	verificar(Arte.VELOCIDADE_TORRES<Arte.BAIRRO[0] and Arte.VELOCIDADE_TORRES>Arte.LONGE[0],"Ordem das torres")
	for h in [139.,211.,275.]:
		var p:=Vector2(765,494)
		var apoio:=Arte.no_muro(Arte.DRENO,p,h,Arte.DRENO.get_center().x,Arte.DRENO.end.y)
		verificar(apoio.is_equal_approx(p),"Pé da galeria")
		var q:=Arte.no_muro(Arte.DRENO,p,h,1169.,642.)
		var deslocamento:=Vector2(387.,0)
		verificar((Arte.no_muro(Arte.DRENO,p+deslocamento,h,1169.,642.)-q).is_equal_approx(deslocamento),"Nó do balão se soltou da grade")
	verificar(Arte.ESCALA_ORLA[3]<Arte.ESCALA_ORLA[0],"Escala da cidade na travessia")
	for nome in ["aeronautas","multidao","feras","vigias","garagens","titas","arcos","metamorfose","estacao","dormida","mareta","sentinela","usinaferrea","predadores","tesla","tunel","estrada","garagem","cripta","clareira","fugitivos","perseguidor","margem","viaduto","galeria","ribanceira","escadaria","cidade","enseada","saloes","salas","estruturas","cais","locais","anexos"]:
		var img:=Image.new()
		var caminho:String="res://assets/art/avenida/badalada-"+nome+".webp"
		verificar(img.load_webp_from_buffer(FileAccess.get_file_as_bytes(caminho))==OK,caminho)
		var todo:=Rect2(Vector2.ZERO,img.get_size())
		var uv:Dictionary={"aeronautas":Arte.AEREOS,"multidao":Arte.FUGA,"feras":Arte.CACADORES,
			"vigias":Arte.SILHUETAS,"garagens":Arte.TRANSITO,"titas":Arte.COLOSSOS,
			"arcos":[Arte.ARCOS],"metamorfose":Arte.FORMAS,"estacao":[Arte.ESTACAO],"dormida":[Arte.DORMITORIO],
			"mareta":[Arte.CRISTAS,Arte.RAJADA,Arte.CINTILACAO],"sentinela":[Arte.MOLHE],"usinaferrea":[Arte.USINA_FERREA],
			"predadores":Arte.TUBAROES,"tesla":Arte.ELETRICA,"tunel":[Arte.BOCA],"estrada":[Arte.ASFALTO,Arte.TRILHA,Arte.CERCA],
			"garagem":[Arte.OFICINA,Arte.CUPE],"cripta":[Arte.CAPELA],"clareira":[Arte.CABANA],
			"perseguidor":Arte.MARCHA,"fugitivos":Arte.CORRIDA,"margem":[Arte.CASARIO,Arte.ARMAZENS],"viaduto":[Arte.FERROVIA],
			"galeria":[Arte.DRENO],"ribanceira":[Arte.TALUDE,Arte.JUNCO,Arte.AMARRA,Arte.MOITA,Arte.HERA,Arte.PILASTRA,Arte.COMBOIO,Arte.BEXIGA,Arte.BARQUINHO],
			"escadaria":[Arte.PISO_ESCADAS,Arte.PAVILHAO_E,Arte.PAVILHAO_D,Arte.FRONTISPICIO],
			"estruturas":Arte.MEIO,"anexos":Arte.ANEXOS,"salas":Arte.SALAS,"locais":Arte.LOCAIS,
			"cais":[Arte.MURO,Arte.VIGA,Arte.GRADE,Arte.PEDRA,Arte.TUBOS],
			"cidade":[Rect2(2,4,2168,579)],"enseada":[Rect2(2,3,2168,541)],
			"saloes":[Rect2(3,3,1530,506),Rect2(3,515,1530,506)]}
		for regiao in uv[nome]:verificar(todo.encloses(regiao),nome+" com limite de textura incorreto")
		if nome=="margem":
			for regiao in uv[nome]:
				for x in range(int(regiao.position.x+76),int(regiao.end.x-76),4):
					verificar(img.get_pixel(x,int(regiao.end.y)-6).a>.82,"Trecho sem terra sob as casas")
		if nome=="viaduto":
			for x in [460,836,1222,1594]:
				verificar(img.get_pixel(x,int(Arte.FERROVIA.end.y)-6).a>.9,"Pilar desconectado da fundação")
			for x in [635,1032,1415]:
				verificar(img.get_pixel(x,616).a<.12,"Arco tampado")
	# Relações do Pátio em unidades da cena, sem depender da resolução.
	var porta:float=(686.-469.)*Arte.ALTURA_BOSQUE/Arte.CABANA.size.y
	var entrada:float=(810.-395.)*Arte.ALTURA_CAPELA/Arte.CAPELA.size.y
	var portao:float=(519.-289.)*Arte.ALTURA_POSTO/Arte.OFICINA.size.y
	var carro:float=Arte.roteiro(0,1,4)[2]
	var vampiro:float=Arte.roteiro(0,1,7)[2]
	verificar(Arte.ALTURA_VIGIA<porta and Arte.ALTURA_VIGIA>porta*.73,"Proporção da porta da cabana")
	verificar(vampiro>.43*entrada and vampiro<.68*entrada,"Proporção do vampiro")
	verificar(carro<portao and carro>.6*portao,"Proporção da oficina")
	verificar(Arte.MEIO_FIO>Arte.TRILHA_BOSQUE+3. and Arte.PISTA>Arte.MEIO_FIO and Arte.PISTA<HordeRun.FLOOR-50.,"Ordem da rua")
	for eixo in Arte.EIXOS:
		var roda:=Arte.no_muro(Arte.CUPE,Vector2(555.,Arte.PISTA),carro,eixo.x,eixo.y)
		verificar(is_equal_approx(roda.y+Arte.RAIO_PNEU*carro/Arte.CUPE.size.y,Arte.PISTA),"Pneus fora do asfalto")
	for i in Arte.MARCHA.size():
		verificar(Arte.MARCHA[i].has_point(Arte.LAMPIAO_MAO[i]),"Lanterna fora da mão")
		verificar(Arte.MARCHA[i].has_point(Vector2(Arte.EIXO_MARCHA[i],Arte.MARCHA[i].get_center().y)),"Eixo de passada")
	for i in Arte.CORRIDA.size():
		verificar(Arte.CORRIDA[i].has_point(Vector2(Arte.EIXO_CORRIDA[i],Arte.CORRIDA[i].get_center().y)),"Eixo de corrida")
	for quem in 3:
		var poses:={}
		var anterior:=-INF
		for avanco in range(-245,245,2):
			var pos:float=Arte.pos_bosque(avanco,quem)
			verificar(pos>anterior,"Personagem do bosque retrocedeu")
			if absf(pos)<Arte.RAIO_CLAREIRA-42.:
				poses[Arte.indice_passo(pos,quem)]=true
				if quem>0:verificar(pos>Arte.pos_bosque(avanco,0)+45.,"Fugitivo sobre o perseguidor")
			anterior=pos
		verificar(poses.size()==(8 if quem==0 else 6),"Ciclo incompleto")
	for volta in [false,true]:
		var anterior:=-INF
		var vazio:=0
		var cheio:=false
		for x in range(1430,-320,-5):
			var frente:float=Arte.frente_trem(x,volta)
			var uv:Rect2=Arte.janela_trem(frente)
			verificar(frente>anterior and Arte.percurso_cupe(x)<Arte.percurso_cupe(x+5.),"Sentido do trem ou do carro")
			if uv.has_area():
				verificar(Arte.COMBOIO.encloses(uv),"Trem fora do atlas")
				var w:float=uv.size.x*Arte.ALTURA_TREM/uv.size.y
				verificar(w<=2.*Arte.VAO_FERREO+12.01,"Composição fora dos túneis")
				if w>=minf(2.*Arte.VAO_FERREO,Arte.COMBOIO.size.x*Arte.ALTURA_TREM/Arte.COMBOIO.size.y)-.1:cheio=true
			else:vazio+=1
			anterior=frente
		verificar(cheio and vazio>1,"O trem não completa o trajeto")

	# Acompanhar uma mesma faixa de nuvens ao longo de vários saltos
	# e repetições, inclusive com outra altura e outro zoom de câmera.
	for tipo in [0,3]:
		for altura in [720.,944.]:
			var anterior:=INF
			var k:float=Arte.dimensoes_ceu(tipo,altura).x-Arte.FUSAO_CEU
			for j in 1830:
				var centro:=Vector2(537.+sin(j*.14)*32.,394.+15.*sin(j*.21))
				var z:=1.34+.09*sin(j*.19)
				var d:=j*17.3
				var a:Vector2=Arte.ponto_ceu(centro,z,altura,tipo,d,2)
				var b:Vector2=Arte.ponto_ceu(centro,z,altura,tipo,d,3)
				var x:float=(a.x-centro.x)*z
				verificar(x<anterior and absf((b.x-a.x)*z-k)<.003,"Céu recuou ou mudou a emenda")
				verificar(j==0 or absf(anterior-x-17.3*Arte.LONGE[tipo]*Arte.ESCALA_CEU)<.003,"Salto na velocidade do céu")
				anterior=x
	var fixo:=Arte.apoio_farol(0.,468.)
	for lado in [-1.,1.]:
		var q:=Arte.apoio_farol(285.*lado,468.)
		verificar(is_equal_approx(q.x+lado*285.*Arte.BAIRRO[3],fixo.x) and q.y==fixo.y,"Farol solto do cais")
	verificar(Arte.nivel_agua(Rect2(81,125,921,518),3)==Arte.nivel_agua(Rect2(81,135,921,518),3),"Água seguiu o salto")
	var poses:={}
	for avanco in range(-310,237):
		var pose:=Arte.forma_conde(avanco)
		poses[pose]=true
		for olho in Arte.OLHOS[pose]:
			verificar(Arte.FORMAS[pose].has_point(olho),"Olhos fora da pose")
	verificar(poses.size()==6,"Metamorfose incompleta")
	for j in 100:
		verificar(Arte.largura_vento(j*.01,240.)<Arte.largura_vento((j+1)*.01,240.),"Funil invertido")


	# A nova figuração só consome posição e tempo da fase. A densidade
	# considera o miolo de uma tela de 1280, sem contar os pássaros.
	for bairro in [0,3]:
		var rotas:=Arte.ROTAS if bairro==0 else Arte.PORTO_AEREO
		for marca in (1488 if bairro==0 else 805):
			var presentes:=0
			for ficha in rotas:
				if absf((marca-ficha[0])*ficha[2])<610.:presentes+=1
			verificar(presentes>0,"Céu sem aparições no ponto "+str(marca))
	for idx in [24,146,401]:
		var quantos:=0
		for rota in Arte.ROTAS:
			if absf((idx-rota[0])*rota[2])<610.:quantos+=1
		verificar(quantos>=3,"Céu pouco movimentado em "+str(idx))
		var fugitivos:=false
		for m in Arte.EVACUACAO:
			if absf(m-idx)<30.:fugitivos=true
		verificar(fugitivos,"Sem perseguição na calçada")
	for volta in [1,2,3]:
		var extensao:float=HordeRun.tunnel_spacing(Circuito.ARRIVAL_TUNNEL+3*(volta-1)+1)
		for fracao in [.0,.15,.50,.73,1.]:
			verificar(is_equal_approx(Arte.marca(extensao*fracao,extensao),Arte.CAMINHO*fracao),"Marca dependente do tamanho da volta")
	for idx in 2:
		var caminho:Array=Arte.BEIRAIS[idx]
		var rec:=Arte.CASARIO if idx==0 else Arte.ARMAZENS
		var origem:=Vector2(631.,457.)
		for ponto in caminho:
			verificar(Arte.beiral(caminho,ponto.x).is_equal_approx(ponto),"Salto perdeu o telhado")
			var dir:=Arte.ponto_bairro(origem,rec,.363,false,ponto)
			var inv:=Arte.ponto_bairro(origem,rec,.363,true,ponto)
			verificar(is_equal_approx(dir.x+inv.x,origem.x*2.) and dir.y==inv.y,"Espelho deixou o figurante fora da fachada")
	for q in [173.,185.,208.,225.,243.]:
		verificar(Arte.salto_vagao(q)>=0. and is_equal_approx(Arte.salto_vagao(q),Arte.salto_vagao(416.-q)),"Salto assimétrico sobre o engate")
	verificar(Arte.salto_vagao(208.)>22. and Arte.salto_vagao(170.)==0. and Arte.salto_vagao(251.)==0.,"Limite da travessia dos vagões")
	for id in Arte.TRANSITO.size():
		for eixo in Arte.EIXOS_FROTA[id].slice(0,2):
			verificar(eixo.x>.0 and eixo.x<1. and absf(1.-eixo.y-eixo.z)<.145,"Eixo dos pneus fora da rua")
	verificar(Arte.FUGA.size()==18 and Arte.CACADORES.size()==12 and Arte.COLOSSOS.size()==12,"Número de quadros das animações")


	print("PANORAMA  testes=",total," erros=",erros)
	quit(1 if erros else 0)

