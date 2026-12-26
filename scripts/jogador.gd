extends CharacterBody3D
## Um jogador (local, remoto ou bot). Cada um manda na própria posição; o anfitrião manda no resto.

const ACEL := 40.0
const GRAV := 20.0
const PULO := 6.9
## Voo do fantasma: velocidade para subir e descer, e até onde vai.
const VOO := 4.5
const VOO_MIN := 0.6
const VOO_MAX := 4.4            # nas salas; nos corredores o teto é mais baixo
const VOO_CORREDOR := 3.3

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
var pendurado: Node3D            # móvel no ar em que está agarrado
var _pend_p := Vector3.ZERO      # ponto da beira, no espaço do móvel
var _pend_n := Vector3.ZERO      # para fora do móvel
var _pend_t := 0.0
var _pend_parado := false        # agarrado em algo que ninguém está segurando
var _pend_longe := false         # o outro computador avisou que ele está pendurado
var agarrar_bot := false
var _sobe := -1.0
var _pend_de := Vector3.ZERO
var _sem_agarrar := 0
var _firme_ate := 0              # acabou de subir: não sai andando e cai do outro lado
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
var _alto := VOO_MIN             # altura do voo do fantasma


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
	if pendurado: _largar_beira()
	global_position = p; rotation.y = y; velocity = Vector3.ZERO; _ant = p; _cur = p; _rede_pos = p; _rede_yaw = y; _apoio = null
	if Rede.anfitriao(): Guarda.soltar(id)


func posicao_visual() -> Vector3:
	return _ant.lerp(_cur, Engine.get_physics_interpolation_fraction()) if _manda() else global_position


func _manda() -> bool: return local or (bot and Rede.anfitriao())


func virar_fantasma() -> void:
	if pendurado: _largar_beira()
	_alto = clampf(global_position.y + 0.6, VOO_MIN, VOO_MAX); vivo = false; atordoado = false; no_duto = -1; collision_mask = 0; arma.ligar(false); armar(false); boneco.fantasma(true); boneco.caido = false; boneco.tonto(false); boneco.olhos_x(false)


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
	if Time.get_ticks_msec() < _firme_ate and vivo and pendurado == null:
		if pular or dir == Vector3.ZERO: _firme_ate = 0
		else: dir = Vector3.ZERO
	var vel: float = (9.5 if correr else 5.5) * fator_vel
	if not vivo: _voar(dir, vel, delta); return
	if pendurado: _pendurar(delta, dir, pular, livre); return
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
	if (local or agarrar_bot) and livre and not is_on_floor() and Time.get_ticks_msec() > _sem_agarrar:
		_tentar_agarrar()
		if pendurado == null and local: _agarrar_parado(dir)
	if global_position.y < -5.0: posicionar(Vector3(0, 0.1, 6.5), 0.0)
	_nao_sai(delta)
	if local: arma.controlar(delta, livre and vivo and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	_enviar(delta)


## Rede de segurança: se de algum jeito parar fora da usina, volta para o último lugar bom.
var _bom := Vector3.INF
var _fora_t := 0.0
func _nao_sai(delta: float) -> void:
	var p := get_tree().current_scene
	if not p.has_method("dentro"): return
	if p.dentro(global_position):
		_fora_t = 0.0
		if is_on_floor(): _bom = global_position
		return
	_fora_t += delta
	if _fora_t > 0.15 and _bom != Vector3.INF: _fora_t = 0.0; posicionar(_bom + Vector3.UP * 0.05, rotation.y)


## No pulo, agarra a beira de um móvel que outra pessoa está segurando no ar.
func _tentar_agarrar() -> void:
	var p := get_tree().current_scene
	if p.get("objetos") == null: return
	for o in p.objetos.lista:
		if o.quem.is_empty() or id in o.quem or o.pesado or o.global_basis.y.y < 0.85: continue
		var dy: float = o.centro().y + o.tamanho.y * 0.5 - global_position.y
		if dy < 0.5 or dy > 2.15 or (velocity.y > 1.5 and dy < 1.3): continue
		var c: Vector3 = o.get_node("Collision").position; var l: Vector3 = o.global_transform.affine_inverse() * global_position - c; var h: Vector3 = o.tamanho * 0.5
		var fx := absf(l.x) - h.x; var fz := absf(l.z) - h.z
		if maxf(fx, fz) > 0.95 or maxf(fx, fz) < -0.7: continue
		var n := Vector3(signf(l.x) if l.x != 0.0 else 1.0, 0, 0) if fx > fz else Vector3(0, 0, signf(l.z) if l.z != 0.0 else 1.0)
		var b := Vector3(clampf(l.x, -h.x + minf(0.25, h.x), h.x - minf(0.25, h.x)), h.y, clampf(l.z, -h.z + minf(0.25, h.z), h.z - minf(0.25, h.z)))
		if n.x != 0.0: b.x = n.x * h.x
		else: b.z = n.z * h.z
		pendurado = o; _pend_parado = false; _pend_p = c + b; _pend_n = n
		if _ocupado(_beira(), 1): pendurado = null; continue
		_pend_t = 0.0; _sobe = -1.0; velocity = Vector3.ZERO; _apoio = null; _pendurou.rpc(o.indice); Som.tocar_em(self, global_position, "impacto", -8.0, 15.0, 1.5)
		if local: _avisar_agarrou()
		return

func _avisar_agarrou() -> void: get_tree().current_scene.hud.aviso("Agarrou! Aperte %s ou ande para a frente para subir" % Config.tecla("pular").to_upper(), Color("7cf3ff"))

## Pulou andando contra um móvel, caixa ou estante cuja beira está ao alcance das mãos: agarra e pode subir.
func _agarrar_parado(dir: Vector3) -> void:
	var p := get_tree().current_scene
	if dir == Vector3.ZERO or velocity.y > 3.0 or p.get("objetos") == null: return
	var esp := get_world_3d().direct_space_state; var f := dir.normalized()
	for h in [0.5, 1.0, 1.5]:
		var de = global_position + Vector3.UP * h; var r := esp.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + f * 0.85, 3, [get_rid()]))
		if r.is_empty() or absf(r.normal.y) > 0.3 or f.dot(-r.normal) < 0.4: continue
		var n := Vector3(r.normal.x, 0, r.normal.z).normalized(); var cima := Vector3(r.position.x, global_position.y + 2.3, r.position.z) - n * 0.25
		var t := esp.intersect_ray(PhysicsRayQueryParameters3D.create(cima, cima - Vector3.UP * 1.35, 3, [get_rid()]))
		if t.is_empty() or t.normal.y < 0.8 or t.position.y - global_position.y > 2.15 or not t.collider is Node3D: continue
		if _arquitetura(t.collider): continue # parede, moldura e teto não são para subir
		var q: Node = t.collider # as plataformas das alavancas só com ajuda de um amigo
		while q != null and q != p:
			if q.is_in_group("so_com_amigo"): return
			q = q.get_parent()
		pendurado = t.collider; _pend_parado = true; var inv := pendurado.global_transform.affine_inverse(); _pend_p = inv * Vector3(r.position.x, t.position.y, r.position.z); _pend_n = (inv.basis * n).normalized()
		if _ocupado(_em_cima_dele(), 3): pendurado = null; _pend_parado = false; continue
		_pend_t = 0.0; _sobe = -1.0; velocity = Vector3.ZERO; _apoio = null; _pendurou.rpc(-2); Som.tocar_em(self, global_position, "impacto", -8.0, 15.0, 1.5); _avisar_agarrou(); return


func _arquitetura(q: Node) -> bool:
	while q != null:
		if q.name == "Arquitetura" or q.name == "Fechamento": return true
		q = q.get_parent()
	return false

func _fora() -> Vector3: var n := pendurado.global_basis * _pend_n; n.y = 0.0; return n.normalized()
func _beira() -> Vector3: var v := pendurado.global_transform * _pend_p + _fora() * 0.5 - Vector3.UP * 1.75; v.y = maxf(v.y, 0.03); return v
func _em_cima_dele() -> Vector3:
	if _pend_parado: return pendurado.global_transform * _pend_p - _fora() * 0.42 + Vector3.UP * 0.06
	var m: float = pendurado.tamanho.x if _pend_n.x != 0.0 else pendurado.tamanho.z
	return pendurado.global_transform * _pend_p - _fora() * minf(0.5, m * 0.5) + Vector3.UP * 0.04

func _ocupado(v: Vector3, mascara: int) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var f := CapsuleShape3D.new(); f.radius = 0.36; f.height = 1.6; q.shape = f; q.transform = Transform3D(Basis(), v + Vector3.UP * 0.95); q.collision_mask = mascara; q.exclude = [get_rid()] if _pend_parado else [get_rid(), pendurado.get_rid()]
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _pendurar(delta: float, dir: Vector3, pular: bool, livre: bool) -> void:
	_pend_t += delta; velocity = Vector3.ZERO; _ant = _cur
	if not livre or (not _pend_parado and pendurado.quem.is_empty()): _largar_beira(); _enviar(delta); return
	var n := _fora(); rotation.y = lerp_angle(rotation.y, atan2(-n.x, -n.z), 1.0 - exp(-14.0 * delta))
	if _sobe < 0.0:
		global_position = global_position.lerp(_beira(), 1.0 - exp(-16.0 * delta))
		if _pend_t > 0.25 and (pular or dir.dot(-n) > 0.4):
			var cheio := _ocupado(_em_cima_dele(), 3)
			if cheio and pular and local: get_tree().current_scene.hud.aviso("Sem espaço para subir aqui", Color("ffcf5a"))
			if not cheio: _sobe = 0.0; _pend_de = global_position - _beira(); Som.tocar_em(self, global_position, "pulo", -8.0, 15.0)
		elif _pend_t > 0.25 and dir.dot(n) > 0.6: _largar_beira()
	else:
		_sobe += delta / 0.5; var fim := _em_cima_dele(); var de := _beira() + _pend_de
		if _sobe < 0.6: global_position = Vector3(de.x, lerpf(de.y, fim.y, _sobe / 0.6), de.z)
		else: global_position = Vector3(de.x, fim.y, de.z).lerp(fim, minf((_sobe - 0.6) / 0.4, 1.0))
		if _sobe >= 1.0: _apoio = pendurado if pendurado is RigidBody3D else null; _apoio_t = pendurado.global_transform; _firme_ate = Time.get_ticks_msec() + 700; _largar_beira()
	_cur = global_position
	if local: arma.controlar(delta, false)
	_enviar(delta)

func _largar_beira() -> void:
	pendurado = null; _pend_parado = false; _sobe = -1.0; _sem_agarrar = Time.get_ticks_msec() + 500
	if _manda() and Rede.conectado(): _pendurou.rpc(-1)

@rpc("authority", "reliable")
func _pendurou(i: int) -> void:
	var p := get_tree().current_scene
	_pend_longe = i == -2
	if p.get("objetos"): pendurado = p.objetos.lista[i] if i >= 0 and i < p.objetos.lista.size() else null


@rpc("any_peer", "unreliable")
func _empurrar(i: int, imp: Vector3) -> void:
	var p := get_tree().current_scene
	if Rede.anfitriao() and p.get("objetos") and i >= 0 and i < p.objetos.lista.size() and p.objetos.lista[i].mass < 100: p.objetos.lista[i].sleeping = false; p.objetos.lista[i].apply_central_impulse(imp.limit_length(9.0))


func _voar(dir: Vector3, vel: float, delta: float) -> void:
	var sobe := 0.0
	if local and camera and not parado: sobe = Input.get_axis("descer", "pular")
	var pt := get_tree().current_scene; var teto := VOO_CORREDOR if pt.has_method("sala_de") and pt.sala_de(global_position) == "" else VOO_MAX
	_alto = clampf(_alto + sobe * VOO * delta, VOO_MIN, teto)
	velocity = velocity.lerp(dir * vel * 1.3, 1.0 - exp(-8.0 * delta)); velocity.y = 0.0; _ant = _cur; global_position += velocity * delta
	global_position.x = clampf(global_position.x, -65.0, 65.0); global_position.z = clampf(global_position.z, -42.0, 42.0) # não sai da usina
	global_position.y = lerpf(global_position.y, _alto + sin(Time.get_ticks_msec() * 0.002) * 0.12, 1.0 - exp(-10.0 * delta)); _cur = global_position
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
	var pend := pendurado != null or _pend_longe; boneco.pendurado = pend; boneco.no_ar = not chao and vivo and assento < 0 and not pend; boneco.sentado = assento >= 0; boneco.caido = atordoado; boneco.mirando = arma.ativa
	if arma.ativa: var d: Vector3 = arma.ponto - (global_position + Vector3.UP * 1.4); boneco.altura_mira = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.9, 0.9)
	if assento >= 0 or atordoado or s < 0.4 or not vivo: boneco.tocar("idle"); _pe = -1; return
	var correndo := s > 7.5; boneco.tocar("run" if correndo else "walk", clampf(s / (9.5 if correndo else 5.5), 0.5, 1.4))
	var a: AnimationPlayer = boneco.anim; var pe := int(fposmod(a.current_animation_position / a.current_animation_length - 0.25, 1.0) * 2.0)
	if pe != _pe and chao:
		_pe = pe; _passos.stream = Som.fluxo("passo%d" % randi_range(1, 4)); _passos.pitch_scale = randf_range(0.92, 1.08); _passos.volume_db = (-3.0 if correndo else -8.0) - (0.0 if local else 2.0); _passos.play()
