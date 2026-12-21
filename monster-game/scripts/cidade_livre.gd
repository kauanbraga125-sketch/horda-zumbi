extends RefCounted
## IDs permanentes do save. Os três primeiros acompanham a compra da Cidade.
enum { RUA, BECO, AVENIDA, ACESSO, CINEMA, GALERIAS, EXPRESSA, TELHADOS,
	OBRAS, TORRES, PATIO, TURBINAS, RELES, SUBESTACAO, CANAL, SINOS }
const BAIRROS=[
	["rua","A Rua Sem Luz",0,0,"A primeira rua da Cidade, com janelas em chamas."],
	["beco","Beco das Oficinas",0,0,"Oficinas e fundições entre os prédios do centro."],
	["avenida","Avenida Travada",0,0,"Trânsito aos pés da Torre do Relógio."],
	["acesso","Acesso aos Telhados",1,800,"Corra junto às fachadas que levam ao alto da cidade."],
	["cinema","Rua do Cinema",2,1000,"Letreiros acesos, carros antigos e movimento nos telhados."],
	["galerias","Galerias do Esgoto",2,1150,"Atravesse a margem do canal subterrâneo a pé."],
	["expressa","Via Expressa",2,1250,"Faróis cortam a chuva na pista da meia-noite."],
	["telhados","Sinal nos Telhados",3,1300,"Percorra a linha dos telhados sob o céu noturno."],
	["obras","Canteiro de Obras",3,1350,"Andaimes e guindastes sobre as ruas da cidade."],
	["torres","Torres de Rádio",3,1450,"Antenas e descargas elétricas entre os prédios."],
	["patio","Pátio das Bobinas",4,1500,"Passe pelo viaduto e pelas bobinas do pátio."],
	["turbinas","Casa das Turbinas",4,1550,"Atravesse o salão industrial iluminado pelas fornalhas."],
	["reles","Galeria dos Relés",4,1600,"Percorra a galeria de máquinas e tubos de alta tensão."],
	["subestacao","Subestação",4,1650,"Siga entre os painéis de força que alimentam a torre."],
	["canal","Eco da Torre",4,1800,"Navios, tempestades e faróis acompanham a passarela."],
	["sinos","Campanário",4,2000,"Corra entre engrenagens e sinos no alto da torre."]
]

static func comprados(valores:Variant)->Array[int]:
	var lista:Array[int]=[]
	if valores is Array:
		for v in valores:
			if (v is int or v is float) and v>=ACESSO and v<BAIRROS.size() and v==int(v) and int(v) not in lista:
				lista.append(int(v))
	lista.sort()
	return lista

static func oferta(id:int)->Dictionary:
	var ficha:Array=BAIRROS[id]
	return {"name":ficha[1],"price":ficha[3]}

static func requisito(data:Dictionary,id:int)->String:
	if id<ACESSO or id>=BAIRROS.size():return "Cenário indisponível"
	if id in data.get("city_scenarios",[]):return ""
	if int(data.story.cleared)<1:return "Conclua o Cemitério na História"
	if MonsterCatalog.CITY_AREA not in data.areas:return "Libere Cidade em Caos no mapa"
	var etapa:int=BAIRROS[id][2]
	if int(data.story.cleared)>=2 or int(data.story.get("city_cleared",0))>=etapa:return ""
	return "Conclua a fase %d de Cidade em Caos" % etapa

## A região continua sendo a Cidade para sons, física, recompensas e geração.
## A arte de cada trecho é indexada pelo mesmo contador que controla os túneis.
static func expandir(rota:Array[int],extras:Array[int])->Array[int]:
	var plano:Array[int]=[]
	var original:=rota.duplicate()
	rota.clear()
	for regiao in original:
		if regiao==MonsterCatalog.CITY_AREA:
			for id in [RUA,BECO,AVENIDA]+extras:
				rota.append(regiao)
				plano.append(id)
		else:
			rota.append(regiao)
			plano.append(-1)
	return plano


# A rota infinita mantém recrutamento, veículos, respiros e o espaçamento
# do gerador comum. Reserva três escolhas de perigo em cada bairro.
static func obstaculo(r,planejado:float)->String:
	var campanha:bool = r.fabrica.ativo
	var extras:Array = r.fabrica.livre
	if not campanha and (r.is_story_course() or (r.city_slots.is_empty() and extras.is_empty())):return ""
	for tunel in r.tunnels:
		if planejado>=tunel.entry:continue
		if tunel.get("section_start",0.) > planejado:return ""
		var fabrica:bool = campanha or (not extras.is_empty() and extras[posmod(tunel.number-1,extras.size())]>=0)
		if not fabrica and (r.city_slots.is_empty() or tunel.from!=MonsterCatalog.CITY_AREA):return ""
		var pos:=int(tunel.get("ameacas",0))
		if pos>=3:return ""
		tunel.ameacas=pos+1
		var inicio:=posmod(int(r.run_seed)+int(tunel.number),3)
		var sentido:=1 if int(tunel.number)%2==0 else -1
		return ["bomb","gap","crate"][posmod(inicio+pos*sentido,3)]
	return ""
