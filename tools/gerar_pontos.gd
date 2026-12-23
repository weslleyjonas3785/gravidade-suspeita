extends SceneTree
## Escolhe lugares livres junto às paredes para tarefas, dutos, válvulas e plataformas e grava dados/pontos.json.
##   godot --headless --path . -s tools/gerar_pontos.gd

const COR_W := 5.6
var js: Dictionary
var sp: PhysicsDirectSpaceState3D
var usados := []
var rng := RandomNumberGenerator.new()
var out := {}

func _initialize() -> void:
	rng.seed = 5
	js = JSON.parse_string(FileAccess.get_file_as_string("res://dados/mapa.json"))
	var m: Node3D = load("res://scenes/map.tscn").instantiate(); root.add_child(m)
	_ir(m)

func _livre(c: Vector3, s: Vector3, ry: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var b := BoxShape3D.new(); b.size = s; q.shape = b; q.collision_mask = 3
	q.transform = Transform3D(Basis(Vector3.UP, ry), c); return sp.intersect_shape(q, 1).is_empty()

## Pontos de parede da sala: {p, n (para dentro), ry}
func _parede(r: String) -> Array:
	var q := []
	for v in js.salas[r].poli: q.append(Vector2(v[0], v[1]))
	var res := []
	for i in q.size():
		var a: Vector2 = q[i]; var b: Vector2 = q[(i + 1) % q.size()]; var d := (b - a).normalized(); var l := a.distance_to(b); var n := Vector2(-d.y, d.x)
		var k := maxi(1, int(round(l / 6.5))); var s := 0.9
		while s < l - 0.9:
			var ok := true
			for j in k + 1:
				if absf(s - l * j / k) < 0.8: ok = false
			var p := a + d * s
			for o in js.passagens:
				if Vector2(o.p[0], o.p[1]).distance_to(p) < COR_W / 2 + 0.8: ok = false
			if ok: res.append({"p": p, "n": n, "ry": atan2(n.x, n.y), "s": minf(s, l - s), "l": l})
			s += 0.25
	return res

func _achar(r: String, larg: float, prof: float, sep: float, y0 := 0.06, alt := 2.2) -> Variant:
	var c := _parede(r)
	for i in range(c.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1); var t = c[i]; c[i] = c[j]; c[j] = t
	for w in c:
		if w.s < larg / 2: continue
		var ok := true
		for u in usados:
			if u.distance_to(w.p) < sep: ok = false
		if not ok: continue
		var ctr: Vector2 = w.p + w.n * (0.12 + prof / 2)
		if _livre(Vector3(ctr.x, y0 + alt / 2, ctr.y), Vector3(larg, alt, prof), w.ry):
			usados.append(w.p); return {"sala": r, "p": [snappedf(w.p.x, 0.001), snappedf(w.p.y, 0.001)], "ry": w.ry}
	return null

func _ir(m: Node3D) -> void:
	for i in 4: await physics_frame
	sp = root.world_3d.direct_space_state
	out = {"altos": [], "tarefas": [], "dutos": [], "valvulas": [], "disjuntor": null, "zonas": []}
	for r in js.salas:
		var d = _achar(r, 1.5, 1.0, 1.8, 0.06, 1.3)
		if d: out.dutos.append(d)
		else: print("SEM DUTO ", r)
	# plataformas altas (em cima) + alavanca (embaixo)
	for r in ["Armazem", "Laboratorio", "Oficina", "Deposito", "Refeitorio", "SalaDaCaldeira", "SalaMedica"]:
		if out.altos.size() == 4: break
		var c := _parede(r); var melhor = null
		for w in c:
			if w.s < 2.0 or w.l < 5: continue
			var ctr: Vector2 = w.p + w.n * 1.45; var fr: Vector2 = w.p + w.n * 3.9
			if _livre(Vector3(ctr.x, 5.25, ctr.y), Vector3(3.6, 1.95, 2.5), w.ry) and _livre(Vector3(ctr.x, 4.0, ctr.y), Vector3(3.8, 0.7, 2.5), w.ry) and _livre(Vector3(fr.x, 3.0, fr.y), Vector3(3.0, 5.8, 2.2), w.ry): melhor = w; break
		if melhor:
			usados.append(melhor.p); var al = _achar(r, 1.0, 1.4, 3.0)
			out.altos.append({"sala": r, "p": [melhor.p.x, melhor.p.y], "ry": melhor.ry, "alavanca": al}); print("alto ", r, " alavanca=", al != null)
	for r in js.salas:
		for i in 2:
			var v = _achar(r, 0.9, 1.1, 2.0)
			if v: out.valvulas.append(v)
			else: print("SEM VALVULA ", r)
		if r == "SalaDaCaldeira": out.disjuntor = _achar(r, 1.3, 1.2, 1.9)
		var n := 0
		for i in 4:
			var t = _achar(r, 1.45, 1.6, 1.7)
			if t: out.tarefas.append(t); n += 1
		var tent := 0; var c0 := Vector2(js.salas[r].centro[0], js.salas[r].centro[1])
		while n < 3 and tent < 800: # sem parede livre: terminal no meio da sala
			tent += 1; var p := c0 + Vector2(rng.randf_range(-11, 11), rng.randf_range(-7.5, 7.5)); var bom = r != "SalaCentral" or p.distance_to(c0) > 7.0
			for o in js.passagens:
				if Vector2(o.p[0], o.p[1]).distance_to(p) < 4.6: bom = false
			for u in usados:
				if u.distance_to(p) < 2.6: bom = false
			if bom and _livre(Vector3(p.x, 1.2, p.y + 0.7), Vector3(1.6, 2.2, 2.4), 0):
				usados.append(p); out.tarefas.append({"sala": r, "p": [snappedf(p.x, 0.01), snappedf(p.y, 0.01)], "ry": 0.0, "solto": true}); n += 1
		print(r, " tarefas=", n)
	# áreas livres no chão: entrega de caixa, exame, cofre
	for r in js.salas:
		var c := Vector2(js.salas[r].centro[0], js.salas[r].centro[1]); var q := PackedVector2Array()
		for v in js.salas[r].poli: q.append(Vector2(v[0], v[1]))
		var n := 0
		for k in 600:
			var p := c + Vector2(rng.randf_range(-13, 13), rng.randf_range(-8.5, 8.5)); var ok := Geometry2D.is_point_in_polygon(p, q)
			for o in js.passagens:
				if Vector2(o.p[0], o.p[1]).distance_to(p) < 5.0: ok = false
			for u in usados:
				if u.distance_to(p) < 3.2: ok = false
			if r == "SalaCentral" and p.distance_to(c) < 8.0: ok = false
			if ok and _livre(Vector3(p.x, 1.2, p.y), Vector3(3.2, 2.2, 3.2), 0):
				usados.append(p); out.zonas.append({"sala": r, "p": [snappedf(p.x, 0.01), snappedf(p.y, 0.01)]}); n += 1
				if n == 2: break
		print(r, " zonas=", n)
	FileAccess.open("res://dados/pontos.json", FileAccess.WRITE).store_string(JSON.stringify(out)); print("OK: pontos ", out.tarefas.size(), " tarefas ", out.dutos.size(), " dutos ", out.valvulas.size(), " valvulas disj=", out.disjuntor != null)
	m.free(); quit()
