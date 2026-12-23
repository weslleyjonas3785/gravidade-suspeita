extends Control
## Chat escrito: uma bolinha. Clicar abre a conversa; fechado, mostra em vermelho quantas mensagens não foram lidas.
## Na partida só existe na mesa de reunião; também funciona na sala de espera.

signal mudou
const T := preload("res://scripts/tema.gd")
var aberto := false
var escrevendo: bool:
	get: return aberto and _campo.has_focus()
var liberado := func() -> bool: return true
var pode_ver := func(_id: int) -> bool: return true
var _campo: LineEdit
var _linhas: VBoxContainer
var _rola: ScrollContainer
var _janela: PanelContainer
var _bola: Button
var _novas := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); offset_left = 16; offset_top = -560; offset_bottom = -16; offset_right = 456; mouse_filter = Control.MOUSE_FILTER_IGNORE
	_janela = PanelContainer.new(); _janela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _janela.offset_bottom = -82; _janela.visible = false; add_child(_janela); _janela.add_theme_stylebox_override("panel", T.caixa(Color(0.03, 0.05, 0.11, 0.94), T.LINHA, 3, 14, 12))
	var v := T.coluna(8); _janela.add_child(v); var topo := T.linha(); v.add_child(topo); var tt := T.rotulo("CHAT", 22, T.LINHA); tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL; topo.add_child(tt); var x := T.botao("X", fechar, 44); x.focus_mode = Control.FOCUS_NONE; topo.add_child(x)
	_rola = ScrollContainer.new(); _rola.size_flags_vertical = Control.SIZE_EXPAND_FILL; _rola.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(_rola); _linhas = T.coluna(6); _linhas.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _rola.add_child(_linhas)
	_campo = LineEdit.new(); _campo.max_length = 140; _campo.placeholder_text = "Escreva e aperte Enter"; _campo.custom_minimum_size.y = 44; _campo.keep_editing_on_text_submit = true; v.add_child(_campo)
	_campo.text_submitted.connect(func(t: String):
		if t.strip_edges() == "": fechar()
		else: Rede.dizer(t)
		_campo.text = "")
	_bola = Button.new(); _bola.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); _bola.offset_top = -70; _bola.offset_right = 70; _bola.focus_mode = Control.FOCUS_NONE; _bola.tooltip_text = "Chat"; add_child(_bola); _bola.pressed.connect(func(): if aberto: fechar() else: abrir()); _bola.draw.connect(_desenhar_bola)
	for e in ["normal", "hover", "pressed"]: _bola.add_theme_stylebox_override(e, T.caixa(Color("2f7be8") if e != "hover" else Color("4a95ff"), Color.WHITE, 3, 35, 4))
	Rede.chat_recebido.connect(_chegou)


func _process(_d: float) -> void:
	var pode: bool = liberado.call(); _bola.visible = pode; _bola.queue_redraw()
	if aberto and not pode: fechar()

## Balãozinho de conversa, a tecla e o número vermelho de mensagens não lidas.
func _desenhar_bola() -> void:
	var c := Vector2(35, 32); _bola.draw_circle(c, 19, Color.WHITE); _bola.draw_colored_polygon(PackedVector2Array([c + Vector2(-14, 9), c + Vector2(-2, 17), c + Vector2(-17, 25)]), Color.WHITE)
	for i in 3: _bola.draw_circle(c + Vector2(-9 + i * 9, 0), 3.2, Color("2f7be8"))
	var f := get_theme_default_font(); var tc := Config.tecla("chat"); _bola.draw_string_outline(f, Vector2(50, 66), tc, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color.BLACK); _bola.draw_string(f, Vector2(50, 66), tc, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffe14a"))
	if _novas > 0:
		var n := str(_novas) if _novas < 100 else "99+"; var l := maxf(30.0, f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 16.0); var q := Vector2(60, 8)
		var s := StyleBoxFlat.new(); s.bg_color = Color("ff2a22"); s.set_corner_radius_all(15); s.border_color = Color.WHITE; s.set_border_width_all(2); _bola.draw_style_box(s, Rect2(q - Vector2(l / 2, 15), Vector2(l, 30))); _bola.draw_string(f, q + Vector2(-l / 2, 7), n, HORIZONTAL_ALIGNMENT_CENTER, l, 19, Color.WHITE)

func abrir() -> void:
	if aberto or not liberado.call(): return
	aberto = true; _novas = 0; _janela.visible = true; _campo.grab_focus.call_deferred(); _descer(); mudou.emit()

func fechar() -> void:
	if not aberto: return
	aberto = false; _campo.text = ""; _campo.release_focus(); _janela.visible = false; mudou.emit()

func _descer() -> void:
	await get_tree().process_frame; await get_tree().process_frame
	if is_instance_valid(_rola): _rola.scroll_vertical = 999999

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("chat") and not escrevendo and liberado.call():
		if aberto: _campo.grab_focus()
		else: abrir()
		get_viewport().set_input_as_handled()

func _input(e: InputEvent) -> void:
	if aberto and e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: fechar(); get_viewport().set_input_as_handled()

func _chegou(id: int, t: String) -> void:
	if not Rede.jogadores.has(id) or not pode_ver.call(id): return
	var j: Dictionary = Rede.jogadores[id]; var l := RichTextLabel.new(); l.bbcode_enabled = false; l.fit_content = true; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.add_theme_font_size_override("normal_font_size", 19)
	l.push_color(Config.CORES[j.cor].lightened(0.35)); l.add_text(j.nome + ": "); l.pop(); l.add_text(t); _linhas.add_child(l)
	if _linhas.get_child_count() > 60: _linhas.get_child(0).queue_free()
	if aberto: _descer()
	elif id != Rede.meu_id(): _novas += 1; Som.tocar("tique", 0.0, 1.3)
