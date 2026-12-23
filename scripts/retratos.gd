extends Node
## Tira uma "foto" de cada personagem para usar nas telas.

var fotos := {}      # id -> Texture2D

func tirar(id: int, d: Dictionary) -> void:
	var v := SubViewport.new(); v.size = Vector2i(220, 220); v.own_world_3d = true; v.transparent_bg = false; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var e := WorldEnvironment.new(); var a := Environment.new(); a.background_mode = Environment.BG_COLOR; a.background_color = Config.CORES[d.cor].darkened(0.55); a.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; a.ambient_light_color = Color.WHITE; a.ambient_light_energy = 0.75; e.environment = a; v.add_child(e)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-35, 30, 0); l.light_energy = 0.9; v.add_child(l)
	var b: Node3D = load("res://scenes/personagem.tscn").instantiate(); v.add_child(b); b.aplicar(d); b.rotation.y = 0.25
	var c := Camera3D.new(); c.fov = 30; v.add_child(c); c.look_at_from_position(Vector3(0, 1.75, 2.35), Vector3(0, 1.66, 0)); var t: ImageTexture = fotos.get(id, null)
	if t == null: t = ImageTexture.create_from_image(Image.create(220, 220, false, Image.FORMAT_RGBA8)); fotos[id] = t
	# espera desenhar de verdade antes de guardar (em computador lento o tempo fixo falhava)
	for i in 6: await RenderingServer.frame_post_draw
	if not is_instance_valid(v): return
	var im := v.get_texture().get_image()
	if im: t.set_image(im)
	v.queue_free()
