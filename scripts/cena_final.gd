extends Node3D
## Cenas: abertura (alarme e portas travando), saída (portas abrindo) e usina explodindo.

signal acabou

const PERS := preload("res://scenes/personagem.tscn")
const T := preload("res://scripts/tema.gd")
const LONGE := Vector3(0, 0, 400)
var _cam: Camera3D
var _folhas := []
var _gente := []
var _amb: Environment
var _luz: DirectionalLight3D
var _t := 0.0
var _tipo := ""
var _tela: ColorRect
var _ui: CanvasLayer
var _chao: MeshInstance3D
var _antes := []
var _travas := []
var _roda: Node3D
var _lamp := []
var _luzes := []
var _alarme := false
var _fora := false
var _treme := 0.0


## tipo: "abertura", "saida" ou "explosao".
func tocar(tipo: String, vivos: Array, mortos: Array, amb: Environment, ui: CanvasLayer) -> void:
	_tipo = tipo; _amb = amb; position = LONGE; _ui = ui
	var f: Node3D = load("res://moveis/fachada.scn").instantiate(); add_child(f)
	for s in [-1, 1]: var n: Node3D = load("res://moveis/folha_portao.scn").instantiate(); n.position = Vector3(s * (6.4 if tipo == "abertura" else 2.05), 0, 0.2); add_child(n); _folhas.append(n)
	_chao = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(260, 260); _chao.mesh = pm; var m := StandardMaterial3D.new(); m.albedo_color = Color("4a4038") if tipo == "explosao" else Color("6fae5a"); m.roughness = 1.0; _chao.material_override = m; _chao.position.y = -0.23; add_child(_chao)
	if tipo != "explosao": _dentro()
	_antes = [amb.background_mode, amb.sky, amb.ambient_light_color, amb.ambient_light_energy]
	amb.background_mode = Environment.BG_SKY; var sk := Sky.new(); var pr := ProceduralSkyMaterial.new(); sk.sky_material = pr; amb.sky = sk
	if tipo != "explosao": pr.sky_top_color = Color("3a86e0"); pr.sky_horizon_color = Color("ffd9a0"); pr.ground_horizon_color = Color("ffd9a0"); pr.ground_bottom_color = Color("6fae5a")
	else: pr.sky_top_color = Color("160a20"); pr.sky_horizon_color = Color("7a2418"); pr.ground_horizon_color = Color("7a2418"); pr.ground_bottom_color = Color("1a1010")
	amb.ambient_light_color = Color("ff9a70") if tipo == "explosao" else Color("fff2e0"); amb.ambient_light_energy = 0.45 if tipo == "explosao" else 0.6
	_luz = DirectionalLight3D.new(); _luz.rotation_degrees = Vector3(-38, 25, 0); _luz.light_color = Color("ff8050") if tipo == "explosao" else Color("ffe6b8"); _luz.light_energy = 0.6 if tipo == "explosao" else 1.3; _luz.shadow_enabled = Config.dados.video.sombras or tipo != "explosao"; _luz.directional_shadow_max_distance = 60; add_child(_luz)
	_cam = Camera3D.new(); _cam.fov = 55; _cam.far = 400; add_child(_cam); _cam.current = true
	_tela = ColorRect.new(); _tela.color = Color(0, 0, 0, 1); _tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _tela.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(_tela); create_tween().tween_property(_tela, "color:a", 0.0, 0.8)
	if tipo == "abertura": await _abertura(vivos)
	elif tipo == "saida": await _saida(vivos, mortos)
	else: await _explosao()
	acabou.emit()

## Devolve o ambiente da partida (depois da abertura o jogo continua).
func desfazer() -> void:
	_amb.background_mode = _antes[0]; _amb.sky = _antes[1]; _amb.ambient_light_color = _antes[2]; _amb.ambient_light_energy = _antes[3]
	_tela.queue_free(); queue_free()

# ================= saguão por dentro =================
func _peca(nome: String, p: Vector3, ry := 0.0) -> Node3D: var n: Node3D = load("res://moveis/%s.scn" % nome).instantiate(); n.position = p; n.rotation.y = ry; add_child(n); return n
func _dentro() -> void:
	_peca("saguao", Vector3.ZERO)
	for q in [["palete_caixas", -11, -6, 0.2], ["porta_palete_misto", -13, -14, PI / 2], ["barril_azul", 11.5, -5, 0], ["barril_vermelho", 12.6, -6, 0], ["bancada_painel", 13.2, -11, -PI / 2], ["empilhadeira", 10.0, -18, 2.4], ["caixa_grande", -10.5, -9.5, 0.4], ["cone", -7.6, -3.4, 0], ["cone", 7.6, -3.4, 0]]: _peca(q[0], Vector3(q[1], 0, q[2]), q[3])
	for i in 3:
		for s in [-1, 1]: var t := _peca("trava", Vector3(s * (7.6 if _tipo == "abertura" else 2.4), 1.5 + i * 2.1, -1.95)); _travas.append(t)
	_roda = _peca("roda_trava", Vector3(0, 3.6, -2.35)); _roda.visible = _tipo != "abertura"
	for i in 3:
		var l := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.26; sm.height = 0.52; l.mesh = sm; l.material_override = StandardMaterial3D.new(); l.position = Vector3(-1.4 + i * 1.4, 7.85, -1.8); add_child(l); _lamp.append(l); _pintar(i, Color("2dff6a") if _tipo == "abertura" else Color("ff2a1a"))
	for q in [Vector3(-6, 8, -7), Vector3(6, 8, -14)]: var o := OmniLight3D.new(); o.position = q; o.omni_range = 22; o.light_energy = 1.7; o.light_color = Color("e8f2ff"); add_child(o); _luzes.append(o)

func _pintar(i: int, c: Color) -> void: var m: StandardMaterial3D = _lamp[i].material_override; m.albedo_color = c; m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = 1.4

func _pessoa(d: Dictionary, pos: Vector3, anjo: bool) -> Node3D:
	var b: Node3D = PERS.instantiate(); add_child(b); b.position = pos; b.aplicar(d); b.fantasma(anjo); return b

func _s(t: float) -> void: await get_tree().create_timer(t).timeout

func _faisca(p: Vector3) -> void:
	var c := CPUParticles3D.new(); c.position = p; c.amount = 26; c.lifetime = 0.7; c.one_shot = true; c.explosiveness = 1.0; c.spread = 70; c.direction = Vector3(0, 0.3, -1); c.initial_velocity_min = 3; c.initial_velocity_max = 8; var b := BoxMesh.new(); b.size = Vector3(0.05, 0.05, 0.16); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color("ffd23a"); b.material = m; c.mesh = b; add_child(c); c.emitting = true

func _letreiro(txt: String, tam: int, cor: Color) -> Label:
	var l: Label = T.rotulo(txt, tam, cor, true); l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.add_theme_constant_override("outline_size", 22); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85)); _tela.add_sibling(l); return l

# ================= abertura: dia normal, alarme, portas travando =================
func _abertura(gente: Array) -> void:
	for i in gente.size():
		var a := Vector3(randf_range(-7.5, 7.5), 0, randf_range(-14.0, -5.0)); _gente.append({"n": _pessoa(gente[i], a, false), "alvo": a, "espera": randf() * 0.8, "susto": randf() * 0.35, "anjo": false})
	await _s(3.4)
	_alarme = true; Som.laco("alarme_laco", true, -8.0); Som.tocar("sabotagem"); _amb.ambient_light_energy = 0.3
	await _s(0.9)
	for k in 2: create_tween().tween_property(_folhas[k], "position:x", (-1 if k == 0 else 1) * 2.05, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Som.tocar("porta", 4.0, 0.6); await _s(0.75); Som.tocar("impacto", 6.0, 0.4); _treme = 0.5; _roda.visible = true
	for y in 5: _faisca(Vector3(0, 0.8 + y * 1.4, -0.4))
	for i in 3:
		await _s(0.28)
		for s in 2: create_tween().tween_property(_travas[i * 2 + s], "position:x", (-1 if s == 0 else 1) * 2.4, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		await _s(0.22); Som.tocar("impacto", 4.0, 0.6 + i * 0.1); _treme = 0.25; _faisca(Vector3(0, 1.8 + i * 2.1, -2.3)); _pintar(i, Color("ff2a1a"))
	create_tween().tween_property(_roda, "rotation:z", TAU, 0.8); Som.tocar("porta", 0.0, 1.3)
	_letreiro("A USINA FOI TRANCADA!", 76, Color("ff4a3a"))
	await _s(2.0); create_tween().tween_property(_tela, "color:a", 1.0, 0.7); await _s(0.8); Som.laco("alarme_laco", false)
	for c in _ui.get_children(): if c is Label and c.text == "A USINA FOI TRANCADA!": c.queue_free()

# ================= saída: travas abrindo, porta abrindo, todos fora =================
func _saida(vivos: Array, mortos: Array) -> void:
	for i in vivos.size(): _gente.append({"n": _pessoa(vivos[i], Vector3((i % 4 - 1.5) * 1.7, 0, -6.2 - (i / 4) * 1.7), false), "v": 5.6 + randf() * 1.0, "x": (i % 4 - 1.5) * 2.4 + randf_range(-0.4, 0.4), "fim": 13.5 - (i / 4) * 2.2, "anjo": false})
	for i in mortos.size(): _gente.append({"n": _pessoa(mortos[i], Vector3((i - mortos.size() * 0.5 + 0.5) * 1.6, 3.4, -8.0), true), "v": 4.8, "x": (i - mortos.size() * 0.5 + 0.5) * 2.6, "fim": 9.0, "anjo": true})
	await _s(1.3); create_tween().tween_property(_roda, "rotation:z", -TAU * 1.5, 1.0).set_trans(Tween.TRANS_QUAD); Som.tocar("porta", 0.0, 1.3); await _s(1.0); _roda.visible = false
	for i in 3:
		for s in 2: create_tween().tween_property(_travas[i * 2 + s], "position:x", (-1 if s == 0 else 1) * 7.6, 0.4).set_trans(Tween.TRANS_QUAD)
		Som.tocar("impacto", 3.0, 0.7 + i * 0.15); Som.tocar("carregada", -6.0, 0.9 + i * 0.15); _pintar(i, Color("2dff6a")); _treme = 0.18; _faisca(Vector3(0, 1.8 + i * 2.1, -2.3)); await _s(0.65)
	Som.tocar("porta", 4.0, 0.6)
	for k in 2: create_tween().tween_property(_folhas[k], "position:x", (-1 if k == 0 else 1) * 6.4, 2.2).set_trans(Tween.TRANS_QUAD)
	await _s(1.3); Som.tocar("vitoria")
	for g in _gente: g.vai = true
	await _s(1.0); _tela.color = Color(1, 0.98, 0.9, 0.0); var tw := create_tween(); tw.tween_property(_tela, "color:a", 1.0, 0.35); tw.tween_callback(func(): _fora = true; _t = 0.0; _luz.light_energy = 0.75; _amb.ambient_light_energy = 0.42); tw.tween_property(_tela, "color:a", 0.0, 0.7)
	await _s(3.6)
	await _s(1.6); create_tween().tween_property(_tela, "color", Color(0, 0, 0, 0.35), 0.6); await _s(0.6)

func _explosao() -> void:
	Som.laco("alarme_laco", true, -10.0)
	for i in 5: get_tree().create_timer(0.7 + i * 0.45).timeout.connect(_estouro.bind(Vector3(randf_range(-18, 18), randf_range(2, 14), randf_range(-3, 1.5)), 1.3 + i * 0.25))
	await get_tree().create_timer(3.4).timeout
	Som.laco("alarme_laco", false); _tela.color = Color(1, 0.95, 0.85, 1.0)
	for i in 9: _estouro(Vector3(randf_range(-20, 20), randf_range(1, 14), randf_range(-4, 2)), 3.2)
	for k in 2: create_tween().tween_property(_folhas[k], "position", Vector3((-1 if k == 0 else 1) * 9, 3, 22), 1.0); create_tween().tween_property(_folhas[k], "rotation", Vector3(5, 2, 3), 1.0)
	create_tween().tween_property(_tela, "color:a", 0.0, 1.4); Som.tocar("derrota")
	await get_tree().create_timer(3.8).timeout
	create_tween().tween_property(_tela, "color", Color(0, 0, 0, 0.75), 0.8); await get_tree().create_timer(0.9).timeout


func _estouro(p: Vector3, t: float) -> void:
	Som.tocar("impacto", 6.0, 0.45); Som.tocar("morte", 0.0, 0.5); var l := OmniLight3D.new(); l.light_color = Color("ff9a3a"); l.omni_range = 22; l.light_energy = 9; l.position = p + Vector3(0, 0, 4); add_child(l); create_tween().tween_property(l, "light_energy", 0.0, 1.3)
	for q in [[Color(1.0, 0.75, 0.25, 0.95), Color(0.9, 0.2, 0.05, 0.0), 30, 7.0, 1.1], [Color(0.25, 0.22, 0.22, 0.8), Color(0.1, 0.1, 0.1, 0.0), 26, 4.0, 2.8]]:
		var c := CPUParticles3D.new(); c.position = p; c.amount = q[2]; c.lifetime = q[4]; c.one_shot = true; c.explosiveness = 0.92; c.spread = 180; c.direction = Vector3.UP; c.initial_velocity_min = q[3] * 0.3; c.initial_velocity_max = q[3]; c.gravity = Vector3(0, 1.5, 0); c.scale_amount_min = t * 0.6; c.scale_amount_max = t * 1.4
		var sm := SphereMesh.new(); sm.radius = 0.6; sm.height = 1.2; sm.radial_segments = 10; sm.rings = 5; var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.material = m; c.mesh = sm; var g := Gradient.new(); g.set_color(0, q[0]); g.set_color(1, q[1]); c.color_ramp = g; add_child(c); c.emitting = true


func _process(d: float) -> void:
	if _cam == null: return
	_t += d; _treme = maxf(_treme - d, 0.0); var tr := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _treme * 0.5
	if _tipo == "abertura":
		_cam.position = Vector3(lerpf(-4.5, 2.0, smoothstep(0.0, 9.0, _t)), 3.6, lerpf(-22.5, -17.5, smoothstep(0.0, 8.0, _t))) + tr; _cam.look_at(to_global(Vector3(0, 2.9, 0)))
		if _alarme:
			for l in _luzes: l.light_color = Color("ff3020"); l.light_energy = 1.2 + 2.2 * maxf(sin(_t * 7.0), 0.0)
		for g in _gente: _trabalhar(g, d)
	elif _tipo == "saida":
		if not _fora: _cam.position = Vector3(lerpf(3.5, 0.5, smoothstep(0.0, 6.0, _t)), 3.4, lerpf(-19.0, -15.5, smoothstep(0.0, 6.0, _t))) + tr; _cam.look_at(to_global(Vector3(0, 3.6, 0)))
		else: var k := smoothstep(0.0, 6.0, _t); _cam.position = Vector3(lerpf(3.0, -3.5, k), lerpf(2.2, 3.2, k), lerpf(20.0, 28.0, k)); _cam.look_at(to_global(Vector3(0, 2.8, 2.0)))
		for g in _gente:
			var n: Node3D = g.n
			if g.has("vai") and n.position.z < g.fim:
				n.position.z += g.v * d; n.tocar("run", 0.85)
				if n.position.z > 1.0: n.position.x = lerpf(n.position.x, g.x, d * 0.9)
			else:
				n.tocar("idle")
				if g.has("vai") and not g.anjo: n.position.y = absf(sin(_t * 6.5 + g.x)) * 0.5
			if g.anjo: n.position.y = 3.3 + sin(_t * 2.2 + g.x) * 0.3
	else:
		tr = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * (0.05 + minf(_t, 3.4) * 0.05 if _t < 4.5 else 0.12 * maxf(0.0, 6.0 - _t)); _cam.position = Vector3(5.0, 3.4, 34.0 + _t * 0.8) + tr; _cam.look_at(to_global(Vector3(0, 7.5, 0)))

## Antes do alarme cada um anda pelo saguão; depois todos param assustados olhando o portão.
func _trabalhar(g: Dictionary, d: float) -> void:
	var n: Node3D = g.n
	if _alarme:
		g.susto -= d
		if g.susto > 0.0: return
		var alvo := atan2(-n.position.x, -n.position.z); n.rotation.y = lerp_angle(n.rotation.y, alvo, 1.0 - exp(-10.0 * d))
		if n.position.z < -7.0 and _t < 7.0: n.position += Vector3(sin(n.rotation.y), 0, cos(n.rotation.y)) * d * 4.6; n.tocar("run")
		else: n.tocar("idle"); n.position.y = maxf(0.0, sin(minf(-g.susto * 7.0, PI))) * 0.35
		return
	var dir: Vector3 = g.alvo - n.position
	if dir.length() < 0.25:
		g.espera -= d; n.tocar("idle")
		if g.espera <= 0.0: g.espera = randf_range(0.4, 1.4); g.alvo = Vector3(randf_range(-8, 8), 0, randf_range(-15.0, -4.5))
	else: n.position += dir.normalized() * d * 1.9; n.rotation.y = lerp_angle(n.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-8.0 * d)); n.tocar("walk")
