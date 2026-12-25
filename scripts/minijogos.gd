extends Control
## Tasks individuais: cada uma abre uma janela que cobre quase toda a tela.
## Cada tipo tem _ini_ (começo), _pro_ (tempo), _clk_ (clique) e _des_ (desenho).

signal terminou(ok: bool)

const T := preload("res://scripts/tema.gd")
const TITULO := {
	"nucleo": ["ACALMAR O NÚCLEO", "O núcleo acordou irritado. Faça carinho nele devagar com o mouse. Movimento rápido assusta!"],
	"orbita": ["ESTILINGUE ESPACIAL", "Puxe o satélite para trás e solte. Use a gravidade do planeta para chegar à estação."],
	"pilha": ["GUINDASTE BÊBADO", "Clique para soltar a caixa. Empilhe 5 sem deixar cair."],
	"ima": ["PESCARIA DE PARAFUSOS", "Leve 5 parafusos até o balde com o ímã. Não encoste nos patinhos!"],
	"gosmas": ["CRECHE DE GOSMAS", "Clique para virar a comporta: verdes para a esquerda, rosas para a direita. Salve 10."],
	"robo": ["REANIMAR O ROBÔ", "Clique quando o anel encostar no coração. Acerte 6 batidas."],
	"vazamento": ["MARTELAR VAZAMENTOS", "Clique 2 vezes em cada vazamento antes que ele estoure. Conserte 12."],
	"sopa": ["SOPA SEM GRAVIDADE", "Pegue na panela só o que está na receita. Meia velha estraga tudo!"],
	"rato": ["RATO-ROBÔ NO ESCURO", "Segure o clique para o ratinho seguir a sua luz. Encontre o queijo."],
	"danca": ["O ROBÔ FORA DO RITMO", "Um dos robôs dança diferente dos outros. Clique nele. São 3 rodadas."],
	"baixar": ["BAIXAR ARQUIVOS", "Arraste o pendrive até a entrada. Depois esmague os vírus: com vírus na tela, nada baixa!"],
	"enviar": ["ENVIAR ARQUIVOS", "Arraste o pendrive até a entrada. Depois mexa o mouse e mantenha a antena dentro do sinal verde."],
	"segredo": ["O COFRE FALA BAIXINHO", "Gire o disco com o mouse em volta dele. Quanto mais perto do número, mais o cofre treme. Pare em cima! São 3 números."],
	"lente": ["CÂMERA MELECADA", "Segure o clique e esfregue até limpar tudo. Cuidado: a gosma do teto cai de novo!"],
	"solda": ["SOLDAR A RACHADURA", "Segure o clique em cima da brasa e acompanhe a rachadura sem sair dela. Se escapar, abre de novo."],
	"cego": ["LABIRINTO INVISÍVEL", "Você não vê as paredes! Seu parceiro vê o mapa (%s) e manda setas para você. Ande com as setas ou WASD."],
	"guia": ["MAPA DO LABIRINTO", "Mande setas (clique ou WASD) para guiar o ponto azul, que está em outra sala (%s), até a estrela."],
}
## Estas tampam tudo em volta até terminar; as outras abrem uma tela menor, de lado, e dá para ver quem chega.
const FECHADAS := ["nucleo", "gosmas", "robo", "rato", "danca", "cego", "baixar", "enviar", "segredo", "lente", "solda"]
const W := 1320.0
const H := 620.0

var tipo := ""
var p: Node3D
var semente := 1
var el := ""              # painel e número da task (nas de dupla)
var ti := -1
var _tela: Control
var _d := {}
var _t := 0.0
var _apertado := false
var _fim := -1.0
var _f: Font
var _treme := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); theme = T.tema(); _f = get_theme_default_font(); mouse_filter = Control.MOUSE_FILTER_STOP
	var fechada: bool = tipo in FECHADAS; var fd := ColorRect.new(); fd.color = Color(0.0, 0.0, 0.0, 1.0) if fechada else Color(0, 0, 0, 0.0); fd.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); fd.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(fd)
	var c := CenterContainer.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(c); var v := T.coluna(8)
	if fechada: c.add_child(v)
	else: # tela pequena à esquerda
		var fundo := PanelContainer.new(); fundo.add_child(v); c.add_child(fundo); c.resized.connect(func(): c.pivot_offset = Vector2(0, c.size.y * 0.62)); c.pivot_offset = Vector2(0, size.y * 0.62); c.scale = Vector2.ONE * 0.62
	var l := T.linha(); v.add_child(l); var r := T.rotulo(TITULO[tipo][0], 34, T.LINHA); r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.add_child(r); l.add_child(T.botao("Fechar (Esc)", cancelar, 150))
	v.add_child(T.rotulo(TITULO[tipo][1] % p.els[el].outra if tipo in ["cego", "guia"] and p and p.els.has(el) else TITULO[tipo][1].replace(" (%s)", ""), 21, Color(1, 1, 1, 0.85)))
	var pn := PanelContainer.new(); pn.add_theme_stylebox_override("panel", T.caixa(Color("0b1020"), T.LINHA, 3, 12, 4)); v.add_child(pn)
	_tela = Control.new(); _tela.custom_minimum_size = Vector2(W, H); _tela.clip_contents = true; pn.add_child(_tela); _tela.draw.connect(_desenhar); _tela.gui_input.connect(_mouse); call("_ini_" + tipo)


func cancelar() -> void:
	if _fim < 0.0: terminou.emit(false)
func _ganhou() -> void:
	if _fim < 0.0: _fim = 0.9; Som.tocar("carregada")
func _errou() -> void: Som.tocar("erro"); _treme = 0.3
func _m() -> Vector2: return _tela.get_local_mouse_position()

func _process(d: float) -> void:
	_t += d; _treme = maxf(_treme - d, 0.0)
	if _fim >= 0.0:
		_fim -= d
		if _fim < 0.0: set_process(false); terminou.emit(true); return
	elif has_method("_pro_" + tipo): call("_pro_" + tipo, minf(d, 0.05))
	_tela.queue_redraw()

func _mouse(e: InputEvent) -> void:
	if _fim < 0.0 and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_apertado = e.pressed
		if has_method("_clk_" + tipo): call("_clk_" + tipo, e.position, e.pressed)

func _txt(q: Vector2, t: String, tam := 20, cor := Color.WHITE) -> void:
	var o := q - Vector2(_f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x / 2, -tam * 0.35); _tela.draw_string_outline(_f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0, 0, 0, 0.6)); _tela.draw_string(_f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
func _barra(v: float, cor := T.VERDE) -> void: _tela.draw_rect(Rect2(W / 2 - 250, 18, 500, 22), Color(0, 0, 0, 0.6)); _tela.draw_rect(Rect2(W / 2 - 247, 21, 494 * clampf(v, 0, 1), 16), cor); _tela.draw_rect(Rect2(W / 2 - 250, 18, 500, 22), Color(1, 1, 1, 0.5), false, 2.0)
func _olhos(c: Vector2, r: float, olhar := Vector2.ZERO, feliz := false) -> void:
	for s in [-1, 1]:
		var o := c + Vector2(s * r * 0.38, -r * 0.1)
		if feliz: _tela.draw_arc(o, r * 0.15, PI, TAU, 12, Color.BLACK, r * 0.06)
		else: _tela.draw_circle(o, r * 0.19, Color.WHITE); _tela.draw_circle(o + olhar * r * 0.08, r * 0.1, Color.BLACK)

func _desenhar() -> void:
	if _treme > 0.0: _tela.draw_set_transform(Vector2(randf_range(-7, 7), randf_range(-7, 7)))
	call("_des_" + tipo); _tela.draw_set_transform(Vector2.ZERO)
	if _treme > 0.0: _tela.draw_rect(Rect2(0, 0, W, H), Color(1, 0.1, 0.05, _treme * 0.7))
	if _fim >= 0.0: _tela.draw_rect(Rect2(0, 0, W, H), Color(0.05, 0.6, 0.3, 0.45)); _txt(Vector2(W / 2, H / 2), "TASK CONCLUÍDA!", 72, Color.WHITE)

# ================= núcleo =================
func _ini_nucleo() -> void: _d = {"v": 0.08, "raiva": 0.0, "u": Vector2.ZERO, "vel": 0.0, "cor": []}
func _pro_nucleo(d: float) -> void:
	var m := _m(); var v: float = m.distance_to(_d.u) / maxf(d, 0.004); _d.u = m; _d.vel = lerpf(_d.vel, v, 0.15); var c := Vector2(W / 2, H / 2 + 20)
	if m.distance_to(c) < 200.0 and _d.vel > 40.0:
		if _d.vel < 850.0:
			_d.v += d * 0.13
			if randf() < d * 5: _d.cor.append([m, 1.0])
		elif _d.vel > 1500.0: 
			_d.v = maxf(_d.v - d * 0.5, 0.0)
			if _d.raiva <= 0.0: _errou()
	if _d.vel > 1500.0 and m.distance_to(c) < 200.0: _d.raiva = 0.6
	_d.raiva = maxf(_d.raiva - d, 0.0); _d.v = maxf(_d.v - d * 0.012, 0.0)
	for q in _d.cor: q[0].y -= d * 90; q[1] -= d
	_d.cor = _d.cor.filter(func(q): return q[1] > 0.0)
	if _d.v >= 1.0: _ganhou()
func _des_nucleo() -> void:
	var c := Vector2(W / 2, H / 2 + 20); var bravo: bool = _d.raiva > 0.0; var cor := Color("ff3a20").lerp(Color("35d8ff"), _d.v) if not bravo else Color("ff2010"); var tr := (1.0 - float(_d.v)) * 6.0 + (12.0 if bravo else 0.0); var o := c + Vector2(sin(_t * 37), cos(_t * 31)) * tr
	for i in 5: _tela.draw_circle(o, 260 - i * 20 + sin(_t * 3 + i) * 8, Color(cor, 0.06))
	for i in 14: var a = i * TAU / 14 + _t * (0.3 + (1.0 - _d.v)); _tela.draw_line(o + Vector2.from_angle(a) * 165, o + Vector2.from_angle(a) * (195 + sin(_t * 9 + i * 2) * 25 * (1.2 - _d.v)), cor, 9.0)
	_tela.draw_circle(o, 170, cor.darkened(0.3)); _tela.draw_circle(o, 156, cor); _tela.draw_circle(o + Vector2(-50, -60), 34, Color(1, 1, 1, 0.3)); _olhos(o, 150, (_m() - o).normalized(), _d.v > 0.75 and not bravo)
	if bravo or _d.v < 0.4: _tela.draw_arc(o + Vector2(0, 85), 36, PI + 0.3, TAU - 0.3, 16, Color.BLACK, 8.0); for s in [-1, 1]: _tela.draw_line(o + Vector2(s * 90, -75), o + Vector2(s * 30, -48), Color.BLACK, 9.0)
	else: _tela.draw_arc(o + Vector2(0, 35), 45, 0.3, PI - 0.3, 16, Color.BLACK, 8.0)
	for q in _d.cor: for s in [-1, 1]: _tela.draw_circle(q[0] + Vector2(s * 6, 0), 8, Color(1, 0.4, 0.6, q[1])); _tela.draw_colored_polygon(PackedVector2Array([q[0] + Vector2(-13, 3), q[0] + Vector2(13, 3), q[0] + Vector2(0, 18)]), Color(1, 0.4, 0.6, q[1]))
	_tela.draw_circle(_m(), 16, Color(1, 0.85, 0.7, 0.9)); _barra(_d.v, cor)

# ================= órbita =================
func _ini_orbita() -> void:
	_d = {"pl": Vector2(randf_range(560, 700), randf_range(210, 420)), "alvo": Vector2(1190, [110, 510].pick_random()), "s": Vector2(170, 310), "v": Vector2.ZERO, "voa": false, "puxa": false, "ast": [], "ras": [], "t": 0.0}
	for i in 40: _d.ast.append([Vector2(randf() * W, randf() * H), randf_range(1, 3)])
func _grav(q: Vector2) -> Vector2: var r: Vector2 = _d.pl - q; return r.normalized() * minf(5200000.0 / maxf(r.length_squared(), 1500.0), 1800.0)
func _clk_orbita(q: Vector2, on: bool) -> void:
	if _d.voa: return
	if on and q.distance_to(_d.s) < 70: _d.puxa = true
	elif not on and _d.puxa: _d.puxa = false; _d.v = (Vector2(170, 310) - _puxado()) * 4.6; _d.s = Vector2(170, 310); _d.voa = true; _d.t = 0.0; _d.ras = []; Som.tocar("feixe_inicio", -4.0)
func _puxado() -> Vector2: return Vector2(170, 310) + (_m() - Vector2(170, 310)).limit_length(150)
func _pro_orbita(d: float) -> void:
	if not _d.voa: return
	for k in 4: _d.v += _grav(_d.s) * d / 4; _d.s += _d.v * d / 4
	_d.t += d; _d.ras.append(_d.s)
	if _d.s.distance_to(_d.alvo) < 52: _ganhou(); return
	if _d.s.distance_to(_d.pl) < 74 or _d.t > 7.0 or not Rect2(-250, -250, W + 500, H + 500).has_point(_d.s): _errou(); _d.voa = false; _d.s = Vector2(170, 310)
func _des_orbita() -> void:
	for a in _d.ast: _tela.draw_circle(a[0], a[1], Color(1, 1, 1, 0.5 + 0.4 * sin(_t * 2 + a[0].x)))
	for i in 4: _tela.draw_arc(_d.pl, 100 + i * 45 - fmod(_t * 22, 45), 0, TAU, 50, Color(0.6, 0.4, 1, 0.22), 2.0)
	_tela.draw_circle(_d.pl, 74, Color("7a4de0")); _tela.draw_circle(_d.pl + Vector2(-20, -18), 18, Color("5b36b4")); _tela.draw_circle(_d.pl + Vector2(26, 22), 12, Color("5b36b4")); _tela.draw_arc(_d.pl, 104, 0.3, 2.9, 30, Color("e8c060"), 8.0)
	var a: Vector2 = _d.alvo; _tela.draw_arc(a, 50 + sin(_t * 5) * 3, 0, TAU, 40, T.VERDE, 6.0); _tela.draw_rect(Rect2(a - Vector2(16, 16), Vector2(32, 32)), Color("d8dce8")); for s in [-1, 1]: _tela.draw_rect(Rect2(a + Vector2(s * 34 - 14, -10), Vector2(28, 20)), Color("2f7be8"))
	var o := Vector2(170, 310); var s: Vector2 = _d.s
	if _d.puxa:
		s = _puxado(); var v := (o - s) * 4.6; var q := o
		for i in 46:
			for k in 2: v += _grav(q) * 0.0125; q += v * 0.0125
			if i % 2 == 0: _tela.draw_circle(q, 4.0 - i * 0.05, Color(1, 1, 1, 0.75 - i * 0.012))
	for k in [-1, 1]: if not _d.voa: _tela.draw_line(o + Vector2(0, k * 46), s, Color("e8a13a"), 6.0)
	for r in _d.ras: _tela.draw_circle(r, 3, Color(0.4, 0.85, 1, 0.5))
	_tela.draw_circle(o + Vector2(0, -46), 9, Color("8a5a32")); _tela.draw_circle(o + Vector2(0, 46), 9, Color("8a5a32")); _tela.draw_circle(s, 24, Color("c9ced9")); _tela.draw_circle(s, 13, T.LINHA); _tela.draw_line(s, s + Vector2(-20, -30), Color("c9ced9"), 4.0)

# ================= pilha =================
func _ini_pilha() -> void: _d = {"p": [W / 2], "cai": null, "bx": 0.0}
func _py(i: int) -> float: return H - 40.0 - i * 76.0
func _pro_pilha(d: float) -> void:
	var n: int = _d.p.size(); _d.bx = W / 2 + sin(_t * (1.5 + n * 0.17)) * 330.0 + sin(_t * 4.1) * 40.0
	if _d.cai != null:
		_d.cai.y += d * 900.0
		if _d.cai.y >= _py(n) - 38.0:
			var dx: float = _d.cai.x - _d.p[-1]
			if absf(dx) < 78.0: _d.p.append(_d.cai.x); Som.tocar("impacto", -4.0, 1.2)
			else:
				_errou()
				if n > 1: _d.p.pop_back()
			_d.cai = null
			if _d.p.size() >= 6: _ganhou()
func _clk_pilha(_q: Vector2, on: bool) -> void:
	if on and _d.cai == null: _d.cai = Vector2(_d.bx, 120.0)
func _cxa(c: Vector2, base := false) -> void:
	var w := 170.0 if base else 140.0; _tela.draw_rect(Rect2(c - Vector2(w / 2, 36), Vector2(w, 72)), Color("6d749c") if base else Color("c8893f")); _tela.draw_rect(Rect2(c - Vector2(w / 2, 36), Vector2(w, 72)), Color(0, 0, 0, 0.5), false, 4.0)
	if not base: _tela.draw_line(c + Vector2(-w / 2, -36), c + Vector2(w / 2, 36), Color("9a6428"), 8.0); _tela.draw_rect(Rect2(c - Vector2(22, 12), Vector2(44, 24)), Color("e8d9b0"))
func _des_pilha() -> void:
	_tela.draw_rect(Rect2(0, H - 6, W, 6), T.AMARELO); var bal = sin(_t * 2.2) * _d.p.size() * 0.9
	for i in _d.p.size(): _cxa(Vector2(_d.p[i] + bal * i, _py(i)), i == 0)
	_tela.draw_rect(Rect2(0, 0, W, 16), Color("e8a13a")); _tela.draw_line(Vector2(_d.bx, 0), Vector2(_d.bx, 84), Color("aab0c0"), 5.0); _tela.draw_rect(Rect2(_d.bx - 40, 0, 80, 28), T.AMARELO); _tela.draw_arc(Vector2(_d.bx, 76), 14, 0, PI, 12, Color("d8dce8"), 6.0)
	if _d.cai != null: _cxa(_d.cai)
	else: _cxa(Vector2(_d.bx, 120))
	_txt(Vector2(120, 60), "%d de 5" % (_d.p.size() - 1), 34, T.VERDE)

# ================= ímã =================
func _ini_ima() -> void:
	_d = {"q": Vector2(W / 2, 200), "v": Vector2.ZERO, "tem": -1, "par": [], "pato": [], "n": 0}
	for i in 6: _d.par.append(Vector2(90 + i * 165 + randf_range(-25, 25), H - 40))
	for i in 5: _d.pato.append([Vector2(170 + i * 165 + randf_range(-12, 12), H - 46), randf() * TAU])
func _pro_ima(d: float) -> void:
	var a := Vector2(clampf(_m().x, 30, W - 30), 20.0); var com := clampf(_m().y, 90, H - 40) - 20.0; var r: Vector2 = _d.q - a; _d.v.y += 1500.0 * d; _d.v += -r.normalized() * (r.length() - com) * 60.0 * d * 8.0; _d.v.x += (a.x - _d.q.x) * 26.0 * d; _d.v *= exp(-3.4 * d); _d.v = _d.v.limit_length(1300.0); _d.q += _d.v * d
	if _d.q.y < 70.0: _d.q.y = 70.0; _d.v.y = maxf(_d.v.y, 0.0) # a corda nunca vira para cima
	if _d.q.x < 30.0 or _d.q.x > W - 30.0: _d.q.x = clampf(_d.q.x, 30.0, W - 30.0); _d.v.x *= -0.4
	for i in _d.par.size():
		if _d.tem < 0 and _d.par[i].x > 0 and _d.q.distance_to(_d.par[i]) < 46: _d.tem = i; Som.tocar("voto")
	if _d.tem >= 0: _d.par[_d.tem] = _d.q + Vector2(0, 34)
	for t in _d.pato:
		t[0].y = H - 46 - absf(sin(_t * 1.6 + t[1])) * 60.0
		if _d.q.distance_to(t[0]) < 56:
			_errou(); _d.v = Vector2(signf(_d.q.x - t[0].x) * 500, -700)
			if _d.tem >= 0: _d.par[_d.tem] = Vector2(clampf(_d.q.x, 60, 950), H - 40); _d.tem = -1
	if _d.tem >= 0 and _d.q.x > 1130 and _d.q.y > 280: _d.par[_d.tem] = Vector2(-99, 0); _d.tem = -1; _d.n += 1; Som.tocar("tarefa_ok", -6.0); if _d.n >= 5: _ganhou()
func _des_ima() -> void:
	_tela.draw_rect(Rect2(0, H - 22, W, 22), Color("3a4060")); _tela.draw_colored_polygon(PackedVector2Array([Vector2(1110, 400), Vector2(1290, 400), Vector2(1265, H - 22), Vector2(1135, H - 22)]), Color("5b6184")); _tela.draw_rect(Rect2(1100, 390, 200, 18), Color("8d93b4")); _txt(Vector2(1200, 500), "%d de 5" % _d.n, 34, T.VERDE)
	for q in _d.par: if q.x > 0: _tela.draw_circle(q, 15, Color("c9ced9")); _tela.draw_rect(Rect2(q + Vector2(-6, -4), Vector2(12, 34)), Color("9aa0b4")); _tela.draw_circle(q, 7, Color("6d7182"))
	for t in _d.pato: var q: Vector2 = t[0]; _tela.draw_circle(q, 26, Color("ffd93a")); _tela.draw_circle(q + Vector2(18, -26), 17, Color("ffd93a")); _tela.draw_colored_polygon(PackedVector2Array([q + Vector2(32, -30), q + Vector2(52, -24), q + Vector2(32, -18)]), Color("ff7a1a")); _tela.draw_circle(q + Vector2(23, -30), 4, Color.BLACK)
	var o: Vector2 = _d.q; _tela.draw_line(Vector2(clampf(_m().x, 30, W - 30), 0), o + Vector2(0, -34), Color("aab0c0"), 4.0); _tela.draw_arc(o, 26, PI, TAU, 20, Color("d8333a"), 20.0); for s in [-1, 1]: _tela.draw_rect(Rect2(o + Vector2(s * 26 - 10, 0), Vector2(20, 16)), Color("d8333a")); _tela.draw_rect(Rect2(o + Vector2(s * 26 - 10, 16), Vector2(20, 14)), Color.WHITE)

# ================= gosmas =================
func _ini_gosmas() -> void: _d = {"g": [], "lado": 1, "n": 0, "prox": 0.3}
func _clk_gosmas(_q: Vector2, on: bool) -> void:
	if on: _d.lado = -_d.lado; Som.tocar("clique")
func _pro_gosmas(d: float) -> void:
	_d.prox -= d
	if _d.prox <= 0.0: _d.prox = randf_range(0.85, 1.35); _d.g.append({"q": Vector2(W / 2, -30), "c": randi() % 2, "l": 0, "f": randf() * 9})
	for g in _d.g:
		if g.q.y > 330.0 and g.l == 0: g.l = _d.lado
		g.q += Vector2(g.l * 330.0, 235.0 if g.l == 0 else 150.0) * d
		if g.q.y > H - 90.0:
			if (g.l < 0) == (g.c == 0): _d.n += 1; Som.tocar("voto", -4.0, 1.3)
			else: _d.n = maxi(_d.n - 2, 0); _errou()
			g.q.y = 9999.0
	_d.g = _d.g.filter(func(g): return g.q.y < 5000.0)
	if _d.n >= 10: _ganhou()
func _gosma(q: Vector2, c: Color, f: float) -> void:
	var a := 1.0 + sin(_t * 7 + f) * 0.12; _tela.draw_set_transform(q, 0, Vector2(1.0 / a, a)); _tela.draw_circle(Vector2.ZERO, 32, c.darkened(0.25)); _tela.draw_circle(Vector2(0, -2), 28, c); _tela.draw_circle(Vector2(-10, -13), 6, Color(1, 1, 1, 0.5)); _olhos(Vector2(0, 2), 27); _tela.draw_arc(Vector2(0, 9), 6, 0.2, PI - 0.2, 8, Color.BLACK, 2.5); _tela.draw_set_transform(Vector2.ZERO)
func _des_gosmas() -> void:
	for s in [-1, 1]: _tela.draw_line(Vector2(W / 2 + s * 52, 0), Vector2(W / 2 + s * 52, 280), Color("8d93b4"), 14.0)
	for q in [[60.0, Color("4fe06a")], [W - 380.0, Color("ff7ac0")]]: _tela.draw_rect(Rect2(q[0], H - 120, 320, 110), Color(q[1], 0.22)); _tela.draw_rect(Rect2(q[0], H - 120, 320, 110), q[1], false, 6.0)
	var a := Vector2(W / 2, 392); var dd := Vector2(-_d.lado * 70, -62); _tela.draw_line(a - dd * 0.4, a + dd, T.AMARELO, 18.0); _tela.draw_circle(a, 18, Color("c9ced9"))
	for g in _d.g: _gosma(g.q, Color("4fe06a") if g.c == 0 else Color("ff7ac0"), g.f)
	_txt(Vector2(W / 2, H - 60), "%d de 10" % _d.n, 36)

# ================= robô =================
func _ini_robo() -> void: _d = {"r": 260.0, "v": 170.0, "n": 0, "b": 0.0}
func _pro_robo(d: float) -> void:
	_d.r -= _d.v * d; _d.b = maxf(_d.b - d * 3, 0.0)
	if _d.r < 34.0: _d.r = 270.0; _d.n = maxi(_d.n - 1, 0); _errou()
func _clk_robo(_q: Vector2, on: bool) -> void:
	if not on: return
	if absf(_d.r - 74.0) < 17.0:
		_d.n += 1; _d.b = 1.0; Som.tocar("impacto", -2.0, 0.8)
		if _d.n >= 6: _ganhou()
	else: _d.n = maxi(_d.n - 1, 0); _errou()
	_d.r = 270.0; _d.v = randf_range(170, 330)
func _des_robo() -> void:
	var c := Vector2(W / 2, 330); var vivo: float = _d.n / 6.0; _tela.draw_rect(Rect2(c - Vector2(190, 130), Vector2(380, 300)), Color("5a63a8").lerp(Color("5a9ae8"), vivo)); _tela.draw_rect(Rect2(c + Vector2(-110, -270), Vector2(220, 125)), Color("6d78c4")); _tela.draw_line(c + Vector2(0, -270), c + Vector2(0, -305), Color("c9ced9"), 6.0); _tela.draw_circle(c + Vector2(0, -308), 11, T.VERMELHO if vivo < 1 else T.VERDE)
	for s in [-1, 1]:
		var o := c + Vector2(s * 48, -212)
		if vivo < 0.99: for k in [-1, 1]: _tela.draw_line(o + Vector2(-18, -18 * k), o + Vector2(18, 18 * k), Color("1b1e30"), 8.0)
		else: _tela.draw_circle(o, 20, T.VERDE)
		_tela.draw_rect(Rect2(c + Vector2(s * 250 - 32, -100), Vector2(64, 220)), Color("4a5290"))
	var e: float = 1.0 + _d.b * 0.25
	for s in [-1, 1]: _tela.draw_circle(c + Vector2(s * 27, -14) * e, 35 * e, Color("ff4a6a"))
	_tela.draw_colored_polygon(PackedVector2Array([c + Vector2(-59, 0) * e, c + Vector2(59, 0) * e, c + Vector2(0, 66) * e]), Color("ff4a6a")); _tela.draw_arc(c, 74, 0, TAU, 50, Color(1, 1, 1, 0.35), 26.0); _tela.draw_arc(c, _d.r, 0, TAU, 60, T.AMARELO, 7.0)
	for i in 6: _tela.draw_circle(Vector2(90, 150 + i * 60), 18, T.VERDE if i < _d.n else Color("26304e"))
	var l := PackedVector2Array()
	for i in 60: l.append(Vector2(1010 + i * 4.6, 330 + (-90 * exp(-pow((fmod(i / 60.0 + _t * 0.6, 1.0) - 0.5) * 22, 2)) * (0.2 + vivo))))
	_tela.draw_polyline(l, T.VERDE, 4.0)

# ================= vazamento =================
func _ini_vazamento() -> void: _d = {"v": {}, "n": 0, "prox": 0.2, "m": 0.0}
func _vp(i: int) -> Vector2: return Vector2(170 + (i % 5) * 245, 130 + (i / 5) * 175)
func _pro_vazamento(d: float) -> void:
	_d.prox -= d; _d.m = maxf(_d.m - d * 5, 0.0)
	if _d.prox <= 0.0: _d.prox = randf_range(0.45, 0.95); var i := randi() % 15; if not _d.v.has(i): _d.v[i] = {"t": 0.0, "h": 2}
	for i in _d.v.keys():
		_d.v[i].t += d / 3.0
		if _d.v[i].t >= 1.0: _d.v.erase(i); _d.n = maxi(_d.n - 2, 0); _errou()
func _clk_vazamento(q: Vector2, on: bool) -> void:
	if not on: return
	_d.m = 1.0
	for i in _d.v.keys():
		if q.distance_to(_vp(i)) < 60:
			_d.v[i].h -= 1; Som.tocar("impacto", -4.0, 1.5)
			if _d.v[i].h <= 0: _d.v.erase(i); _d.n += 1; if _d.n >= 12: _ganhou()
			return
func _des_vazamento() -> void:
	for y in 3: _tela.draw_line(Vector2(0, 130 + y * 175), Vector2(W, 130 + y * 175), Color("9a4a14"), 56.0); _tela.draw_line(Vector2(0, 122 + y * 175), Vector2(W, 122 + y * 175), Color("ee6b14"), 30.0)
	for i in 15: _tela.draw_circle(_vp(i), 40, Color("6d749c")); _tela.draw_circle(_vp(i), 30, Color("8d93b4"))
	for i in _d.v:
		var q := _vp(i); var g: float = _d.v[i].t
		for k in 9: var a := -PI / 2 + sin(k * 2.4) * 0.9; var f := fmod(_t * 2.2 + k * 0.13, 1.0); _tela.draw_circle(q + Vector2.from_angle(a) * f * (70 + g * 110), 8 + f * 16 * (0.6 + g), Color(1, 1, 1, 0.55 * (1.0 - f)))
		_tela.draw_circle(q, 17 + g * 14, Color("20242f")); _tela.draw_arc(q, 48, -PI / 2, -PI / 2 + TAU * g, 30, T.VERMELHO, 8.0)
	var m := _m(); _tela.draw_set_transform(m, -0.9 + _d.m * 1.1); _tela.draw_rect(Rect2(0, -7, 110, 14), Color("b0752f")); _tela.draw_rect(Rect2(-26, -34, 42, 68), Color("c9ced9")); _tela.draw_set_transform(Vector2.ZERO); _txt(Vector2(W / 2, H - 28), "%d de 12" % _d.n, 34)

# ================= sopa =================
const COMIDA := {"cenoura": Color("ff8a2a"), "tomate": Color("ee3a30"), "brócolis": Color("3fae4a"), "queijo": Color("ffd84a"), "meia": Color("b9a8d8")}
func _ini_sopa() -> void: var c := ["cenoura", "tomate", "brócolis", "queijo"]; c.shuffle(); _d = {"r": {c[0]: 3, c[1]: 3, c[2]: 2}, "i": [], "prox": 0.0, "x": W / 2}
func _pro_sopa(d: float) -> void:
	_d.prox -= d; _d.x = lerpf(_d.x, clampf(_m().x, 90, W - 90), 1.0 - exp(-12.0 * d))
	if _d.prox <= 0.0: _d.prox = randf_range(0.3, 0.6); _d.i.append({"k": COMIDA.keys().pick_random() if randf() < 0.55 else _d.r.keys().pick_random(), "q": Vector2(randf_range(80, W - 80), -40), "v": Vector2(randf_range(-70, 70), randf_range(130, 230)), "f": randf() * 9})
	for i in _d.i:
		i.q += (i.v + Vector2(sin(_t * 2.5 + i.f) * 130, 0)) * d
		if absf(i.q.x - _d.x) < 82 and absf(i.q.y - (H - 120)) < 22:
			if _d.r.get(i.k, 0) > 0: _d.r[i.k] -= 1; Som.tocar("voto", -4.0, 1.2)
			elif i.k == "meia":
				_errou(); var q: String = _d.r.keys().pick_random(); _d.r[q] = mini(_d.r[q] + 1, 4)
			i.q.y = 9999.0
	_d.i = _d.i.filter(func(i): return i.q.y < H + 60)
	if _d.r.values().all(func(n): return n == 0): _ganhou()
func _comida(k: String, q: Vector2, e := 1.0) -> void:
	var c: Color = COMIDA[k]
	match k:
		"cenoura": _tela.draw_colored_polygon(PackedVector2Array([q + Vector2(-13, -18) * e, q + Vector2(13, -18) * e, q + Vector2(0, 32) * e]), c); _tela.draw_line(q + Vector2(0, -18) * e, q + Vector2(-7, -34) * e, Color("3fae4a"), 6 * e); _tela.draw_line(q + Vector2(0, -18) * e, q + Vector2(8, -34) * e, Color("3fae4a"), 6 * e)
		"tomate": _tela.draw_circle(q, 24 * e, c); _tela.draw_circle(q + Vector2(-8, -9) * e, 5 * e, Color(1, 1, 1, 0.5)); _tela.draw_line(q + Vector2(-10, -22) * e, q + Vector2(10, -22) * e, Color("3fae4a"), 6 * e)
		"brócolis": _tela.draw_rect(Rect2(q + Vector2(-7, 0) * e, Vector2(14, 26) * e), Color("9ad07a")); for a in 5: _tela.draw_circle(q + Vector2(cos(a * PI / 4 + PI) * 17, -6 + sin(a * PI / 4 + PI) * 13) * e, 13 * e, c)
		"queijo": _tela.draw_colored_polygon(PackedVector2Array([q + Vector2(-28, 16) * e, q + Vector2(28, 16) * e, q + Vector2(28, -16) * e]), c); _tela.draw_circle(q + Vector2(12, 6) * e, 5 * e, Color("d8a820"))
		"meia": _tela.draw_rect(Rect2(q + Vector2(-14, -28) * e, Vector2(20, 44) * e), c); _tela.draw_rect(Rect2(q + Vector2(-14, 8) * e, Vector2(40, 18) * e), c); _tela.draw_rect(Rect2(q + Vector2(-14, -28) * e, Vector2(20, 9) * e), T.VERMELHO); for a in 3: _tela.draw_arc(q + Vector2(-16 + a * 16, -44 + sin(_t * 5 + a) * 4) * e, 6 * e, 0, PI, 8, Color("8fbf4a"), 3.0)
func _des_sopa() -> void:
	for i in _d.i: _comida(i.k, i.q)
	var x: float = _d.x; var y := H - 118.0; _tela.draw_rect(Rect2(x - 92, y, 184, 92), Color("5b6184")); _tela.draw_rect(Rect2(x - 100, y - 10, 200, 18), Color("8d93b4")); for s in [-1, 1]: _tela.draw_arc(Vector2(x + s * 100, y + 30), 18, -PI / 2 if s > 0 else PI / 2, PI / 2 if s > 0 else PI * 1.5, 12, Color("8d93b4"), 9.0)
	_tela.draw_rect(Rect2(16, 14, 210, 214), Color("f7f0dc")); _txt(Vector2(121, 38), "RECEITA", 24, Color.WHITE); var k := 0
	for n in _d.r: _comida(n, Vector2(60, 84 + k * 58), 0.75); _txt(Vector2(150, 84 + k * 58), "x %d" % _d.r[n] if _d.r[n] > 0 else "OK", 28, T.AMARELO if _d.r[n] > 0 else T.VERDE); k += 1

# ================= labirintos =================
func _labirinto(cx: int, cy: int, sem: int) -> Dictionary: # abertura[(célula, vizinho)] = true
	var r := RandomNumberGenerator.new(); r.seed = sem; var ab := {}; var vis := {Vector2i.ZERO: true}; var pl := [Vector2i.ZERO]
	while pl.size() > 0:
		var c: Vector2i = pl[-1]; var op := []
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]: if Rect2i(0, 0, cx, cy).has_point(c + d) and not vis.has(c + d): op.append(c + d)
		if op.is_empty(): pl.pop_back(); continue
		var n: Vector2i = op[r.randi() % op.size()]; ab[[c, n]] = true; ab[[n, c]] = true; vis[n] = true; pl.append(n)
	return ab
func _paredes(o: Vector2, l: float, cx: int, cy: int, ab: Dictionary, cor: Color) -> void:
	for x in cx:
		for y in cy:
			var c := Vector2i(x, y); var q := o + Vector2(x, y) * l
			if x < cx - 1 and not ab.has([c, c + Vector2i.RIGHT]): _tela.draw_line(q + Vector2(l, 0), q + Vector2(l, l), cor, 7.0)
			if y < cy - 1 and not ab.has([c, c + Vector2i.DOWN]): _tela.draw_line(q + Vector2(0, l), q + Vector2(l, l), cor, 7.0)
	_tela.draw_rect(Rect2(o, Vector2(cx, cy) * l), cor, false, 8.0)

func _ini_rato() -> void: _d = {"ab": _labirinto(13, 6, randi()), "q": Vector2(60, 60), "a": 0.0}
func _pro_rato(d: float) -> void:
	if not _apertado: return
	var o := Vector2(10, 10); var l := 100.0; var v: Vector2 = (_m() - _d.q).limit_length(1.0) * 260.0 * d
	if _m().distance_to(_d.q) < 8: return
	_d.a = v.angle()
	for e in [Vector2(v.x, 0), Vector2(0, v.y)]: # anda se não bater em parede
		var n: Vector2 = _d.q + e; var c := Vector2i(((_d.q - o) / l).floor()); var ok := true
		for b in [Vector2(20, 20), Vector2(-20, 20), Vector2(20, -20), Vector2(-20, -20)]:
			var c2 := Vector2i(((n + b - o) / l).floor())
			if not Rect2i(0, 0, 13, 6).has_point(c2): ok = false
			elif c2 != c:
				var df := c2 - c
				if absi(df.x) + absi(df.y) == 1: ok = ok and _d.ab.has([c, c2])
				else: ok = ok and ((_d.ab.has([c, c + Vector2i(df.x, 0)]) and _d.ab.has([c + Vector2i(df.x, 0), c2])) and (_d.ab.has([c, c + Vector2i(0, df.y)]) and _d.ab.has([c + Vector2i(0, df.y), c2])))
		if ok: _d.q = n
	if _d.q.distance_to(Vector2(10 + 12.5 * l, 10 + 5.5 * l)) < 45: _ganhou()
func _des_rato() -> void:
	_tela.draw_rect(Rect2(0, 0, W, H), Color("4a3a5c")); _paredes(Vector2(10, 10), 100, 13, 6, _d.ab, Color("c9b8e8")); var qj := Vector2(1260, 560); _tela.draw_colored_polygon(PackedVector2Array([qj + Vector2(-30, 20), qj + Vector2(30, 20), qj + Vector2(30, -18)]), Color("ffd84a"))
	var o: Vector2 = _d.q; _tela.draw_set_transform(o, _d.a); _tela.draw_circle(Vector2.ZERO, 19, Color("b8bfd0")); _tela.draw_circle(Vector2(15, 0), 12, Color("b8bfd0")); _tela.draw_circle(Vector2(27, 0), 4, Color("ff7aa0")); for s in [-1, 1]: _tela.draw_circle(Vector2(8, s * 13), 8, Color("ff9ab8"))
	_tela.draw_line(Vector2(-18, 0), Vector2(-42, sin(_t * 9) * 9), Color("ff9ab8"), 4.0); _tela.draw_set_transform(Vector2.ZERO); var r := 135.0 + sin(_t * 6) * 5; _tela.draw_arc(o, r + 1000, 0, TAU, 60, Color(0.02, 0.02, 0.05), 2000.0); for i in 5: _tela.draw_arc(o, r - 5 - i * 9, 0, TAU, 50, Color(0.02, 0.02, 0.05, 0.6 - i * 0.12), 10.0)
	_tela.draw_circle(qj, 6 + sin(_t * 4) * 3, Color(1, 0.85, 0.3, 0.8))

func _ini_cego() -> void: _d = {"ab": _labirinto(7, 5, semente), "c": Vector2i.ZERO, "tr": [Vector2i.ZERO], "vez": 0}
func _unhandled_key_input(e: InputEvent) -> void:
	if not tipo in ["cego", "guia"] or not e.pressed or e.echo or _fim >= 0.0: return
	var d: Vector2i = {KEY_W: Vector2i.UP, KEY_UP: Vector2i.UP, KEY_S: Vector2i.DOWN, KEY_DOWN: Vector2i.DOWN, KEY_A: Vector2i.LEFT, KEY_LEFT: Vector2i.LEFT, KEY_D: Vector2i.RIGHT, KEY_RIGHT: Vector2i.RIGHT}.get(e.physical_keycode, Vector2i.ZERO)
	if d == Vector2i.ZERO: return
	get_viewport().set_input_as_handled()
	if tipo == "cego": _andar(d)
	else: p._pedir("h_seta", [el, DIRS.find(d)])
const DIRS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
var _st := -1
var _st_t := 0.0
func seta(d: int) -> void: _st = d; _st_t = 1.0; Som.tocar("voto", 0.0, 1.2)
func _desenhar_seta(c: Vector2, d: int, r: float, cor: Color) -> void:
	var v := Vector2(DIRS[d]); var o := v.orthogonal(); _tela.draw_colored_polygon(PackedVector2Array([c + v * r, c + o * r * 0.8, c + o * r * 0.32, c + o * r * 0.32 - v * r * 0.8, c - o * r * 0.32 - v * r * 0.8, c - o * r * 0.32, c - o * r * 0.8]), cor)
func _clk_guia(q: Vector2, on: bool) -> void:
	if on: for i in 4: if q.distance_to(_ps(i)) < 48: p._pedir("h_seta", [el, i])
func _ps(i: int) -> Vector2: return Vector2(1200, 310) + Vector2(DIRS[i]) * 72
func _avisa() -> void: if p: p._pedir("h_cego", [el, _d.c.x, _d.c.y])
func _andar(d: Vector2i) -> void:
	var n: Vector2i = _d.c + d
	if not _d.ab.has([_d.c, n]): _errou(); _d.c = Vector2i.ZERO; _d.tr = [Vector2i.ZERO]; _d.vez += 1; _avisa(); return
	_d.c = n; _d.tr.append(n); Som.tocar("clique"); _avisa()
	if n == Vector2i(6, 4): _ganhou()
func _des_cego() -> void:
	var o := Vector2(240, 10); var l := 120.0
	for x in 7: for y in 5: _tela.draw_circle(o + Vector2(x + 0.5, y + 0.5) * l, 6, Color(1, 1, 1, 0.25))
	_tela.draw_rect(Rect2(o, Vector2(7, 5) * l), T.LINHA, false, 6.0)
	for i in range(1, _d.tr.size()): _tela.draw_line(o + (Vector2(_d.tr[i - 1]) + Vector2(0.5, 0.5)) * l, o + (Vector2(_d.tr[i]) + Vector2(0.5, 0.5)) * l, Color(0.3, 0.7, 1, 0.5), 10.0)
	_estrela(o + Vector2(6.5, 4.5) * l); _tela.draw_circle(o + (Vector2(_d.c) + Vector2(0.5, 0.5)) * l, 30, Color("2f7be8")); _olhos(o + (Vector2(_d.c) + Vector2(0.5, 0.5)) * l, 28); _txt(Vector2(120, 300), "Batidas: %d" % _d.vez, 24, T.AMARELO)
	_txt(Vector2(120, 60), "Vá para:", 26); _st_t = maxf(_st_t - 0.006, 0.0)
	if _st >= 0: _desenhar_seta(Vector2(120, 160), _st, 72.0, Color(T.VERDE, 0.25 + _st_t * 0.75))
func _estrela(c: Vector2) -> void:
	var q := PackedVector2Array()
	for i in 10: q.append(c + Vector2.from_angle(-PI / 2 + i * TAU / 10 + sin(_t) * 0.2) * (36 if i % 2 == 0 else 16))
	_tela.draw_colored_polygon(q, T.AMARELO)
func _ini_guia() -> void: _d = {"ab": _labirinto(7, 5, semente)}
func _des_guia() -> void: _paredes(Vector2(240, 10), 120, 7, 5, _d.ab, Color("ff7a4a")); _ponto(p.cego_pos.get(ti, Vector2i.ZERO) if p else Vector2i.ZERO); _estrela(Vector2(240 + 6.5 * 120, 10 + 4.5 * 120))

func _ponto(c: Vector2i) -> void:
	var q := Vector2(240, 10) + (Vector2(c) + Vector2(0.5, 0.5)) * 120.0; _tela.draw_circle(q, 30, Color("2f7be8")); _olhos(q, 28); _st_t = maxf(_st_t - 0.02, 0.0); _txt(Vector2(1200, 170), "Mandar seta", 24)
	for i in 4: _tela.draw_circle(_ps(i), 46, Color("2d3a63") if _m().distance_to(_ps(i)) > 46 else Color("4a62b0")); _desenhar_seta(_ps(i), i, 28.0, T.VERDE if i == _st and _st_t > 0.0 else Color.WHITE)

# ================= dança =================
func _ini_danca() -> void: _d = {"n": 0, "x": randi() % 15}
func _dp(i: int) -> Vector2: return Vector2(150 + (i % 5) * 255, 130 + (i / 5) * 195)
func _clk_danca(q: Vector2, on: bool) -> void:
	if not on: return
	for i in 15:
		if q.distance_to(_dp(i)) < 82:
			if i == _d.x:
				_d.n += 1; Som.tocar("tarefa_ok", -6.0)
				if _d.n >= 3: _ganhou()
			else: _d.n = maxi(_d.n - 1, 0); _errou()
			_d.x = randi() % 15; return
func _des_danca() -> void:
	for i in 15:
		var fo: bool = i == _d.x; var r = _t * 4.2 + (([2.2, 1.6, PI][_d.n % 3]) if fo else 0.0); var c := _dp(i) + Vector2(sin(r) * 13, -absf(cos(r)) * 20); var a := sin(r) * 0.22; var b := sin(r * 2.0) * 0.9; var cor := Color.from_hsv(fmod(i * 0.13, 1.0), 0.55, 0.85)
		_tela.draw_circle(_dp(i) + Vector2(0, 78), 50, Color(1, 1, 1, 0.05)); _tela.draw_set_transform(c, a)
		for s in [-1, 1]: _tela.draw_line(Vector2(s * 34, -4), Vector2(s * 34, -4) + Vector2(s * 34, 0).rotated(b * s), cor.darkened(0.3), 13.0); _tela.draw_line(Vector2(s * 15, 38), Vector2(s * 18, 70), cor.darkened(0.4), 14.0)
		_tela.draw_rect(Rect2(-34, -20, 68, 62), cor); _tela.draw_rect(Rect2(-27, -66, 54, 42), cor.lightened(0.2)); for s in [-1, 1]: _tela.draw_circle(Vector2(s * 12, -46), 7, Color("fff2b0")); _tela.draw_circle(Vector2(s * 12, -46), 3, Color.BLACK)
		_tela.draw_line(Vector2(0, -66), Vector2(0, -80), Color("c9ced9"), 4.0); _tela.draw_circle(Vector2(0, -82), 5, T.VERMELHO); _tela.draw_set_transform(Vector2.ZERO)
	_txt(Vector2(W / 2, 22), "%d de 3" % _d.n, 28, T.VERDE)

# ================= pendrive (baixar em uma sala, enviar em outra) =================
const PORTA := Vector2(930, 330)
func _ini_baixar() -> void: _d = {"on": false, "q": Vector2(300, 400), "pega": false, "tent": 0, "gira": 0.0, "msg": "", "v": 0.0, "vir": [], "prox": 0.6, "arq": []}
func _ini_enviar() -> void: _ini_baixar(); _d.tent = 2; _d.x = W / 2
func _espeta(d: float) -> void:
	_d.gira = move_toward(_d.gira, 0.0, d * 5.0)
	if _d.pega and _apertado: _d.q = _d.q.lerp(_m(), 1.0 - exp(-18.0 * d))
	else: _d.pega = false
	if _d.pega and _d.q.x > PORTA.x - 190 and absf(_d.q.y - PORTA.y) < 45:
		_d.tent += 1; _d.pega = false
		if _d.tent < 3: _d.q = Vector2(430, 400); _d.gira = PI; _errou(); _d.msg = ["LADO ERRADO! Vire e tente de novo", "ERA O LADO CERTO ANTES?! Vire de novo..."][_d.tent - 1]
		else: _d.on = true; _d.q = PORTA - Vector2(150, 0); Som.tocar("carregada"); _d.msg = "ENTROU!" if tipo == "baixar" else "DE PRIMEIRA?! IMPOSSÍVEL!"
func _pro_baixar(d: float) -> void:
	if not _d.on: _espeta(d); return
	_d.prox -= d
	if _d.prox <= 0.0 and _d.v < 0.93 and _d.vir.size() < 5: _d.prox = randf_range(0.8, 1.5); _d.vir.append({"q": Vector2(randf_range(120, W - 120), randf_range(110, H - 90)), "f": randf() * TAU, "c": Color.from_hsv(randf(), 0.75, 0.95)}); Som.tocar("tique", -4.0, 0.6)
	if _d.vir.is_empty(): _d.v += d / 7.0
	if _d.v >= 1.0: _ganhou()
func _clk_baixar(q: Vector2, on: bool) -> void:
	if not on: return
	if not _d.on: _d.pega = q.distance_to(_d.q) < 130; return
	for i in range(_d.vir.size() - 1, -1, -1):
		if q.distance_to(_vq(_d.vir[i])) < 52: _d.arq.append([_vq(_d.vir[i]), 1.0, _d.vir[i].c]); _d.vir.remove_at(i); Som.tocar("impacto", -2.0, 1.7); return
func _clk_enviar(q: Vector2, on: bool) -> void: if on and not _d.on: _d.pega = q.distance_to(_d.q) < 130
func _vq(v: Dictionary) -> Vector2: return v.q + Vector2(sin(_t * 2.3 + v.f), cos(_t * 1.7 + v.f)) * 34
func _sinal() -> float: return W / 2 + sin(_t * 0.9) * 300 + sin(_t * 2.1) * 130
func _pro_enviar(d: float) -> void:
	if not _d.on: _espeta(d); return
	_d.x = lerpf(_d.x, clampf(_m().x, 60, W - 60), 1.0 - exp(-10.0 * d)); _d.v = clampf(_d.v + (d / 6.0 if absf(_d.x - _sinal()) < 95 else -d * 0.05), 0.0, 1.0)
	if _d.v >= 1.0: _ganhou()
func _pen(q: Vector2, a: float, e := 1.0) -> void:
	_tela.draw_set_transform(q, 0.0, Vector2(e, e * cos(a))); _tela.draw_rect(Rect2(-130, -38, 190, 76), Color("ff3d7f")); _tela.draw_rect(Rect2(-130, -38, 190, 76), Color("8a1040"), false, 5.0); _tela.draw_rect(Rect2(60, -25, 78, 50), Color("d5dae6")); for k in [-1, 1]: _tela.draw_rect(Rect2(92, k * 12 - 6, 18, 12), Color("5b6184"))
	_tela.draw_circle(Vector2(-100, 0), 13, Color("40ff7a") if fmod(_t, 0.5) < 0.25 else Color("1c7a3c")); _olhos(Vector2(-25, 0), 34, (_m() - q).normalized()); _tela.draw_set_transform(Vector2.ZERO)
func _computador() -> void:
	_tela.draw_rect(Rect2(PORTA.x - 20, 90, 330, 440), Color("3a4060")); _tela.draw_rect(Rect2(PORTA.x - 20, 90, 330, 440), Color("6d78c4"), false, 6.0); _tela.draw_rect(Rect2(PORTA.x + 20, 120, 250, 140), Color("0c2a3a")); _tela.draw_rect(Rect2(PORTA.x - 24, PORTA.y - 32, 70, 64), Color("0b0d16")); _tela.draw_rect(Rect2(PORTA.x - 24, PORTA.y - 32, 70, 64), T.AMARELO, false, 5.0)
	for i in 5: _tela.draw_rect(Rect2(PORTA.x + 30, 135 + i * 24, 60 + 150 * absf(sin(_t * 1.5 + i * 1.9)), 11), T.VERDE)
func _folha(q: Vector2) -> void: _tela.draw_rect(Rect2(q - Vector2(15, 19), Vector2(30, 38)), Color("f4f6ff")); for k in 3: _tela.draw_line(q + Vector2(-9, -9 + k * 9), q + Vector2(9, -9 + k * 9), Color("5b8ae8"), 3.0)
func _pen_tela(ida: bool) -> void:
	_computador()
	if _d.on: for i in 7: var f := fmod(_t * 0.5 + i / 7.0, 1.0); if ida != (not _d.vir.is_empty()) or not ida: _folha((PORTA + Vector2(130, -140)).lerp(_d.q + Vector2(-60, 0), f if ida else 1.0 - f) + Vector2(0, -sin(f * PI) * 130))
	_pen(_d.q, _d.gira)
	if not _d.on and not _d.pega: var a := 330.0 + sin(_t * 5) * 20; _tela.draw_colored_polygon(PackedVector2Array([Vector2(a + 330, 330), Vector2(a + 270, 300), Vector2(a + 270, 360)]), T.VERDE)
	if _d.msg != "": _txt(Vector2(470, 160), _d.msg, 32, T.AMARELO)
func _des_baixar() -> void:
	_pen_tela(true)
	if not _d.on: return
	_barra(_d.v); _txt(Vector2(W / 2, 62), "PARADO: ESMAGUE OS VÍRUS!" if not _d.vir.is_empty() else "Baixando receitas_secretas.zip   %d%%" % int(_d.v * 100), 24, T.VERMELHO if not _d.vir.is_empty() else Color.WHITE)
	for v in _d.vir:
		var q := _vq(v); for i in 8: var a := i * TAU / 8 + _t * 1.4; _tela.draw_line(q + Vector2.from_angle(a) * 34, q + Vector2.from_angle(a) * (52 + sin(_t * 9 + i) * 5), v.c.darkened(0.25), 8.0); _tela.draw_circle(q + Vector2.from_angle(a) * 54, 7, v.c)
		_tela.draw_circle(q, 40, v.c.darkened(0.3)); _tela.draw_circle(q, 35, v.c); _olhos(q, 36, (_m() - q).normalized()); _tela.draw_arc(q + Vector2(0, 14), 12, 0.2, PI - 0.2, 10, Color.BLACK, 4.0)
	for s in _d.arq: s[1] -= 0.03; for i in 9: _tela.draw_circle(s[0] + Vector2.from_angle(i * 0.7) * (1.3 - s[1]) * 90, 10 * maxf(s[1], 0.0), s[2])
	_d.arq = _d.arq.filter(func(s): return s[1] > 0.0)
func _des_enviar() -> void:
	_pen_tela(false)
	if not _d.on: return
	_barra(_d.v); var s := _sinal(); var ok := absf(_d.x - s) < 95; _txt(Vector2(W / 2, 62), "Enviando...   %d%%" % int(_d.v * 100) if ok else "SEM SINAL! Siga a faixa verde", 24, Color.WHITE if ok else T.VERMELHO)
	_tela.draw_rect(Rect2(40, H - 74, W - 80, 58), Color("141a30")); _tela.draw_rect(Rect2(s - 95, H - 74, 190, 58), Color(T.VERDE, 0.55)); _tela.draw_line(Vector2(_d.x, H - 20), Vector2(_d.x, H - 112), Color("d5dae6"), 7.0); _tela.draw_circle(Vector2(_d.x, H - 114), 13, T.VERDE if ok else T.VERMELHO)
	if ok: for i in 3: _tela.draw_arc(Vector2(_d.x, H - 114), 24 + i * 15 + fmod(_t * 30, 15), PI + 0.5, TAU - 0.5, 14, Color(T.VERDE, 0.9 - i * 0.25), 4.0)

# ================= cofre pelo ouvido =================
func _ini_segredo() -> void: _d = {"n": 0, "alvo": randi_range(15, 85), "a": 0.0, "ult": 0, "para": 0.0, "x": 0.0}
func _num() -> int: return int(roundf(fposmod(_d.a, TAU) / TAU * 100.0)) % 100
func _falta() -> int: var f := absi(_num() - int(_d.alvo)); return mini(f, 100 - f)
func _pro_segredo(d: float) -> void:
	var c := Vector2(W / 2, 340); var m := _m() - c
	if m.length() > 40: _d.a = lerp_angle(_d.a, m.angle() + PI / 2, 1.0 - exp(-9.0 * d))
	var perto := clampf(1.0 - _falta() / 25.0, 0.0, 1.0)
	if _num() != _d.ult and _t - _d.x > 0.05: _d.ult = _num(); _d.x = _t; Som.tocar("tique", -22.0 + perto * 24.0, 0.7 + perto * 0.9)
	_d.para = _d.para + d if _falta() <= 2 else 0.0
	if _d.para > 0.9:
		_d.n += 1; _d.para = 0.0; _d.alvo = (int(_d.alvo) + randi_range(25, 75)) % 100; Som.tocar("porta", 0.0, 1.4)
		if _d.n >= 3: _ganhou()
func _des_segredo() -> void:
	var perto := clampf(1.0 - _falta() / 25.0, 0.0, 1.0); var c := Vector2(W / 2, 340) + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * perto * perto * 11.0
	_tela.draw_rect(Rect2(c - Vector2(330, 290), Vector2(660, 540)), Color("6a7088")); _tela.draw_rect(Rect2(c - Vector2(330, 290), Vector2(660, 540)), Color("3a3f52"), false, 14.0); for k in [-1, 1]: _tela.draw_rect(Rect2(c + Vector2(-352, k * 170 - 35), Vector2(40, 70)), Color("3a3f52"))
	_tela.draw_circle(c, 215, Color("23273a")); _tela.draw_circle(c, 200, Color("d5dae6"))
	for i in 50: var a = i * TAU / 50 - PI / 2 - _d.a; _tela.draw_line(c + Vector2.from_angle(a) * (176 if i % 5 else 162), c + Vector2.from_angle(a) * 196, Color("23273a"), 3.0)
	for i in 10: var a = i * TAU / 10 - PI / 2 - _d.a; _txt(c + Vector2.from_angle(a) * 138, str(i * 10), 24)
	_tela.draw_circle(c, 88, Color("8d93b4")); _tela.draw_circle(c, 74, Color("b9bfd6")); _olhos(c, 74, (_m() - c).normalized(), perto > 0.9); _tela.draw_arc(c + Vector2(0, 24), 20, 0.2, PI - 0.2, 12, Color.BLACK, 5.0) if perto > 0.5 else _tela.draw_line(c + Vector2(-16, 34), c + Vector2(16, 34), Color.BLACK, 5.0)
	_tela.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -196), c + Vector2(-17, -238), c + Vector2(17, -238)]), T.VERMELHO)
	if _d.para > 0.0: _tela.draw_arc(c, 226, -PI / 2, -PI / 2 + TAU * _d.para / 0.9, 60, T.VERDE, 13.0)
	for i in 3: _tela.draw_circle(Vector2(150, 230 + i * 90), 28, T.VERDE if i < _d.n else Color("26304e"))
	var l := PackedVector2Array(); for i in 60: l.append(Vector2(1060 + i * 4, 330 + sin(i * 0.9 + _t * 22) * (4 + 85 * perto * perto) * sin(i * PI / 59))) 
	_tela.draw_polyline(l, T.VERDE.lerp(T.VERMELHO, perto), 4.0); _txt(Vector2(1180, 460), "MUITO PERTO!" if perto > 0.85 else ("esquentando..." if perto > 0.45 else "silêncio..."), 24)

# ================= câmera melecada =================
func _ini_lente() -> void:
	_d = {"s": [], "u": Vector2.ZERO, "quedas": 0, "tot": 220.0, "spl": 0.0, "sq": Vector2.ZERO}; for i in 220: _d.s.append(1.0)
func _celula(i: int) -> Vector2: return Vector2(30 + (i % 22) * 60, 31 + (i / 22) * 62)
func _pro_lente(d: float) -> void:
	var m := _m(); var v: float = minf(m.distance_to(_d.u), 120.0); var de: Vector2 = _d.u; _d.u = m; _d.spl = maxf(_d.spl - d, 0.0); var soma := 0.0
	for i in 220:
		if _apertado and v > 1.0 and Geometry2D.get_closest_point_to_segment(_celula(i), de, m).distance_to(_celula(i)) < 85: _d.s[i] = maxf(_d.s[i] - v * 0.0065, 0.0)
		soma += _d.s[i]
	_d.tot = soma
	if _d.quedas < 3 and soma < [150.0, 90.0, 40.0][_d.quedas]: # cai mais gosma
		_d.quedas += 1; _d.sq = Vector2(randf_range(250, W - 250), randf_range(180, H - 180)); _d.spl = 0.5; Som.tocar("impacto", 2.0, 0.6); _treme = 0.15
		for i in 220: _d.s[i] = maxf(_d.s[i], clampf(1.6 - _celula(i).distance_to(_d.sq) / 130.0, 0.0, 1.0))
	elif soma < 7.0: _ganhou()
func _des_lente() -> void:
	# o que a câmera vê: três robozinhos dançando sem saber que são filmados
	_tela.draw_rect(Rect2(0, 0, W, H), Color("8fc7e8")); _tela.draw_rect(Rect2(0, 430, W, 190), Color("5b6184"))
	for k in 3: var c := Vector2(330 + k * 330, 370 - absf(sin(_t * 4 + k)) * 45); var co := Color.from_hsv(0.13 + k * 0.3, 0.6, 0.95); _tela.draw_rect(Rect2(c - Vector2(55, 40), Vector2(110, 130)), co); _tela.draw_rect(Rect2(c - Vector2(45, 125), Vector2(90, 78)), co.lightened(0.25)); _olhos(c - Vector2(0, 85), 44, Vector2(sin(_t * 3), 0)); for z in [-1, 1]: _tela.draw_line(c + Vector2(z * 55, -20), c + Vector2(z * 105, -70 + sin(_t * 8 + k) * 45), co.darkened(0.25), 16.0)
	for i in 220: if _d.s[i] > 0.02: _tela.draw_circle(_celula(i) + Vector2(sin(i * 7.3) * 9, cos(i * 3.1) * 9), 40 + _d.s[i] * 12, Color(0.24 + 0.05 * sin(i), 0.5 + 0.06 * cos(i * 2), 0.12, minf(_d.s[i] * 1.2, 1.0)))
	if _d.spl > 0.0: _txt(_d.sq, "PLOFT!", 74, Color("d8ff6a"))
	var m := _m(); _tela.draw_rect(Rect2(m - Vector2(52, 34), Vector2(104, 68)), Color("ffd84a")); _tela.draw_rect(Rect2(m + Vector2(-52, 14), Vector2(104, 20)), Color("3fae4a")); _barra(1.0 - (_d.tot - 7.0) / 213.0)

# ================= solda =================
func _ini_solda() -> void:
	var p2 := PackedVector2Array(); for i in 12: p2.append(Vector2(110 + i * 100, 330 + (randf_range(-170, 170) if i % 11 else 0.0)))
	var tam := 0.0; for i in 11: tam += p2[i].distance_to(p2[i + 1])
	_d = {"p": p2, "s": 0.0, "tam": tam, "fa": [], "luz": 0.0, "prox": 2.0, "fora": 0.0}
func _no_fio(s: float) -> Vector2:
	for i in 11:
		var l: float = _d.p[i].distance_to(_d.p[i + 1])
		if s <= l: return _d.p[i].lerp(_d.p[i + 1], s / l)
		s -= l
	return _d.p[11]
func _pro_solda(d: float) -> void:
	var o := _no_fio(_d.s); var m := _m(); _d.luz = maxf(_d.luz - d * 1.6, 0.0)
	if _apertado and m.distance_to(o) < 48:
		_d.s += d * 165.0; _d.fora = 0.0; _d.prox -= d
		for i in 2: _d.fa.append([o, Vector2.from_angle(randf() * TAU) * randf_range(80, 420), 0.5])
		if _d.prox <= 0.0: _d.prox = randf_range(1.6, 3.0); _d.luz = 1.0; Som.tocar("feixe_inicio", -6.0, 1.8) # clarão que ofusca
	elif _apertado and _d.s > 0.0:
		_d.fora += d
		if _d.fora > 0.35: _d.fora = 0.0; _d.s = maxf(_d.s - 130.0, 0.0); _errou()
	for f in _d.fa: f[0] += f[1] * d; f[1].y += 700 * d; f[2] -= d
	_d.fa = _d.fa.filter(func(f): return f[2] > 0.0)
	if _d.s >= _d.tam: _ganhou()
func _des_solda() -> void:
	_tela.draw_rect(Rect2(0, 0, W, H), Color("565d78")); for i in 5: _tela.draw_line(Vector2(i * 330, 0), Vector2(i * 330, H), Color("3f455c"), 5.0); for k in [30, H - 30]: _tela.draw_circle(Vector2(i * 330 + 30, k), 9, Color("8d93b4"))
	for i in 11: _tela.draw_line(_d.p[i], _d.p[i + 1], Color("0a0b12"), 20.0); _tela.draw_circle(_d.p[i], 11, Color("0a0b12"))
	var s := 0.0
	while s < _d.s: var q := _no_fio(s); var f := clampf(1.0 - (_d.s - s) / 420.0, 0.0, 1.0); _tela.draw_circle(q, 14, Color("9aa3b8").lerp(Color("ff8a1e"), f)); _tela.draw_circle(q, 7, Color("c9d0de").lerp(Color("fff0a0"), f)); s += 13.0
	var o := _no_fio(_d.s); _tela.draw_circle(o, 25 + sin(_t * 12) * 5, Color(1, 0.6, 0.1, 0.5)); _tela.draw_circle(o, 12, Color("fff6c8")); _tela.draw_arc(o, 48, 0, TAU, 30, Color(1, 1, 1, 0.35), 3.0)
	for f in _d.fa: _tela.draw_circle(f[0], 4.5, Color(1, 0.8, 0.25, f[2] * 2))
	var m := _m(); _tela.draw_line(m, m + Vector2(80, 130), Color("23273a"), 26.0); _tela.draw_line(m, m + Vector2(24, 39), T.AMARELO, 15.0); _barra(_d.s / _d.tam, T.AMARELO)
	if _d.luz > 0.0: _tela.draw_rect(Rect2(0, 0, W, H), Color(1, 1, 0.92, minf(_d.luz, 0.93)))
