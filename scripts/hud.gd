extends Control
## Tudo que aparece na tela durante a partida.

const T := preload("res://scripts/tema.gd")

var p: Node3D
var dica := ""
var dica_tecla := false
var barra_acao := -1.0
var total_sabs := 1
var armadilhas := {}
var chat: Control
var _avisos := []          # [texto, cor, até quando]
var _alerta := ["", "", 0]
var _papel: Control
var _aberto := 0.0
var _giro := 0.0
var _f: Font
var gps: Node


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; theme = T.tema(); _f = get_theme_default_font()
	chat = preload("res://scripts/chat.gd").new(); chat.liberado = func() -> bool: return p.fase == "reuniao" # só na mesa
	chat.pode_ver = func(id: int) -> bool: return p.fase == "fim" or p.eu() == null or not p.eu().vivo or (p.jogador(id) and p.jogador(id).vivo)
	add_child(chat); gps = preload("res://scripts/gps.gd").new(); gps.p = p; add_child(gps)


func aviso(t: String, cor := Color.WHITE) -> void:
	_avisos.append([t, cor, Time.get_ticks_msec() + 4500])
	if _avisos.size() > 4: _avisos.pop_front()

func alerta(t: String, d: String) -> void: _alerta = [t, d, Time.get_ticks_msec() + 6000]


func revelar_papel() -> void:
	_papel = ColorRect.new(); _papel.color = Color(0, 0, 0, 0.88); _papel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _papel.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_papel)
	var c := CenterContainer.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _papel.add_child(c); var v := T.coluna(14); c.add_child(v)
	v.add_child(T.rotulo("SABOTADOR" if p.sou_sab else "FUNCIONÁRIO", 84, T.VERMELHO if p.sou_sab else T.LINHA, true))
	v.add_child(T.rotulo("Atrapalhe as tasks e elimine todos sem ser descoberto" if p.sou_sab else ("Há %d sabotador%s entre nós. Façam todas as tasks!" % [total_sabs, "es" if total_sabs > 1 else ""]), 24, Color.WHITE, true))
	var outros: Array = p.colegas.filter(func(i): return i != Rede.meu_id())
	if p.sou_sab and outros.size() > 0: v.add_child(T.rotulo("Seu parceiro: " + ", ".join(outros.map(func(i): return Rede.jogadores[i].nome)), 24, T.AMARELO, true))
	_papel.modulate.a = 0.0; create_tween().tween_property(_papel, "modulate:a", 1.0, 1.2)

func esconder_papel() -> void:
	if _papel: var q := _papel; _papel = null; var t := create_tween(); t.tween_property(q, "modulate:a", 0.0, 0.8); t.tween_callback(q.queue_free)

func morri() -> void:
	var q := ColorRect.new(); q.color = Color(0, 0, 0, 0); q.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(q); var l := T.rotulo("shiiiiiu, você morreu", 64, Color(0.95, 0.95, 1.0), true); l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.modulate.a = 0.0; q.add_child(l)
	var t := create_tween(); t.tween_property(q, "color:a", 1.0, 0.9); t.tween_property(l, "modulate:a", 1.0, 0.7); t.tween_interval(2.0); t.tween_property(q, "modulate:a", 0.0, 1.0); t.tween_callback(q.queue_free)
	t.tween_callback(func(): aviso("Você virou um anjinho: ninguém vivo te vê. Continue fazendo suas tasks!", T.LINHA); aviso("Segure %s para subir voando e %s para descer" % [Config.tecla("pular"), Config.tecla("descer")], T.LINHA))


func fim(quem: String, motivo: String, sabs: Array, cena := "") -> void:
	var r := ColorRect.new(); r.color = Color(0, 0, 0, (0.3 if cena == "saida" else 0.55) if cena != "" else 0.72); r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(r); var c := CenterContainer.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); r.add_child(c); var v := T.coluna(14); c.add_child(v)
	var ganhei: bool = (quem == "sabotador") == p.sou_sab; v.add_child(T.rotulo(("VOCÊS GANHARAM" if quem != "sabotador" else "VOCÊ GANHOU" if p.colegas.size() < 2 else "VOCÊS GANHARAM") if ganhei else ("VOCÊS PERDERAM" if quem == "sabotador" else "VOCÊ FOI VENCIDO"), 120, T.VERDE if ganhei else T.VERMELHO, true)); v.add_child(T.rotulo("Vitória do sabotador" if quem == "sabotador" else "Vitória dos funcionários", 30, Color.WHITE, true)); v.add_child(T.rotulo(motivo, 22, T.AMARELO, true))
	v.add_child(T.rotulo("Sabotador: " + ", ".join(sabs.map(func(i): return Rede.jogadores.get(i, {"nome": "?"}).nome)), 24, T.VERMELHO, true))
	if Rede.anfitriao(): v.add_child(T.botao("Voltar para a sala", Rede.voltar_sala, 0, 24))
	else: v.add_child(T.rotulo("Esperando o anfitrião voltar para a sala...", 18, Color(1, 1, 1, 0.7), true))
	v.add_child(T.botao("Sair", Rede.sair))


func _process(d: float) -> void:
	var j = p.eu()
	if j: _aberto = lerpf(_aberto, 1.0 if j.arma.mirando_objeto or j.arma.ativa else 0.0, 1.0 - exp(-14.0 * d)); _giro += d * (3.5 if j.arma.ativa else 0.0)
	queue_redraw()


func _txt(pos: Vector2, t: String, tam: int, cor := Color.WHITE, alin := 0) -> float:
	var w := _f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x; var q := pos - Vector2(w * [0.0, 0.5, 1.0][alin], 0)
	draw_string_outline(_f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, maxi(4, tam / 4), Color(0, 0, 0, 0.6)); draw_string(_f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor); return w

func _barra(r: Rect2, v: float, cor: Color) -> void:
	draw_rect(r.grow(4), Color(0.03, 0.05, 0.1, 0.72)); draw_rect(r.grow(4), Color(cor, 0.8), false, 2.0); draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(v, 0, 1), r.size.y)), cor)


func _draw() -> void:
	var j = p.eu(); var s := size; var c := s / 2.0
	if j == null or p.fase in ["fim", "espera", "revelacao", "reuniao"] or p.mapa_ui: return
	if j.no_duto >= 0: _duto(s)
	# progresso e relógio
	_barra(Rect2(20, 20, 420, 20), p.progresso, T.VERDE); _txt(Vector2(26, 36), "TASKS DA EQUIPE  %d%%" % int(p.progresso * 100), 15)
	var t := int(ceil(p.tempo)); _txt(Vector2(c.x, 44), "%02d:%02d" % [t / 60, t % 60], 36, T.VERMELHO if t < 60 else Color.WHITE, 1)
	# minhas tasks
	var nl := 0; var ne := 0
	for q in p.tarefas:
		if q.dono == Rede.meu_id(): nl += 1
		elif p.minha_dupla(q): ne += 1
	if j.no_duto >= 0: return
	var lg := 520.0
	for q in p.tarefas: if p.minha_dupla(q): lg = maxf(lg, _f.get_string_size("%s: %s" % [p.nome_sala(q.sala), p.nome_tarefa(q)], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 26)
	draw_rect(Rect2(10, 50, lg, 44 + nl * 21 + (34 + ne * 20 if ne > 0 else 0)), Color(0.02, 0.03, 0.07, 0.62))
	var y := 74.0; _txt(Vector2(20, y), ("SABOTADOR: finja estas tasks" if p.sou_sab else "SUAS TASKS") if j.vivo else "ANJINHO: termine suas tasks", 17, T.VERMELHO if p.sou_sab else T.LINHA); y += 24
	var mudo: bool = p.emergs.has("radio") and not p.sou_sab
	if mudo: _txt(Vector2(20, y), "Sem sinal...", 17, T.VERMELHO); y += 24
	for q in [] if mudo else p.tarefas:
		if q.dono == Rede.meu_id(): _txt(Vector2(20, y), "%s: %s" % [p.nome_sala(q.sala), p.nome_tarefa(q)], 16, T.VERDE if q.feita else Color.WHITE); y += 21
	y += 8
	if not mudo and ne > 0:
		_txt(Vector2(20, y), "SUAS TASKS DE DUPLA", 17, T.AMARELO); y += 23
		for q in p.tarefas:
			if p.minha_dupla(q): _txt(Vector2(20, y), "%s: %s" % [p.nome_sala(q.sala), p.nome_tarefa(q)], 15, T.VERDE if q.feita else Color(1, 0.92, 0.75)); y += 20
	# emergências
	var ya: float = 82.0 + gps.desenhar(self, get_process_delta_time()); var pisca := fmod(Time.get_ticks_msec() * 0.002, 1.0) < 0.6
	for k in p.emergs:
		var e: Dictionary = p.emergs[k]; var nm: String = p.EMERG[k].nome + (" - " + p.titulo(e.sala) if k in p.COM_SALA else "")
		_txt(Vector2(c.x, ya), nm + ("  %d s" % int(ceil(e.resta)) if e.resta < 1000 else ""), 24, T.VERMELHO if pisca else T.AMARELO, 1); _txt(Vector2(c.x, ya + 23), p.EMERG[k].dica, 17, Color.WHITE, 1); ya += 56
	if p.emergs.size() > 0 and pisca: draw_rect(Rect2(Vector2.ZERO, s), Color(1, 0.1, 0.05, 0.22), false, 12.0)
	# avisos
	var agora := Time.get_ticks_msec(); _avisos = _avisos.filter(func(a): return a[2] > agora); var yv := s.y * 0.30
	for a in _avisos: _txt(Vector2(c.x, yv), a[0], 22, a[1], 1); yv += 30
	# mira
	if j.vivo and j.no_duto < 0 and not j.atordoado and p.mapa_ui == null:
		var ar = j.arma; var cor := T.VERMELHO if ar.recarregando else Color.WHITE.lerp(T.LINHA, _aberto); var r := lerpf(13.0, 19.0, _aberto)
		draw_circle(c, 3.4, Color(0, 0, 0, 0.45)); draw_circle(c, 2.2, cor)
		for i in 4: var a := _giro + PI / 4 + i * PI / 2; draw_arc(c, r, a - 0.42, a + 0.42, 12, Color(0, 0, 0, 0.45), 5.0, true); draw_arc(c, r, a - 0.42, a + 0.42, 12, cor, 2.4, true)
		var cb := T.LINHA if ar.carga > 0.3 and not ar.recarregando else T.VERMELHO; _barra(Rect2(c.x - 170, s.y - 50, 340, 16), ar.carga, cb); _txt(Vector2(c.x, s.y - 62), "SEM ENERGIA" if ar.sem_energia else ("RECARREGANDO..." if ar.recarregando else "ARMA DE GRAVIDADE"), 14, Color.WHITE, 1)
	for q in p.tarefas:
		if q.tipo != "casal" or q.feita or p.prog.get("c%d" % q.i, 0.0) <= 0.02 or p.sala_de(j.global_position) != q.sala: continue
		_txt(Vector2(c.x, s.y - 172), "Segurem os dois objetos nos círculos!", 20, T.VERDE, 1); _barra(Rect2(c.x - 140, s.y - 164, 280, 12), p.prog["c%d" % q.i], T.VERDE)
	# interação
	if dica != "" and j.no_duto < 0: _txt(Vector2(c.x, s.y - 130), ("[%s]  " % Config.tecla("interagir") if dica_tecla else "") + dica, 23, Color.WHITE, 1)
	if barra_acao >= 0.0: _barra(Rect2(c.x - 140, s.y - 116, 280, 14), barra_acao, T.AMARELO)
	# sabotador
	if p.sou_sab and j.vivo and j.no_duto < 0:
		var v = p.vitima(); var ok: bool = v != null and p.recarga_matar <= 0.0; _botao(Vector2(s.x - 110, s.y - 100), "MATAR", Config.tecla("matar"), p.recarga_matar, ok); if ok: _txt(Vector2(s.x - 110, s.y - 178), v.info.nome, 18, T.VERMELHO, 1)
	if not j.vivo: _txt(Vector2(c.x, s.y - 66), "Assombrar: carregando %d:%02d" % [int(ceil(p.recarga_susto)) / 60, int(ceil(p.recarga_susto)) % 60] if p.recarga_susto > 0.0 else "Assombrar: pronto, chegue perto de alguém", 18, T.AMARELO if p.recarga_susto > 0.0 else T.VERDE, 1)
	if not j.vivo: _txt(Vector2(c.x, s.y - 40), "[%s] sobe voando     [%s] desce" % [Config.tecla("pular"), Config.tecla("descer")], 18, T.LINHA, 1)
	_txt(Vector2(s.x - 20, s.y - 20), "[%s] mapa" % Config.tecla("mapa"), 16, Color(1, 1, 1, 0.7), 2)
	# quem está falando
	var yf := 90.0
	for id in Rede.jogadores:
		if Voz.esta_falando(id) and p.volume_voz(id) > 0.0: _txt(Vector2(s.x - 20, yf), "♪ " + Rede.jogadores[id].nome, 18, Config.CORES[Rede.jogadores[id].cor].lightened(0.3), 2); yf += 24


func _botao(q: Vector2, t: String, k: String, rec: float, ok: bool) -> void:
	draw_circle(q, 58, Color(0.35, 0.04, 0.05, 0.9) if ok else Color(0.1, 0.1, 0.14, 0.8)); draw_arc(q, 58, 0, TAU, 40, T.VERMELHO if ok else Color(0.4, 0.4, 0.45), 4.0, true)
	_txt(q + Vector2(0, 2), t, 18, Color.WHITE if ok else Color(1, 1, 1, 0.5), 1); _txt(q + Vector2(0, 28), "%d" % ceil(rec) if rec > 0.0 else k, 20 if rec > 0.0 else 15, T.AMARELO, 1)


## Primeira pessoa dentro do duto: a sala aparece por trás da grade. Só o sabotador vê isto.
var _pisca_duto := 0.0
func piscar_duto() -> void: _pisca_duto = 1.0
func _duto(s: Vector2) -> void:
	var a := Vector2(s.x * 0.2, s.y * 0.13); var b := Vector2(s.x * 0.8, s.y * 0.8); var tx := [Color("0b0c12"), Color("15171f"), Color("1c1f2a"), Color("101219")]
	# paredes de metal do duto, em perspectiva
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), Vector2(b.x, a.y), a]), tx[0]); draw_colored_polygon(PackedVector2Array([Vector2.ZERO, a, Vector2(a.x, b.y), Vector2(0, s.y)]), tx[1]); draw_colored_polygon(PackedVector2Array([Vector2(s.x, 0), s, b, Vector2(b.x, a.y)]), tx[1]); draw_colored_polygon(PackedVector2Array([Vector2(0, s.y), Vector2(a.x, b.y), b, s]), tx[2])
	for k in [0.35, 0.7]:
		var p1 := Vector2.ZERO.lerp(a, k); var p2 := s.lerp(b, k); draw_rect(Rect2(p1, p2 - p1), Color("2b2f3d"), false, 5.0)
	# grade: lâminas inclinadas com frestas
	var n := 9; var h := (b.y - a.y) / n
	for i in n:
		var y := a.y + i * h; draw_rect(Rect2(a.x, y, b.x - a.x, h * 0.36), Color("171a24")); draw_rect(Rect2(a.x, y + h * 0.36, b.x - a.x, h * 0.08), Color("5a6178")); draw_rect(Rect2(a.x, y - h * 0.04, b.x - a.x, h * 0.05), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(a.x + (b.x - a.x) * 0.5 - 7, a.y, 14, b.y - a.y), Color("1d202b")); draw_rect(Rect2(a, b - a), Color("3a3f52"), false, 14.0)
	for q in [a, Vector2(b.x, a.y), Vector2(a.x, b.y), b]: draw_circle(q, 11, Color("6d7590")); draw_line(q - Vector2(6, 6), q + Vector2(6, 6), Color("1b1e28"), 3.0)
	_txt(Vector2(s.x / 2, a.y - 34), p.titulo(p.els["d%d" % p.eu().no_duto].sala), 28, Color.WHITE, 1)
	var v: Array = p.vizinhos(p.eu().no_duto); var puls := sin(Time.get_ticks_msec() * 0.006) * 8.0; var mx := get_viewport().get_mouse_position().x
	for k in 2:
		var lado := -1.0 if k == 0 else 1.0; var em: bool = mx < s.x * 0.24 if k == 0 else mx > s.x * 0.76; var q := Vector2(s.x * 0.5 + lado * (s.x * 0.4 + puls), s.y * 0.46); var e := 1.25 if em else 1.0
		draw_colored_polygon(PackedVector2Array([q + Vector2(lado * 60, 0) * e, q + Vector2(-lado * 20, -55) * e, q + Vector2(-lado * 20, 55) * e]), T.AMARELO if em else T.VERMELHO)
		_txt(q + Vector2(-lado * puls, 100), p.titulo(p.els["d%d" % v[k]].sala), 20, Color.WHITE, 1); _txt(q + Vector2(-lado * puls, 126), "[%s] ou clique" % Config.tecla("esquerda" if k == 0 else "direita"), 16, T.AMARELO, 1)
	_txt(Vector2(s.x / 2, s.y * 0.9), "[%s]  SAIR NESTA SALA" % Config.tecla("interagir"), 28, T.VERDE, 1)
	_pisca_duto = maxf(_pisca_duto - get_process_delta_time() * 4.0, 0.0); draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, _pisca_duto))
