extends Node
## Bots do anfitrião: andam, fazem tasks, ajudam nas cooperativas, votam e podem ser o sabotador.

const CEL := 0.5
var p: Node3D
var _g := AStarGrid2D.new()
var _b := {}              # id -> estado
var _pronto := false
var _suspeita := {}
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
	var j: Node3D = p.jogs[id]; j.arma.ligar(false); j.olhar_bot = null; e.alvo = ""; e.fazer = ""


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
		for t in p.tarefas: if t.dono == 0 and t.tipo in ["altura", "cofre", "casal"] and not t.feita: t.fora = true
		p._progresso(); p._verificar()

func _fantasma(id: int, e: Dictionary, delta: float) -> void:
	e.t -= delta
	if e.t > 0.0: return
	e.t = randf_range(18, 32)
	for t in p.tarefas: if t.dono == id and not t.feita: p._conclui(id, t.i); return


func _andar(id: int, j: CharacterBody3D, e: Dictionary, delta: float) -> void:
	j.correr_bot = e.fazer in ["emerg", "coop", "fugir", "cacar", "levantar", "cofre", "pedal", "casal", "degrau"]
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
				if e.t > (12.0 if e.fazer == "emerg" else 9.0): _largar(id)
			elif e.t > {"valvula": 3.0, "disjuntor": 4.0, "porta": 5.0}.get(el.tipo, 1.0): p.h_segurou(id, e.alvo); _largar(id)
		"codigo":
			if e.t > 12.0: p.h_labirinto(id); _largar(id)
		"pedal":
			if fmod(e.t, 0.3) < delta: p.h_pedala(id)
			if e.t > 16.0: _largar(id)
		"casal": _casal(id, j, e)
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
		if j == null or not j.vivo or j.atordoado or id in usados or _b[id].fazer in ["levantar", "cofre", "casal", "pedal", "degrau", "puxar", "codigo"] or (id in p.h_sabs and randf() < 0.7): continue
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
	if e.fazer in ["levantar", "cofre", "coop", "emerg", "denuncia", "codigo", "pedal", "casal", "puxar", "degrau"]: return
	if _ajudar(id): return
	if e.fazer == "":
		var minhas: Array = p.tarefas.filter(func(t): return t.dono == id and not t.feita)
		if sab or minhas.is_empty(): minhas = p.tarefas.filter(func(t): return p.els[t.el].tipo == "tarefa")
		if minhas.is_empty(): return
		var t: Dictionary = minhas.pick_random(); e.dur = randf_range(7, 15); _mandar(id, t.el, "task", p.els[t.el].pos)


## Completa a parte que falta quando um humano está tentando uma task em equipe.
func _ajudar(id: int) -> bool:
	var j: Node3D = p.jogs[id]
	for t in p.tarefas:
		if t.dono != 0 or t.feita: continue
		if t.tipo == "gerador":
			var chave: bool = p.h_segurando.get("dupB", {}).size() > 0; var pedalando: bool = _b.values().any(func(q): return q.fazer == "pedal")
			if chave and not pedalando and p.h_energia < 0.3 and _perto_de(p.els.dupA.pos) == id: _mandar(id, "dupA", "pedal", p.els.dupA.pos); return true
			if p.h_energia > 0.05 and not chave and not _b.values().any(func(q): return q.alvo == "dupB") and _perto_de(p.els.dupB.pos) == id: _mandar(id, "dupB", "coop", p.els.dupB.pos); return true
			if not pedalando and randf() < 0.003: _mandar(id, "dupA", "pedal", p.els.dupA.pos); return true
		elif t.tipo == "cego" and randf() < 0.003: _mandar(id, "teclado", "codigo", p.els.teclado.pos); return true
		elif t.tipo == "casal":
			for o in p.objetos.lista:
				if o.pesado or not o.seguro_por.keys().any(func(q): return p.jogs.has(q) and not p.jogs[q].bot): continue
				for k in 2:
					if Vector2(o.global_position.x - p.els["casal%d" % k].pos.x, o.global_position.z - p.els["casal%d" % k].pos.z).length() > 3.0 or _perto_de(p.els["casal%d" % (1 - k)].pos) != id: continue
					var m := -1; var md := 99.0; var z: Vector3 = p.els["casal%d" % (1 - k)].pos
					for q in p.objetos.lista: if not q.pesado and q != o and q.seguro_por.is_empty() and q.global_position.distance_to(z) < md: md = q.global_position.distance_to(z); m = q.indice
					_mandar(id, "casal%d" % (1 - k), "casal", z + Vector3(0, 0, 3.4)); _b[id].obj = m; return true
		elif t.tipo == "altura":
			var al: Dictionary = p.els[t.el]
			for h in p.vivos_nos():
				if h.bot: continue
				var plano := Vector2(h.global_position.x - al.pos.x, h.global_position.z - al.pos.z).length()
				if plano > 10.0 or h.global_position.y < 0.3 or h.global_position.y > 4.2: continue
				var ap: Node3D = null
				for q in p.objetos.lista: if not q.pesado and q.em_cima(h.global_position): ap = q
				if ap == null: continue
				if ap.seguro_por.is_empty(): # primeiro: levanta o móvel onde a pessoa está
					if _perto_de(h.global_position) != id or _b.values().any(func(q): return q.fazer == "levantar" and q.t < 5.0): continue
					_mandar(id, t.el, "levantar", h.global_position + (j.global_position - h.global_position).normalized() * 5.0); _b[id].obj = ap.indice; _b[id].plat = t.el; return true
				# segundo: outro bot segura um móvel mais alto ao lado, entre a pessoa e a plataforma
				if ap.seguro_por.has(id) or ap.global_position.y < 0.8 or _b.values().any(func(q): return q.fazer == "degrau") or _perto_de(h.global_position) != id: continue
				var m := -1; var md := 22.0
				for q in p.objetos.lista: if not q.pesado and q != ap and q.seguro_por.is_empty() and minf(q.tamanho.x, q.tamanho.z) > 0.7 and q.global_position.distance_to(al.pos) < md: md = q.global_position.distance_to(al.pos); m = q.indice
				if m < 0: continue
				var o2: Node3D = p.objetos.lista[m]; _mandar(id, t.el, "degrau", o2.global_position + (j.global_position - o2.global_position).normalized() * 4.0); _b[id].obj = m; _b[id].plat = t.el; return true
		elif t.tipo == "cofre":
			for o in p.objetos.lista:
				if o.pesado and o.seguro_por.size() == 1 and not o.seguro_por.has(id) and _perto_de(o.global_position) == id: _mandar(id, "zcofre", "cofre", o.global_position + (j.global_position - o.global_position).normalized() * 5.0); _b[id].obj = o.indice; return true
	return false

## Levanta o objeto com o jogador em cima até onde o peso deixa, um passo antes do degrau.
func _levantar(id: int, j: CharacterBody3D, e: Dictionary) -> void:
	if e.obj < 0 or e.t > 60.0 or p.coop_de(e.plat).is_empty(): _largar(id); return
	var o: Node3D = p.objetos.lista[e.obj]; var al: Dictionary = p.els[e.plat]
	if e.t < 1.2: j.olhar_bot = o.centro(); return
	if not o.seguro_por.has(id) and not p.objetos.pegar(id, e.obj): _largar(id); return
	var ry: float = al.no.rotation.y; var n := Vector3(sin(ry), 0, cos(ry)); var beira: Vector3 = al.pos + n * (1.95 + 1.5 + maxf(o.tamanho.x, o.tamanho.z) * 0.5)
	beira.y = 9.0
	if Vector2(o.centro().x - beira.x, o.centro().z - beira.z).length() > 2.5 and o.centro().y < 1.6: beira = Vector3(o.centro().x, 9.0, o.centro().z)
	if e.t > 3.0 and not p.vivos_nos().any(func(h): return h.id != id and o.em_cima(h.global_position)):
		e.vazio = e.get("vazio", 0.0) + 0.016
		if e.vazio > 2.5: e.vazio = 0.0; _largar(id); return
	else: e.vazio = 0.0
	p.objetos.mover(id, beira); j.olhar_bot = o.centro(); j.arma.ponto = o.centro(); j.arma.ligar(true)

## Segura o segundo móvel no alto, encostado na plataforma: a pessoa pula nele e depois na plataforma.
func _degrau(id: int, j: CharacterBody3D, e: Dictionary) -> void:
	if e.obj < 0 or e.t > 45.0 or p.coop_de(e.plat).is_empty(): _largar(id); return
	var o: Node3D = p.objetos.lista[e.obj]; var al: Dictionary = p.els[e.plat]
	if not o.seguro_por.has(id) and not p.objetos.pegar(id, e.obj): _largar(id); return
	var ry: float = al.no.rotation.y; var n := Vector3(sin(ry), 0, cos(ry)); var v: Vector3 = al.pos + n * (1.8 + maxf(o.tamanho.x, o.tamanho.z) * 0.5); v.y = 3.5 - o.tamanho.y * 0.5
	p.objetos.mover(id, v); j.olhar_bot = o.centro(); j.arma.ponto = o.centro(); j.arma.ligar(true)

## Segura um objeto em cima do outro círculo.
func _casal(id: int, j: CharacterBody3D, e: Dictionary) -> void:
	if e.obj < 0 or e.t > 22.0 or p.coop_de("casal0").is_empty(): _largar(id); return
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


func viu_morte(v: int, quem: int) -> void:
	_suspeita = {}
	for j in p.vivos_nos():
		if j.id != v and j.global_position.distance_to(p.corpos[v].global_position) < 14.0: _suspeita[j.id] = 1.0 + (0.8 if j.id == quem else 0.0)


func votar(ordem: Array) -> void:
	for id in ordem:
		if not _b.has(id): continue
		var ops := ordem.filter(func(i): return i != id and not (id in p.h_sabs and i in p.h_sabs)); var alvo := 0
		var sus := ops.filter(func(i): return _suspeita.has(i))
		if sus.size() > 0 and randf() < 0.6: sus.sort_custom(func(a, b): return _suspeita[a] + randf() > _suspeita[b] + randf()); alvo = sus[0]
		elif randf() < 0.3: alvo = ops.pick_random()
		get_tree().create_timer(randf_range(2.0, minf(18.0, Rede.regras.tempo_voto * 0.6))).timeout.connect(func(): if p.fase == "reuniao": p.h_vota(id, alvo))
	_suspeita = {}
