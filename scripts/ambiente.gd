extends RefCounted
## Luz geral e efeitos usados em todas as cenas.

static func criar(pai: Node3D) -> Environment:
	var we := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("a49bcc"); e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 1.6; e.glow_enabled = true; e.glow_intensity = 0.7; e.glow_bloom = 0.04; e.glow_hdr_threshold = 0.95
	e.adjustment_enabled = true; e.adjustment_saturation = 1.12; e.adjustment_contrast = 1.04; we.environment = e; pai.add_child(we)
	var s := DirectionalLight3D.new(); s.name = "Sol"; s.rotation_degrees = Vector3(-72, 28, 0); s.light_color = Color("dcd8ff"); s.light_energy = 0.28; s.light_specular = 0.0; s.directional_shadow_max_distance = 40; s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; pai.add_child(s)
	var ap := func():
		if is_instance_valid(s): s.shadow_enabled = Config.dados.video.sombras; e.adjustment_brightness = Config.dados.video.brilho / 100.0
	ap.call(); Config.mudou.connect(ap); s.tree_exiting.connect(func(): if Config.mudou.is_connected(ap): Config.mudou.disconnect(ap))
	return e
