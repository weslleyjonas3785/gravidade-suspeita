extends "res://tools/gerar_pontos.gd"
## Acrescenta em dados/pontos.json um par (carretel, tomada) em lados opostos de cada sala. Não mexe no resto.
func _ir(m: Node3D) -> void:
	for i in 4: await physics_frame
	sp = root.world_3d.direct_space_state; out = JSON.parse_string(FileAccess.get_file_as_string("res://dados/pontos.json"))
	for g in ["altos", "tarefas", "dutos", "valvulas", "zonas"]: for d in out[g]: usados.append(Vector2(d.p[0], d.p[1]))
	usados.append(Vector2(out.disjuntor.p[0], out.disjuntor.p[1])); out.cabos = []
	for r in js.salas:
		var bons := []
		for w in _parede(r):
			if w.s < 0.6 or usados.any(func(u): return u.distance_to(w.p) < 1.55): continue
			var c: Vector2 = w.p + w.n * 0.75
			if _livre(Vector3(c.x, 1.1, c.y), Vector3(1.0, 1.9, 1.3), w.ry): bons.append(w)
		var m1 = null; var m2 = null; var md := 0.0
		for a in bons: for b in bons: if a.p.distance_to(b.p) > md: md = a.p.distance_to(b.p); m1 = a; m2 = b
		if m1 and md > 6.0: out.cabos.append({"sala": r, "a": {"p": [m1.p.x, m1.p.y], "ry": m1.ry}, "b": {"p": [m2.p.x, m2.p.y], "ry": m2.ry}})
		print(r, " livres=", bons.size(), " dist=", snappedf(md, 0.1))
	FileAccess.open("res://dados/pontos.json", FileAccess.WRITE).store_string(JSON.stringify(out)); print("OK: cabos ", out.cabos.size()); m.free(); quit()
