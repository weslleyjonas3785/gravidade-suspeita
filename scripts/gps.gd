extends Node
## GPS: quando a task tem uma segunda parte em outro lugar, mostra o caminho com uma seta no alto da tela.

const T := preload("res://scripts/tema.gd")
const CEL := 1.0
const CHEGOU := 3.0
var p: Node3D
var ativo := {}            # {pos, titulo, sala} do destino, vazio = desligado
var dist := 0.0
var rumo := Vector3.ZERO   # próximo ponto do caminho
var _g := AStarGrid2D.new()
var _t := 0.0
var _dupla := {}           # task de dupla que comecei a mexer: {i, ate (ms)}
var _giro := 0.0


func _ready() -> void:
	_g.region = Rect2i(-68, -46, 136, 92); _g.cell_size = Vector2(CEL, CEL); _g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; _g.update()
	for x in range(-68, 68): for y in range(-46, 46):
		var ok := true
		for d in [Vector3.ZERO, Vector3(0.9, 0, 0), Vector3(-0.9, 0, 0), Vector3(0, 0, 0.9), Vector3(0, 0, -0.9)]: # longe das paredes
			if not p.dentro(Vector3(x, 0, y) * CEL + d): ok = false; break
		_g.set_point_solid(Vector2i(x, y), not ok)


func _perto(v: Vector3) -> Vector2i:
	var c := Vector2i(roundi(v.x / CEL), roundi(v.z / CEL)).clamp(Vector2i(-68, -46), Vector2i(67, 45))
	if not _g.is_point_solid(c): return c
	for r in range(1, 6): for x in range(-r, r + 1): for y in range(-r, r + 1):
		var q := c + Vector2i(x, y)
		if maxi(absi(x), absi(y)) == r and _g.is_in_boundsv(q) and not _g.is_point_solid(q): return q
	return c


func _destino() -> Dictionary:
	var j: Node3D = p.eu(); var eu: int = Rede.meu_id()
	if j == null or p.fase != "jogo" or j.no_duto >= 0 or (p.emergs.has("radio") and not p.sou_sab): return {}
	if p.cabos.has(eu): return {"pos": p.cabos[eu].fim, "titulo": "Ligue o cabo" if p.cabos[eu].tipo == "cabo" else "Regue a planta"}
	for t in p.tarefas:
		if t.dono == eu and t.tipo == "pendrive" and t.etapa == 1 and not t.feita: return {"pos": p.els[t.el].pos, "titulo": "Leve o pendrive"}
	# duplas: chegou em uma parte, a seta aponta para a outra
	var agora := Time.get_ticks_msec()
	for t in p.tarefas:
		if t.dono != 0 or t.feita or t.get("fora", false): continue
		if t.tipo in ["gerador", "cego"]:
			for k in 2:
				if j.global_position.distance_to(p.els[t["el2" if k else "el"]].pos) < 3.5: _dupla = {"i": t.i, "vai": t["el" if k else "el2"], "ate": agora + 45000}
		elif t.tipo == "cofre" and j.arma.ativa:
			var o: Node3D = p.objetos.de(eu)
			if o and o.pesado: return {"pos": t.pos, "titulo": "Leve o reator"}
	if _dupla.is_empty(): return {}
	var d: Dictionary = p.tarefas[_dupla.i]
	if d.feita or d.dono != 0 or d.get("fora", false) or agora > _dupla.ate: _dupla = {}; return {}
	return {"pos": p.els[_dupla.vai].pos, "titulo": {"pedal": "Gerador", "chave": "Chave do gerador", "cego": "Labirinto", "guia": "Mapa do labirinto"}[p.els[_dupla.vai].papel]}


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0: return
	_t = 0.2; ativo = _destino()
	if ativo.is_empty(): return
	var eu: Vector3 = p.eu().global_position; ativo.sala = p.sala_de(ativo.pos)
	var c := _g.get_point_path(_perto(eu), _perto(ativo.pos)); dist = 0.0; rumo = ativo.pos
	if c.size() > 1:
		for i in c.size() - 1: dist += c[i].distance_to(c[i + 1])
		if dist > 5.0: rumo = Vector3(c[mini(4, c.size() - 1)].x, 0, c[mini(4, c.size() - 1)].y)
	else: dist = Vector2(eu.x - ativo.pos.x, eu.z - ativo.pos.z).length()


## Desenhado pela tela da partida. Devolve a altura que ocupou.
func desenhar(h: Control, delta: float) -> float:
	if ativo.is_empty() or p.camera == null: return 0.0
	var eu: Vector3 = p.eu().global_position; var c := Vector2(h.size.x / 2.0, 66); var larg := 380.0; var r := Rect2(c.x - larg / 2, c.y, larg, 78)
	h.draw_style_box(T.caixa(Color(0.02, 0.06, 0.12, 0.86), Color("35e07a"), 3, 16, 0), r)
	var m := r.position + Vector2(44, 39); h.draw_circle(m, 31, Color("12803f")); var perto := dist < CHEGOU
	if perto: # chegou: alfinete pulando
		var q := m + Vector2(0, -4 - absf(sin(Time.get_ticks_msec() * 0.006)) * 7); h.draw_circle(q, 13, Color.WHITE); h.draw_colored_polygon(PackedVector2Array([q + Vector2(-11, 7), q + Vector2(11, 7), q + Vector2(0, 26)]), Color.WHITE); h.draw_circle(q, 5.5, Color("12803f"))
	else:
		var v := rumo - eu; var a: float = wrapf(p.camera.yaw - atan2(-v.x, -v.z), -PI, PI); _giro = lerp_angle(_giro, a, 1.0 - exp(-10.0 * delta))
		var b := PackedVector2Array(); for q in [Vector2(0, -25), Vector2(19, 18), Vector2(0, 8), Vector2(-19, 18)]: b.append(m + q.rotated(_giro))
		h.draw_colored_polygon(PackedVector2Array([b[0], b[1], b[2]]), Color.WHITE); h.draw_colored_polygon(PackedVector2Array([b[0], b[2], b[3]]), Color("c9ffdc"))
	h._txt(r.position + Vector2(88, 31), ativo.titulo, 20, Color.WHITE); h._txt(r.position + Vector2(88, 60), ("%s: chegou!" if perto else "%s  -  " + str(int(dist)) + " m") % p.nome_sala(ativo.sala), 19, Color("7dffab"))
	# alfinete em cima do lugar, quando estou na mesma sala
	var alto: Vector3 = Vector3(ativo.pos.x, 2.75, ativo.pos.z)
	if p.sala_de(eu) == ativo.sala and not p.camera.is_position_behind(alto):
		var s: Vector2 = p.camera.unproject_position(alto) * h.size / Vector2(h.get_viewport().get_visible_rect().size); s.y += sin(Time.get_ticks_msec() * 0.006) * 8.0
		if Rect2(Vector2.ZERO, h.size).grow(-20).has_point(s): h.draw_colored_polygon(PackedVector2Array([s + Vector2(-18, -26), s + Vector2(18, -26), s + Vector2(0, 4)]), Color("35e07a")); h.draw_polyline(PackedVector2Array([s + Vector2(-18, -26), s + Vector2(18, -26), s + Vector2(0, 4), s + Vector2(-18, -26)]), Color.WHITE, 3.0, true)
	return 88.0
