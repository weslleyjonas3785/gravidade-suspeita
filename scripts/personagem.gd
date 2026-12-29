extends Node3D
## Aparência e animação do personagem. Usado no jogador, no menu e nos corpos.

const MAT := preload("res://materials/personagem.tres")

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var _model: Node3D = $Model
@onready var _hips: Node3D = $Model/Hips
@onready var _torso: Node3D = $Model/Hips/Torso
@onready var _head: Node3D = $Model/Hips/Torso/Head
@onready var _arm_l: Node3D = $Model/Hips/Torso/ArmL
@onready var _arm_r: Node3D = $Model/Hips/Torso/ArmR
@onready var _fore_l: Node3D = $Model/Hips/Torso/ArmL/ForearmL
@onready var mao: Node3D = $Model/Hips/Torso/ArmR/ForearmR
@onready var _leg_l: Node3D = $Model/Hips/LegL
@onready var _leg_r: Node3D = $Model/Hips/LegR
@onready var _shin_l: Node3D = $Model/Hips/LegL/ShinL
@onready var _shin_r: Node3D = $Model/Hips/LegR/ShinR

var mat: ShaderMaterial
# estado, definido por quem usa
var armado := false
var mirando := false
var altura_mira := 0.0
var sentado := false
var caido := false
var choque := false
var no_ar := false
var pendurado := false     # agarrado na beira de um móvel no ar
var eletrocutado := false  # morto na cadeira: cabeça baixa
var _cab := 0.0
var _pend := 0.0
var dormindo := false      # parado de vez (corpo)
var _aim := 0.0
var _queda := 0.0
var _sent := 0.0
var _estrelas: Node3D


func _ready() -> void:
	mat = MAT.duplicate()
	for m in find_children("*", "MeshInstance3D", true, false): _tingir(m)
	anim.play("idle")


func _tingir(m: MeshInstance3D) -> void:
	if m.mesh == null: return
	for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, mat if m.mesh.surface_get_material(i) == MAT else null)

## Peitoral troca tronco, braços, mãos e costas; pernas troca quadril, pernas e sapatos.
var _roupa := -1
var _pernas := -1
func _vestir(r: int, pr: int) -> void:
	if r != _roupa: _roupa = r; _pecas(r, [[_torso, 1], [_arm_l, 2], [_arm_r, 2], [_fore_l, 3], [mao, 3], [_torso.get_node("Costas"), 6]])
	if pr != _pernas: _pernas = pr; _pecas(pr, [[_hips, 0], [_leg_l, 4], [_leg_r, 4], [_shin_l, 5], [_shin_r, 5]])
func _pecas(r: int, partes: Array) -> void:
	var l: MeshLibrary = load("res://meshes/roupa_%d.res" % r)
	for x in partes:
		x[0].mesh = l.get_item_mesh(x[1]) if x[1] in l.get_item_list() else null; _tingir(x[0])

func aplicar(d: Dictionary) -> void:
	mat.set_shader_parameter("cor", Config.CORES[d.cor])
	for i in Config.CHAPEUS.size() - 1: _head.get_node("Chapeu%d" % (i + 1)).visible = i + 1 == d.chapeu
	_head.get_node("OlhosX").position = Vector3(0, 0.07, 0.05) if d.chapeu >= 9 else Vector3.ZERO
	_vestir(d.roupa, d.get("pernas", d.roupa))


## Morto vira anjinho: asas, auréola e corpo clarinho.
var anjo := false
var danca := false:           # festa surpresa
	set(v):
		if danca and not v: $Model.rotation.z = 0.0; $Model.position.y = 0.0
		danca = v
func fantasma(f: bool) -> void:
	if eletrocutado: eletrocutado = false; _cab = 0.0; _head.rotation = Vector3.ZERO; _torso.rotation = Vector3.ZERO
	anjo = f; mat.set_shader_parameter("fantasma", 1.0 if f else 0.0); _head.get_node("Aureola").visible = f; _torso.get_node("AsaL").visible = f; _torso.get_node("AsaR").visible = f
	_torso.get_node("Costas").visible = not f # nada nas costas: ali vão as asas

## Pendrive gigante na mão esquerda, com luzinha piscando.
var _pen: Node3D
func pendrive(on: bool) -> void:
	if _pen: _pen.queue_free(); _pen = null
	if not on: return
	_pen = Node3D.new(); _fore_l.add_child(_pen); _pen.position = Vector3(0.05, -0.5, 0.1); _pen.rotation = Vector3(0.25, 0, 0); _pen.scale = Vector3.ONE * 1.8
	for q in [[Vector3(0, 0, 0), Vector3(0.17, 0.3, 0.1), Color("ff3d7f"), 0.0], [Vector3(0, -0.2, 0), Vector3(0.11, 0.12, 0.06), Color("d5dae6"), 0.0], [Vector3(0, 0.06, 0.055), Vector3(0.07, 0.07, 0.02), Color("40ff7a"), 2.0]]:
		var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = q[1]; m.mesh = b; m.position = q[0]; var c := StandardMaterial3D.new(); c.albedo_color = q[2]; c.roughness = 0.4; c.emission_enabled = q[3] > 0.0; c.emission = q[2]; c.emission_energy_multiplier = q[3]; m.material_override = c; _pen.add_child(m)

func fone(l: bool) -> void:
	var n: Node3D = _head.get_node("Fone")
	if n.visible != l: n.visible = l

func olhos_x(x: bool) -> void:
	_head.get_node("OlhosX").visible = x; _head.get_node("Olhos").visible = not x

func tocar(nome: String, ritmo := 1.0) -> void:
	if eletrocutado: return
	anim.speed_scale = ritmo
	if anim.current_animation != nome: anim.play(nome, 0.15)

## Deixa o corpo deitado, sem animação.
func deitar_morto() -> void:
	olhos_x(true); anim.stop(); dormindo = true; caido = true; _queda = 1.0; _ajustar(0.0)


func _process(delta: float) -> void:
	_ajustar(delta)


func _ajustar(delta: float) -> void:
	var k := 1.0 - exp(-10.0 * delta)
	_queda = lerpf(_queda, 1.0 if caido else 0.0, k); _sent = lerpf(_sent, 1.0 if sentado else 0.0, k); _aim = lerpf(_aim, 1.0 if mirando else 0.0, 1.0 - exp(-14.0 * delta))
	mat.set_shader_parameter("choque", 1.0 if choque else 0.0)
	_model.position.x = 0.0; _model.rotation.x = -_queda * PI / 2; _model.position.y = _queda * 0.32; _model.position.z = _queda * 0.8
	if armado and not dormindo and _queda < 0.5:
		var lean := _torso.rotation.x
		_arm_r.rotation = Vector3(lerpf(deg_to_rad(-22.0), -PI / 2 - altura_mira - lean, _aim), lerpf(0.0, 0.08, _aim), deg_to_rad(-6.0) * (1.0 - _aim)); mao.rotation = Vector3(lerpf(deg_to_rad(-62.0), 0.0, _aim), 0, 0)
		if _aim > 0.02:
			_arm_l.rotation = _arm_l.rotation.lerp(Vector3(-PI / 2 - altura_mira - lean + 0.3, -0.62, 0), _aim); _fore_l.rotation = _fore_l.rotation.lerp(Vector3(-0.25, 0, 0), _aim)
	if no_ar and not sentado and not caido:
		_leg_l.rotation = Vector3(-0.7, 0, 0); _leg_r.rotation = Vector3(0.25, 0, 0); _shin_l.rotation = Vector3(1.1, 0, 0); _shin_r.rotation = Vector3(0.7, 0, 0)
	if _sent > 0.02:
		_hips.position.y = lerpf(_hips.position.y, 0.66, _sent)
		for l in [_leg_l, _leg_r]: l.rotation = l.rotation.lerp(Vector3(-PI / 2, 0, 0), _sent)
		for l in [_shin_l, _shin_r]: l.rotation = l.rotation.lerp(Vector3(PI / 2, 0, 0), _sent)
		_arm_l.rotation = _arm_l.rotation.lerp(Vector3(-0.55, 0, 0.12), _sent); _arm_r.rotation = _arm_r.rotation.lerp(Vector3(-0.55, 0, -0.12), _sent)
		_fore_l.rotation = _fore_l.rotation.lerp(Vector3(-0.95, 0, 0), _sent); mao.rotation = mao.rotation.lerp(Vector3(-0.95, 0, 0), _sent)
	_pend = lerpf(_pend, 1.0 if pendurado else 0.0, 1.0 - exp(-16.0 * delta))
	if _pend > 0.02:
		var b := sin(Time.get_ticks_msec() * 0.006) * 0.22
		_arm_l.rotation = _arm_l.rotation.lerp(Vector3(-2.95, 0, 0.1), _pend); _arm_r.rotation = _arm_r.rotation.lerp(Vector3(-2.95, 0, -0.1), _pend); _fore_l.rotation = _fore_l.rotation.lerp(Vector3.ZERO, _pend); mao.rotation = mao.rotation.lerp(Vector3.ZERO, _pend)
		_leg_l.rotation = _leg_l.rotation.lerp(Vector3(b, 0, 0.05), _pend); _leg_r.rotation = _leg_r.rotation.lerp(Vector3(-b, 0, -0.05), _pend); _shin_l.rotation = _shin_l.rotation.lerp(Vector3(0.35 + b, 0, 0), _pend); _shin_r.rotation = _shin_r.rotation.lerp(Vector3(0.35 - b, 0, 0), _pend)
	if eletrocutado: # a cabeça cai para a frente, os braços ficam moles
		_cab = lerpf(_cab, 1.0, 1.0 - exp(-4.0 * delta)); _head.rotation = Vector3(0.95, 0.12, 0.12) * _cab; _torso.rotation = Vector3(0.24 * _cab, 0, 0)
	if danca and not sentado and not caido:
		var b := Time.get_ticks_msec() * 0.009; $Model.rotation.z = sin(b) * 0.16; $Model.position.y = absf(sin(b)) * 0.13; _arm_l.rotation = Vector3(-2.6 + sin(b * 2) * 0.4, 0, 0.3); _arm_r.rotation = Vector3(-2.6 - sin(b * 2) * 0.4, 0, -0.3)
	if anjo:
		var b := sin(Time.get_ticks_msec() * 0.009) * 0.55; _torso.get_node("AsaL").rotation = Vector3(0, b - 0.25, 0.15); _torso.get_node("AsaR").rotation = Vector3(0, -b + 0.25, -0.15); _leg_l.rotation = Vector3(0.25, 0, 0.05); _leg_r.rotation = Vector3(0.4, 0, -0.05); _shin_l.rotation = Vector3(0.5, 0, 0); _shin_r.rotation = Vector3(0.6, 0, 0)
	if dormindo:
		_arm_l.rotation = Vector3(-0.2, 0, 1.2); _arm_r.rotation = Vector3(0.1, 0, -0.8); _leg_l.rotation = Vector3(-0.1, 0, 0.25); _leg_r.rotation = Vector3(-0.35, 0, -0.2); _shin_r.rotation = Vector3(0.6, 0, 0)
	if choque:
		var t := func(a: float) -> float: return randf_range(-a, a)
		_model.position += Vector3(t.call(0.05), t.call(0.03), t.call(0.05)); _head.rotation = Vector3(t.call(0.35), t.call(0.4), t.call(0.35)); _arm_l.rotation += Vector3(t.call(0.35), 0, t.call(0.3)); _arm_r.rotation += Vector3(t.call(0.35), 0, t.call(0.3)); _shin_l.rotation.x += t.call(0.3); _shin_r.rotation.x += t.call(0.3)
	elif sentado and dormindo: pass
	if _estrelas:
		_estrelas.rotation.y += delta * 4.0
		_estrelas.global_position = _head.global_position + Vector3.UP * 0.55


## Estrelas girando em volta da cabeça (tonto).
func tonto(t: bool) -> void:
	if t == (_estrelas != null): return
	if not t: _estrelas.queue_free(); _estrelas = null; return
	_estrelas = Node3D.new(); _estrelas.top_level = true; add_child(_estrelas)
	for i in 5:
		var l := Label3D.new(); l.text = "★"; l.font_size = 96; l.pixel_size = 0.0032; l.modulate = Color("ffe14a"); l.outline_modulate = Color("a85a00"); l.outline_size = 14; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = Vector3(cos(TAU * i / 5) * 0.5, sin(i * 2.4) * 0.07, sin(TAU * i / 5) * 0.5); _estrelas.add_child(l)


## Eletrocutado e morto na cadeira: cabeça caída, olhos em X.
func morrer_sentado() -> void:
	choque = false; olhos_x(true); anim.stop(); _cab = 0.0; eletrocutado = true
