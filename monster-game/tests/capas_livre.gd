extends SceneTree
const Lugares=preload("res://scripts/cidade_livre.gd")
var g
var c:Node2D
func _initialize()->void:call_deferred("rodar")
func desenhar()->void:
	g.paint_target=c
	if not g.paisagem_livre.paint(g):g.scenery.paint(c,g.runner,g.runner.elapsed)
	g.paint_target=g
func rodar()->void:
	change_scene_to_file("res://boot.tscn")
	for i in 300:
		await process_frame
		if current_scene and current_scene.has_method("perform_action"):
			g=current_scene
			break
	if not g:quit(1);return
	g.set_process(false)
	g.scenery.view_left=0.
	g.scenery.view_right=1280.
	g.scenery.view_top=0.
	g.scenery.view_bottom=720.
	g.set_physics_process(false)
	g.hide()
	c=Node2D.new()
	root.add_child(c)
	c.draw.connect(desenhar)
	var r=g.runner
	r.start(MonsterCatalog.defaults().levels,725,0,[1,0],[0,1],[3],{},1,{"city_scenarios":range(3,16)})
	r.ensure_tunnels(1400000.)
	print("ROTA ",r.route," ",r.city_slots)
	var fotos:=[.4,.54,.48,.65,.34,.49,.66,.65,.64,.54,.28,.25,.54,.51,.24,.56]
	var dir:="res://assets/art/livre/"
	DirAccess.make_dir_recursive_absolute(dir)
	for i in range(1,16):
		var trecho:Dictionary=r.tunnels[i]
		r.completed_tunnels=i
		r.entered_tunnels=i
		r.world_px=lerpf(trecho.section_start,trecho.entry,fotos[i])
		r.elapsed=42.*i+5.
		print("FOTO ",i," ",r.visible_district())
		c.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		if i<3:continue
		if DisplayServer.get_name()=="headless":continue
		var foto:=root.get_texture().get_image()
		foto=foto.get_region(Rect2i(144,12,992,558))
		foto.resize(576,324,Image.INTERPOLATE_LANCZOS)
		if foto.save_webp(dir+str(Lugares.BAIRROS[i][0])+".webp",true,.91)!=OK:quit(1);return
	print("CAPAS_OK")
	quit(0)
