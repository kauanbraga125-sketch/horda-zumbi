extends SceneTree
const V=preload("res://scripts/vulto.gd")
const P=preload("res://tests/piloto_vulto.gd")
func _initialize()->void:
	var n:=0
	var erros:=0
	for dif in 3:
		for s in 24:
			var d=V.new()
			var p=P.new()
			d.iniciar(dif,s+124)
			p.queda_planejada=s%2==0
			var dt:float=1./[30.,60.,90.,120.][s%4]
			var virada:=false
			while d.fim==0 and d.idade<80.:
				var bot:int=p.escolher(d)
				if bot!=0:d.comando(bot==1)
				var restante:=dt
				while restante>.00001 and d.fim==0:
					var h:=minf(1./120.,restante)
					d.passo(h)
					restante-=h
				if d.fim==1:
					virada=d.total==10
					d.mudar(3)
			n+=1
			if not (d.fim==2 and virada and d.total==10+d.meta() and (not p.queda_planejada or d.quedas>0)):erros+=1
	var teste=V.new()
	teste.iniciar(1,452)
	for i in 4500:teste.passo(1./120.)
	if teste.fim!=V.PERDEU:erros+=1
	print("VULTO  ",n," lutas • falhas ",erros)
	quit(0 if erros==0 else 1)
