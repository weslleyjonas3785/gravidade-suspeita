extends Node
## Cuida de todos os objetos soltos: quem está segurando, física no anfitrião e envio aos outros.

const ALTURA_MAX := 3.5
const ALTURA_MIN := 0.9
const VEL := 8.0
## Quando alguém sobe ou se pendura, o objeto desce isto e não sobe mais.
const AFUNDA := 0.45

var lista: Array = []
var partida: Node
var _t := 0.0
var _parados := {}
var _desde := {}           # quando cada um começou a segurar


func iniciar(p: Node, raiz: Node) -> void:
	partida = p
	for o in raiz.find_children("*", "RigidBody3D", true, false):
		if o.has_method("em_cima"): lista.append(o)
	for i in lista.size():
		lista[i].indice = i
		if not Rede.anfitriao(): lista[i].virar_cliente()


func pegar(id: int, i: int) -> bool:
	if i < 0 or i >= lista.size(): return false
	var j: Node3D = partida.jogador(id); var o: Node3D = lista[i]
	if j == null or not j.vivo or j.atordoado or o.em_cima(j.global_position) or j.pendurado == o or o.centro().distance_to(j.global_position) > 20.0: return false
	if not o.pesado and not o.seguro_por.is_empty() and not o.seguro_por.has(id): return false
	soltar(id); _desde[id] = Time.get_ticks_msec(); o.seguro_por[id] = o.centro(); o.ultimo_dono = id; _mudou(o); return true


func mover(id: int, p: Vector3) -> void:
	for o in lista:
		if o.seguro_por.has(id): o.seguro_por[id] = p


# pedidos do jogador local
func pedir_pegar(i: int) -> void:
	if Rede.anfitriao(): _responder(Rede.meu_id(), i)
	else: _pegar.rpc_id(1, i)
func pedir_mover(p: Vector3) -> void:
	if Rede.anfitriao(): mover(Rede.meu_id(), p)
	else: _mover.rpc_id(1, p)
func pedir_soltar(imp: Vector3) -> void:
	if Rede.anfitriao(): soltar(Rede.meu_id(), imp)
	else: _soltar.rpc_id(1, imp)
@rpc("any_peer", "reliable")
func _pegar(i: int) -> void:
	if Rede.anfitriao(): _responder(multiplayer.get_remote_sender_id(), i)
@rpc("any_peer", "unreliable_ordered")
func _mover(p: Vector3) -> void:
	if Rede.anfitriao(): mover(multiplayer.get_remote_sender_id(), p)
@rpc("any_peer", "reliable")
func _soltar(imp: Vector3) -> void:
	if Rede.anfitriao(): soltar(multiplayer.get_remote_sender_id(), imp.limit_length(20.0))
func _responder(id: int, i: int) -> void:
	if not pegar(id, i):
		if id == Rede.meu_id(): lista[i].seguro_por_mim = false
		else: _negado.rpc_id(id, i)
@rpc("authority", "reliable")
func _negado(i: int) -> void: lista[i].seguro_por_mim = false


func de(id: int) -> Node3D:
	for o in lista:
		if o.seguro_por.has(id): return o
	return null


func soltar(id: int, impulso := Vector3.ZERO) -> void:
	for o in lista:
		if o.seguro_por.has(id):
			o.seguro_por.erase(id); o.ultimo_dono = id; o.ultima_vez = Time.get_ticks_msec(); _mudou(o)
			if impulso != Vector3.ZERO and not o.pesado: o.linear_velocity = impulso


func soltar_todos() -> void:
	for o in lista:
		for id in o.seguro_por.keys(): soltar(id)


func _mudou(o: Node3D) -> void:
	var s: bool = o.seguro_por.size() > 0
	o.gravity_scale = 0.0 if s and (not o.pesado or o.seguro_por.size() >= 2) else 1.0
	o.can_sleep = not s; o.sleeping = false
	_segurando.rpc(o.indice, o.seguro_por.keys())

@rpc("authority", "call_local", "reliable")
func _segurando(i: int, quem: Array) -> void:
	lista[i].brilhar(quem.size() > 0); lista[i].quem = quem
	if quem.size() > 0: lista[i].ultimo_dono = quem[0]
	if not Rede.meu_id() in quem: lista[i].seguro_por_mim = false


func _physics_process(delta: float) -> void:
	if not Rede.anfitriao() or lista.is_empty(): return
	var vivos: Array = partida.vivos_nos()
	for o in lista:
		for id in o.seguro_por.keys(): if partida.jogs.has(id) and not partida.jogs[id].bot and Time.get_ticks_msec() - _desde.get(id, 0) > 12000: soltar(id) # a carga não dura mais que isso
		if o.seguro_por.size() > 0: _levitar(o, delta, vivos)
		if not o.sleeping and o.rapidez > 4.5: _acertar(o, vivos)
		if o.global_position.y < -3.0: o.global_position.y = 1.0; o.linear_velocity = Vector3.ZERO
	_t += delta
	if _t < 0.05 or partida.fase == "espera": return
	_t = 0.0
	var pac := PackedFloat32Array()
	for o in lista:
		if o.sleeping:
			if _parados.get(o.indice, 0) >= 6: continue
			_parados[o.indice] = _parados.get(o.indice, 0) + 1
		else: _parados[o.indice] = 0
		var p: Vector3 = o.global_position; var q: Quaternion = o.global_basis.get_rotation_quaternion(); pac.append_array([o.indice, p.x, p.y, p.z, q.x, q.y, q.z, q.w])
		if pac.size() >= 8 * 30: _posicoes.rpc(pac); pac = PackedFloat32Array()
	if pac.size() > 0: _posicoes.rpc(pac)

@rpc("authority", "unreliable_ordered", "call_remote", 1)
func _posicoes(p: PackedFloat32Array) -> void:
	for k in range(0, p.size(), 8):
		var i := int(p[k])
		if i < lista.size(): lista[i].alvo_pos = Vector3(p[k + 1], p[k + 2], p[k + 3]); lista[i].alvo_rot = Quaternion(p[k + 4], p[k + 5], p[k + 6], p[k + 7]).normalized()


func _levitar(o: Node3D, delta: float, vivos: Array) -> void:
	if o.pesado and o.seguro_por.size() < 2: # sozinho só dá uma tremida
		o.angular_velocity = Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)); return
	var meta := Vector3.ZERO
	for id in o.seguro_por: meta += o.seguro_por[id]
	meta /= o.seguro_por.size()
	meta.y = clampf(meta.y, ALTURA_MIN + o.tamanho.y * 0.5, ALTURA_MAX + o.tamanho.y * 0.5)
	var carona := false
	for j in vivos:
		if o.em_cima(j.global_position) or (j.pendurado == o and j.global_position.distance_to(o.centro()) < 5.0):
			carona = true; o.carona_t = Time.get_ticks_msec()
			if o.seguro_por.keys().any(func(q): return q != j.id): j.carona_ate = Time.get_ticks_msec() + 30000
	# peso: quem sobe faz o objeto descer um pouco e ninguém consegue erguer mais; pular não engana o limite
	if Time.get_ticks_msec() - o.carona_t < 1500 and o.carona_t > 0:
		if o.teto < 0.0: o.teto = maxf(o.centro().y - AFUNDA, 0.35 + o.tamanho.y * 0.5)
		if meta.y > o.teto:
			if carona and meta.y > o.teto + AFUNDA + 0.3 and Time.get_ticks_msec() > o.aviso_t:
				o.aviso_t = Time.get_ticks_msec() + 9000
				for j in vivos: if o.seguro_por.has(j.id): partida._recado(j.id, "Com gente em cima fica pesado: não sobe mais! Erga o móvel ANTES e deixe o amigo pular e se agarrar nele")
			meta.y = o.teto
	else: o.teto = -1.0
	var vmax := VEL * (0.45 if o.pesado else clampf(1.15 - o.mass * 0.006, 0.45, 1.0)) * (0.45 if carona else 1.0)
	o.linear_velocity = o.linear_velocity.lerp(((meta - o.centro()) * 5.0).limit_length(vmax), 1.0 - exp(-9.0 * delta))
	var giro: Vector3 = o.global_basis.y.cross(Vector3.UP) * (8.0 if carona else 4.0) + Vector3.UP * (0.0 if carona else 0.4)
	o.angular_velocity = o.angular_velocity.lerp(giro, 1.0 - exp(-7.0 * delta))


## Objeto rápido bateu em alguém: a pessoa cai tonta.
func _acertar(o: Node3D, vivos: Array) -> void:
	for j in vivos:
		if j.id == o.ultimo_dono or o.seguro_por.has(j.id) or j.protegido_ate > Time.get_ticks_msec() or o.em_cima(j.global_position): continue
		var l: Vector3 = o.global_transform.affine_inverse() * (j.global_position + Vector3.UP * 0.9) - o.get_node("Collision").position
		var h: Vector3 = o.tamanho * 0.5; var d := (l - l.clamp(-h, h)).length()
		if d < 0.75 and (o.linear_velocity.dot(j.global_position + Vector3.UP * 0.9 - o.centro()) > 0.0): partida.atordoar(j.id, 4.0, o.linear_velocity * 0.4)
