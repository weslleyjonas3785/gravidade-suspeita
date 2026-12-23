extends Node3D
## Arma de gravidade. O dono mira e puxa; quem move o objeto é o anfitrião (objetos.gd).
## A carga seca enquanto o raio está ligado; ao zerar, solta o objeto e recarrega.

## Segundos de uso com a barra cheia.
@export var tempo_de_uso := 9.0
## Segundos para encher a barra vazia.
@export var tempo_de_recarga := 5.0
@export var alcance := 16.0
## Velocidade do arremesso (m/s) e quanto da carga ele gasta.
@export var forca_arremesso := 15.0
@export var custo_arremesso := 0.2

const COR := Color(0.2, 0.75, 1.0)

var carga := 1.0            # 0 a 1
var recarregando := false   # zerou: só volta a funcionar quando encher
var ativa := false
var sem_energia := false    # sabotada
var mirando_objeto := false
var ponto := Vector3.ZERO
var dono: CharacterBody3D
var objetos: Node           # preenchido pela partida; sem ele a arma fica guardada

var _alvo: Node3D
var _distancia := 5.0
var _pedido := 0
var _raios: Array[MeshInstance3D] = []
var _luz_alvo: OmniLight3D
var _fx: AudioStreamPlayer3D
var _laco: AudioStreamPlayer3D
var _t := 0.0

@onready var _cano: Marker3D = $Cano
@onready var _luz: OmniLight3D = $Cano/Luz
@onready var _nucleo: Node3D = $Nucleo


func _ready() -> void:
	for i in 3:
		var c := CylinderMesh.new()
		c.top_radius = [0.05, 0.022, 0.022][i]
		c.bottom_radius = c.top_radius
		c.height = 1.0
		c.radial_segments = 8
		c.rings = 40
		c.cap_top = false
		c.cap_bottom = false
		# UV.y de 0 a 1 ao longo do raio
		var arr := c.get_mesh_arrays()
		for k in arr[Mesh.ARRAY_VERTEX].size():
			arr[Mesh.ARRAY_TEX_UV][k] = Vector2(0, arr[Mesh.ARRAY_VERTEX][k].y + 0.5)
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var m := ShaderMaterial.new()
		m.shader = preload("res://materials/raio.gdshader")
		m.set_shader_parameter("amp", [0.03, 0.15, 0.15][i])
		m.set_shader_parameter("phase", [0.0, 0.0, PI][i])
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.material_override = m
		mi.top_level = true
		mi.visible = false
		mi.extra_cull_margin = 2.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_raios.append(mi)
	_luz_alvo = OmniLight3D.new(); _luz_alvo.top_level = true; _luz_alvo.light_color = COR; _luz_alvo.light_energy = 2.0; _luz_alvo.omni_range = 4.5; _luz_alvo.visible = false; add_child(_luz_alvo)
	_fx = _som(null, 0.0); _laco = _som(Som.fluxo("feixe_laco"), -6.0)


func _som(s: AudioStream, db: float) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new(); a.stream = s; a.volume_db = db; a.unit_size = 9.0; a.max_distance = 40.0; a.bus = "Efeitos"; add_child(a); return a


## Liga ou desliga o raio (som e visual). Usado também para os outros jogadores.
func ligar(l: bool) -> void:
	if l == ativa: return
	ativa = l; _fx.stream = Som.fluxo("feixe_inicio" if l else "feixe_fim"); _fx.play()
	if l: _laco.play()
	else: _laco.stop()


## Chamado a cada passo da física só pelo dono local.
func controlar(delta: float, pode: bool) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or objetos == null: return
	pode = pode and not sem_energia
	var achado := _mirar(cam) if pode else null
	mirando_objeto = achado != null or _alvo != null
	if _alvo and not _alvo.seguro_por_mim: _alvo = null
	if pode and not recarregando and carga > 0.0 and Input.is_action_pressed("arma"):
		if not ativa and not Input.is_action_just_pressed("arma"): return _recarregar(delta)
		ligar(true)
		carga = maxf(carga - delta / tempo_de_uso, 0.0)
		if _alvo == null and achado and Time.get_ticks_msec() > _pedido: _pedido = Time.get_ticks_msec() + 300; _pegar(achado, cam)
		if _alvo:
			_puxar(cam, delta)
			if Input.is_action_just_pressed("arremessar"): _arremessar(cam)
		if carga <= 0.0: recarregando = true; _parar()
	else:
		if ativa: _parar()
		_recarregar(delta)


func _recarregar(delta: float) -> void:
	if carga >= 1.0: return
	carga = minf(carga + delta / tempo_de_recarga, 1.0)
	if carga >= 1.0:
		if recarregando: _fx.stream = Som.fluxo("carregada"); _fx.play()
		recarregando = false


func _parar(impulso := Vector3.ZERO) -> void:
	ligar(false)
	if _alvo: _alvo.seguro_por_mim = false; _alvo = null
	objetos.pedir_soltar(impulso)


func _arremessar(cam: Camera3D) -> void:
	carga = maxf(carga - custo_arremesso, 0.0); Som.tocar_em(self, global_position, "feixe_inicio", 2.0, 40.0, 0.7)
	_parar((-cam.global_basis.z + Vector3.UP * 0.12).normalized() * forca_arremesso * clampf(1.2 - _alvo.mass * 0.006, 0.5, 1.1))
	if carga <= 0.0: recarregando = true


## Procura o que está sob a mira, a partir da altura do jogador (ignora o que está entre ele e a câmera).
func _mirar(cam: Camera3D) -> Node3D:
	var dir := -cam.global_basis.z; var olho := dono.global_position + Vector3.UP * 1.5
	var ini := cam.global_position + dir * maxf((olho - cam.global_position).dot(dir), 0.0)
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ini, ini + dir * alcance, 3, [dono.get_rid()]))
	if _alvo == null: ponto = h.position if h else ini + dir * alcance
	return h.collider if h and h.collider is RigidBody3D and h.collider.has_method("em_cima") else null


func _pegar(o: Node3D, cam: Camera3D) -> void:
	if o.em_cima(dono.global_position): return
	_alvo = o; o.seguro_por_mim = true; _distancia = clampf((o.centro() - cam.global_position).dot(-cam.global_basis.z), 0.0, 40.0); objetos.pedir_pegar(o.indice)


func _puxar(cam: Camera3D, delta: float) -> void:
	if _alvo.centro().distance_to(dono.global_position) > alcance + 5.0: _parar(); return
	var dir := -cam.global_basis.z; var meta := cam.global_position + dir * _distancia; var frente := Vector3(dir.x, 0, dir.z).normalized()
	var perto := maxf(_alvo.tamanho.x, _alvo.tamanho.z) * 0.5 + 1.5; var av := (meta - dono.global_position).dot(frente)
	if av < perto: meta += frente * (perto - av)
	ponto = _alvo.centro(); _t += delta
	if _t > 0.045: _t = 0.0; objetos.pedir_mover(meta)


func _process(delta: float) -> void:
	_nucleo.scale.z = maxf(carga, 0.02)
	_nucleo.visible = not recarregando or fmod(Time.get_ticks_msec() * 0.004, 1.0) < 0.6
	_luz.light_energy = lerpf(_luz.light_energy, 3.0 if ativa else 0.5 * carga, 1.0 - exp(-12.0 * delta))
	_luz_alvo.visible = ativa
	for r in _raios:
		r.visible = ativa and is_visible_in_tree()
	if not ativa:
		return
	_laco.pitch_scale = 0.85 + 0.3 * carga
	_luz_alvo.global_position = ponto + Vector3.UP * 0.4
	var a := _cano.global_position
	var d := ponto - a
	var l := maxf(d.length(), 0.1)
	var y := d / l
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD).normalized()
	for r in _raios:
		r.global_transform = Transform3D(Basis(x, y * l, x.cross(y)), a + d * 0.5)
		r.material_override.set_shader_parameter("len", l)
