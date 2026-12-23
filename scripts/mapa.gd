extends Control
## Mapa das salas. O sabotador clica para sabotar.

const T := preload("res://scripts/tema.gd")
var p: Node3D
var _esc := 9.0
var _org := Vector2.ZERO
var _areas := []           # [Rect2, tipo, arg, nome]
var _f: Font


func _ready() -> void: set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP if p.sou_sab else Control.MOUSE_FILTER_IGNORE; _f = get_theme_default_font()
func _process(_d: float) -> void: queue_redraw()
func _pt(v: Vector2) -> Vector2: return _org + v * _esc
func _p3(v: Vector3) -> Vector2: return _pt(Vector2(v.x, v.z))

func _txt(pos: Vector2, t: String, tam: int, cor := Color.WHITE) -> void:
	var w := _f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x; draw_string_outline(_f, pos - Vector2(w / 2, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0, 0, 0, 0.8)); draw_string(_f, pos - Vector2(w / 2, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and p.sou_sab:
		accept_event()
		for a in _areas:
			if a[0].has_point(e.position): p._pedir("h_sabota", [a[1]]); Som.tocar("clique"); return

func _draw() -> void:
	_areas = []; var s := size; var pode: bool = p.sou_sab and p.eu() and p.eu().vivo
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.12, 0.01, 0.03, 0.8) if pode else Color(0.01, 0.03, 0.09, 0.78))
	_esc = minf(s.x * 0.86 / 132.0, s.y * 0.74 / 84.0); _org = Vector2(s.x / 2, s.y * 0.5 + 6)
	for q in p.mapa.corredores:
		var pl := PackedVector2Array()
		for v in q: pl.append(_pt(Vector2(v[0], v[1])))
		draw_colored_polygon(pl, Color(0.25, 0.3, 0.45))
	var mouse := get_local_mouse_position(); var dica := ""; var botoes := []
	for r in p.mapa.salas:
		var pl := PackedVector2Array(); for v in p.mapa.salas[r].poli: pl.append(_pt(Vector2(v[0], v[1])))
		var cor := Color(p.mapa.salas[r].cor).darkened(0.55)
		for k in p.COM_SALA: if p.emergs.has(k) and p.emergs[k].sala == r: cor = Color(0.7, 0.1, 0.1) if fmod(Time.get_ticks_msec() * 0.002, 1.0) < 0.5 else Color(0.2, 0.3, 0.6)
		draw_colored_polygon(pl, cor); pl.append(pl[0]); draw_polyline(pl, Color(p.mapa.salas[r].cor), 2.5, true); var c := _pt(Vector2(p.mapa.salas[r].centro[0], p.mapa.salas[r].centro[1])); _txt(c + Vector2(0, -3), p.mapa.salas[r].titulo, 15)
		if pode:
			for k in 2:
				var q: Array = p.SABOT[r][k]; var arg: String = "%s:%d" % [r, k]; var gastos: int = p.usos.get(arg, 0); var b := Rect2(c + Vector2(-86, 6 + k * 29), Vector2(172, 26)); var h := b.has_point(mouse); var at: bool = p.emergs.has(q[0]); var fim: bool = gastos >= p.USOS; var livre: bool = not fim and not at and p.recarga_sab <= 0.0 and (q[0] != "caldeira" or p.emergs.is_empty())
				botoes.append([b, q, gastos, h, at, fim, livre]); if livre: _areas.append([b, arg])
				if h: dica = "%s: %s" % [p.EMERG[q[0]].nome.capitalize(), p.EMERG[q[0]].dica] if q[0] != "alarme" else "Alarme falso: todos acham que a usina vai explodir e correm para a Caldeira"
	# tasks
	var vistos := {}
	for t in p.tarefas:
		if t.feita or (t.dono != 0 and t.dono != Rede.meu_id() and not pode): continue
		var e: String = t.el
		if vistos.has(e): continue
		var q := _p3(p.els[e].pos)
		if pode and t.dono != Rede.meu_id(): continue
		var c := T.AMARELO if t.dono != 0 else Color(1.0, 0.5, 0.95); draw_circle(q, 11, Color(0, 0, 0, 0.6)); draw_circle(q, 9, c); _txt(q + Vector2(0, 6), "!" if t.dono != 0 else "2", 16, Color.WHITE)
		var ex := {"dupA": "dupB", "teclado": "visor", "casal0": "casal1"}
		if ex.has(e): var q2 := _p3(p.els[ex[e]].pos); draw_circle(q2, 9, c); _txt(q2 + Vector2(0, 6), "2", 16)
	for k in p.emergs:
		var als := []
		for id in p.els:
			var el: Dictionary = p.els[id]
			if (k == "inundacao" and el.tipo == "valvula" and el.sala == p.emergs[k].sala and not id in p.emergs[k].feitas) or (p.EM_DUPLA.has(k) and el.tipo == "valvula" and el.sala == p.EM_DUPLA[k]) or (k == "apagao" and id == "disj"): als.append(_p3(el.pos))
		for a in als: draw_circle(a, 12 + sin(Time.get_ticks_msec() * 0.01) * 3, T.VERMELHO); _txt(a + Vector2(0, 7), "X", 18)
	if pode: for i in p.pontos.dutos.size(): var q := _p3(p.els["d%d" % i].pos); draw_rect(Rect2(q - Vector2(8, 6), Vector2(16, 12)), Color(0.7, 0.72, 0.8)); for k in 3: draw_line(q + Vector2(-7, -3 + k * 3), q + Vector2(7, -3 + k * 3), Color.BLACK, 1.0)
	var j = p.eu()
	if j: var q := _p3(j.global_position); var f := Vector2(sin(j.rotation.y), cos(j.rotation.y)); draw_circle(q, 10, Color.WHITE); draw_circle(q, 8, Config.CORES[j.info.cor]); draw_line(q, q + f * 18, Color.WHITE, 3.0)
	# botões de sabotagem: barra enchendo = recarregando; bolinhas = usos que restam
	for q in botoes:
		var b: Rect2 = q[0]; draw_rect(b, Color(0.12, 0.12, 0.15) if q[5] else (Color(0.95, 0.2, 0.12) if q[3] and q[6] else Color(0.3, 0.05, 0.07)))
		if q[4]: draw_rect(b, Color(0.55, 0.45, 0.05))
		elif not q[5] and p.recarga_sab > 0.0: draw_rect(Rect2(b.position, Vector2(b.size.x * (1.0 - p.recarga_sab / 20.0), b.size.y)), Color(0.62, 0.12, 0.1))
		draw_rect(b, Color(0.35, 0.35, 0.4) if q[5] else T.VERMELHO, false, 2.0); _txt(b.position + Vector2(b.size.x / 2 - 12, 18), q[1][1], 13, Color(1, 1, 1, 0.35) if q[5] else Color.WHITE)
		for u in p.USOS: draw_circle(b.position + Vector2(b.size.x - 21 + u * 12, 13), 4.5, T.AMARELO if u < p.USOS - q[2] else Color(0, 0, 0, 0.7))
	_txt(Vector2(s.x / 2, 40), "MAPA DO SABOTADOR: clique no que quer sabotar" if pode else "MAPA", 28, T.VERMELHO if pode else T.LINHA)
	if pode:
		_txt(Vector2(s.x / 2, s.y - 50), "Recarregando: %d s" % ceil(p.recarga_sab) if p.recarga_sab > 0 else (dica if dica != "" else "Pronto para sabotar"), 19, T.AMARELO)
	else: _txt(Vector2(s.x / 2, s.y - 40), "Amarelo: suas tasks    Rosa: tasks em equipe    [%s] fechar" % Config.tecla("mapa"), 18)
