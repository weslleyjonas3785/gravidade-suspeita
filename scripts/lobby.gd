extends Node3D
## Sala de espera: armário (roupa, cor, nome) e notebook (OK e início).

const T := preload("res://scripts/tema.gd")
const JOG := preload("res://scenes/jogador.tscn")
const PONTOS := {"armario": Vector3(-6.4, 0, -3.8), "notebook": Vector3(0, 0, 0)}

var jogadores := {}
var camera: Camera3D
var _ui: CanvasLayer
var _janela: Control
var _qual := ""
var _dica: Label
var _status: Label
var _chat: Control
var _refazer := Callable()
var _fotos: Node
var _codigo: Button
var _engr: Button
var _copiado := 0.0


func _ready() -> void:
	if not Rede.conectado(): get_tree().change_scene_to_file.call_deferred("res://scenes/menu.tscn"); set_process(false); set_process_unhandled_input(false); return
	preload("res://scripts/ambiente.gd").criar(self); add_child(load("res://scenes/sala.tscn").instantiate())
	camera = preload("res://scripts/camera_jogo.gd").new(); add_child(camera)
	_ui = CanvasLayer.new(); add_child(_ui)
	var r := Control.new(); r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.theme = T.tema(); _ui.add_child(r)
	_dica = T.rotulo("", 24, Color.WHITE, true); _dica.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); _dica.offset_top = -190; _dica.offset_left = -400; _dica.offset_right = 400; r.add_child(_dica)
	_status = T.rotulo("", 19); _status.position = Vector2(20, 16); r.add_child(_status)
	_chat = preload("res://scripts/chat.gd").new(); r.add_child(_chat); _fotos = preload("res://scripts/retratos.gd").new(); add_child(_fotos)
	_codigo = T.botao("", _copiar, 520, 26); _codigo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); _codigo.offset_left = -290; _codigo.offset_right = 290; _codigo.offset_top = 14; _codigo.focus_mode = Control.FOCUS_NONE; r.add_child(_codigo)
	_engr = T.botao("", _engrenagem, 84); _engr.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); _engr.offset_left = -104; _engr.offset_right = -20; _engr.offset_top = 14; _engr.offset_bottom = 98; _engr.focus_mode = Control.FOCUS_NONE; r.add_child(_engr); _engr.draw.connect(_desenhar_engrenagem)
	var dg := T.rotulo("", 16, Color.WHITE, true); dg.name = "DicaE"; dg.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); dg.offset_left = -164; dg.offset_right = 40; dg.offset_top = 100; r.add_child(dg); dg.text = "[%s] Configurar" % Config.tecla("sala"); _engr.visible = Rede.anfitriao(); dg.visible = Rede.anfitriao()
	for n in PONTOS:
		var l := Label3D.new(); l.text = {"armario": "ARMÁRIO", "notebook": "NOTEBOOK"}[n]; l.position = PONTOS[n] + Vector3(0, 2.0 if n == "notebook" else 3.2, 0); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.font_size = 64; l.pixel_size = 0.004; l.outline_size = 16; l.modulate = T.AMARELO; add_child(l)
	Rede.lista_mudou.connect(_lista); Som.musica("sala"); _lista(); _capturar(true)


func _aparencia(d: Dictionary) -> Array: return [d.nome, d.cor, d.chapeu, d.roupa, d.pernas]

func _desenhar_engrenagem() -> void:
	var c := _engr.size / 2.0; var g := Time.get_ticks_msec() * 0.0006
	for i in 8: _engr.draw_set_transform(c, g + i * TAU / 8); _engr.draw_rect(Rect2(-6, -31, 12, 14), Color.WHITE)
	_engr.draw_set_transform(Vector2.ZERO); _engr.draw_circle(c, 22, Color.WHITE); _engr.draw_circle(c, 9, Color("1d2a4d"))


func jogador(id: int) -> Node3D: return jogadores.get(id)


func _lista() -> void:
	for id in jogadores.keys():
		if not Rede.jogadores.has(id): jogadores[id].queue_free(); jogadores.erase(id)
	var ids := Rede.jogadores.keys(); ids.sort()
	for id in ids:
		if not jogadores.has(id):
			var j: Node3D = JOG.instantiate(); j.configurar(id, Rede.jogadores[id]); var k := jogadores.size(); var a := TAU * k / 10.0 + 0.3; j.position = Vector3(sin(a) * 3.6, 0.05, cos(a) * 3.6); j.rotation.y = a + PI; add_child(j); jogadores[id] = j; j.parado = false
			_fotos.tirar(id, Rede.jogadores[id])
			if j.local: j.camera = camera; camera.seguir(j)
		elif _aparencia(jogadores[id].info) != _aparencia(Rede.jogadores[id]): jogadores[id].atualizar_info(Rede.jogadores[id]); _fotos.tirar(id, Rede.jogadores[id])
	var ok := 0
	for id in Rede.jogadores: if Rede.jogadores[id].pronto or id == 1: ok += 1
	var m := Rede.motivo_nao_inicia(); _status.text = "Jogadores: %d de %d    OK: %d\n%s" % [Rede.jogadores.size(), Rede.MAXIMO, ok, m if m != "" else ("Tudo certo! Vá ao notebook e inicie." if Rede.anfitriao() else "Tudo certo! Esperando o anfitrião iniciar.")]
	if Rede.aviso_rede() != "": _status.text += "\n" + Rede.aviso_rede()
	if _refazer.is_valid(): _refazer.call()


func _capturar(c: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if c else Input.MOUSE_MODE_VISIBLE
	var eu = jogadores.get(Rede.meu_id())
	if eu: eu.parado = not c


func _process(d: float) -> void:
	_copiado -= d; _codigo.text = "CONVITE COPIADO! Mande para o amigo" if _copiado > 0.0 else ("CÓDIGO: %s    [%s] copiar" % [Rede.codigo_bonito(), Config.nome_tecla(KEY_C)] if Rede.codigo != "" else "Gerando o código da sala..."); _codigo.visible = Rede.anfitriao(); _engr.queue_redraw()
	var eu = jogadores.get(Rede.meu_id()); _qual = ""
	if eu == null: return
	eu.parado = _janela != null or _chat.escrevendo
	if _janela == null:
		for n in PONTOS:
			if Vector2(eu.global_position.x - PONTOS[n].x, eu.global_position.z - PONTOS[n].z).length() < 2.6: _qual = n
	_dica.text = "" if _qual == "" else "[%s]  %s" % [Config.tecla("interagir"), {"armario": "Trocar roupa, cor e nome", "notebook": "Abrir o notebook"}[_qual]]


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("interagir") and _qual != "" and _janela == null: _abrir(_qual)
	elif e.is_action_pressed("sala") and _janela == null: _engrenagem()
	elif e is InputEventKey and e.pressed and e.keycode == KEY_C and _janela == null and Rede.anfitriao(): _copiar()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_V and _janela == null and Rede.anfitriao() and Rede.servidor() == "":
		_capturar(false); var er: String = preload("res://scripts/vpn.gd").ligar(true)
		if er != "": _status.text += "\n" + er
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		if _janela: _fechar()
		else: _pausa()
	elif e is InputEventMouseButton and e.pressed and _janela == null and not _chat.escrevendo: _capturar(true)


func _fechar() -> void:
	if _janela: _janela.queue_free(); _janela = null
	_refazer = Callable(); var eu = jogadores.get(Rede.meu_id()); if eu: camera.seguir(eu)
	Config.salvar(); _capturar(true)


func _abrir(q: String) -> void:
	Som.tocar("clique"); _capturar(false)
	if q == "armario": _armario()
	else: _notebook()


func _pausa() -> void:
	var w := T.janela("PAUSA", Vector2(420, 0)); _janela = w[0]; _ui.add_child(_janela); _capturar(false)
	w[1].add_child(T.botao("Continuar", _fechar, 0, 20)); w[1].add_child(T.botao("Configurações", func(): _ui.add_child(preload("res://scripts/configuracoes.gd").new()), 0, 20)); w[1].add_child(T.botao("Sair da sala", Rede.sair, 0, 20))


func _armario() -> void:
	var eu: Node3D = jogadores[Rede.meu_id()]; eu.posicionar(Vector3(-4.9, 0.05, -2.3), deg_to_rad(45)); camera.fixar(Transform3D(Basis(), Vector3.ZERO).translated(Vector3(-2.35, 1.35, -0.15)).looking_at(Vector3(-4.4, 1.15, -2.6)), Vector2.ZERO, 50.0)
	_janela = Control.new(); _janela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _janela.theme = T.tema(); _ui.add_child(_janela)
	var p := PanelContainer.new(); p.custom_minimum_size = Vector2(520, 0); p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT); p.offset_left = -580; p.offset_right = -60; p.offset_top = -300; _janela.add_child(p)
	var v := T.coluna(12); p.add_child(v); v.add_child(T.rotulo("ARMÁRIO", 28, T.LINHA, true)); var d: Dictionary = Config.dados.jogador
	v.add_child(T.rotulo("Nome")); var n := LineEdit.new(); n.text = d.nome; n.max_length = 14; v.add_child(n); n.text_changed.connect(func(t): d.nome = t; Rede.atualizar_meus_dados())
	v.add_child(T.rotulo("Cor")); var g := GridContainer.new(); g.columns = 6; v.add_child(g); var bs := []; var rot := []
	for i in Config.CORES.size():
		var b := Button.new(); b.custom_minimum_size = Vector2(72, 52); g.add_child(b); bs.append(b); b.pressed.connect(func(): d.cor = i; Som.tocar("clique"); Rede.atualizar_meus_dados())
	for x in [["chapeu", "Cabeça", Config.CHAPEUS], ["roupa", "Peitoral", Config.ROUPAS], ["pernas", "Pernas", Config.PERNAS]]:
		var l := T.linha(); v.add_child(l); var nm := T.rotulo(x[1]); nm.custom_minimum_size.x = 150; l.add_child(nm); var q := OptionButton.new(); q.custom_minimum_size = Vector2(200, 0); q.fit_to_longest_item = false; q.clip_text = true; q.get_popup().add_theme_stylebox_override("panel", T.caixa(Color(0.03, 0.06, 0.13, 0.98), T.LINHA, 2, 8, 8)); q.get_popup().add_theme_font_size_override("font_size", 16); q.get_popup().add_theme_color_override("font_disabled_color", Color(1, 0.45, 0.45, 0.6)); q.alignment = HORIZONTAL_ALIGNMENT_CENTER; q.add_theme_color_override("font_color", T.AMARELO); rot.append([q, x])
		for k in x[2].size(): q.add_item(x[2][k], k)
		q.get_popup().max_size = Vector2i(700, 520); q.item_selected.connect(func(k: int): d[x[0]] = k; Som.tocar("clique"); Rede.atualizar_meus_dados())
		var muda := func(s: int): # pula o que outra pessoa já está usando
			var k: int = d[x[0]]
			for i in x[2].size():
				k = posmod(k + s, x[2].size())
				if not Rede.usado(x[0], k, Rede.meu_id()): break
			d[x[0]] = k; q.select(k); Som.tocar("clique"); Rede.atualizar_meus_dados()
		l.add_child(T.botao("<", muda.bind(-1), 60)); l.add_child(q); l.add_child(T.botao(">", muda.bind(1), 60))
	var ig := T.botao("Pernas iguais ao peitoral", func(): d.pernas = d.roupa; Som.tocar("clique"); Rede.atualizar_meus_dados(), 0, 18); v.add_child(ig)
	v.add_child(T.botao("Pronto", _fechar, 0, 22))
	_refazer = func():
		var minha: int = Rede.jogadores[Rede.meu_id()].cor
		var eu_d: Dictionary = Rede.jogadores[Rede.meu_id()]
		for r in rot: # peça de outra pessoa fica apagada na lista, com o nome de quem pegou
			var x: Array = r[1]
			for k in x[2].size(): var dono: String = Rede.quem_usa(x[0], k, Rede.meu_id()); r[0].set_item_text(k, x[2][k] if dono == "" else "%s  (em uso: %s)" % [x[2][k], dono]); r[0].set_item_disabled(k, dono != "")
			r[0].select(eu_d[x[0]])
		var dn: String = Rede.quem_usa("pernas", eu_d.roupa, Rede.meu_id()); ig.disabled = dn != ""; ig.text = "Pernas iguais ao peitoral" if dn == "" else "Pernas deste conjunto em uso: " + dn
		for i in bs.size():
			var dono: String = Rede.quem_usa("cor", i, Rede.meu_id()); var usada := dono != ""; bs[i].tooltip_text = Config.NOMES_CORES[i] + ("" if dono == "" else " - em uso: " + dono)
			bs[i].disabled = usada; bs[i].text = "X" if usada else ("✔" if i == minha else "")
			for e in ["normal", "hover", "pressed", "disabled"]: bs[i].add_theme_stylebox_override(e, T.caixa(Config.CORES[i].darkened(0.55 if usada else 0.0), Color.WHITE if i == minha else Color(0, 0, 0, 0.5), 4 if i == minha else 2, 8, 4))
	_refazer.call()


func _notebook() -> void:
	var w := T.janela("NOTEBOOK DA SALA", Vector2(860, 0)); _janela = w[0]; _ui.add_child(_janela); var v: VBoxContainer = w[1]
	_refazer = func():
		for c in v.get_children(): if c.get_index() > 0: c.queue_free()
		var g := GridContainer.new(); g.columns = 5; g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 10); v.add_child(g)
		for id in Rede.jogadores:
			var j: Dictionary = Rede.jogadores[id]; var cx := T.coluna(2); g.add_child(cx); var f := TextureRect.new(); f.texture = _fotos.fotos.get(id); f.custom_minimum_size = Vector2(150, 120); f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; cx.add_child(f)
			cx.add_child(T.rotulo(j.nome, 17, Config.CORES[j.cor].lightened(0.3), true)); cx.add_child(T.rotulo("ANFITRIÃO" if id == 1 else ("BOT" if j.bot else ("OK" if j.pronto else "esperando")), 15, T.VERDE if j.pronto or id == 1 else T.AMARELO, true))
		if Rede.anfitriao(): var m := Rede.motivo_nao_inicia(); var b := T.botao(m if m != "" else "INICIAR PARTIDA", Rede.iniciar, 0, 26); b.disabled = m != ""; v.add_child(b)
		else: var p: bool = Rede.jogadores.get(Rede.meu_id(), {}).get("pronto", false); v.add_child(T.botao("Cancelar OK" if p else "DAR OK", func(): Rede.marcar_pronto(not p), 0, 26))
		v.add_child(T.botao("Fechar", _fechar))
	_refazer.call()


## Engrenagem: só o dono da sala mexe.
func _engrenagem() -> void:
	if not Rede.anfitriao() or _janela: return
	Som.tocar("clique"); _capturar(false); var w := T.janela("CONFIGURAR A SALA", Vector2(560, 0)); _janela = w[0]; _ui.add_child(_janela); w[1].add_child(preload("res://scripts/regras_sala.gd").new()); w[1].add_child(HSeparator.new())
	w[1].add_child(T.rotulo("Bots para completar a sala", 19, T.LINHA, true)); var l := T.linha(); l.alignment = BoxContainer.ALIGNMENT_CENTER; l.add_child(T.botao("- Bot", Rede.tirar_bot, 160)); l.add_child(T.botao("+ Bot", Rede.por_bot, 160)); w[1].add_child(l); w[1].add_child(T.botao("Pronto", _fechar, 0, 22))


func _copiar() -> void: DisplayServer.clipboard_set(Rede.convite()); Som.tocar("voto"); _copiado = 2.5
