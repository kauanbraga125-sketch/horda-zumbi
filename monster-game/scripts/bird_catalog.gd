extends RefCounted
## Collection rules are independent of animation, rendering and the run RNG.
const IDS = ["pipoco","fiapo","ferrugem","agourinho","barao","toc_toc","fuba","goteira","apito","sinaleiro","tranco","blefe_farsa","lastro","dimitri","estatica","turbina","carbono","bill","rabisco","maquinista"]
const CLASSICS = ["pipoco","toc_toc","fuba","goteira","apito"]
const SUPERS = ["fiapo","lastro","dimitri","estatica"]
const ULTRAS = ["agourinho","turbina","carbono"]
const LEGENDARIES = ["barao","bill","rabisco"]
const HYPERS = ["ferrugem","sinaleiro","tranco","blefe_farsa"]
const COLLECTION_ORDER = ["pipoco","toc_toc","fuba","goteira","apito","fiapo","lastro","dimitri","estatica","ferrugem","sinaleiro","tranco","blefe_farsa","agourinho","turbina","carbono","barao","rabisco","bill","maquinista"]
const RARITIES = ["CLÁSSICA","SUPER","HIPER","ULTRA","LENDÁRIA"]
const COLORS = [Color("9ce4aa"),Color("71ded5"),Color("79b8ff"),Color("c994ff"),Color("ffce73")]
const WEIGHTS = [60.0,25.0,10.0,4.0,1.0]
const NAMES = ["PIPOCO","FIAPO","FERRUGEM","AGOURINHO","BARÃO GOELA","TOC-TOC","FUBÁ","GOTEIRA","APITO","SINALEIRO","TRANCO","BLEFE E FARSA","LASTRO","DIMITRI","ESTÁTICA","TURBINA","CARBONO","TRIANGULUM MYSTERIUM","RABISCO","MAQUINISTA"]
const PERSONALITIES = ["Uma barriga enorme. Uma fome maior ainda.","Magrelo, medroso e sempre vendo perigo.","Metade corvo. Metade sucata. Inteiro mau humor.","Três olhos. Um segredo. Nenhum pio normal.","Sua excelência exige espaço para a barriga.","Curioso demais para deixar o pavio em paz.","Até o próprio capacete dá susto nele.","Um cientista de sucata com tempo de sobra.","O técnico mais bravo da várzea. Vive puxando a calça.","Quero-quero de colete folgado. Fica nervoso no amarelo.","Beija-flor que voa com um liquidificador nas costas.","Dois pavões gêmeos disputando a mesma manivela.","Veio de capacete e âncora.","Um gato que jura que sabe voar.","Sorri até a imagem sair do ar.","Pedala como se o chão estivesse pegando fogo.","Um corvo com mais peças soltas do que parafusos.","Bill. Ele jurou que era um negócio da China.","O urutau que pinta o próprio caminho.","Saiu da estação com um relógio adiantado."]
const HINTS = ["Enche as bochechas antes de cuspir um pequeno tesouro.","Perninhas finas, garras firmes. Volta sempre com companhia.","Está sempre procurando algo para desmontar.","Não gosta de despedidas definitivas.","Sua excelência enxerga moedas até nas bombas.","Uma bicada certeira pode mudar o rumo da corrida.","Uma batida de asa ajuda a alcançar a borda.","Dá corda no despertador quando a corrida aperta.","Quando grita, a horda empurra com vontade dobrada.","Estende os bônus temporizados e avisa quando vão acabar.","Engarrafa cristais de bônus para mais tarde.","Transformam a projeção em reforços para a horda.","Rebate tiros e puxa um pula-pula para o espaço.","Cada balão guarda um bônus.","Abre uma ponte em meio à névoa.","Reúne a horda em carrinhos movidos a foguete.","Imprime o poder da outra ave equipada com uma falha própria.","Nove poderes entre ativações automáticas e manuais. Toque no Bill para lançar Dinheiro Vivo.","Desenha uma pista, recrutas, figuras de tinta ou o Titã de Papel.","Exclusiva da Avenida. Conclua Apocalipse perfeito."]
const SINALEIRO_EXTRA_SECONDS = [10, 12, 15]
const CINEMA_INTERVAL := 50.0
const TRANCO_CAPACITY := 3
const AGOURINHO_REVIVE_COUNT := 12
const BARAO_BUY_COINS := 35
const BARAO_BUY_SECONDS := 8.0
const PRICE = 30
const ACCESS_PRICE := 30
const Economy = preload("res://scripts/campaign_economy.gd")
const FUSION_PRICE = 0
const ESSENCE_NEEDED = 6
const BARS_PER_BIRD = 3
const OPEN_TAPS := 3

static func defaults() -> Dictionary:
	return {"bird_access":false,"bird_copies":{},"bird_essence":{},"bird_discovered":{},"bird_equipped":"","bird_equipped_slots":["",""],"bird_draws":0,"bird_rare_pity":0,"bird_legend_pity":0,"bird_pending":{},"bird_serial":0}

static func has_access(data: Dictionary) -> bool:
	return data.get("bird_access", false) == true

static func buy_access(data: Dictionary) -> bool:
	if has_access(data) or not Economy.aviary(data).is_empty() or int(data.eyes) < ACCESS_PRICE:
		return false
	data.eyes -= ACCESS_PRICE
	data.bird_access = true
	return true

static func tier(id: String) -> int:
	if id in CLASSICS: return 0
	if id in SUPERS: return 1
	if id in HYPERS: return 2
	if id in ULTRAS: return 3
	return 4 if id in LEGENDARIES or id=="maquinista" else -1

static func copies(data: Dictionary,id: String) -> int:
	return clampi(int(data.get("bird_copies",{}).get(id,0)),0,100000)

static func level(data: Dictionary,id: String) -> int: return mini(3,copies(data,id))

static func sinaleiro_extra_seconds(lv: int) -> int:
	return SINALEIRO_EXTRA_SECONDS[clampi(lv, 1, 3) - 1]

static func cinema_reinforcements(lv: int) -> int:
	return 2 * clampi(lv, 1, 3)

static func discovered(data: Dictionary,id: String) -> bool:
	if id not in IDS:return false
	if bool(data.get("bird_discovered",{}).get(id,false)):return true
	if copies(data,id)<=0:return false
	var pending: Dictionary = data.get("bird_pending",{})
	var still_opening: bool = int(pending.get("taps", 0)) < OPEN_TAPS or pending.get("stage") == "egg_break"
	return not (str(pending.get("id",""))==id and bool(pending.get("new",false)) and str(pending.get("source","draw"))=="draw" and still_opening)

static func available(data: Dictionary,id: String) -> bool:
	return copies(data,id)>0 and discovered(data,id)

static func equipped_slots(data: Dictionary) -> Array:
	var result = ["",""]
	var raw = data.get("bird_equipped_slots",[data.get("bird_equipped",""),""])
	if not raw is Array:return result
	if raw.all(func(value):return str(value).is_empty()) and str(data.get("bird_equipped","")).length()>0:raw = [data.bird_equipped,""]
	for i in range(mini(2,raw.size())):
		var id = str(raw[i])
		if available(data,id) and (i==0 or id!=result[0]):result[i] = id
	return result

static func fusion_eligible(data: Dictionary,id: String) -> bool:
	return tier(id)>=0 and tier(id)<RARITIES.size()-1 and available(data,id) and copies(data,id)>=BARS_PER_BIRD

static func fusion_result(first: String,second: String) -> String:
	if first==second or tier(first)<0 or tier(second)<0 or tier(first)>=RARITIES.size()-1 or tier(second)>=RARITIES.size()-1:return ""
	return IDS[maxi(tier(first),tier(second))+1]

static func can_fuse(data: Dictionary,first: String,second: String) -> bool:
	return has_access(data) and not fusion_result(first,second).is_empty() and data.get("bird_pending",{}).is_empty() and fusion_eligible(data,first) and fusion_eligible(data,second)

static func fusion_pair(data: Dictionary,preferred: String = "") -> Array:
	var result = ["",""]
	if fusion_eligible(data,preferred):result[0] = preferred
	for id in IDS:
		if id in result or not fusion_eligible(data,id):continue
		if str(result[0]).is_empty():result[0] = id
		elif str(result[1]).is_empty():result[1] = id;break
	return result

static func unlock_receipt(data: Dictionary) -> void:
	var pending: Dictionary = data.get("bird_pending",{})
	var id = str(pending.get("id",""))
	if id not in IDS or int(pending.get("taps",0)) < OPEN_TAPS or copies(data,id)<=0:return
	if pending.get("stage") == "egg_break":return
	if not data.has("bird_discovered") or not data.bird_discovered is Dictionary:data.bird_discovered = {}
	data.bird_discovered[id] = true
	var slots: Array = equipped_slots(data)
	if str(slots[0]).is_empty() and slots[1]!=id:slots[0] = id
	data.bird_equipped_slots = slots;data.bird_equipped = slots[0]

static func migrate(raw: Dictionary) -> Dictionary:
	var safe = defaults()
	for field in ["bird_copies","bird_essence"]:
		if raw.get(field) is Dictionary:
			for id in IDS:
				var value = raw[field].get(id,0)
				if value is int or value is float: safe[field][id] = clampi(int(value),0,100000)
	for key in ["bird_draws","bird_serial","bird_rare_pity","bird_legend_pity"]:
		var value = raw.get(key,0)
		if value is int or value is float: safe[key] = clampi(int(value),0,1000000)
	safe.bird_rare_pity = mini(9,safe.bird_rare_pity);safe.bird_legend_pity = mini(49,safe.bird_legend_pity)
	if raw.get("bird_discovered",{}) is Dictionary:
		for id in IDS:
			var value = raw.get("bird_discovered",{}).get(id,false)
			if value is bool and value:safe.bird_discovered[id] = true
	var receipt = raw.get("bird_pending",{})
	if receipt is Dictionary and receipt.get("id","") in IDS:
		var id = str(receipt.id)
		if copies(safe,id)>0:
			var essence = receipt.get("essence",0)
			if not (essence is int or essence is float): essence = 0
			var taps := clampi(int(receipt.get("taps", 0)), 0, OPEN_TAPS)
			var lock_taps := clampi(int(receipt.get("lock_taps", 0)), 0, OPEN_TAPS)
			safe.bird_pending = {"id":id,"serial":maxi(1,int(safe.bird_serial)),"level":level(safe,id),"new":bool(receipt.get("new",false)),"essence":clampi(int(essence),0,1),"taps":taps,"lock_taps":lock_taps,"source":"fusion" if receipt.get("source","")=="fusion" else "draw"}
			var stage = str(receipt.get("stage", "reveal" if taps == OPEN_TAPS else "egg"))
			if safe.bird_pending.source=="fusion":
				safe.bird_pending.taps = OPEN_TAPS;stage = "fusion" if stage=="fusion" else "reveal"
				var inputs = receipt.get("inputs",[])
				if inputs is Array and inputs.size()==2 and str(inputs[0]) in IDS and str(inputs[1]) in IDS and str(inputs[0])!=str(inputs[1]):
					safe.bird_pending.inputs = [str(inputs[0]),str(inputs[1])];safe.bird_pending.input = str(inputs[0])
				else:
					# Old fusions were already awarded: keep that reward and skip the
					# obsolete animation instead of consuming any new birds.
					safe.bird_pending.inputs = [];stage = "reveal"
			elif taps == OPEN_TAPS:
				stage = "egg_break" if stage == "egg_break" else "reveal"
			elif taps > 0:
				stage = "egg"
			elif stage == "lock" and lock_taps == OPEN_TAPS:
				stage = "crate"
			elif stage not in ["lock", "crate", "egg"]:
				stage = "egg"
			safe.bird_pending.stage = stage
	for id in IDS:
		if discovered(safe,id):safe.bird_discovered[id] = true
	var slots = raw.get("bird_equipped_slots",[raw.get("bird_equipped",""),""])
	if slots is Array and slots.all(func(id):return str(id).is_empty()) and str(raw.get("bird_equipped","")).length()>0:slots = [raw.bird_equipped,""]
	if slots is Array:
		for i in range(mini(2,slots.size())):
			var id = str(slots[i])
			if available(safe,id) and (i==0 or id!=safe.bird_equipped_slots[0]):safe.bird_equipped_slots[i] = id
	safe.bird_equipped = safe.bird_equipped_slots[0]
	# Maquinista e Ferrugem são recompensas, não comprovantes de compra.
	# Perfis anteriores ao campo de acesso mantêm a coleção aberta.
	var legado: bool = not raw.has("bird_access") and not safe.bird_discovered.is_empty()
	var outras: bool = safe.bird_discovered.keys().any(func(id): return id not in ["ferrugem", "maquinista"])
	safe.bird_access = has_access(raw) or legado or outras or int(safe.bird_draws) > 0 or not safe.bird_pending.is_empty()
	return safe

static func add_copy(data: Dictionary,id: String,source: String) -> Dictionary:
	var old = copies(data,id)
	var known = discovered(data,id)
	data.bird_copies[id] = mini(100000,old+1)
	var essence = 1 if old>=3 else 0
	if essence: data.bird_essence[id] = mini(100000,int(data.bird_essence.get(id,0))+1)
	data.bird_serial = int(data.bird_serial)+1
	var receipt = {"id":id,"serial":data.bird_serial,"level":level(data,id),"new":not known,"essence":essence,"taps":OPEN_TAPS if source=="fusion" else 0,"lock_taps":0,"source":source,"stage":"fusion" if source=="fusion" else "lock"}
	data.bird_pending = receipt.duplicate()
	if source=="fusion":unlock_receipt(data)
	return receipt

static func roll(data: Dictionary,random: RandomNumberGenerator) -> Dictionary:
	# Pending means the item was already paid, awarded and saved: never reroll it.
	if not has_access(data) or not data.get("bird_pending",{}).is_empty(): return {}
	var price = PRICE
	if int(data.eyes)<price: return {}
	var result = 0
	if int(data.bird_legend_pity)>=49: result = 4
	elif int(data.bird_rare_pity)>=9:
		var n = random.randf()*15.0
		result = 2 if n<10 else 3 if n<14 else 4
	else:
		var n = random.randf()*100.0
		for i in range(WEIGHTS.size()):
			n -= WEIGHTS[i]
			if n<0: result = i;break
	data.eyes = int(data.eyes)-price;data.bird_draws = int(data.bird_draws)+1
	data.bird_rare_pity = 0 if result>=2 else int(data.bird_rare_pity)+1
	data.bird_legend_pity = 0 if result==4 else int(data.bird_legend_pity)+1
	var pool: Array = [CLASSICS,SUPERS,HYPERS,ULTRAS,LEGENDARIES][result]
	var id: String = pool[random.randi_range(0,pool.size()-1)]
	return add_copy(data,id,"draw")

static func fuse(data: Dictionary,first: String,second: String = "") -> Dictionary:
	if not can_fuse(data,first,second):return {}
	var result = fusion_result(first,second)
	if not data.get("bird_discovered") is Dictionary:data.bird_discovered = {}
	for id in [first,second]:
		data.bird_discovered[id] = true
		data.bird_copies[id] = copies(data,id)-BARS_PER_BIRD
		data.bird_essence[id] = maxi(0,copies(data,id)-BARS_PER_BIRD)
	var slots = equipped_slots(data)
	data.bird_equipped_slots = slots;data.bird_equipped = slots[0]
	var receipt = add_copy(data,result,"fusion")
	receipt.inputs = [first,second];receipt.input = first
	data.bird_pending.inputs = receipt.inputs.duplicate();data.bird_pending.input = first
	return receipt

static func equip(data: Dictionary,id: String,slot: int) -> bool:
	if slot not in [0,1] or not available(data,id): return false
	var slots: Array = equipped_slots(data)
	if slots[slot]==id: slots[slot] = ""
	else:
		if slots[1-slot]==id:return false
		slots[slot] = id
	data.bird_equipped_slots = slots;data.bird_equipped = slots[0]
	return true

static func description(index: int,lv: int) -> String:
	var n = clampi(lv,1,3)
	match index:
		0: return "Cospe 2 moedas a cada %d s. Pegue-as durante a corrida!" % [24-(n-1)*4]
		1: return "Sai da tela e traz um civil novo a cada %d s. Solta sobre a horda para capturá-lo." % [28-(n-1)*4]
		2: return "Carrega um laser que destrói 1 veículo ou obstáculo. Recarga: %d s, inclusive no primeiro tiro." % [60-(n-1)*10]
		3: return "Após a horda morrer, traz %d monstros de volta. Uma vez por partida. Proteção de %.1f s." % [AGOURINHO_REVIVE_COUNT, 1.0 + (n - 1) * .5]
		4: return "Alterna moedas em dobro, trilha e bombas em ouro. Veículos virados durante seus bônus rendem um saco. Com %d moedas, toque para subornar a rua por %d s, uma vez por partida." % [BARAO_BUY_COINS, int(BARAO_BUY_SECONDS)]
		5: return "Uma bicada por alvo. 20% de chance de explodir bombas e 2% de virar veículos."
		6: return "Pulo no Susto. Dá 0,2 s de sustentação a um monstro sobre um buraco. Carrega em 20 s, com mais 30 s de recarga a cada uso."
		7: return "Câmera lenta. Desacelera a corrida em 25% por 1,5 s diante de um perigo em alta velocidade. Começa com 30 s de recarga e soma 10 s a cada uso."
		8: return "Bora, tropa! Dobra a força de empurrão por 3 s quando isso permite virar um veículo. Carrega em 40 s."
		9: return "Dá %d s extras aos bônus temporizados. Pisca amarelo nos 3 s finais e vermelho quando acabam." % sinaleiro_extra_seconds(n)
		10: return "Bônus Engarrafado. Guarda até %d cristais. Toque no Tranco para capturar ou escolher um bônus guardado." % TRANCO_CAPACITY
		11: return "Horda de Cinema. A cada %d s, atrai os tiros por 6 s e adiciona %d monstros à horda." % [int(CINEMA_INTERVAL), cinema_reinforcements(n)]
		12: return "Rebata tiros no tempo certo para reduzir a recarga. Toque quando estiver pronto para ir ao espaço. Até duas viagens por partida."
		13: return "Dê dois toques para lançar um balão. Cada estouro libera um bônus. Depois de quatro, Dimitri pousa e volta na próxima partida."
		14: return "Abre por 10 s uma ponte na névoa. Capture criaturas para a horda. Recarga de 50 s."
		15: return "Embarca a horda em carrinhos protegidos. Toque para ativar 10 s de turbo e segure o pulo para erguer os carrinhos. Uma vez por partida."
		16: return "Guarda o poder usado pela outra ave equipada, do Clássico ao Ultra. Toque na folha para usar a cópia defeituosa. Uma vez por partida."
		17: return "Bill traz nove poderes. Use os botões da corrida para Pacto do Olho, Investida Colossal, Cidade do Avesso ou Dinheiro Vivo. Toque no Bill para lançar o cofre."
		19: return "Exclusiva da Avenida Travada. Cada fileira perfeita de moedas rende mais 3 moedas."
		18: return "Rabisco pinta a pista, recrutas ou o Caos de Papel. Toque nele para erguer o Titã de Papel por 9 s."
	return ""
