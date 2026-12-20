extends RefCounted
## A carroceria e o obstáculo usam a mesma peça e a mesma origem.
## Uma instância por corrida. O estado permanece nos túneis e no esgoto.
enum Bit { HUB, PIPE, BUMPER, LAMP, HOOD, ENGINE, DOOR, SPARE, GATE, TIRE }
enum PathKind { HIGH, ROLL, LIFT, DROP, SKID }
const ITEMS:=[Bit.HUB,Bit.SPARE,Bit.PIPE,Bit.LAMP,Bit.TIRE,Bit.HOOD]
const NAMES:=["CALOTA","ESCAPAMENTO","PARA-CHOQUE","FAROL","CAPÔ","MOTOR","PORTA","ESTEPE","TAMPA","RODA"]
const PINS:=[Vector2(104,-31),Vector2(-149,-23),Vector2(153,-32),Vector2(146,-87),Vector2(88,-98),
	Vector2(90,-85),Vector2(18,-75),Vector2(-139,-83),Vector2(-99,-83),Vector2(104,-31)]
const SIZE:=[56.,99.,93.,62.,116.,86.,68.,89.,112.,91.]
const RELEASE:=.45
const REBOUND:=1.06
const APEX:=[534.,570.,592.,579.,572.,572.]
const SPEED:=[540.,594.,614.,631.,650.,670.]

var attempt:=0
var item:=Bit.HUB
var flight:=PathKind.HIGH
var damage:=0
var active:=false
var high:=false
var touched:=false
var hit_count:=0
var wheel_hits:=0
var elapsed:=0.
var eta:=100.
var speed:=594.
var point:=Vector2.ZERO
var previous:=Vector2.ZERO
var pin:=Vector2.ZERO
var impact:=Vector2.ZERO
var flash:=0.
var hit_at:=-1.
var bounced:=false
var history:Array[Dictionary]=[]
var alternate:=false
var second_route:=false

func plan() -> void:
	var rng:=RandomNumberGenerator.new()
	# A seed da campanha é a mesma por dificuldade. As fintas usam um
	# sorteio independente, sem mudar o cenário nem os prêmios.
	rng.randomize()
	alternate=bool(rng.randi()&1)
	second_route=bool(rng.randi()&1)

func gone(k:int) -> bool:
	return (damage & (1<<k))!=0

func dismiss() -> void:
	active=false
	flash=0.
	eta=100.

func roll_window() -> bool:
	return active and not high and not touched and eta>-.06

func feint() -> bool:
	return flight==PathKind.LIFT or flight==PathKind.DROP

func prepare(r,p) -> void:
	attempt=p.attempts
	item=ITEMS[attempt-1]
	var modes:=[PathKind.HIGH,PathKind.ROLL,
		PathKind.DROP if alternate else PathKind.LIFT,
		PathKind.LIFT if alternate else PathKind.DROP,PathKind.ROLL,
		PathKind.SKID if second_route else PathKind.HIGH]
	flight=modes[attempt-1]
	high=flight in [PathKind.HIGH,PathKind.LIFT]
	speed=SPEED[attempt-1]+21.*(p.difficulty-1)
	pin=Vector2(p.truck_x,r.FLOOR+1.)+PINS[item]
	if gone(Bit.TIRE):pin+=Vector2(6.,6.+PINS[item].x*.067-7.)
	point=pin
	previous=pin
	active=true
	touched=false
	bounced=false
	hit_at=-1.
	damage|=1<<item
	history.append({"part":item,"flight":flight,"stage":p.section,"lost":false,"time":r.elapsed})
	p.emit(r,"soltou")

func ground_clearance() -> float:
	match item:
		Bit.HOOD:return 29.
		Bit.PIPE:return 18.
		Bit.LAMP:return 27.
		_:return SIZE[item]*.49

func predict(r,clock:float) -> Vector2:
	var x:float=r.ANCHOR+APEX[attempt-1]
	var low:=ground_clearance()
	var air:=187. if item!=Bit.HOOD else 197.
	var start_h:=air if flight in [PathKind.HIGH,PathKind.DROP] else low
	if clock<REBOUND:
		var u:=clampf((clock-RELEASE)/(REBOUND-RELEASE),0.,1.)
		var height:=133. if flight!=PathKind.DROP else 193.
		return pin.lerp(Vector2(x,r.FLOOR-start_h),u)-Vector2(0.,4.*height*u*(1.-u))
	var dt:=clock-REBOUND
	var h:=low
	match flight:
		PathKind.HIGH:
			h=air+16.*sin(dt*4.7)
		PathKind.ROLL:
			h+=absf(sin(dt*PI/.435))*maxf(0.,57.-dt*43.)
		PathKind.LIFT:
			# Depois do quique a peça passa sobre quem ficou no chão.
			var u:=minf(1.,dt/.51)
			h=lerpf(low,air,u*(2.-u))+sin(dt*4.3)*12.
		PathKind.DROP:
			var u:=minf(1.,dt/.39)
			h=lerpf(air,low,u*u)
			if dt>.39:h+=absf(sin((dt-.39)*PI/.26))*maxf(0.,48.-dt*52.)
		PathKind.SKID:
			h+=absf(sin(dt*PI/.29))*maxf(0.,37.-dt*48.)
	return Vector2(x-dt*speed,r.FLOOR-h)

func register_hit(r,p,j:int) -> void:
	touched=true
	hit_at=elapsed
	impact=point
	var tire:=item in [Bit.SPARE,Bit.TIRE]
	if r.damage(j,"roda_vigia" if tire else "peca_vigia"):
		hit_count+=1
		if tire:wheel_hits+=1
		history.back().lost=true
		p.stumble_on(r)
		p.note("ACERTOU A HORDA!  •  "+NAMES[item],Color("ffba86"),.85)
	else:
		p.note("PEÇA BLOQUEADA!",Color("8ef7dc"),.65)

func step(r,p,dt:float) -> void:
	if p.phase=="hidden" or p.clock<RELEASE or p.attempts<1:
		dismiss()
		return
	if p.attempts!=attempt:prepare(r,p)
	if not active:return
	previous=point
	elapsed=p.clock-RELEASE
	point=predict(r,p.clock)
	flash=maxf(0.,flash-dt)
	var rebound_at:float=REBOUND+(.39 if flight==PathKind.DROP else 0.)
	if p.clock>=rebound_at and not bounced:
		bounced=true
		if flight!=PathKind.HIGH:
			flash=.2
			impact=Vector2(point.x,r.FLOOR-2.)
			p.emit(r,"quique")
	var lead:int=r.leader_index()
	if lead<0 or point.x<r.view_left-138.:
		dismiss()
		return
	eta=REBOUND-p.clock+(r.ANCHOR+float(APEX[attempt-1])-float(r.members[lead].x))/speed
	# Na saída da carroceria a peça está no plano de trás.
	# A partir da volta, a mesma posição move o desenho e a área de impacto.
	if p.clock<REBOUND or touched or eta>.4:return
	var half_width:float=SIZE[item]*(.43 if item in [Bit.HOOD,Bit.PIPE] else .48)+12.
	var half_height:float=ground_clearance()*.85
	for j in r.members.size():
		var m:Dictionary=r.members[j]
		if m.falling or m.get("agourinho_hidden",false):continue
		if m.x<minf(point.x,previous.x)-half_width or m.x>maxf(point.x,previous.x)+half_width:continue
		var u:=clampf((previous.x-float(m.x))/maxf(.01,previous.x-point.x),0.,1.)
		var y:=lerpf(previous.y,point.y,u)
		if m.y-103.>y+half_height or m.y-3.<y-half_height:continue
		register_hit(r,p,j)
		break

