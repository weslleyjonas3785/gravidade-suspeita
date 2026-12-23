extends Control
## Tela de configurações: teclas, áudio e voz, vídeo.

const T := preload("res://scripts/tema.gd")
signal fechada

var _esperando := ""
var _botoes := {}
var _medidor: ProgressBar
var _abas: TabContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); theme = T.tema()
	var f := ColorRect.new(); f.color = Color(0, 0, 0, 0.55); f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(f)
	var c := CenterContainer.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(c)
	var p := PanelContainer.new(); p.custom_minimum_size = Vector2(960, 700); c.add_child(p)
	var v := T.coluna(); p.add_child(v); v.add_child(T.rotulo("CONFIGURAÇÕES", 28, T.LINHA, true))
	_abas = TabContainer.new(); _abas.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(_abas)
	_teclas(_aba("Teclas")); _audio(_aba("Áudio e voz")); _video(_aba("Vídeo"));
	var l := T.linha(); l.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(l)
	l.add_child(T.botao("Restaurar teclas", func():
		for a in Config.ACOES: Config.dados.teclas[a] = Config.ACOES[a][1]
		_atualizar_teclas(), 220))
	l.add_child(T.botao("Salvar e voltar", fechar, 260, 20))
	if not Rede.conectado(): l.add_child(T.botao("Fechar o jogo", func(): Config.salvar(); get_tree().quit(), 200))


func aba(i: int) -> void: _abas.current_tab = i


func fechar() -> void:
	Voz.testar = false; Config.salvar(); fechada.emit(); queue_free()


func _aba(nome: String) -> VBoxContainer:
	var s := ScrollContainer.new(); s.name = nome; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _abas.add_child(s)
	var v := T.coluna(8); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(v); return v


func _linha(pai: Control, nome: String, c: Control) -> void:
	var l := T.linha(16); var r := T.rotulo(nome, 18); r.custom_minimum_size.x = 360; l.add_child(r); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.add_child(c); pai.add_child(l)


func _barra(pai: Control, nome: String, val: float, mi: float, ma: float, passo: float, un: String, f: Callable, ativo := true) -> HSlider:
	var l := T.linha(12); var s := HSlider.new(); s.min_value = mi; s.max_value = ma; s.step = passo; s.value = val; s.editable = ativo; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var n := T.rotulo("", 18, T.AMARELO); n.custom_minimum_size.x = 100
	var txt := func(x: float) -> String:
		if un == "sim/não": return "Sim" if x > 0 else "Não"
		if nome.begins_with("Emergência") and x == 0: return "Nunca"
		return "%d %s" % [x, un] if un != "%" else "%d%%" % x
	n.text = txt.call(val); s.value_changed.connect(func(x): n.text = txt.call(x); f.call(x)); l.add_child(s); l.add_child(n); _linha(pai, nome, l); return s


func _opcoes(pai: Control, nome: String, lista: Array, i: int, f: Callable) -> void:
	var o := OptionButton.new()
	for x in lista: o.add_item(x)
	o.selected = i; o.item_selected.connect(f); _linha(pai, nome, o)


func _teclas(v: Control) -> void:
	v.add_child(T.rotulo("Clique em uma ação e aperte a nova tecla ou botão do mouse. Esc cancela.", 16, Color(1, 1, 1, 0.7)))
	for a in Config.ACOES:
		var b := T.botao("", func(): _esperando = a; _atualizar_teclas()); _botoes[a] = b; _linha(v, Config.ACOES[a][0], b)
	_atualizar_teclas()

func _atualizar_teclas() -> void:
	for a in _botoes: _botoes[a].text = "Aperte uma tecla..." if a == _esperando else Config.tecla(a)

func _input(e: InputEvent) -> void:
	if _esperando == "" or not (e is InputEventKey or e is InputEventMouseButton) or not e.pressed: return
	get_viewport().set_input_as_handled()
	var c: int = e.physical_keycode if e is InputEventKey else -e.button_index
	if c != KEY_ESCAPE:
		for o in Config.dados.teclas: # tecla já usada: troca as duas
			if Config.dados.teclas[o] == c: Config.dados.teclas[o] = Config.dados.teclas[_esperando]
		Config.dados.teclas[_esperando] = c
	_esperando = ""; _atualizar_teclas(); Config.aplicar()


func _audio(v: Control) -> void:
	var a: Dictionary = Config.dados.audio
	for x in [["geral", "Volume geral"], ["efeitos", "Efeitos"], ["musica", "Música"], ["voz", "Voz dos outros jogadores"]]:
		_barra(v, x[1], a[x[0]], 0, 100, 1, "%", func(n): a[x[0]] = int(n); Config.aplicar())
	v.add_child(HSeparator.new()); v.add_child(T.rotulo("Chamada de voz", 20, T.LINHA))
	_opcoes(v, "Microfone (só na votação)", ["Segurar %s para falar" % Config.tecla("voz"), "Desligado"], a.modo_voz / 2, func(i): a.modo_voz = i * 2)
	var ap := AudioServer.get_input_device_list(); _opcoes(v, "Aparelho", ap, maxi(ap.find(a.aparelho), 0), func(i): a.aparelho = ap[i]; Config.aplicar())
	_barra(v, "Volume do meu microfone", a.microfone, 0, 200, 5, "%", func(n): a.microfone = int(n))
	_medidor = ProgressBar.new(); _medidor.max_value = 1.0; _medidor.show_percentage = false; _medidor.custom_minimum_size.y = 22; _linha(v, "Teste: fale e veja a barra", _medidor)
	_abas.tab_changed.connect(func(i): Voz.testar = i == 1)

func _process(_d: float) -> void:
	if _medidor: _medidor.value = Voz.nivel


func _video(v: Control) -> void:
	var d: Dictionary = Config.dados.video; var ok := func(): Config.aplicar()
	for x in [["tela_cheia", "Tela cheia"], ["vsync", "Sincronia vertical (V-Sync)"], ["sombras", "Sombras"], ["inverter", "Inverter mouse na vertical"]]:
		var c := CheckButton.new(); c.button_pressed = d[x[0]]; c.toggled.connect(func(b): d[x[0]] = b; ok.call()); _linha(v, x[1], c)
	_opcoes(v, "Suavização de bordas", ["Desligada", "2x", "4x"], d.msaa, func(i): d.msaa = i; ok.call())
	var lim := [0, 30, 60, 90, 120, 144]; _opcoes(v, "Limite de quadros", ["Sem limite", "30", "60", "90", "120", "144"], maxi(lim.find(int(d.limite)), 0), func(i): d.limite = lim[i]; ok.call())
	for x in [["escala", "Resolução 3D (menor = mais leve)", 50, 100, 5, "%"], ["brilho", "Brilho", 60, 160, 5, "%"], ["campo", "Campo de visão", 55, 95, 1, "graus"], ["sensibilidade", "Sensibilidade do mouse", 20, 250, 5, "%"]]:
		_barra(v, x[1], d[x[0]], x[2], x[3], x[4], x[5], func(n): d[x[0]] = int(n); ok.call())
