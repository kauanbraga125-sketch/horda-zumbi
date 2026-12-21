extends RefCounted
## Cada sequência devolve uma descarga ao circuito de refrigeração. As peças da
## sequência sobrevivem à troca de pista. Um ataque em voo pertence à pista atual.
enum Golpe { LAVA, RAIO, METEORO, ONDA }
const SERIES := [[Golpe.LAVA,Golpe.RAIO],[Golpe.ONDA,Golpe.LAVA,Golpe.METEORO],
	[Golpe.METEORO,Golpe.RAIO,Golpe.LAVA,Golpe.ONDA]]
const CORES := [Color("ff9138"),Color("68eaff"),Color("ff5067"),Color("c995ff")]
const NOMES := ["Lava","Arco elétrico","Meteoro","Onda dupla"]
const ACOES := ["PULE E SEGURE!","FIQUE NO CHÃO!","PULE E SEGURE!","TOQUE CURTO!"]
const SAIDA := .28
const VOLTA := .47
var elo := 0
var poder := Golpe.LAVA
var segundos := 99.
var lancou := false
var sinal := false
var momento := -100.
var origem := Vector2.ZERO
var esquivou := false
var devolucao := false
var refletiu := false

func tipo(f) -> int:
	return SERIES[mini(f.pontos[2],2)][elo]

func tempo(f) -> float:
	return [2.06,1.86,1.68][f.nivel]-.138*f.pontos[2]-.035*elo

func armar(f) -> void:
	poder=tipo(f)
	segundos=tempo(f)
	lancou=false
	sinal=false
	devolucao=false
	refletiu=false
	momento=-100.

func progresso(r) -> float:
	var f=r.fabrica
	if not f.acao: return 0.
	return clampf((r.world_px-f.inicio)/maxf(1.,f.alvo-f.inicio-r.ANCHOR),0.,1.)

func agir() -> bool:
	return segundos<=[.77,1.12,.73,.49][poder]

func dica(f) -> String:
	if not f.acao: return "Desvie para sobrecarregar o peito"
	return NOMES[poder]+"   •   "+(ACOES[poder] if agir() else ["Salto alto","Passe por baixo","Salto alto","Passe pelo meio"][poder])

func evitar(altura:float,nivel:int) -> bool:
	match poder:
		Golpe.RAIO: return altura<=[48.,36.,26.][nivel]
		Golpe.ONDA: return altura>=[40.,50.,60.][nivel] and altura<=[170.,156.,144.][nivel]
		Golpe.METEORO: return altura>=[99.,119.,135.][nivel]
		_: return altura>=[80.,97.,112.][nivel]

func resolver(r,sucesso:bool,onde:Vector2) -> bool:
	var f=r.fabrica
	poder=tipo(f)
	origem=onde
	momento=r.elapsed
	esquivou=sucesso
	devolucao=false
	refletiu=false
	if sucesso:
		elo+=1
		if elo==SERIES[f.pontos[2]].size():
			elo=0
			devolucao=true
	var intervalo:float=1.43-.19*f.pontos[2] if devolucao else (.33-.085*f.pontos[2] if sucesso else 1.04)
	f.proxima=r.world_px+r.speed*intervalo
	return devolucao

func som(g) -> void:
	if devolucao and not refletiu and g.runner.elapsed-momento>=VOLTA:
		refletiu=true
		g.sound.play("explosion",-10)
		g.shake=maxf(g.shake,7. if g.runner.fabrica.falta()==0 else 4.5)

func atualizar(g) -> void:
	var r=g.runner
	var f=r.fabrica
	segundos=(f.alvo-r.world_px-r.ANCHOR)/maxf(1.,r.speed)
	if not lancou and progresso(r)>=SAIDA:
		lancou=true
		g.sound.play(["heavy_land","space_boost","space_dash","space_smash"][poder],-12)
		g.shake=maxf(g.shake,2.7)
	if agir() and not sinal:
		sinal=true
		g.sound.play("guard",-15)
	var i:int=r.leader_index()
	if i<0: return
	var m:Dictionary=r.members[i]
	if r.world_px+float(m.x)<f.alvo: return
	var y:float=r.ground_y(m.x)
	var sucesso:bool=not m.get("agourinho_hidden",false) and evitar(y-m.y,f.nivel)
	var p:=Vector2(m.x,y-[42.,173.,55.,137.][poder])
	f.julgar(r,sucesso,f.acao,p)
	if not sucesso:
		g.sound.play("smash",-11)
		g.shake=maxf(g.shake,4.)
		f.mensagem(r,NOMES[poder]+"   •   "+ACOES[poder],1.1)
	else:
		g.sound.play("space_dash" if devolucao else "guard",-14)
