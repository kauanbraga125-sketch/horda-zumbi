extends SceneTree
const Aves = preload("res://scripts/industria/aves.gd")
const Desenho = preload("res://scripts/industria/gaiola.gd")
const Arte = preload("res://scripts/industria/arte.gd")
var erros := 0
var n := 0
func conferir(ok: bool, msg: String):
	n+=1
	if not ok:
		if erros < 12: push_error(msg)
		erros+=1
func _initialize():
	var lista := Aves.Rodizio.new()
	var ultimo := []
	for ciclo in 25:
		var vistas := []
		for tentativa in 4:
			var trio := lista.trio(false)
			conferir(trio.size()==3 and trio[2]=="ferrugem","O resgate final precisa de Ferrugem")
			conferir(lista.trio(true)==trio,"Continuidade na fase seguinte")
			for id in trio.slice(0,2):
				conferir(id in Aves.EXTRAS and id not in vistas and id not in ultimo,"Repetiu "+id)
				vistas.append(id)
			ultimo=trio
		conferir(vistas.size()==8,"Rodízio incompleto")
	var arte := Arte.new()
	for id in Aves.FICHAS:
		conferir(Aves.Catalogo.IDS.has(id) and not Aves.nome(id).is_empty(),"Ave ausente no catálogo")
		var textura := arte.textura(id)
		conferir(textura!=null and arte.texturas_aves.size()<=3,"Carregamento de "+id)
		if textura==null: continue
		var folha := Rect2(Vector2.ZERO,textura.get_size())
		var poses := {}
		for j in 420:
			var t:=j/60.
			for idade in [-1.,.03,.085,.18]:
				var p := Aves.posicao(id,t,Desenho.impulso(t),idade)
				poses[int(p.w)]=true
			poses[Aves.bater(id,t)]=true
		conferir(poses.size()>=3,"Poucas poses de "+id)
		var img:=Image.new()
		var f: Dictionary = Aves.FICHAS[id]
		img.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/"+f.arte+".webp"))
		for q in poses:
			var rec:=Aves.recorte(id,q)
			conferir(folha.encloses(rec) and img.get_region(Rect2i(rec)).get_used_rect().has_area(),"Quadro inválido %s/%s"%[id,q])
		conferir(Aves.desvio(id,0.)==Vector2.ZERO,"Salto no início do voo")
		print(Aves.nome(id)," | ",poses.size()," quadros")
	arte.limpar()
	conferir(arte.texturas_aves.is_empty(),"Retenção ao sair")
	print("AVES DO PÁTIO  |  %d verificações  |  %d falhas" % [n,erros])
	quit(0 if erros==0 else 1)

