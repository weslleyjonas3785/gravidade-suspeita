extends Node
## Bots do anfitrião: andam, fazem tasks, ajudam nas cooperativas, votam e podem ser o sabotador.

const CEL := 0.5
var p: Node3D
var _g := AStarGrid2D.new()
var _b := {}              # id -> estado
var _pronto := false
var _viu := {}            # testemunha -> quem ela viu matar
var _acusa := {}          # acusação da reunião: quem, por, c (o quanto convence)
var _chegou_em := {}      # há quanto tempo um humano espera embaixo de uma alavanca
const CONVENCE := 0.5
var _t_humano := 0.0


func _ready() -> void:
	for id in p.jogs: if p.jogs[id].bot: _b[id] = {"cam": PackedVector2Array(), "i": 0, "alvo": "", "fazer": "", "t": randf_range(1, 4), "preso": 0.0, "ult": Vector3.ZERO, "seg": "", "vento": randf_range(8, 25), "obj": -1}
	if _b.is_empty(): return
	for i in 3: await get_tree().physics_frame
	_g.region = Rect2i(-132, -86, 264, 172); _g.cell_size = Vector2(CEL, CEL); _g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; _g.update()
	var q := PhysicsShapeQueryParameters3D.new(); var c := CylinderShape3D.new(); c.radius = 0.6; c.height = 1.5; q.shape = c; q.collision_mask = 3; var fora: Array[RID] = []
	for o in p.objetos.lista: if not o.pesado: fora.append(o.get_rid())
	q.exclude = fora; var esp := p.get_world_3d().direct_space_state; var areas := []
	for r in p.mapa.salas: areas.append(p._poli(r))
	for k in p.mapa.corredores:
		var pl := PackedVector2Array()
		for v in k: pl.append(Vector2(v[0], v[1]))
		areas.append(pl)
	var n := 0; var chao: RID = p.get_node("Map/Chao").get_rid(); fora.append(chao); q.exclude = fora
	for x in range(-132, 132):
		for y in range(-86, 86):
			var w := Vector2(x, y) * CEL; var dentro := false
			for a in areas: if Geometry2D.is_point_in_polygon(w, a): dentro = true; break
			var solido := not dentro
			if dentro: q.transform = Transform3D(Basis(), Vector3(w.x, 0.95, w.y)); solido = not esp.intersect_shape(q, 1).is_empty()
			_g.set_point_solid(Vector2i(x, y), solido); n += 0 if solido else 1
		if x % 12 == 0: await get_tree().physics_frame
	_pronto = true


## O reator mudou de lugar: atualiza por onde dá para andar.
func mudou_obstaculo(de: Vector3, para: Vector3) -> void:
	while not _pronto: await get_tree().physics_frame
	for q in [[de, false], [para, true]]:
		for x in range(-3, 4): for y in range(-3, 4): _g.set_point_solid(Vector2i(roundi(q[0].x / CEL) + x, roundi(q[0].z / CEL) + y), q[1])

func _livre(v: Vector3) -> Vector2i:
	var c := Vector2i(roundi(v.x / CEL), roundi(v.z / CEL)).clamp(Vector2i(-132, -86), Vector2i(131, 85))
	for r in 9:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var q := c + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and _g.is_in_boundsv(q) and not _g.is_point_solid(q): return q
	return c

func _ir(id: int, v: Vector3) -> void: var e: Dictionary = _b[id]; e.cam = _g.get_point_path(_livre(p.jogs[id].global_position), _livre(v)); e.i = 1; e.preso = 0.0

func _mandar(id: int, alvo: String, fazer: String, v: Vector3) -> void:
	var e: Dictionary = _b[id]
	if e.alvo == alvo and e.fazer == fazer: return
	_largar(id); e.alvo = alvo; e.fazer = fazer; e.t = 0.0; _ir(id, v)

func _largar(id: int) -> void:
	var e: Dictionary = _b[id]
	if e.fazer == "puxar" and p.cabos.has(id): p._cabo.rpc(id, p.cabos[id].el, p.cabos[id].tipo, false)
	if e.seg != "": p.h_segurar(id, e.seg, false); e.seg = ""
	if e.obj >= 0: p.objetos.soltar(id); e.obj = -1
	var j: Node3D = p.jogs[id]; j.agarrar_bot = false; j.arma.ligar(false); j.olhar_bot = null; e.alvo = ""; e.fazer = ""


func _physics_process(delta: float) -> void:
	if not _pronto: return
	for id in _b.keys():
		if not p.jogs.has(id): _b.erase(id); continue
		var j: CharacterBody3D = p.jogs[id]; j.parado = p.fase != "jogo"; var e: Dictionary = _b[id]; j.direcao_bot = Vector3.ZERO
		if p.fase != "jogo":
			if e.fazer != "": _largar(id)
			continue
		if not j.vivo: _fantasma(id, e, delta); continue
		if j.atordoado or j.no_duto >= 0:
			if j.no_duto >= 0: e.t -= delta; if e.t < 0: p.h_duto_sair(id)
			continue
		e.vento -= delta
		if e.vento <= 0.0: e.vento = 0.5; _pensar(id, j, e)
		_andar(id, j, e, delta)
	if p.fase == "jogo": _sem_humanos(delta)


## Sem humano vivo, ninguém faz as tasks de plataforma e do reator: saem da conta.
func _sem_humanos(delta: float) -> void:
	if p.vivos_nos().any(func(j): return not j.bot): _t_humano = 0.0; return
	_t_humano += delta
	if _t_humano > 5.0 and _t_humano < 100.0:
		_t_humano = 1000.0
		for t in p.tarefas: if t.dono == 0 and t.tipo in ["altura", "meia", "cofre", "casal"] and not t.feita: t.fora = true
		p._progresso(); p._verificar()

func _fantasma(id: int, e: Dictionary, delta: float) -> void:
	e.t -= delta
	if e.t > 0.0: return
	e.t = randf_range(18, 32)
	for t in p.tarefas: if t.dono == id and not t.feita: p._conclui(id, t.i); return


func _andar(id: int, j: CharacterBody3D, e: Dictionary, delta: float) -> void:
	j.correr_bot = e.fazer in ["emerg", "coop", "fugir", "cacar", "levantar", "cofre", "pedal", "casal", "degrau", "escalar"]
	if e.fazer in ["levantar", "degrau"] and e.obj >= 0 and p.objetos.lista[e.obj].global_position.distance_to(j.global_position) < 7.5: e.i = e.cam.size() # perto o bastante para a arma
	if e.i < e.cam.size():
		var a: Vector2 = e.cam[e.i]; var d := Vector3(a.x - j.global_position.x, 0, a.y - j.global_position.z)
		if d.length() < 0.55: e.i += 1; return
		j.direcao_bot = d.normalized(); e.preso += delta
		if j.global_position.distance_to(e.ult) > 0.5: e.ult = j.global_position; e.preso = 0.0
		if e.preso > 0.6 and fmod(e.preso, 0.8) < delta: j.pular_bot = true
		if e.preso > 1.2: j.direcao_bot = j.direcao_bot.rotated(Vector3.UP, sin(e.preso * 5.0) * 1.2)
		if e.preso > 6.0:
			e.preso = 0.0
			if not p.emergs.has("portas"): j.posicionar(Vector3(a.x, 0.05, a.y), j.rotation.y); e.i += 1
		return
	if e.fazer != "": _chegou(id, j, e, delta)


func _chegou(id: int, j: CharacterBody3D, e: Dictionary, delta: float) -> void:
	e.t += delta; var el: Dictionary = p.els.get(e.alvo, {})
	if not el.is_empty() and not e.fazer in ["levantar", "cofre", "degrau"]: j.rotation.y = lerp_angle(j.rotation.y, atan2(el.pos.x - j.global_position.x, el.pos.z - j.global_position.z), 0.15)
	match e.fazer:
		"task":
			if p.els[e.alvo].has("puxa") and id != 0 and p.tarefas.any(func(t): return t.dono == id and t.el == e.alvo and not t.feita):
				if e.t > 1.0:
					var al: String = e.alvo; p.h_abrir(id, al)
					if p.cabos.has(id): _mandar(id, al + "b", "puxar", p.els[al + "b"].pos)
					else: _largar(id)
				return
			if e.t < delta * 1.5: p.h_abrir(id, e.alvo)
			if e.t > e.get("dur", 5.0):
				for t in p.tarefas: if t.dono == id and t.el == e.alvo and not t.feita: p.h_concluir(id, t.i)
				_largar(id)
		"emerg", "coop":
			if el.is_empty(): _largar(id); return
			if (el.tipo == "valvula" and p.EM_DUPLA.keys().any(func(k): return p.emergs.has(k) and p.EM_DUPLA[k] == el.sala)) or e.fazer == "coop":
				if e.seg == "": e.seg = e.alvo; p.h_segurar(id, e.alvo, true)
				if e.t > (12.0 if e.fazer == "emerg" else (45.0 if _alguem("pedal", p.coop_de(e.alvo).get("el", "?")) else 9.0)) or (e.fazer == "coop" and p.coop_de(e.alvo).is_empty()): _largar(id)
			elif e.t > {"valvula": 3.0, "disjuntor": 4.0, "porta": 5.0}.get(el.tipo, 1.0): p.h_segurou(id, e.alvo); _largar(id)
		"codigo":
			if e.t > 12.0: p.h_labirinto(id, e.alvo); _largar(id)
		"pedal":
			if fmod(e.t, 0.3) < delta: p.h_pedala(id, e.alvo)
			if e.t > (45.0 if _alguem("coop", p.coop_de(e.alvo).get("el2", "?")) else 16.0) or p.coop_de(e.alvo).is_empty(): _largar(id)
		"casal": _casal(id, j, e)
		"escalar": _escalar(id, j, e)
		"puxar":
			if e.t > 0.6: p.h_liga(id); _largar(id)
		"degrau": _degrau(id, j, e)
		"denuncia": p.h_reuniao(id, int(e.alvo.substr(5))); _largar(id)
		"levantar": _levantar(id, j, e)
		"cofre": _cofre(id, j, e)
		_: _largar(id)


func _perto_de(v: Vector3, usados := []) -> int:
	var m := 0; var d := 1e9
	for id in _b:
		var j: Node3D = p.jogs.get(id)
		if j == null or not j.vivo or j.atordoado or id in usados or _b[id].fazer in ["levantar", "cofre", "casal", "pedal", "degrau", "puxar", "codigo", "escalar"] or (id in p.h_sabs and randf() < 0.7): continue
		var l: float = j.global_position.distance_to(v) - (6.0 if _b[id].fazer in ["emerg", "coop"] else 0.0)
		if l < d: d = l; m = id
	return m


func _pensar(id: int, j: CharacterBody3D, e: Dictionary) -> void:
	var sab: bool = id in p.h_sabs
	if not sab:
		for v in p.corpos:
			if p.corpos[v].global_position.distance_to(j.global_position) < 8.0 and p.sala_de(p.corpos[v].global_position) == p.sala_de(j.global_position): _mandar(id, "corpo%d" % v, "denuncia", p.corpos[v].global_position); return
	else:
		if _sabotador(id, j, e): return
	# emergências: vão os mais próximos
	for k in p.emergs:
		var alvos := []
		for q in p.els:
			var el: Dictionary = p.els[q]
			if (p.EM_DUPLA.has(k) and el.tipo == "valvula" and el.sala == p.EM_DUPLA[k]) or (k == "inundacao" and el.tipo == "valvula" and el.sala == p.emergs[k].sala and not q in p.emergs[k].feitas) or (k == "apagao" and q == "disj"): alvos.append(q)
			elif k == "portas" and el.tipo == "porta" and el.sala == p.emergs[k].sala and el.pos.distance_to(j.global_position) < 14.0: alvos = [q]
		var us := []
		for q in alvos:
			if p.h_segurando.get(q, {}).keys().any(func(i): return p.jogs.has(i) and not p.jogs[i].bot): continue
			var m := _perto_de(p.els[q].pos, us); us.append(m)
			if m == id or k == "portas": _mandar(id, q, "emerg", p.els[q].pos); return
	if e.fazer == "emerg" and p.emergs.is_empty(): _largar(id)
	if p.emergs.has("gas") and p.sala_de(j.global_position) == p.emergs.gas.sala and not sab and e.fazer != "fugir": var c: Array = p.mapa.salas[p.mapa.salas.keys().filter(func(q): return q != p.emergs.gas.sala).pick_random()].centro; _mandar(id, "x", "fugir", Vector3(c[0] + 8, 0, c[1])); return
	if e.fazer in ["levantar", "cofre", "coop", "emerg", "denuncia", "codigo", "pedal", "casal", "puxar", "degrau", "escalar"]: return
	if _ajudar(id): return
	if e.fazer == "":
		var minhas: Array = p.tarefas.filter(func(t): return t.dono == id and not t.feita)
		if sab or minhas.is_empty(): minhas = p.tarefas.filter(func(t): return p.els[t.el].tipo == "tarefa")
		if minhas.is_empty(): return
		var t: Dictionary = minhas.pick_random(); e.dur = randf_range(7, 15); _mandar(id, t.el, "task", p.els[t.el].pos)


func _alguem(fazer: String, alvo: String) -> bool: return _b.values().any(func(q): return q.fazer == fazer and q.alvo == alvo)
func _gente_perto(v: Vector3, l: float) -> bool: return p.vivos_nos().any(func(h): return not h.bot and h.global_position.distance_to(v) < l)
func _folga(id: int) -> bool: return _b.has(id) and p.jogs.has(id) and p.jogs[id].vivo and not p.jogs[id].atordoado and _b[id].fazer in ["", "task"]

## Completa a parte que falta quando um humano está tentando uma task em equipe.
func _ajudar(id: int) -> bool:
	var j: Node3D = p.jogs[id]
	for t in p.tarefas:
		if t.dono != 0 or t.feita or t.get("fora", false): continue
		if t.tipo == "gerador":
			var chave: bool = p.h_segurando.get(t.el2, {}).size() > 0; var pedalando := _alguem("pedal", t.el); var en: float = p.h_energia.get(t.i, 0.0)
			if chave and not pedalando and en < 0.3 and _perto_de(p.els[t.el].pos) == id: _mandar(id, t.el, "pedal", p.els[t.el].pos); return true
			if en > 0.05 and not chave and not _alguem("coop", t.el2) and _perto_de(p.els[t.el2].pos) == id: _mandar(id, t.el2, "coop", p.els[t.el2].pos); return true
			# dupla de robôs: combinam e vão juntos
			if id in t.dupla and not p._com_gente(t.dupla) and randf() < 0.012 and _folga(id):
				var o: int = t.dupla[0] if t.dupla[1] == id else t.dupla[1]
				if _folga(o): _mandar(id, t.el, "pedal", p.els[t.el].pos); _mandar(o, t.el2, "coop", p.els[t.el2].pos); return true
		elif t.tipo == "cego":
			if _alguem("codigo", t.el): continue
			if (id in t.dupla and not p._com_gente(t.dupla) and randf() < 0.012) or ((_gente_perto(p.els[t.el].pos, 4.0) or _gente_perto(p.els[t.el2].pos, 4.0)) and randf() < 0.15 and _perto_de(p.els[t.el].pos) == id): _mandar(id, t.el, "codigo", p.els[t.el].pos); return true
		elif t.tipo == "casal":
			for o in p.objetos.lista:
				if o.pesado or not o.seguro_por.keys().any(func(q): return p.jogs.has(q) and not p.jogs[q].bot): continue
				for k in 2:
					var c1: Vector3 = t["pos2" if k else "pos"]; var z: Vector3 = t["pos" if k else "pos2"]
					if Vector2(o.global_position.x - c1.x, o.global_position.z - c1.z).length() > 2.0 or _alguem("casal", t.el) or _alguem("casal", t.el2) or _perto_de(z) != id: continue
					var m := -1; var md := 99.0
					for q in p.objetos.lista: if not q.pesado and q != o and q.seguro_por.is_empty() and q.global_position.distance_to(z) < md: md = q.global_position.distance_to(z); m = q.indice
					_mandar(id, t["el" if k else "el2"], "casal", z + Vector3(0, 0, 3.4)); _b[id].obj = m; return true
		elif t.tipo in ["altura", "meia"]:
			var al: Dictionary = p.els[t.el]
			# um humano ergueu um móvel perto da alavanca média: um bot corre, pula, agarra e sobe
			if t.tipo == "meia" and not _b.values().any(func(q): return q.fazer in ["escalar", "levantar"]):
				for h in p.vivos_nos():
					var o: Node3D = null if h.bot else p.objetos.de(h.id)
					if o == null or o.pesado or Vector2(o.centro().x - al.pos.x, o.centro().z - al.pos.z).length() > 6.0 or o.centro().y + o.tamanho.y * 0.5 < 1.7 or _perto_de(o.centro()) != id: continue
					_mandar(id, t.el, "escalar", Vector3(o.centro().x, 0, o.centro().z)); _b[id].obj = -1; _b[id].movel = o.indice; return true
			for h in p.vivos_nos():
				if h.bot: continue
				var plano := Vector2(h.global_position.x - al.pos.x, h.global_position.z - al.pos.z).length(); var ch: String = "%s:%d" % [t.el, h.id]
				if plano > 8.0: _chegou_em.erase(ch); continue
				if not _chegou_em.has(ch): _chegou_em[ch] = Time.get_ticks_msec()
				if h.global_position.y > al.pos.y - 0.5 or p.objetos.de(h.id) != null: continue
				var ap: Node3D = null
				for q in p.objetos.lista: if not q.pesado and not q.seguro_por.is_empty() and q.em_cima(h.global_position): ap = q
				# primeiro móvel: fica no ar, na altura de pular e agarrar
				if ap == null:
					if Time.get_ticks_msec() - _chegou_em[ch] < 2000 or _b.values().any(func(q): return q.fazer == "levantar") or p.vivos_nos().any(func(q): return not q.bot and p.objetos.de(q.id) != null and q.global_position.distance_to(h.global_position) < 14.0): continue
					if _perto_de(al.pos) != id: continue
					var o1 := _movel_bom(al.pos, 0.3)
					if o1 < 0: continue
					_buscar(id, t.el, "levantar", o1); return true
				# segundo móvel (só na alavanca alta): outro bot segura mais alto, entre a pessoa e a plataforma
				if t.tipo == "meia" or ap.seguro_por.has(id) or ap.global_position.y < 0.8 or _b.values().any(func(q): return q.fazer == "degrau") or _perto_de(h.global_position) != id: continue
				var o2 := _movel_bom(al.pos, 0.55)
				if o2 < 0: continue
				_buscar(id, t.el, "degrau", o2); return true
		elif t.tipo == "cofre":
			for o in p.objetos.lista:
				if o.pesado and o.seguro_por.size() == 1 and not o.seguro_por.has(id) and _perto_de(o.global_position) == id: _mandar(id, t.el, "cofre", o.global_position + (j.global_position - o.global_position).normalized() * 5.0); _b[id].obj = o.indice; return true
	return false

## Móvel solto mais perto que serve de degrau.
func _movel_bom(v: Vector3, alto: float) -> int:
	var m := -1; var md := 24.0
	for q in p.objetos.lista:
		if q.pesado or not q.seguro_por.is_empty() or minf(q.tamanho.x, q.tamanho.z) < 0.75 or maxf(q.tamanho.x, q.tamanho.z) > 1.8 or q.tamanho.y < alto or q.tamanho.y > 1.6: continue
		var d: float = q.global_position.distance_to(v)
		if d < md: md = d; m = q.indice
	return m

func _buscar(id: int, el: String, fazer: String, i: int) -> void:
	var o: Node3D = p.objetos.lista[i]; _mandar(id, el, fazer, o.global_position + (p.jogs[id].global_position - o.global_position).normalized() * 4.0); _b[id].obj = i; _b[id].plat = el; _b[id].vazio = 0.0

## Segura um móvel no ar na frente da plataforma, para a pessoa pular, agarrar e subir.
func _segurar_no_ar(id: int, j: CharacterBody3D, e: Dictionary, longe: float, topo: float) -> void:
	if e.obj < 0 or e.t > 90.0 or p.coop_de(e.plat).is_empty(): _largar(id); return
	var o: Node3D = p.objetos.lista[e.obj]; var al: Dictionary = p.els[e.plat]
	if e.t < 0.8: j.olhar_bot = o.centro(); return
	if not o.seguro_por.has(id) and not p.objetos.pegar(id, e.obj): _largar(id); return
	var ry: float = al.no.rotation.y; var v: Vector3 = al.pos + Vector3(sin(ry), 0, cos(ry)) * (longe + maxf(o.tamanho.x, o.tamanho.z) * 0.5); v.y = topo - o.tamanho.y * 0.5
	if Vector2(o.centro().x - v.x, o.centro().z - v.z).length() > 1.0 and o.centro().y < v.y - 0.5: v.x = o.centro().x; v.z = o.centro().z # primeiro sobe, depois anda
	if p.vivos_nos().any(func(h): return not h.bot and Vector2(h.global_position.x - al.pos.x, h.global_position.z - al.pos.z).length() < 11.0): e.vazio = 0.0
	else:
		e.vazio = e.get("vazio", 0.0) + get_physics_process_delta_time()
		if e.vazio > 6.0: _largar(id); return
	p.objetos.mover(id, v); j.olhar_bot = o.centro(); j.arma.ponto = o.centro(); j.arma.ligar(true)

func _levantar(id: int, j: CharacterBody3D, e: Dictionary) -> void:
	_segurar_no_ar(id, j, e, 1.8 if p.els[e.plat].pos.y < 4.0 else 3.6, 2.9)

func _degrau(id: int, j: CharacterBody3D, e: Dictionary) -> void: _segurar_no_ar(id, j, e, 1.8, 4.1)

## Sobe no móvel que um humano está segurando e passa para a plataforma.
func _escalar(id: int, j: CharacterBody3D, e: Dictionary) -> void:
	var al: Dictionary = p.els[e.alvo]; var o: Node3D = p.objetos.lista[e.movel]; j.agarrar_bot = true
	if e.t > 25.0 or p.coop_de(e.alvo).is_empty(): _largar(id); return
	if j.pendurado != null: j.direcao_bot = -j._fora(); return
	var y: float = j.global_position.y; var d := Vector3(al.pos.x - j.global_position.x, 0, al.pos.z - j.global_position.z)
	if y > al.pos.y - 0.4 and j.is_on_floor(): # chegou: puxa a alavanca
		if d.length() > 0.8: j.direcao_bot = d.normalized()
		else:
			e.puxa = e.get("puxa", 0.0) + get_physics_process_delta_time()
			if e.puxa > 3.0: e.puxa = 0.0; p.h_segurou(id, e.alvo); _largar(id)
		return
	if y > 1.3: # em cima do móvel, ou no pulo até a plataforma
		j.direcao_bot = d.normalized(); if j.is_on_floor(): j.pular_bot = true
		return
	if o.seguro_por.is_empty(): _largar(id); return
	var m: Vector3 = o.centro() - j.global_position; m.y = 0.0; var perto: float = maxf(o.tamanho.x, o.tamanho.z) * 0.5 + 0.75
	if j.is_on_floor():
		if m.length() < perto - 0.35: j.direcao_bot = -m.normalized() if m.length() > 0.05 else Vector3.RIGHT
		elif m.length() > perto + 0.25: j.direcao_bot = m.normalized()
		else: j.pular_bot = true
	else: j.direcao_bot = m.normalized()

## Segura um objeto em cima do outro círculo.
func _casal(id: int, j: CharacterBody3D, e: Dictionary) -> void:
	if e.obj < 0 or e.t > 22.0 or p.coop_de(e.alvo).is_empty(): _largar(id); return
	var o: Node3D = p.objetos.lista[e.obj]
	if not o.seguro_por.has(id) and not p.objetos.pegar(id, e.obj): _largar(id); return
	p.objetos.mover(id, p.els[e.alvo].pos + Vector3.UP * 2.0); j.olhar_bot = o.centro(); j.arma.ponto = o.centro(); j.arma.ligar(true)

func _cofre(id: int, j: CharacterBody3D, e: Dictionary) -> void:
	if e.obj < 0 or e.t > 40.0: _largar(id); return
	var o: Node3D = p.objetos.lista[e.obj]
	if o.seguro_por.is_empty(): _largar(id); return
	if not o.seguro_por.has(id) and not p.objetos.pegar(id, e.obj): _largar(id); return
	var outro := Vector3.ZERO
	for q in o.seguro_por: if q != id: outro = o.seguro_por[q]
	p.objetos.mover(id, outro if outro != Vector3.ZERO else o.centro()); j.olhar_bot = o.centro(); j.arma.ponto = o.centro(); j.arma.ligar(true)
	var d = o.centro() - j.global_position; d.y = 0
	if d.length() > 7.0: j.direcao_bot = d.normalized()


func _sabotador(id: int, j: CharacterBody3D, e: Dictionary) -> bool:
	if p.h_sabotar <= 0.0 and randf() < 0.02:
		p.h_sabota(id, "%s:%d" % [p.SABOT.keys().pick_random(), randi() % 2])
	if p.h_matar.get(id, 99.0) > 0.0: return false
	var v: Node3D = null; var d := 26.0; var perto := 0
	for o in p.vivos_nos():
		if o.id in p.h_sabs: continue
		var l: float = o.global_position.distance_to(j.global_position)
		if l < 10.0: perto += 1
		var so := true
		for q in p.vivos_nos(): if q != o and q != j and q.global_position.distance_to(o.global_position) < 9.0: so = false
		if so and l < d: d = l; v = o
	if v == null: return false
	if d < 2.8 and perto <= 1:
		p.h_mata(id, v.id); _largar(id)
		var du := ""; for q in p.els: if p.els[q].tipo == "duto" and p.els[q].pos.distance_to(j.global_position) < 12.0: du = q
		if du != "" and p.els[du].pos.distance_to(j.global_position) < 4.0: p.h_duto(id, int(du.substr(1))); e.t = randf_range(3, 7); p.h_duto_ir(id, randi() % 2)
		else: _mandar(id, "x", "fugir", p.els[p.els.keys().filter(func(q): return p.els[q].tipo == "tarefa").pick_random()].pos)
		return true
	if e.fazer != "cacar" or randf() < 0.3: _largar(id); _mandar(id, "x", "cacar", v.global_position)
	return true


## Levou um susto de fantasma: larga a task e sai correndo.
func assustar(id: int) -> void:
	if not _pronto or not _b.has(id) or not _b[id].fazer in ["", "task"]: return
	_largar(id); _mandar(id, "x", "fugir", p.els[p.els.keys().filter(func(q): return p.els[q].tipo == "tarefa").pick_random()].pos)


## Só quem estava olhando de verdade sabe quem matou: perto, de frente e sem parede no meio.
func viu_morte(v: int, quem: int) -> void:
	var onde: Vector3 = p.jogs[quem].global_position
	for j in p.vivos_nos():
		if not j.bot or j.id in p.h_sabs or j.atordoado or j.no_duto >= 0 or j.id == v: continue
		var d: Vector3 = onde - j.global_position; d.y = 0.0
		if d.length() > (3.5 if p.emergs.has("apagao") else 14.0): continue
		if d.length() > 2.5 and Vector3(sin(j.rotation.y), 0, cos(j.rotation.y)).dot(d.normalized()) < 0.1: continue
		if not p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(j.global_position + Vector3.UP * 1.6, onde + Vector3.UP * 1.4, 1)).is_empty(): continue
		_viu[j.id] = {"quem": quem, "sala": p.nome_sala(p.sala_de(onde))}


func _falar(id: int, t: String, espera: float) -> void:
	await get_tree().create_timer(espera).timeout
	if p.fase == "reuniao" and p.jogs.has(id) and p.jogs[id].vivo: Rede.dizer_bot(id, t)

## Quem viu a morte tenta convencer os outros. Às vezes fala firme, às vezes se enrola.
func discutir(ordem: Array, tempo: float) -> void:
	_acusa = {}
	for id in _viu.keys(): if not id in ordem or not _viu[id].quem in ordem: _viu.erase(id)
	var k := 0; var passo := clampf(tempo * 0.2, 1.0, 5.0)
	for id in _viu:
		var q: int = _viu[id].quem; var nome: String = Rede.jogadores.get(q, {}).get("nome", "?"); var sala: String = _viu[id].sala; var c := randf()
		var f: Array = ["EU VI! Foi %s que matou, em %s! Tenho certeza!", "Votem em %s! Matou na minha frente em %s, eu juro!"] if c >= CONVENCE else ["acho que foi %s... estava em %s, mas nem sei direito", "hmm, %s tava estranho em %s... sei lá"]
		_falar(id, f.pick_random() % [nome, sala], passo * (0.6 + k)); k += 1
		if _acusa.is_empty(): _acusa = {"quem": q, "por": id, "c": c}
		elif _acusa.quem == q: _acusa.c = maxf(_acusa.c, c)
	if _acusa.is_empty(): return
	if _b.has(_acusa.quem): _falar(_acusa.quem, ["Mentira! Eu tava fazendo minha task!", "Eu?? Foi %s que matou e tá me culpando!" % Rede.jogadores.get(_acusa.por, {}).get("nome", "?"), "Nada a ver, tô limpo!"].pick_random(), passo * (1.2 + k))
	for id in ordem:
		if _b.has(id) and not _viu.has(id) and id != _acusa.quem and not id in p.h_sabs:
			_falar(id, ["Me convenceu, vou votar", "Faz sentido!", "Eu acredito"].pick_random() if _acusa.c >= CONVENCE else ["Isso não me convenceu...", "Sem prova eu não voto", "Você tá inventando"].pick_random(), passo * (2.0 + k)); return


## Ninguém sabe quem é o sabotador: sem testemunha, é pura sorte.
func votar(ordem: Array) -> void:
	for id in ordem:
		if not _b.has(id): continue
		var sab: bool = id in p.h_sabs; var ops := ordem.filter(func(i): return i != id and not (sab and i in p.h_sabs)); var alvo := 0
		if _viu.has(id): alvo = _viu[id].quem
		elif not _acusa.is_empty():
			if id == _acusa.quem: alvo = _acusa.por
			elif sab and _acusa.quem in p.h_sabs: alvo = 0
			elif _acusa.c >= CONVENCE and randf() < _acusa.c + 0.1: alvo = _acusa.quem
		elif randf() < 0.5 and not ops.is_empty(): alvo = ops.pick_random()
		get_tree().create_timer(randf_range(2.0, minf(18.0, Rede.regras.tempo_voto * 0.6))).timeout.connect(func(): if p.fase == "reuniao": p.h_vota(id, alvo))
	_viu = {}; _acusa = {}
