extends CharacterBody3D
## Um jogador (local, remoto ou bot). Cada um manda na própria posição; o anfitrião manda no resto.

const ACEL := 40.0
const GRAV := 20.0
const PULO := 6.9

var id := 0
var bot := false
var info := {}
var local := false
var vivo := true
var atordoado := false
var no_duto := -1
var assento := -1
var parado := true              # travado (contagem, reunião, menus)
var protegido_ate := 0
var fator_vel := 1.0
var fator_grav := 1.0
var invertido := false           # comandos trocados pelo sabotador
var escorrega := false           # chão de gosma
var carona_ate := 0              # foi levantado por outra pessoa até este momento
var camera: Camera3D
var direcao_bot := Vector3.ZERO  # usada pelos bots
var pular_bot := false
var correr_bot := false
var olhar_bot = null             # ponto para onde o bot aponta a arma

@onready var boneco: Node3D = $Personagem
@onready var arma: Node3D = $Arma
@onready var _passos: AudioStreamPlayer3D = $Passos

var _ant := Vector3.ZERO
var _cur := Vector3.ZERO
var _rede_pos := Vector3.ZERO
var _rede_yaw := 0.0
var _rede_vel := Vector3.ZERO
var _t := 0.0
var _pe := -1
var _apoio: Node3D
var _apoio_t := Transform3D.IDENTITY
var _chao_remoto := true
var _nome: Label3D


func configurar(i: int, d: Dictionary) -> void:
	id = i; info = d; bot = d.get("bot", false); name = "J%d" % i
	local = i == Rede.meu_id()
	set_multiplayer_authority(1 if bot else i)


func _ready() -> void:
	collision_layer = 8; collision_mask = 3; platform_floor_layers = 0; floor_max_angle = deg_to_rad(50.0); floor_snap_length = 0.25; safe_margin = 0.02
	boneco.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	arma.dono = self; arma.reparent(boneco.mao, false); arma.position = Vector3(0, -0.29, 0.02); arma.rotation_degrees = Vector3(90, 0, 0)
	boneco.aplicar(info); armar(false)
	_nome = Label3D.new(); _nome.text = info.nome; _nome.position.y = 2.25; _nome.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _nome.font_size = 48; _nome.pixel_size = 0.0045; _nome.outline_size = 12; add_child(_nome)
	_nome.visible = not local
	posicionar(global_position, rotation.y)


func armar(a: bool) -> void:
	boneco.armado = a; arma.visible = a
	if not a: arma.ligar(false)


func atualizar_info(d: Dictionary) -> void:
	info = d; boneco.aplicar(d); _nome.text = d.nome


func posicionar(p: Vector3, y: float) -> void:
	global_position = p; rotation.y = y; velocity = Vector3.ZERO; _ant = p; _cur = p; _rede_pos = p; _rede_yaw = y; _apoio = null
	if Rede.anfitriao(): Guarda.soltar(id)


func posicao_visual() -> Vector3:
	return _ant.lerp(_cur, Engine.get_physics_interpolation_fraction()) if _manda() else global_position


func _manda() -> bool: return local or (bot and Rede.anfitriao())


func virar_fantasma() -> void:
	vivo = false; atordoado = false; no_duto = -1; collision_mask = 0; arma.ligar(false); armar(false); boneco.fantasma(true); boneco.caido = false; boneco.tonto(false); boneco.olhos_x(false)


func _process(_d: float) -> void:
	if _manda(): boneco.global_position = posicao_visual()
	_nome.modulate.a = 1.0 if vivo else 0.6
	boneco.fone(Voz.esta_falando(id))


func _physics_process(delta: float) -> void:
	if _manda(): _mover(delta)
	else: _seguir_rede(delta)
	_animar()


func _mover(delta: float) -> void:
	if assento >= 0 or no_duto >= 0: velocity = Vector3.ZERO; _ant = global_position; _cur = global_position; _enviar(delta); return
	var livre := not parado and not atordoado
	var dir := Vector3.ZERO; var correr := false; var pular := false
	if livre and local and camera:
		dir = Vector3(Input.get_axis("esquerda", "direita"), 0, Input.get_axis("frente", "tras")).limit_length().rotated(Vector3.UP, camera.yaw); dir = -dir if invertido else dir; correr = Input.is_action_pressed("correr"); pular = Input.is_action_just_pressed("pular")
	elif livre and bot: dir = direcao_bot; correr = correr_bot; pular = pular_bot; pular_bot = false
	var vel: float = (9.5 if correr else 5.5) * fator_vel
	if not vivo: _voar(dir, vel, delta); return
	# acompanha o objeto que está pisando (plataforma levantada pela arma)
	if _apoio and is_instance_valid(_apoio):
		var novo := _apoio.global_transform * (_apoio_t.affine_inverse() * global_position); var d := novo - global_position
		if d.length() < 1.0: move_and_collide(d)
	var meta := dir * vel; var plano := Vector3(velocity.x, 0, velocity.z).move_toward(meta, ACEL * delta * (0.14 if escorrega else 1.0) * (1.0 if is_on_floor() else 0.5))
	velocity = Vector3(plano.x, velocity.y - GRAV * fator_grav * delta, plano.z)
	if is_on_floor() and velocity.y < 0.0: velocity.y = -0.5
	if pular and is_on_floor(): velocity.y = PULO; _apoio = null; Som.tocar_em(self, global_position, "pulo", -8.0, 15.0)
	if arma.ativa and local and camera: rotation.y = lerp_angle(rotation.y, camera.yaw + PI, 1.0 - exp(-18.0 * delta))
	elif bot and olhar_bot != null: rotation.y = lerp_angle(rotation.y, atan2(olhar_bot.x - global_position.x, olhar_bot.z - global_position.z), 1.0 - exp(-12.0 * delta))
	elif dir != Vector3.ZERO: rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-12.0 * delta))
	_ant = _cur if _cur.distance_to(global_position) < 0.8 else global_position
	# cabos esticados no chão atrapalham os outros (quem puxa passa); pessoas se empurram
	var pt = get_tree().current_scene; collision_mask = 3 if bot or (pt.get("cabos") != null and pt.cabos.has(id)) else 19
	if pt.get("jogs") is Dictionary:
		for o in pt.jogs.values():
			if o == self or not o.vivo or o.assento >= 0 or o.no_duto >= 0: continue
			var af := Vector3(global_position.x - o.global_position.x, 0, global_position.z - o.global_position.z); var l := af.length()
			if l < 0.72 and l > 0.01 and absf(global_position.y - o.global_position.y) < 1.5: velocity += af / l * (0.72 - l) * 14.0
	move_and_slide(); _cur = global_position; _apoio = null
	for i in get_slide_collision_count():
		var c := get_slide_collision(i); var b := c.get_collider()
		if b is RigidBody3D:
			if c.get_normal().y > 0.6: _apoio = b; _apoio_t = b.global_transform
			elif Rede.anfitriao() and not b.freeze and b.mass < 100: b.apply_impulse(-c.get_normal() * meta.length() * 0.75, c.get_position() - b.global_position)
			elif not Rede.anfitriao() and meta != Vector3.ZERO: _empurrar.rpc_id(1, b.indice, -c.get_normal() * meta.length() * 0.75)
	if global_position.y < -5.0: posicionar(Vector3(0, 0.1, 6.5), 0.0)
	if local: arma.controlar(delta, livre and vivo and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	_enviar(delta)


@rpc("any_peer", "unreliable")
func _empurrar(i: int, imp: Vector3) -> void:
	var p := get_tree().current_scene
	if Rede.anfitriao() and p.get("objetos") and i >= 0 and i < p.objetos.lista.size() and p.objetos.lista[i].mass < 100: p.objetos.lista[i].sleeping = false; p.objetos.lista[i].apply_central_impulse(imp.limit_length(9.0))


func _voar(dir: Vector3, vel: float, delta: float) -> void:
	velocity = velocity.lerp(dir * vel * 1.3, 1.0 - exp(-8.0 * delta)); _ant = _cur; global_position += velocity * delta; global_position.y = lerpf(global_position.y, 0.6 + sin(Time.get_ticks_msec() * 0.002) * 0.15, 0.05); _cur = global_position
	if dir != Vector3.ZERO: rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-10.0 * delta))
	_enviar(delta)


func _enviar(delta: float) -> void:
	_t += delta
	if _t < 0.05 or not Rede.conectado() or Rede.jogadores.size() < 2: return
	_t = 0.0; Rede.estado.rpc(id, global_position, rotation.y, velocity, is_on_floor() or not vivo, arma.ativa, arma.ponto)

## Chega pela Rede (assim não importa se a cena do outro ainda está carregando).
func estado(p: Vector3, y: float, v: Vector3, chao: bool, raio: bool, pt: Vector3) -> void:
	if assento >= 0 or no_duto >= 0: return
	_rede_pos = p; _rede_yaw = y; _rede_vel = v; _chao_remoto = chao
	if boneco.armado: arma.ligar(raio); arma.ponto = pt


func _seguir_rede(delta: float) -> void:
	if assento >= 0 or no_duto >= 0: return
	if global_position.distance_to(_rede_pos) > 5.0: global_position = _rede_pos
	_rede_pos += Vector3(_rede_vel.x, 0, _rede_vel.z) * delta * 0.5
	global_position = global_position.lerp(_rede_pos, 1.0 - exp(-14.0 * delta)); rotation.y = lerp_angle(rotation.y, _rede_yaw, 1.0 - exp(-14.0 * delta)); velocity = _rede_vel


func _animar() -> void:
	var v := get_real_velocity() if _manda() and vivo else velocity
	var s := Vector2(v.x, v.z).length(); var chao := is_on_floor() if _manda() else _chao_remoto
	boneco.no_ar = not chao and vivo and assento < 0; boneco.sentado = assento >= 0; boneco.caido = atordoado; boneco.mirando = arma.ativa
	if arma.ativa: var d: Vector3 = arma.ponto - (global_position + Vector3.UP * 1.4); boneco.altura_mira = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.9, 0.9)
	if assento >= 0 or atordoado or s < 0.4 or not vivo: boneco.tocar("idle"); _pe = -1; return
	var correndo := s > 7.5; boneco.tocar("run" if correndo else "walk", clampf(s / (9.5 if correndo else 5.5), 0.5, 1.4))
	var a: AnimationPlayer = boneco.anim; var pe := int(fposmod(a.current_animation_position / a.current_animation_length - 0.25, 1.0) * 2.0)
	if pe != _pe and chao:
		_pe = pe; _passos.stream = Som.fluxo("passo%d" % randi_range(1, 4)); _passos.pitch_scale = randf_range(0.92, 1.08); _passos.volume_db = (-3.0 if correndo else -8.0) - (0.0 if local else 2.0); _passos.play()
