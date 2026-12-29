extends SceneTree
## Gera scenes/personagem.tscn (modelo articulado, chapéus, roupas, animações) e scenes/jogador.tscn.
##   godot --headless --path . -s tools/build_player.gd

const SUIT := Color(1, 1, 1, 0.8)      # recebe a cor do jogador
const SUIT_D := Color(1, 1, 1, 0.6)
const DARK := Color("2f323d")
const GREY := Color("6d7182")
const SKIN := Color("e0a57c")
const HAIR := Color("3a2519")
const HELMET := Color("f6c431")
const CYAN := Color("3cc4ff")

var mat: ShaderMaterial
var parts := {}      # cor sólida / brilho
var root_n: Node


func _initialize() -> void:
	mat = ShaderMaterial.new(); mat.shader = load("res://materials/personagem.gdshader"); ResourceSaver.save(mat, "res://materials/personagem.tres"); mat.take_over_path("res://materials/personagem.tres")
	root_n = Node3D.new(); root_n.name = "Personagem"; root_n.set_script(load("res://scripts/personagem.gd"))
	var model := Node3D.new(); model.name = "Model"; root_n.add_child(model)

	var hips := _joint(model, "Hips", Vector3(0, 0.82, 0), func():
		_cap(Vector3(0, 0.02, 0), 0.2, 0.44, SUIT_D, Vector3(0, 0, 90))
		_box(Vector3(0, 0.12, 0), Vector3(0.5, 0.09, 0.36), DARK)
		_box(Vector3(0, 0.12, 0.18), Vector3(0.12, 0.1, 0.05), HELMET)
		_box(Vector3(0.24, 0.02, 0.05), Vector3(0.1, 0.2, 0.18), GREY))
	var torso := _joint(hips, "Torso", Vector3(0, 0.14, 0), func():
		_cap(Vector3(0, 0.27, 0), 0.25, 0.62, SUIT)
		_cap(Vector3(0, 0.43, 0), 0.15, 0.62, SUIT, Vector3(0, 0, 90))
		_box(Vector3(0, 0.3, 0.215), Vector3(0.3, 0.05, 0.08), Color("e8ecef"))
		_box(Vector3(-0.09, 0.42, 0.21), Vector3(0.1, 0.07, 0.07), CYAN, true))
	var head := _joint(torso, "Head", Vector3(0, 0.6, 0), func():
		_cap(Vector3(0, 0.0, 0), 0.09, 0.22, SKIN)
		_ball(Vector3(0, 0.23, 0), Vector3(0.235, 0.24, 0.23), SKIN)
		_ball(Vector3(0, 0.25, -0.04), Vector3(0.245, 0.225, 0.225), HAIR)
		_ball(Vector3(0, 0.2, 0.235), Vector3(0.035, 0.035, 0.035), SKIN.darkened(0.08)))
	_joint(head, "Olhos", Vector3.ZERO, func():
		for s in [-1, 1]: _ball(Vector3(s * 0.085, 0.25, 0.2), Vector3(0.032, 0.042, 0.03), Color("1d1d24")))
	var ox := _joint(head, "OlhosX", Vector3.ZERO, func():
		for s in [-1, 1]:
			_ball(Vector3(s * 0.09, 0.25, 0.178), Vector3(0.062, 0.068, 0.045), Color("f4f4f4"))
			for a in [-45, 45]: _box(Vector3(s * 0.09, 0.25, 0.225), Vector3(0.105, 0.024, 0.02), Color("d01818"), false, Vector3(0, 0, a)))
	ox.visible = false
	_joint(head, "Fone", Vector3.ZERO, func():
		for i in 13: var a := i * PI / 12; _box(Vector3(cos(a) * 0.34, 0.29 + sin(a) * 0.34, 0), Vector3(0.05, 0.1, 0.075), Color("22252f"), false, Vector3(0, 0, i * 15.0))
		for s in [-1, 1]: _ball(Vector3(s * 0.335, 0.25, 0), Vector3(0.07, 0.13, 0.13), Color("22252f")); _ball(Vector3(s * 0.38, 0.25, 0), Vector3(0.04, 0.085, 0.085), CYAN)
		_cap(Vector3(0.27, 0.14, 0.2), 0.016, 0.3, Color("22252f"), Vector3(65, 45, 0)); _ball(Vector3(0.15, 0.1, 0.35), Vector3(0.035, 0.028, 0.028), Color("22252f"))).visible = false
	_joint(head, "Aureola", Vector3.ZERO, func():
		for i in 20: _box(Vector3(cos(i * TAU / 20) * 0.24, 0.78, sin(i * TAU / 20) * 0.24), Vector3(0.04, 0.04, 0.09), Color("ffe48a"), true, Vector3(0, -i * 18.0, 0))).visible = false
	for s in [1, -1]:
		_joint(torso, "Asa" + ("L" if s > 0 else "R"), Vector3(s * 0.1, 0.38, -0.24), func():
			for i in 6: _ball(Vector3(s * (0.16 + i * 0.12), 0.2 - i * i * 0.022 + i * 0.05, -0.03), Vector3(0.15, 0.34 - i * 0.035, 0.05), Color("ffffff"))
			for i in 5: _ball(Vector3(s * (0.15 + i * 0.1), 0.02 - i * 0.02, -0.06), Vector3(0.11, 0.24 - i * 0.03, 0.04), Color("dfe8ff"))).visible = false
	var hats := [
		func(): # capacete
			_dome(Vector3(0, 0.3, -0.01), Vector3(0.285, 0.23, 0.3), HELMET); _disc(Vector3(0, 0.305, 0.04), 0.31, 0.035, HELMET.darkened(0.12)); _box(Vector3(0, 0.51, -0.01), Vector3(0.07, 0.05, 0.4), HELMET.lightened(0.25)); _box(Vector3(0, 0.4, 0.27), Vector3(0.13, 0.09, 0.07), DARK); _box(Vector3(0, 0.4, 0.31), Vector3(0.09, 0.06, 0.02), Color("fff3c4"), true),
		func(): # boné
			_dome(Vector3(0, 0.32, -0.02), Vector3(0.265, 0.2, 0.27), SUIT); _box(Vector3(0, 0.335, 0.3), Vector3(0.3, 0.03, 0.24), SUIT_D); _ball(Vector3(0, 0.52, -0.02), Vector3(0.03, 0.02, 0.03), DARK),
		func(): # cozinheiro
			_disc(Vector3(0, 0.42, 0), 0.24, 0.18, Color("f2f2f2"))
			for i in 6: _ball(Vector3(cos(i * TAU / 6) * 0.15, 0.6, sin(i * TAU / 6) * 0.15), Vector3(0.15, 0.13, 0.15), Color("ffffff")),
		func(): # cartola
			_disc(Vector3(0, 0.38, 0), 0.4, 0.03, Color("22222c")); _disc(Vector3(0, 0.6, 0), 0.23, 0.42, Color("22222c")); _disc(Vector3(0, 0.44, 0), 0.237, 0.07, Color("c22a3a")),
		func(): # coroa
			_disc(Vector3(0, 0.42, 0), 0.24, 0.1, Color("ffcf3a"))
			for i in 8: _box(Vector3(cos(i * TAU / 8) * 0.21, 0.52, sin(i * TAU / 8) * 0.21), Vector3(0.06, 0.14, 0.06), Color("ffcf3a")); _ball(Vector3(cos(i * TAU / 8) * 0.21, 0.61, sin(i * TAU / 8) * 0.21), Vector3(0.035, 0.035, 0.035), Color("ff4a5a")),
		func(): # antenas de alien
			for s in [-1, 1]: _box(Vector3(s * 0.13, 0.56, 0), Vector3(0.025, 0.26, 0.025), Color("4fae4a"), false, Vector3(0, 0, -s * 18)); _box(Vector3(s * 0.18, 0.7, 0), Vector3(0.09, 0.09, 0.09), Color("8dff6a"), true),
		func(): # festa
			for i in 6: _disc(Vector3(0, 0.45 + i * 0.07, 0), 0.19 - i * 0.03, 0.075, [Color("ff5aa0"), Color("ffe14a")][i % 2]); _ball(Vector3(0, 0.88, 0), Vector3(0.05, 0.05, 0.05), Color("ffffff")),
		func(): # viking
			_dome(Vector3(0, 0.32, -0.01), Vector3(0.28, 0.24, 0.29), Color("8b90a4")); _disc(Vector3(0, 0.33, 0), 0.295, 0.06, Color("a8772c"))
			for s in [-1, 1]: _cap(Vector3(s * 0.36, 0.44, 0), 0.055, 0.26, Color("f0e4c8"), Vector3(0, 0, -s * 60)); _cap(Vector3(s * 0.46, 0.58, 0), 0.04, 0.22, Color("f0e4c8"), Vector3(0, 0, -s * 5)),
		func(): _bicho(Color("7a4a2a"), Color("e8bd8f"), 0.17, 0.15); _ball(Vector3(0, 0.33, 0.17), Vector3(0.19, 0.12, 0.1), Color("e8bd8f")); _olhos_bicho(0.085, 0.33, 0.265); _orelhas(Vector3(0.29, 0.27, 0), Vector3(0.1, 0.12, 0.05), Color("7a4a2a"), Color("e8bd8f")); _narinas(0.03, 0.2, 0.39); _cap(Vector3(0, 0.12, 0.375), 0.012, 0.14, Color("5a2f1c"), Vector3(0, 0, 90)), # macaco
		func(): _bicho(Color("9a6236"), Color("d9b48a"), 0.12, 0.2); _olhos_bicho(0.12, 0.33, 0.225); _orelhas(Vector3(0.29, 0.4, -0.02), Vector3(0.13, 0.055, 0.04), Color("9a6236"), Color("e8c8a8"), 25); _ball(Vector3(0, 0.2, 0.44), Vector3(0.055, 0.04, 0.03), Color("241a18")); _galhada(1.0), # cervo
		func(): _bicho(Color("f2efe8"), Color("f0a9a0"), 0.18, 0.17); _ball(Vector3(0.12, 0.36, 0.14), Vector3(0.13, 0.13, 0.11), Color("3a2c28")); _olhos_bicho(0.12, 0.33, 0.235); _orelhas(Vector3(0.31, 0.33, -0.02), Vector3(0.12, 0.06, 0.04), Color("3a2c28"), Color("f0a9a0"), -10); _narinas(0.06, 0.2, 0.41); _chifres(Color("e8dcc0"), 0.19, 0.5, 0.05, 0.2, 55); _dourado(), # boi
		func(): _bicho(Color("d08a4a"), Color("fbeedd"), 0.11, 0.17); _pintas(Color("fbeedd")); _olhos_bicho(0.12, 0.33, 0.225); _orelhas(Vector3(0.27, 0.47, -0.03), Vector3(0.075, 0.15, 0.04), Color("d08a4a"), Color("ffd0c0"), -35); _ball(Vector3(0, 0.2, 0.41), Vector3(0.045, 0.035, 0.03), Color("241a18")); _chifres(Color("8a5a32"), 0.09, 0.54, 0.022, 0.12, 12), # veado
		func(): _bicho(Color("6a4028"), Color("8a5a3a"), 0.135, 0.26, -0.03); _olhos_bicho(0.13, 0.35, 0.215); _orelhas(Vector3(0.14, 0.58, -0.02), Vector3(0.05, 0.12, 0.04), Color("6a4028"), Color("c89a7a"), -8); _narinas(0.055, 0.17, 0.5); _ball(Vector3(0, 0.35, 0.25), Vector3(0.04, 0.12, 0.04), Color("f4efe6")); _crina(), # cavalo
		func(): _bicho(Color("ff9fb8"), Color("ff7f9f"), 0.105, 0.13); _olhos_bicho(0.12, 0.34, 0.235); _orelhas(Vector3(0.18, 0.5, 0.04), Vector3(0.085, 0.1, 0.04), Color("ff9fb8"), Color("ff6f92"), -25); _narinas(0.04, 0.2, 0.375), # porco
		func(): _bicho(Color("f6f6f6"), Color("ffffff"), 0.12, 0.1); _manchas(); _olhos_bicho(0.105, 0.32, 0.255); _orelhas(Vector3(0.2, 0.5, -0.02), Vector3(0.1, 0.1, 0.06), Color("22222a"), Color("22222a")); _ball(Vector3(0, 0.23, 0.345), Vector3(0.05, 0.035, 0.03), Color("22222a")), # panda
		func(): _ball(Vector3(0, 0.25, 0.01), Vector3(0.32, 0.25, 0.29), Color("54b84a")); _ball(Vector3(0, 0.15, 0.06), Vector3(0.3, 0.13, 0.27), Color("c8ea9a")); _olhao(); _cap(Vector3(0, 0.2, 0.315), 0.014, 0.34, Color("2f6a2a"), Vector3(0, 0, 90)); _narinas(0.03, 0.28, 0.3), # sapo
		func(): _bicho(Color("fbfbfb"), Color("fbfbfb"), 0.1, 0.05); _olhos_bicho(0.12, 0.33, 0.235); _box(Vector3(0, 0.24, 0.34), Vector3(0.1, 0.07, 0.18), Color("ffa51e"), false, Vector3(12, 0, 0)); _ball(Vector3(0, 0.12, 0.29), Vector3(0.045, 0.09, 0.04), Color("e8303a")); _crista(), # galinha
		func(): _bicho(Color("e9e6f2"), Color("ffffff"), 0.11, 0.09); _olhos_bicho(0.115, 0.33, 0.24); _orelhas(Vector3(0.11, 0.72, -0.04), Vector3(0.065, 0.25, 0.04), Color("e9e6f2"), Color("ffb0c8"), -8); _ball(Vector3(0, 0.25, 0.335), Vector3(0.035, 0.028, 0.03), Color("ff7a9a")); _box(Vector3(0, 0.13, 0.33), Vector3(0.07, 0.07, 0.02), Color("ffffff")), # coelho
		func(): _juba(); _bicho(Color("f0b040"), Color("fff0d0"), 0.13, 0.13); _olhos_bicho(0.11, 0.34, 0.245); _orelhas(Vector3(0.23, 0.5, 0.05), Vector3(0.08, 0.08, 0.05), Color("f0b040"), Color("a85a20")); _ball(Vector3(0, 0.25, 0.375), Vector3(0.05, 0.035, 0.03), Color("4a2418")), # leão
	]
	for i in hats.size(): _joint(head, "Chapeu%d" % (i + 1), Vector3.ZERO, hats[i]).visible = i == 0
	_joint(torso, "Costas", Vector3.ZERO, func(): _mochila())
	for s in [1, -1]:
		var n := "L" if s > 0 else "R"
		var arm := _joint(torso, "Arm" + n, Vector3(s * 0.33, 0.44, 0), func():
			_cap(Vector3(0, -0.13, 0), 0.095, 0.4, SUIT)
			_disc(Vector3(0, -0.16, 0), 0.103, 0.05, Color("e8ecef")))
		_joint(arm, "Forearm" + n, Vector3(0, -0.29, 0), func():
			_cap(Vector3(0, -0.11, 0), 0.082, 0.34, SUIT_D)
			_ball(Vector3(0, -0.29, 0.01), Vector3(0.095, 0.11, 0.1), DARK))
		var leg := _joint(hips, "Leg" + n, Vector3(s * 0.13, -0.02, 0), func():
			_cap(Vector3(0, -0.17, 0), 0.125, 0.5, SUIT))
		_joint(leg, "Shin" + n, Vector3(0, -0.38, 0), func():
			_cap(Vector3(0, -0.12, 0), 0.105, 0.4, SUIT_D)
			_box(Vector3(0, -0.02, 0.09), Vector3(0.14, 0.14, 0.07), GREY)
			_cap(Vector3(0, -0.27, 0), 0.115, 0.28, DARK)
			_box(Vector3(0, -0.36, 0.06), Vector3(0.22, 0.12, 0.36), DARK))

	_guardar_roupas()

	var ap := AnimationPlayer.new(); ap.name = "AnimationPlayer"; root_n.add_child(ap)
	var lib := AnimationLibrary.new()
	lib.add_animation("idle", _idle())
	lib.add_animation("walk", _gait(0.62, 36, 48, 30, 25, 0.035, 6))
	lib.add_animation("run", _gait(0.46, 54, 88, 52, 80, 0.07, 16))
	ap.add_animation_library("", lib)
	_own(root_n)
	var ps := PackedScene.new(); ps.pack(root_n)
	ResourceSaver.save(ps, "res://scenes/personagem.tscn"); ps.take_over_path("res://scenes/personagem.tscn")
	root_n.free()
	var body := CharacterBody3D.new(); body.name = "Jogador"; body.set_script(load("res://scripts/jogador.gd")); root_n = body
	var cs := CollisionShape3D.new(); cs.name = "Collision"; var cap := CapsuleShape3D.new(); cap.radius = 0.42; cap.height = 1.8; cs.shape = cap; cs.position.y = 0.9; body.add_child(cs); cs.owner = body
	var v := ps.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE); body.add_child(v); v.owner = body
	var a: Node3D = load("res://scenes/arma_gravidade.tscn").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE); a.name = "Arma"; body.add_child(a); a.owner = body
	var som := AudioStreamPlayer3D.new(); som.name = "Passos"; som.unit_size = 8.0; som.bus = "Efeitos"; som.max_polyphony = 3; body.add_child(som); som.owner = body
	ps = PackedScene.new(); ps.pack(body); ResourceSaver.save(ps, "res://scenes/jogador.tscn"); body.free()
	print("OK: personagem gerado")
	quit()


func _own(n: Node) -> void:
	for c in n.get_children():
		c.owner = root_n
		_own(c)

# ---------- animações ----------
func _track(a: Animation, path: String, keys: Array) -> void:
	var t := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t, "Model/" + path)
	a.track_set_interpolation_type(t, Animation.INTERPOLATION_LINEAR)
	for k in keys: a.track_insert_key(t, k[0], k[1])

const P := {"T": "Hips/Torso", "H": "Hips/Torso/Head", "AL": "Hips/Torso/ArmL", "AR": "Hips/Torso/ArmR", "FL": "Hips/Torso/ArmL/ForearmL", "FR": "Hips/Torso/ArmR/ForearmR", "LL": "Hips/LegL", "LR": "Hips/LegR", "SL": "Hips/LegL/ShinL", "SR": "Hips/LegR/ShinR"}

## Ciclo de passos: legd/kneed/armd/elbow em graus, bob em metros, lean = inclinação do tronco.
func _gait(length: float, legd: float, kneed: float, armd: float, elbow: float, bob: float, lean: float) -> Animation:
	var a := Animation.new(); a.length = length; a.loop_mode = Animation.LOOP_LINEAR
	var k := {}
	for id in P: k[id] = []
	var hips := []
	var n := 16
	for i in n + 1:
		var t := length * i / n; var f := TAU * i / n
		hips.append([t, Vector3(0, 0.82 - bob + bob * absf(sin(f + 0.5)) , 0)])
		k.T.append([t, _r(lean, sin(f) * 9, 0)])
		k.H.append([t, _r(-lean * 0.7, -sin(f) * 9, 0)])
		for s in [["L", 0.0, 1], ["R", PI, -1]]:
			var g: float = f + s[1]
			k["L" + s[0]].append([t, _r(-sin(g) * legd - lean * 0.4, 0, 0)])
			# o joelho dobra enquanto a perna volta para a frente
			k["S" + s[0]].append([t, _r(6 + kneed * pow(maxf(0.0, cos(g)), 1.3), 0, 0)])
			k["A" + s[0]].append([t, _r(sin(g) * armd, 0, s[2] * 8)])
			k["F" + s[0]].append([t, _r(-elbow - maxf(0.0, -sin(g)) * 18, 0, 0)])
	_track(a, "Hips:position", hips)
	for id in P: _track(a, P[id] + ":rotation", k[id])
	return a

func _idle() -> Animation:
	var a := Animation.new(); a.length = 2.4; a.loop_mode = Animation.LOOP_LINEAR
	var k := {}; var hips := []
	for id in P: k[id] = []
	for i in 9:
		var t := 0.3 * i; var b := sin(TAU * i / 8.0)
		hips.append([t, Vector3(0, 0.82, 0)])
		k.T.append([t, _r(b * 1.5, 0, 0)]); k.H.append([t, _r(-b * 1.5, sin(TAU * i / 8.0 + 1.0) * 6, 0)])
		for s in [["L", 1], ["R", -1]]:
			k["A" + s[0]].append([t, _r(b * 2, 0, s[1] * (9 + b * 1.5))]); k["F" + s[0]].append([t, _r(-14, 0, 0)])
			k["L" + s[0]].append([t, _r(0, 0, s[1] * 3)]); k["S" + s[0]].append([t, _r(0, 0, 0)])
	_track(a, "Hips:position", hips)
	for id in P: _track(a, P[id] + ":rotation", k[id])
	return a

func _r(x: float, y: float, z: float) -> Vector3:
	return Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z))

# ---------- malhas ----------
func _joint(parent: Node3D, name: String, pos: Vector3, f: Callable) -> MeshInstance3D:
	parts = {}
	f.call()
	var m := ArrayMesh.new()
	for g in parts:
		parts[g].commit(m)
		m.surface_set_material(m.get_surface_count() - 1, load("res://materials/glow.tres") if g else mat)
	var path := "res://meshes/player_%s.res" % name.to_snake_case()
	ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS); m.take_over_path(path)
	var mi := MeshInstance3D.new(); mi.name = name; mi.mesh = m; mi.position = pos
	parent.add_child(mi)
	return mi

func _add(m: PrimitiveMesh, xf: Transform3D, c: Color, g := false) -> void:
	if not parts.has(g):
		parts[g] = SurfaceTool.new(); parts[g].begin(Mesh.PRIMITIVE_TRIANGLES)
	var st: SurfaceTool = parts[g]
	var ar := m.get_mesh_arrays()
	var nb := xf.basis.inverse().transposed()
	for i in ar[Mesh.ARRAY_INDEX]:
		st.set_color(c); st.set_normal((nb * ar[Mesh.ARRAY_NORMAL][i]).normalized()); st.add_vertex(xf * ar[Mesh.ARRAY_VERTEX][i])

func _cap(p: Vector3, r: float, h: float, c: Color, rot := Vector3.ZERO) -> void:
	var m := CapsuleMesh.new(); m.radius = r; m.height = h; m.radial_segments = 16; m.rings = 4
	_add(m, Transform3D(Basis.from_euler(rot * PI / 180.0), p), c)

func _ball(p: Vector3, s: Vector3, c: Color) -> void:
	var m := SphereMesh.new(); m.radius = 1; m.height = 2; m.radial_segments = 18; m.rings = 10
	_add(m, Transform3D(Basis.from_scale(s), p), c)

func _dome(p: Vector3, s: Vector3, c: Color) -> void:
	var m := SphereMesh.new(); m.radius = 1; m.height = 1; m.is_hemisphere = true; m.radial_segments = 20; m.rings = 8
	_add(m, Transform3D(Basis.from_scale(s), p), c)

func _disc(p: Vector3, r: float, h: float, c: Color) -> void:
	var m := CylinderMesh.new(); m.top_radius = r; m.bottom_radius = r; m.height = h; m.radial_segments = 20; m.rings = 0
	_add(m, Transform3D(Basis(), p), c)

func _box(p: Vector3, s: Vector3, c: Color, g := false, rot := Vector3.ZERO) -> void:
	var m := BoxMesh.new(); m.size = s
	_add(m, Transform3D(Basis.from_euler(rot * PI / 180.0), p), c, g)


# ================= fantasias de bicho =================
func _bicho(c: Color, foc: Color, lf: float, prof: float, dy := 0.0) -> void: # cabeça inteira + focinho
	_ball(Vector3(0, 0.27, 0), Vector3(0.285, 0.285, 0.27), c); _ball(Vector3(0, 0.19 + dy, 0.235), Vector3(lf, lf * 0.8, prof), foc)
func _olhos_bicho(x: float, y: float, z: float) -> void:
	for s in [-1, 1]: _ball(Vector3(s * x, y, z), Vector3(0.045, 0.055, 0.035), Color("16161c")); _ball(Vector3(s * x + 0.012, y + 0.02, z + 0.03), Vector3(0.014, 0.016, 0.01), Color("ffffff"))
func _orelhas(p: Vector3, t: Vector3, c: Color, d: Color, inc := 0.0) -> void:
	for s in [-1, 1]:
		var b := Basis.from_euler(Vector3(0, 0, s * inc * PI / 180.0)); _elip(Vector3(s * p.x, p.y, p.z), t, b, c); _elip(Vector3(s * p.x, p.y, p.z + t.z * 0.7), t * Vector3(0.6, 0.65, 0.6), b, d)
func _elip(p: Vector3, t: Vector3, b: Basis, c: Color) -> void:
	var m := SphereMesh.new(); m.radius = 1; m.height = 2; m.radial_segments = 14; m.rings = 8; _add(m, Transform3D(b * Basis.from_scale(t), p), c)
func _narinas(x: float, y: float, z: float) -> void:
	for s in [-1, 1]: _ball(Vector3(s * x, y, z), Vector3(0.016, 0.02, 0.014), Color("4a2222"))
func _chifres(c: Color, x: float, y: float, r: float, l: float, inc: float) -> void:
	for s in [-1, 1]: _cap(Vector3(s * x, y, -0.02), r, l, c, Vector3(0, 0, -s * inc)); _cap(Vector3(s * (x + sin(inc * PI / 180) * l * 0.62), y + l * 0.45, -0.02), r * 0.7, l * 0.8, c, Vector3(0, 0, -s * 5))
func _galhada(e: float) -> void:
	var c := Color("d8bd90")
	for s in [-1, 1]:
		_cap(Vector3(s * 0.15, 0.62, -0.03), 0.028, 0.3 * e, c, Vector3(0, 0, -s * 28)); _cap(Vector3(s * 0.26, 0.83, -0.03), 0.024, 0.26 * e, c, Vector3(0, 0, -s * 12)); _cap(Vector3(s * 0.33, 0.7, 0.01), 0.02, 0.2, c, Vector3(0, 0, -s * 70)); _cap(Vector3(s * 0.2, 0.88, -0.02), 0.018, 0.17, c, Vector3(0, 0, s * 35)); _cap(Vector3(s * 0.36, 0.93, -0.03), 0.018, 0.17, c, Vector3(0, 0, -s * 50))
func _dourado() -> void:
	for i in 10: var a := PI + i * PI / 9; _ball(Vector3(cos(a) * 0.05, 0.13 + sin(a) * 0.05, 0.4), Vector3(0.012, 0.012, 0.012), Color("ffcf3a"))
func _pintas(c: Color) -> void:
	for q in [[0.1, 0.52, 0.06], [-0.12, 0.51, 0.04], [0.0, 0.55, -0.05], [0.2, 0.42, 0.1], [-0.2, 0.43, 0.09], [0.16, 0.45, -0.13], [-0.15, 0.47, -0.12]]: _ball(Vector3(q[0], q[1], q[2]), Vector3(0.028, 0.02, 0.028), c)
func _crina() -> void:
	for i in 7: var a := 0.25 + i * 0.36; _ball(Vector3(0, 0.27 + cos(a) * 0.29, 0.06 - sin(a) * 0.29), Vector3(0.055, 0.09, 0.09), Color("241712"))
	_ball(Vector3(0, 0.5, 0.19), Vector3(0.07, 0.08, 0.06), Color("241712"))
func _manchas() -> void:
	for s in [-1, 1]: _ball(Vector3(s * 0.11, 0.31, 0.215), Vector3(0.08, 0.095, 0.055), Color("22222a"))
func _olhao() -> void:
	for s in [-1, 1]: _ball(Vector3(s * 0.16, 0.48, 0.1), Vector3(0.105, 0.105, 0.1), Color("54b84a")); _ball(Vector3(s * 0.16, 0.49, 0.145), Vector3(0.078, 0.078, 0.07), Color("ffffff")); _ball(Vector3(s * 0.155, 0.49, 0.205), Vector3(0.035, 0.045, 0.02), Color("16161c"))
func _crista() -> void:
	for i in 4: _ball(Vector3(0, 0.56 + [0.0, 0.05, 0.04, -0.02][i], 0.12 - i * 0.09), Vector3(0.035, 0.085, 0.06), Color("e8303a"))
func _juba() -> void:
	for i in 14: var a := i * TAU / 14; _ball(Vector3(cos(a) * 0.29, 0.27 + sin(a) * 0.3, -0.02), Vector3(0.12, 0.12, 0.12), Color("a85a20") if i % 2 else Color("c06a26"))

# ================= roupas completas =================
# Cada roupa troca o corpo todo: quadril, tronco, braço, antebraço + mão, coxa, canela + pé, e o que vai nas costas.
const W := Color("eef1f6")

func _guardar_roupas() -> void:
	var r := [
		[_quadril.bind(SUIT_D, DARK, HELMET, true), _t_macacao, _b_macacao, _antebraco.bind(SUIT_D, DARK), _coxa.bind(SUIT), _canela.bind(SUIT_D, DARK, true), Callable()],
		[_quadril.bind(SUIT_D, DARK, HELMET, true), _t_macacao, _b_macacao, _antebraco.bind(SUIT_D, DARK), _coxa.bind(SUIT), _canela.bind(SUIT_D, DARK, true), _mochila],
		[_q_jaleco, _t_jaleco, _braco.bind(W), _antebraco.bind(W, Color("8fd0f0")), _coxa.bind(Color("46506e")), _sapato.bind(Color("46506e"), Color("f6f7fa")), Callable()],
		[_quadril.bind(Color("23263a"), Color("0f1018"), Color("d9b24a"), false), _t_terno, _braco.bind(Color("23263a")), _a_terno, _coxa.bind(Color("23263a")), _sapato.bind(Color("23263a"), Color("0d0d12")), Callable()],
		[_quadril.bind(Color("3f5f96"), Color("6a4326"), Color("d9b24a"), false), _t_colete, _b_curta, _antebraco.bind(SKIN, Color("f08a24")), _coxa.bind(Color("3f5f96")), _canela.bind(Color("35507f"), Color("7a4a2a"), false), Callable()],
		[_quadril.bind(Color("d3202e"), Color("ffd23a"), Color("ffd23a"), false), _t_heroi, _braco.bind(SUIT), _a_heroi, _coxa.bind(SUIT), _c_heroi, _capa],
		[_quadril.bind(Color("1d222e"), Color("f0b41e"), GREY, false), _t_mergulho, _b_mergulho, _antebraco.bind(Color("1d222e"), Color("3a4152")), _p_mergulho, _c_mergulho, _cilindros],
		[_q_vaca, _t_vaca, _b_bicho.bind(Color("f6f4ee"), Color("2c2624"), 5, 0.045), _a_bicho.bind(Color("f6f4ee"), Color("2c2624"), Color("4a3a34"), 3, 0.04), _p_bicho.bind(Color("f6f4ee"), Color("2c2624"), 5, 0.06), _c_bicho.bind(Color("f6f4ee"), Color("2c2624"), Color("4a3a34"), 3, 0.05), Callable()],
		[_q_abelha, _t_abelha, _b_abelha, _antebraco.bind(Color("22222a"), Color("ffcf2a")), _p_abelha, _sapato.bind(Color("22222a"), Color("ffcf2a")), _asas_abelha],
		[_q_onca, _t_onca, _b_bicho.bind(Color("f0ac3a"), Color("5a2f14"), 9, 0.024), _a_bicho.bind(Color("f0ac3a"), Color("5a2f14"), Color("fff0d0"), 7, 0.021), _p_bicho.bind(Color("f0ac3a"), Color("5a2f14"), 10, 0.028), _c_bicho.bind(Color("f0ac3a"), Color("5a2f14"), Color("fff0d0"), 7, 0.024), Callable()],
		[_quadril.bind(Color("c4cad8"), Color("3a3d4c"), Color("ff9a2a"), false), _t_piloto, _b_piloto, _antebraco.bind(Color("d8dce8"), Color("2a2d3a")), _p_piloto, _canela.bind(Color("c4cad8"), Color("f4f6fa"), true), _jato],
		[_quadril.bind(Color("d8c49a"), Color("7a4a2a"), Color("d9b24a"), false), _poncho, _braco.bind(Color("f6efe0")), _antebraco.bind(Color("f6efe0"), SKIN), _coxa.bind(Color("d8c49a")), _canela.bind(Color("cdb787"), Color("8a5228"), false), Callable()],
		[_q_tartaruga, _t_tartaruga, _b_bicho.bind(Color("7cc04e"), Color("4f9434"), 5, 0.03), _a_bicho.bind(Color("7cc04e"), Color("4f9434"), Color("a6d86e"), 3, 0.026), _p_bicho.bind(Color("7cc04e"), Color("4f9434"), 6, 0.036), _c_bicho.bind(Color("7cc04e"), Color("4f9434"), Color("a6d86e"), 3, 0.03), _casco],
	]
	for i in r.size():
		var lib := MeshLibrary.new()
		for k in 7:
			if not (r[i][k] as Callable).is_valid(): continue
			parts = {}; r[i][k].call(); var m := ArrayMesh.new()
			for g in parts: parts[g].commit(m); m.surface_set_material(m.get_surface_count() - 1, load("res://materials/glow.tres") if g else mat)
			lib.create_item(k); lib.set_item_mesh(k, m)
		ResourceSaver.save(lib, "res://meshes/roupa_%d.res" % i, ResourceSaver.FLAG_COMPRESS)

func _cone(p: Vector3, r1: float, r2: float, h: float, c: Color) -> void:
	var m := CylinderMesh.new(); m.top_radius = r1; m.bottom_radius = r2; m.height = h; m.radial_segments = 20; m.rings = 0; _add(m, Transform3D(Basis(), p), c)
func _mancha(p: Vector3, t: Vector3, c: Color) -> void: # leve: poucas faces
	var m := SphereMesh.new(); m.radius = 1; m.height = 2; m.radial_segments = 8; m.rings = 4; _add(m, Transform3D(Basis.from_scale(t), p), c)
## Manchas em volta de um braço, perna ou barriga.
func _pintar(y0: float, y1: float, raio: float, n: int, r: float, c: Color) -> void:
	for i in n: var a := i * 2.4 + y0 * 9.0; _mancha(Vector3(cos(a) * (raio - r * 0.25), lerpf(y0, y1, fmod(i * 0.43 + 0.1, 1.0)), sin(a) * (raio - r * 0.25)), Vector3(r, r * 0.9, r) * (0.8 + fmod(i * 0.37, 0.5)), c)
func _lenco() -> void: _disc(Vector3(0, 0.555, 0), 0.165, 0.075, SUIT); _box(Vector3(0, 0.47, 0.24), Vector3(0.13, 0.13, 0.04), SUIT_D, false, Vector3(-12, 0, 45)) # lenço na cor do jogador

# peças comuns
func _quadril(c: Color, cinto: Color, fivela: Color, bolsa: bool) -> void:
	_cap(Vector3(0, 0.02, 0), 0.2, 0.44, c, Vector3(0, 0, 90)); _box(Vector3(0, 0.12, 0), Vector3(0.5, 0.09, 0.36), cinto); _box(Vector3(0, 0.12, 0.18), Vector3(0.12, 0.1, 0.05), fivela)
	if bolsa: _box(Vector3(0.24, 0.02, 0.05), Vector3(0.1, 0.2, 0.18), GREY)
func _tronco(c: Color, ombro: Color) -> void: _cap(Vector3(0, 0.27, 0), 0.25, 0.62, c); _cap(Vector3(0, 0.43, 0), 0.15, 0.62, ombro, Vector3(0, 0, 90))
func _braco(c: Color) -> void: _cap(Vector3(0, -0.13, 0), 0.098, 0.4, c)
func _antebraco(c: Color, luva: Color) -> void: _cap(Vector3(0, -0.11, 0), 0.082, 0.34, c); _ball(Vector3(0, -0.29, 0.01), Vector3(0.095, 0.11, 0.1), luva)
func _coxa(c: Color) -> void: _cap(Vector3(0, -0.17, 0), 0.125, 0.5, c)
func _canela(c: Color, bota: Color, joelho: bool) -> void:
	_cap(Vector3(0, -0.12, 0), 0.105, 0.4, c); _cap(Vector3(0, -0.27, 0), 0.115, 0.28, bota); _box(Vector3(0, -0.36, 0.06), Vector3(0.22, 0.12, 0.36), bota)
	if joelho: _box(Vector3(0, -0.02, 0.09), Vector3(0.14, 0.14, 0.07), GREY)
func _sapato(c: Color, s: Color) -> void: _cap(Vector3(0, -0.14, 0), 0.108, 0.46, c); _ball(Vector3(0, -0.37, 0.08), Vector3(0.11, 0.075, 0.19), s); _box(Vector3(0, -0.405, 0.06), Vector3(0.2, 0.03, 0.34), s.darkened(0.3))
# bichos
func _b_bicho(c: Color, m: Color, n: int, r: float) -> void: _braco(c); _pintar(-0.28, 0.02, 0.098, n, r, m)
func _a_bicho(c: Color, m: Color, pata: Color, n: int, r: float) -> void: _antebraco(c, pata); _pintar(-0.2, 0.0, 0.082, n, r, m)
func _p_bicho(c: Color, m: Color, n: int, r: float) -> void: _coxa(c); _pintar(-0.36, 0.0, 0.125, n, r, m)
func _c_bicho(c: Color, m: Color, pata: Color, n: int, r: float) -> void: _cap(Vector3(0, -0.13, 0), 0.108, 0.44, c); _pintar(-0.27, 0.0, 0.108, n, r, m); _ball(Vector3(0, -0.36, 0.05), Vector3(0.125, 0.085, 0.18), pata)
func _rabo(c: Color, ponta: Color) -> void: _cap(Vector3(0, 0.02, -0.27), 0.03, 0.3, c, Vector3(50, 0, 0)); _cap(Vector3(0, -0.17, -0.41), 0.026, 0.28, c, Vector3(12, 0, 0)); _ball(Vector3(0, -0.32, -0.44), Vector3(0.05, 0.075, 0.05), ponta)
# macacão / operário
func _t_macacao() -> void: _tronco(SUIT, SUIT); _box(Vector3(0, 0.3, 0.215), Vector3(0.3, 0.05, 0.08), Color("e8ecef")); _box(Vector3(-0.09, 0.42, 0.21), Vector3(0.1, 0.07, 0.07), CYAN, true)
func _b_macacao() -> void: _braco(SUIT); _disc(Vector3(0, -0.16, 0), 0.103, 0.05, Color("e8ecef"))
func _mochila() -> void: _box(Vector3(0, 0.3, -0.29), Vector3(0.38, 0.46, 0.2), GREY); _box(Vector3(0, 0.55, -0.29), Vector3(0.3, 0.08, 0.16), DARK); _box(Vector3(0, 0.3, -0.4), Vector3(0.2, 0.06, 0.03), CYAN, true); _box(Vector3(0, 0.6, -0.29), Vector3(0.16, 0.03, 0.06), CYAN, true)
# jaleco
func _q_jaleco() -> void: _cap(Vector3(0, 0.02, 0), 0.19, 0.42, Color("46506e"), Vector3(0, 0, 90)); _cone(Vector3(0, 0.0, -0.015), 0.265, 0.33, 0.34, W); _box(Vector3(0, -0.02, 0.29), Vector3(0.03, 0.3, 0.05), Color("c3cad6"))
func _t_jaleco() -> void:
	_tronco(W, W); _box(Vector3(0, 0.36, 0.215), Vector3(0.15, 0.32, 0.09), SUIT)
	for s in [-1, 1]: _box(Vector3(s * 0.1, 0.4, 0.235), Vector3(0.07, 0.3, 0.05), Color("dde2ea"), false, Vector3(0, 0, s * 14))
	_box(Vector3(0.15, 0.24, 0.225), Vector3(0.11, 0.1, 0.05), Color("dde2ea")); _box(Vector3(0.13, 0.31, 0.245), Vector3(0.02, 0.09, 0.02), SUIT_D); for y in [0.1, 0.18]: _ball(Vector3(-0.03, y, 0.25), Vector3(0.018, 0.018, 0.012), GREY)
# terno
func _t_terno() -> void:
	var c := Color("23263a"); _tronco(c, c); _box(Vector3(0, 0.36, 0.215), Vector3(0.16, 0.32, 0.08), W); _box(Vector3(0, 0.33, 0.262), Vector3(0.055, 0.28, 0.02), SUIT); _box(Vector3(0, 0.49, 0.255), Vector3(0.09, 0.05, 0.03), SUIT)
	for s in [-1, 1]: _box(Vector3(s * 0.105, 0.38, 0.235), Vector3(0.07, 0.32, 0.05), Color("32364f"), false, Vector3(0, 0, s * 15))
	_box(Vector3(0.17, 0.36, 0.215), Vector3(0.08, 0.04, 0.04), SUIT); _ball(Vector3(0, 0.13, 0.25), Vector3(0.02, 0.02, 0.012), Color("d9b24a"))
func _a_terno() -> void: _cap(Vector3(0, -0.1, 0), 0.085, 0.3, Color("23263a")); _disc(Vector3(0, -0.215, 0), 0.08, 0.045, W); _ball(Vector3(0, -0.29, 0.01), Vector3(0.085, 0.1, 0.09), SKIN)
# colete
func _t_colete() -> void:
	_tronco(SUIT, SUIT); _cap(Vector3(0, 0.26, 0), 0.268, 0.56, Color("c8f22a")); for y in [0.16, 0.34]: _disc(Vector3(0, y, 0), 0.274, 0.05, Color("e9eef2"))
	_box(Vector3(0, 0.26, 0.262), Vector3(0.025, 0.44, 0.03), DARK); _box(Vector3(0, 0.47, 0.235), Vector3(0.16, 0.1, 0.05), SUIT)
func _b_curta() -> void: _cap(Vector3(0, -0.15, 0), 0.085, 0.36, SKIN); _cap(Vector3(0, -0.06, 0), 0.108, 0.26, SUIT); _disc(Vector3(0, -0.17, 0), 0.106, 0.03, SUIT_D)
# herói
func _t_heroi() -> void: _tronco(SUIT, SUIT); _box(Vector3(0, 0.36, 0.235), Vector3(0.2, 0.2, 0.06), Color("ffd23a"), false, Vector3(0, 0, 45)); _box(Vector3(0, 0.36, 0.265), Vector3(0.1, 0.1, 0.03), Color("d3202e"), false, Vector3(0, 0, 45)); _disc(Vector3(0, 0.55, 0), 0.17, 0.06, Color("d3202e"))
func _a_heroi() -> void: _antebraco(SUIT, Color("d3202e")); _cone(Vector3(0, -0.16, 0), 0.115, 0.088, 0.16, Color("d3202e"))
func _c_heroi() -> void: _canela(SUIT, Color("d3202e"), false); _cone(Vector3(0, -0.13, 0), 0.14, 0.115, 0.1, Color("ffd23a"))
func _capa() -> void: _box(Vector3(0, 0.02, -0.33), Vector3(0.62, 1.05, 0.04), Color("d3202e"), false, Vector3(9, 0, 0)); _box(Vector3(0, 0.53, -0.2), Vector3(0.46, 0.08, 0.18), Color("d3202e"))
# mergulhador
func _t_mergulho() -> void:
	var c := Color("1d222e"); _tronco(c, c); for s in [-1, 1]: _cap(Vector3(s * 0.2, 0.25, 0.02), 0.07, 0.5, SUIT); _box(Vector3(s * 0.13, 0.36, 0.2), Vector3(0.05, 0.4, 0.08), Color("f0b41e"))
	_box(Vector3(0, 0.27, 0.235), Vector3(0.3, 0.05, 0.05), Color("f0b41e")); _disc(Vector3(0, 0.55, 0), 0.15, 0.07, SUIT); _box(Vector3(0.1, 0.17, 0.25), Vector3(0.09, 0.09, 0.05), Color("3cc4ff"), true)
func _b_mergulho() -> void: _braco(Color("1d222e")); _disc(Vector3(0, -0.16, 0), 0.104, 0.09, SUIT)
func _p_mergulho() -> void: _coxa(Color("1d222e")); _disc(Vector3(0, -0.2, 0), 0.131, 0.09, SUIT)
func _c_mergulho() -> void: _cap(Vector3(0, -0.14, 0), 0.105, 0.46, Color("1d222e")); _ball(Vector3(0, -0.36, 0.03), Vector3(0.11, 0.075, 0.14), Color("f0b41e")); _box(Vector3(0, -0.39, 0.24), Vector3(0.27, 0.035, 0.42), Color("f0b41e")); for x in [-0.08, 0.0, 0.08]: _box(Vector3(x, -0.365, 0.26), Vector3(0.02, 0.02, 0.36), Color("c98c10"))
func _cilindros() -> void:
	for s in [-1, 1]: _cap(Vector3(s * 0.12, 0.27, -0.34), 0.105, 0.6, Color("f0b41e")); _disc(Vector3(s * 0.12, 0.6, -0.34), 0.04, 0.1, GREY)
	_box(Vector3(0, 0.3, -0.25), Vector3(0.42, 0.08, 0.12), DARK)
# vaquinha
func _q_vaca() -> void:
	var c := Color("f6f4ee"); _cap(Vector3(0, 0.03, 0), 0.215, 0.48, c, Vector3(0, 0, 90)); _ball(Vector3(0.14, 0.05, 0.13), Vector3(0.09, 0.08, 0.08), Color("2c2624")); _ball(Vector3(-0.17, 0.02, -0.12), Vector3(0.09, 0.1, 0.09), Color("2c2624")); _rabo(c, Color("2c2624"))
	_ball(Vector3(0, 0.02, 0.2), Vector3(0.12, 0.09, 0.07), Color("ffb0b8")); for x in [-0.05, 0.05]: _cap(Vector3(x, -0.01, 0.27), 0.018, 0.07, Color("ff8f9c"), Vector3(80, 0, 0))
func _t_vaca() -> void: _tronco(Color("f6f4ee"), Color("f6f4ee")); _malha_roupa(Color("f6f4ee"), Color("2c2624"), 9, 0.1); _lenco(); _ball(Vector3(0, 0.4, 0.29), Vector3(0.05, 0.055, 0.04), Color("ffcf3a"))
# abelha
func _q_abelha() -> void: _cap(Vector3(0, 0.02, 0), 0.215, 0.46, Color("ffcf2a"), Vector3(0, 0, 90)); _disc(Vector3(0, 0.1, 0), 0.262, 0.07, Color("22222a")); _cone(Vector3(0, 0.0, 0), 0.24, 0.21, 0.06, Color("22222a")); var m := CylinderMesh.new(); m.top_radius = 0.0; m.bottom_radius = 0.06; m.height = 0.24; m.radial_segments = 12; m.rings = 0; _add(m, Transform3D(Basis.from_euler(Vector3(-1.9, 0, 0)), Vector3(0, -0.02, -0.29)), Color("22222a"))
func _t_abelha() -> void: _tronco(Color("ffcf2a"), Color("ffcf2a")); _abelha(); _lenco()
func _b_abelha() -> void: _braco(Color("ffcf2a")); for y in [-0.08, -0.22]: _disc(Vector3(0, y, 0), 0.103, 0.06, Color("22222a"))
func _p_abelha() -> void: _coxa(Color("ffcf2a")); for y in [-0.1, -0.27]: _disc(Vector3(0, y, 0), 0.131, 0.08, Color("22222a"))
# onça
func _q_onca() -> void: _cap(Vector3(0, 0.03, 0), 0.215, 0.48, Color("f0ac3a"), Vector3(0, 0, 90)); _ball(Vector3(0, 0.03, 0.09), Vector3(0.14, 0.15, 0.14), Color("fff0d0")); _pintar(-0.06, 0.14, 0.23, 11, 0.032, Color("5a2f14")); _rabo(Color("f0ac3a"), Color("5a2f14"))
func _t_onca() -> void: _tronco(Color("f0ac3a"), Color("f0ac3a")); _malha_roupa(Color("f0ac3a"), Color("5a2f14"), 26, 0.04); _ball(Vector3(0, 0.22, 0.1), Vector3(0.17, 0.22, 0.19), Color("fff0d0")); _lenco()
# piloto da mochila a jato
func _t_piloto() -> void: _tronco(Color("d8dce8"), SUIT); _box(Vector3(0, 0.24, 0.225), Vector3(0.22, 0.2, 0.07), Color("3a3d4c")); for i in 3: _box(Vector3(-0.06 + i * 0.06, 0.27, 0.265), Vector3(0.035, 0.035, 0.02), [Color("ff4a5a"), Color("ffcf3a"), Color("40ff7a")][i], true)
func _b_piloto() -> void: _braco(Color("d8dce8")); _disc(Vector3(0, -0.12, 0), 0.105, 0.12, SUIT)
func _p_piloto() -> void: _coxa(Color("d8dce8")); _box(Vector3(0, -0.18, 0.1), Vector3(0.12, 0.2, 0.06), SUIT)
# tartaruga
func _q_tartaruga() -> void: _cap(Vector3(0, 0.02, 0), 0.21, 0.46, Color("7cc04e"), Vector3(0, 0, 90)); _disc(Vector3(0, 0.12, 0), 0.26, 0.06, Color("c9ad62")); _cap(Vector3(0, -0.06, -0.24), 0.05, 0.2, Color("7cc04e"), Vector3(60, 0, 0))
func _t_tartaruga() -> void: _tronco(Color("7cc04e"), Color("7cc04e")); _cap(Vector3(0, 0.25, 0.03), 0.245, 0.56, Color("e8d08a")); for y in [0.12, 0.25, 0.38]: _box(Vector3(0, y, 0.268), Vector3(0.26, 0.014, 0.02), Color("c9ad62")); _disc(Vector3(0, 0.555, 0), 0.165, 0.075, SUIT)

func _malha_roupa(c: Color, m: Color, n: int, r: float) -> void: # pele com manchas
	_cap(Vector3(0, 0.27, 0), 0.268, 0.63, c)
	for i in n: var a := i * 2.4; var y := 0.04 + fmod(i * 0.43, 1.0) * 0.44; _mancha(Vector3(cos(a) * 0.255, y, sin(a) * 0.255), Vector3(r, r * 0.85, r) * (0.8 + fmod(i * 0.37, 0.5)), m)
func _abelha() -> void:
	_cap(Vector3(0, 0.27, 0), 0.268, 0.63, Color("ffcf2a"))
	for y in [0.1, 0.25, 0.4]: _disc(Vector3(0, y, 0), 0.276, 0.07, Color("22222a"))
func _asas_abelha() -> void:
	for s in [-1, 1]: _elip(Vector3(s * 0.25, 0.48, -0.32), Vector3(0.24, 0.12, 0.02), Basis.from_euler(Vector3(0, s * 0.4, s * 0.5)), Color("d8f0ff")); _elip(Vector3(s * 0.2, 0.3, -0.31), Vector3(0.17, 0.09, 0.02), Basis.from_euler(Vector3(0, s * 0.4, -s * 0.3)), Color("d8f0ff"))
func _jato() -> void:
	for s in [-1, 1]: _cap(Vector3(s * 0.14, 0.32, -0.33), 0.12, 0.56, Color("d8dce8")); _ball(Vector3(s * 0.14, 0.6, -0.33), Vector3(0.1, 0.13, 0.1), Color("e0323f")); _disc(Vector3(s * 0.14, 0.03, -0.33), 0.09, 0.1, Color("3a3d4c")); _ball(Vector3(s * 0.14, -0.05, -0.33), Vector3(0.06, 0.1, 0.06), Color("ff9a2a")); _box(Vector3(s * 0.17, 0.33, 0.2), Vector3(0.05, 0.42, 0.1), Color("3a3d4c"))
	_box(Vector3(0, 0.3, 0.25), Vector3(0.12, 0.1, 0.04), Color("ffcf3a"))
func _poncho() -> void:
	for i in 6: _disc(Vector3(0, 0.5 - i * 0.075, 0), 0.24 + i * 0.045, 0.078, [Color("d8363a"), Color("ffb42a"), Color("2f9a6a"), Color("f6efe0"), Color("2f6fd0"), Color("d8363a")][i])
	_disc(Vector3(0, 0.555, 0), 0.17, 0.07, SUIT); _disc(Vector3(0, 0.275, 0), 0.4, 0.045, SUIT)
func _casco() -> void:
	_ball(Vector3(0, 0.27, -0.27), Vector3(0.36, 0.42, 0.2), Color("3f8a3a")); _elip(Vector3(0, 0.27, -0.24), Vector3(0.4, 0.46, 0.09), Basis(), Color("e8d08a"))
	for q in [[0, 0.27], [0.17, 0.42], [-0.17, 0.42], [0.17, 0.12], [-0.17, 0.12], [0, 0.54], [0, 0.0]]: _ball(Vector3(q[0], q[1], -0.43 + absf(q[0]) * 0.32 + absf(q[1] - 0.27) * 0.25), Vector3(0.085, 0.085, 0.05), Color("2a6428"))
