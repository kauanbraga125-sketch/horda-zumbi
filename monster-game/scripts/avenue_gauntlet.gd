extends RefCounted
## Uma ocorrência por partida. O sorteio não consome a semente da campanha.
const EVENTS := ["blecaute","ratos","trem","enchente","multidao","terremoto"]
const NAMES := ["Apagão na avenida","Invasão de ratos","Expresso fantasma","Enchente repentina","Fuga em massa","Terremoto"]
const WARN := {
	"blecaute":"RAIO NO CARRO  •  PULE A DESCARGA", "ratos":"RATOS GIGANTES  •  PULE",
	"trem":"TREM  •  SUBA NO TETO", "enchente":"ENXURRADA  •  PULE",
	"multidao":"FUGA EM MASSA  •  CAPTURE", "terremoto":"DESABAMENTO  •  PULE",
	"cruzamento":"SINAL VERMELHO  •  PULE", "engavetamento":"FILA DE CARROS  •  SUBA NO TETO",
	"contramao":"ÔNIBUS NA CONTRAMÃO", "carga":"CARGA SOLTA  •  PULE",
	"vao":"VÃO ENTRE OS CARROS  •  SALTO LONGO",
	"asfalto":"O ASFALTO VAI CEDER", "sedan":"PONTE CAINDO  •  PULE",
	"coletivo":"USE O TETO DO ÔNIBUS", "salto":"RAMPA  •  SEGURE O PULO"
}
const DECKS := ["fila","engavetamento","trem","contramao","sedan","coletivo","salto"]
const PRIZES := ["Sobreviventes","Intocável","Rei das águas","Bis!","Caçador de segredos","Apocalipse perfeito"]
const GOALS := ["Chegue com 30 integrantes","Evite as 6 investidas e as peças","Atravesse o esgoto sem bater","Capture os dois figurinos","Alcance a galeria superior","Faça as 3 primeiras na mesma fuga"]
const GEMS := [2,3,3,2,2,5]
const ESSENCE := [35,50,50,25,40,100]
const JUMP_SPAN := 1120.0
var mix:=preload("res://scripts/avenue_surprises.gd").new()
var event := 0
var singers := 0
var secret := false
var wet_hits := 0
var decks: Array[Dictionary] = []
var cues: Array[Dictionary] = []
var hint := ""
var lead_time := 0.0
var wake := 0.0
var show_goals := true
var crash := false
var bridge := 0.0
var visited := {}
var choice := ""
var pit:Dictionary={}

func choose(r) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	event = rng.randi_range(0,EVENTS.size()-1)
	var forced := str(r.story_course.get("avenue_event",""))
	if forced in EVENTS: event = EVENTS.find(forced)
	choice = EVENTS[event]
	mix.deal(int(r.story_course.get("avenue_draw",0)))

func add(r, key:String, x:float, width:float, h:float, kind:="setpiece") -> Dictionary:
	var e:Dictionary = r.add_entity(kind,x,r.FLOOR,0,width)
	e.beat = key
	e.high = h
	e.depart = x
	e.began = -1.0
	e.pass_clock = -1.0
	e.done = false
	cues.append(e)
	if key in DECKS and kind=="setpiece": decks.append(e)
	return e

func scene(r,key:String,x:float) -> void:
	if key=="sorte": key=choice
	if key in ["surprise_a","surprise_b"]:
		mix.place(self,r,x,0 if key=="surprise_a" else 1)
		return
	match key:
		"multidao":
			add(r,key,x,155.,0.)
			for n in 5:
				var npc:Dictionary=r.add_entity("civilian",x-178.+n*87.,r.FLOOR,n%3,70.,true)
				npc.speaker=false
		"trem": add(r,key,x,359.,149.)
		"contramao": add(r,key,x,320.,143.)
		"asfalto": add(r,key,x,148.+16*r.pursuit.difficulty,0.,"collapse")
		"carga": add(r,key,x,244.,85.)
		"cruzamento": add(r,key,x,216.,87.)
		"engavetamento": traffic_jam(r,x)
		"ratos": add(r,key,x,362.,70.)
		"enchente": add(r,key,x,310.,117.)
		"terremoto": add(r,key,x,343.,147.)
		"blecaute": add(r,key,x,346.,96.)
		_: add(r,key,x,201.,82.)

func traffic_jam(r,x:float) -> void:
	# A posição das rodas e a altura das colisões partem do mesmo veículo.
	var hole:=304.+22.*float(r.pursuit.difficulty)
	var n:=0
	for spec in [["car",252.,101.],["car",252.,101.],["car",252.,101.],["bus",321.,137.],["car",252.,101.],["car",252.,101.]]:
		if n==3:
			pit=add(r,"vao",x,hole,0.,"gap")
			pit.loss_count=0
			pit.shut=false
			var coins:int=r.new_coin_row(5)
			for j in 5:
				var u:=j/4.
				var token:Dictionary=r.add_entity("coin",x-37.+u*(hole+74.),r.FLOOR-287.-59.*sin(u*PI))
				token.coin_row=coins
				token.budgeted_coin=false
			x+=hole
		var w:float=spec[1]
		var key:="engavetamento" if n==0 else "fila"
		var roof:=add(r,key,x+w*.5,w,spec[2])
		roof.car_type=spec[0]
		roof.order=n
		roof.platform=n>0
		if n in [1,4,5]:
			var group:int=r.new_coin_row(3)
			for j in 3:
				var token:Dictionary=r.add_entity("coin",x+53.+75.*j,r.FLOOR-float(spec[2])-60.)
				token.coin_row=group
				token.budgeted_coin=false
		x+=w
		n+=1

# Somente na fila de carros, uma chapa de emergência limita o tamanho da perda.
func fall(x:float) -> void:
	if pit.is_empty() or pit.shut or x<=pit.x or x>=pit.x+pit.width:return
	pit.loss_count+=1
	if pit.loss_count>=3:
		pit.shut=true
		pit.plate_begin=clampf(x-pit.x+15.,pit.width*.43,pit.width*.75)

func plate_height(x:float) -> float:
	return 137.*clampf((x-pit.plate_begin)/(pit.width-pit.plate_begin),0.,1.)

func finale(r, end:float) -> void:
	var shift:float = r.ANCHOR+end-r.world_px
	var hard:float = float(r.pursuit.difficulty-1)
	for pair in [["sedan",3750.,169.],["coletivo",2600.,201.],["salto",JUMP_SPAN,396.]]:
		var x:float=shift-float(pair[1])
		var w:float=float(pair[2])+hard*19.
		var edge:=add(r,pair[0],x,w,0.,"gap")
		edge.bridge_gap=true
		if pair[0]=="salto":
			var ramp:=add(r,"salto",x-153.,306.,103.)
			ramp.platform=true
			ramp.ramp=true
		else:
			var bus:bool=pair[0]=="coletivo"
			var deck:=add(r,pair[0],x+w+(153. if bus else 116.),354. if bus else 276.,142. if bus else 94.)
			deck.platform=true
		var row:int=r.new_coin_row(5)
		for i in 5:
			var u:=i*.25
			var h:=203.+67.*sin(u*PI) if pair[0]=="salto" else 166.+63.*sin(u*PI)
			var coin:Dictionary=r.add_entity("coin",x-58.+u*(w+110.),r.FLOOR-h)
			coin.coin_row=row
			coin.budgeted_coin=false

func support(m:Dictionary,result:Dictionary) -> Dictionary:
	if not pit.is_empty() and pit.shut and not m.falling and m.x>=pit.x and m.x<pit.x+pit.width:
		var dy:=plate_height(m.x-pit.x)
		if dy>0.:
			result={"y":pit.y-dy,"solid":true,"roof":int(pit.id)}
	for e in decks:
		if e.taken or (e.beat=="trem" and e.x< -1200.):continue
		var u:float=(float(m.x)-float(e.x))/float(e.width)+.5
		var train:bool=e.beat=="trem"
		if u<0 or u>(3. if train else 1.): continue
		var h:float=e.high
		if e.get("ramp",false):
			h*=u
		var y:float=e.y-h
		if y<result.y and (float(m.y)<=y+12. or (m.roof_id==e.id and m.vy==0.)):
			result={"y":y,"solid":true,"roof":int(e.id)}
	return result

func stage(r,p,dt:float) -> void:
	var remain:float=p.end-r.world_px
	bridge = smoothstep(4400.,3510.,remain) if p.section==2 else 0.
	wake=maxf(0.,wake-dt)
	hint=""
	lead_time=10.
	var idx:int=r.leader_index()
	if idx<0:return
	var m:Dictionary = r.members[idx]
	for e in cues:
		if e.x< -900 or e.taken or e.get("platform",false):continue
		var dx:float=e.x-m.x
		var key:String=e.beat
		if dx>r.speed*2.3+170.: continue
		if e.began<0.0:
			e.began=r.elapsed
			visited[key]=true
			if key in ["cruzamento","contramao","trem"]: p.emit(r,"buzina")
			if key in ["engavetamento","terremoto","carga"]:p.emit(r,"freio")
		if key in ["ratos","enchente"] and dx<1110.:
			e.vx=-202. if key=="ratos" else -146.
		if key in ["contramao","trem","cruzamento"] and dx<1045.:
			e.vx=-195. if key=="contramao" else (-342. if key=="trem" else -126.)
		if e.get("surprise",false):mix.approach(r,p,e,dx)
		var eta:=dx/maxf(1.,r.speed-e.vx)
		if key=="vao" and e.shut:continue
		if eta>-.09 and eta<lead_time and eta<(2.12 if key=="salto" else 1.78):
			lead_time=eta
			hint=key
		if key=="salto" and dx<976. and not crash:
			crash=true
			p.emit(r,"freio")
			wake=.52
		if dx<=0. and e.pass_clock<0.: e.pass_clock=r.elapsed
		if key=="terremoto" and eta<=.70 and not e.has("crashed"):
			e.crashed=true
			p.emit(r,"tropeco")
		if e.kind!="setpiece" or e.done:continue
		if e.get("surprise",false):
			mix.cross(r,p,e,idx,dx)
			if r.dead or e.get("bumped",false):return
			continue
		if key=="multidao":
			if dx<=0:e.done=true
			continue
		var limit:float=e.high
		if key=="enchente":limit=lerpf(124.,77.,smoothstep(38.,134.,-dx))
		if key=="blecaute" and absf(dx)>104.:limit=49.
		if key=="terremoto":limit=lerpf(147.,100.,smoothstep(74.,164.,absf(dx)))
		if key=="engavetamento" and m.roof_id==e.id:e.done=true
		if not e.done and dx<e.width*.44 and dx>-e.width*.4 and float(m.y)>r.FLOOR-limit+9.:
			e.done=true
			e.bumped=true
			wake=.3
			p.stumble_on(r)
			if not r.boost_protected():
				var losses:int=r.losses
				r.damage(idx,key)
				if key=="blecaute" and losses<r.losses:
					p.note("CHOQUE!  −1 NA HORDA",Color("95ecff"),1.3)
					e.shock=r.elapsed
				return
		elif dx< -e.width*.37:
			e.done=true
			if not e.get("bumped",false) and r.clean_air:p.cleared_id=e.id

func score(run) -> int:
	var mask:=0
	if run.active_count()>=30:mask|=1
	if run.pursuit.dodges==6 and run.pursuit.parts.hit_count==0:mask|=2
	if run.sewer.completed>0 and wet_hits==0 and run.sewer.hits==0:mask|=4
	if singers==3:mask|=8
	if secret:mask|=16
	if mask&7==7:mask|=32
	return mask

static func prize(mask:int) -> Vector2i:
	var total:=Vector2i.ZERO
	for i in 6:
		if mask & (1<<i):total+=Vector2i(GEMS[i],ESSENCE[i])
	return total

static func grant(data:Dictionary, mask:int) -> int:
	var fresh:=mask & ~int(data.story.get("avenue_medals",0)) & 63
	if fresh==0:return 0
	var award:=prize(fresh)
	data.story.avenue_medals=int(data.story.get("avenue_medals",0)) | fresh
	data.eyes+=award.x
	data.ritual_pending.append({"key":"avenida_%d"%fresh,"title":"Avenida Travada","points":award.y})
	data.ritual_ready=true
	if fresh&32:
		data.bird_access=true
		data.bird_copies.maquinista=1
		data.bird_discovered.maquinista=true
	return fresh
