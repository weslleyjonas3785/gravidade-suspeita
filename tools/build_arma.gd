extends "res://tools/build_base.gd"
## Gera scenes/arma_gravidade.tscn.
##   godot --headless --path . -s tools/build_arma.gd

func _initialize() -> void:
	mats.prop = _shader("prop", {"fade_near": 0.0}, "arma"); mats.glow = load("res://materials/glow.tres")
	var raw := OS.get_environment("SONS_RAW")
	if raw:
		for f in DirAccess.get_files_at(raw):
			if not f.ends_with(".raw"): continue
			var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 44100; w.data = FileAccess.get_file_as_bytes(raw + "/" + f)
			if "laco" in f: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = w.data.size() / 2
			ResourceSaver.save(w, "res://sons/%s.res" % f.get_basename(), ResourceSaver.FLAG_COMPRESS)
	if "--so-sons" in OS.get_cmdline_user_args(): quit(); return
	var g := Node3D.new(); g.name = "Arma"; g.set_script(load("res://scripts/arma_gravidade.gd"))
	var W := Color("dfe4ee"); var ACC := Color("7a4dff"); var M := Color(0.3, 0.32, 0.42, 0.55)
	begin()
	# cano para +Z, punho na origem
	box(0, -0.17, 0.0, 0.08, 0.24, 0.11, DARK, "prop", 0.02)
	box(0, 0.03, -0.02, 0.17, 0.17, 0.5, W, "prop", 0.04); box(0, 0.0, -0.02, 0.19, 0.05, 0.44, ACC, "prop", 0.01)
	box(0, 0.19, -0.05, 0.05, 0.05, 0.3, M, "prop", 0.01); box(0, -0.06, 0.24, 0.1, 0.1, 0.22, DARK, "prop", 0.02)
	at(Vector3(0, 0.11, 0.22), Vector3(90, 0, 0), func():
		cyl(0, 0, 0, 0.115, 0.13, 0.08, M, "prop", 20); cyl(0, 0.3, 0, 0.13, 0.15, 0.07, W, "prop", 20); cyl(0, 0.37, 0, 0.105, 0.105, 0.015, CYAN, "glow", 20)
		for i in 3: at(Vector3.ZERO, Vector3(0, i * 120 + 30, 0), func(): box(0.11, 0.06, 0, 0.025, 0.26, 0.05, M, "prop", 0.0)))
	for i in 3: at(Vector3(0, 0.11, 0.58), Vector3(0, 0, i * 120), func(): # garras
		at(Vector3(0, 0.13, 0), Vector3(-22, 0, 0), func(): box(0, -0.02, 0.09, 0.05, 0.045, 0.2, ACC, "prop", 0.012))
		at(Vector3(0, 0.2, 0.17), Vector3(28, 0, 0), func(): box(0, -0.02, 0.07, 0.04, 0.035, 0.16, W, "prop", 0.01)); glow(0, 0.125, 0.29, 0.03, 0.02, 0.04, CYAN))
	cyl(0.0, 0.05, -0.33, 0.07, 0.07, 0.13, M, "prop", 14)
	var mi := MeshInstance3D.new(); mi.name = "Corpo"; mi.mesh = finish(); g.add_child(mi)
	begin() # núcleo: encolhe junto com a carga
	at(Vector3(0, 0, 0), Vector3(90, 0, 0), func(): cyl(0, 0, 0, 0.075, 0.075, 0.24, Color("49d2ff"), "glow", 16))
	var nu := MeshInstance3D.new(); nu.name = "Nucleo"; nu.mesh = finish(); nu.position = Vector3(0, 0.11, 0.29); nu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.add_child(nu)
	var c := Marker3D.new(); c.name = "Cano"; c.position = Vector3(0, 0.11, 0.8); g.add_child(c)
	var l := OmniLight3D.new(); l.name = "Luz"; l.light_color = Color("35bfff"); l.light_energy = 0.5; l.omni_range = 3.0; c.add_child(l)
	_save(g, "res://scenes/arma_gravidade.tscn")
	print("OK: arma gerada"); quit()
