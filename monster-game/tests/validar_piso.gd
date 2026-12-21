extends SceneTree
## Geometria em coordenadas de jogo. Não toca o perfil nem exige renderizador.
const Piso = preload("res://scripts/industria/piso.gd")
var total := 0
var erros := 0

class Recorte:
	var destino: Array[Rect2] = []
	var origem: Array[Rect2] = []
	func draw_rect(_r: Rect2, _c: Color) -> void: pass
	func draw_texture_rect_region(_tex, dest: Rect2, src: Rect2, _cor: Color) -> void:
		destino.append(dest)
		origem.append(src)

func verificar(ok: bool, detalhe: String) -> void:
	total+=1
	if not ok:
		erros+=1
		if erros<9: push_error(detalhe)

func _initialize() -> void:
	call_deferred("executar")

func textura(nome: String) -> Image:
	var img := Image.new()
	var path := "res://assets/art/industria/"+nome+".webp"
	verificar(img.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))==OK,nome)
	return img

func bancada() -> void:
	var img := textura("maquinas")
	var portico := textura("portico")
	var plano := Rect2(Vector2.ZERO,img.get_size())
	for p in [Piso.LATAO,Piso.ACO,Piso.CHAMINE,Piso.VIGA,Piso.CAIXA]:
		verificar(plano.encloses(p),"Sprite fora da folha")
	verificar(Rect2(Vector2.ZERO,portico.get_size()).encloses(Piso.FACHADA),"Recorte do pórtico")
	verificar(portico.get_pixel(int(Piso.EIXO),int(Piso.FACHADA.end.y)-1).a>.94 and portico.get_pixel(533,646).a<.03,"Base ou vão do arco")
	verificar(Piso.placa(1)=="TÚNEL 01" and Piso.placa(124)=="TÚNEL 124","Numeração")
	for i in 72:
		var pin := Piso.manivela(i*TAU/72.)
		var guia := Vector2(Piso.embolo(pin),0)
		verificar(absf(pin.distance_to(guia)-48.)<.001 and guia.x>=36. and guia.x<=60.,"Biela fora do curso")
	var tx := ImageTexture.create_from_image(img)
	var piso := Piso.new()
	for d in [0.,319.99,320.,320.25,13222.25,890123.5]:
		for y in [HordeRun.FLOOR,HordeRun.FLOOR-HordeBalance.PLATFORM_HEIGHT]:
			for faixa in [Vector2(23.5,413.),Vector2(576.,1107.25)]:
				var c := Recorte.new()
				piso.plataforma(c,tx,d,faixa.x,faixa.y,y,y+181.)
				var borda: float = faixa.x
				for i in c.destino.size():
					var r := c.destino[i]
					verificar(r.position.x>=faixa.x-.01 and r.end.x<=faixa.y+.01 and r.position.y>=y and r.end.y<=y+181.01 and plano.encloses(c.origem[i]),"Invasão do buraco")
					if is_equal_approx(r.position.y,y):
						verificar(absf(borda-r.position.x)<.01,"Emenda na superfície")
						borda=r.end.x
				verificar(absf(borda-faixa.y)<.01,"Extensão da viga")
			for lado in 2:
				var x := 771.25-fposmod(d,595.)
				var base := Piso.marco(x,y,lado)*Vector2(Piso.EIXO,Piso.FACHADA.size.y)
				verificar(base.distance_to(Vector2(x,y))<.001,"Sapata do arco")
				for zoom in [.78,1.,1.389474,1.65]:
					var cam := Transform2D(0.,Vector2.ONE*zoom,0.,Vector2(-32.,-149.))
					var piso_y := (cam*Piso.painel(floori((x+d)/Piso.PASSO),d,y).position).y
					verificar(absf((cam*base).y-piso_y)<.001,"Deriva da câmera")

func rotas() -> void:
	var g = load("res://tests/jogar_industria.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	var r = g.runner
	r.fabrica.cinema(g,0,true)
	var t: Dictionary = r.current_tunnel()
	for lado in 2:
		r.world_px=t.entry+lado*t.length-180.
		verificar(Piso.limite(r,12.,1180.)==Vector2(12.,1180.),"Plataforma interrompida na história")
	g.data.areas=[0,1,2]
	g.data.industrial_scenarios=[0,1,2,3,4,5,6]
	g.start_run(2)
	var f = r.fabrica
	verificar(not f.ativo and f.livre.find(0)==1,"Rota do modo livre")
	for i in 8:
		t=r.current_tunnel()
		verificar(Piso.misto(f,t.number)==(i==0 or i==7),"Troca de material")
		r.world_px=t.entry-180.
		r.update_tunnels(true)
		var entrada := Piso.limite(r,0.,960.)
		if i==0: verificar(entrada.x==entrada.y,"Fora da fábrica")
		elif i==7: verificar(entrada==Vector2(0.,r.ANCHOR+180.),"Limite da pedra")
		else: verificar(entrada==Vector2(0.,960.),"Início da pista")
		r.world_px=t.entry+t.length-180.
		r.update_tunnels(true)
		var saida := Piso.limite(r,0.,960.)
		if i==0: verificar(saida==Vector2(r.ANCHOR+180.,960.),"Início da faixa industrial")
		elif i==7: verificar(saida.x==saida.y,"Saída para a rua")
		else: verificar(saida==Vector2(0.,960.),"Fim da pista")
		r.world_px=t.entry+t.length+1.
		r.update_tunnels(true)
		verificar(f.visivel(r)==(i if i<7 else -1) and f.chefe()==-1,"Trecho livre %d"%i)
	for player in g.sound.get_children():
		if player is AudioStreamPlayer: player.stop()
	g.free()

func executar() -> void:
	bancada()
	rotas()
	# Entregue o último bloco de áudio ao mixer antes de fechar a árvore.
	await create_timer(.17).timeout
	print("PISO INDUSTRIAL | ",total," verificações | ",erros," falhas")
	quit(int(erros>0))

