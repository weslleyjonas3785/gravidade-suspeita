extends Node3D
## Tela inicial: criar partida, entrar na sala, configurações.

const VPN := preload("res://scripts/vpn.gd")
const T := preload("res://scripts/tema.gd")
const REGRAS_UI := preload("res://scripts/regras_sala.gd")
var _cam: Camera3D
var _ui: Control
var _cx: VBoxContainer
var _msg: Label
var _seg := 0.0


func _ready() -> void:
	preload("res://scripts/ambiente.gd").criar(self); add_child(load("res://scenes/sala.tscn").instantiate())
	_cam = Camera3D.new(); _cam.fov = 60; _cam.current = true; add_child(_cam); var eu: Dictionary = Config.dados.jogador
	for i in 4:
		var b: Node3D = load("res://scenes/personagem.tscn").instantiate(); add_child(b); b.position = Vector3(1.9 + i * 1.15, 0, 2.6 - absf(i - 1.5) * 0.5); b.rotation.y = -0.25 - i * 0.08; b.aplicar({"cor": [eu.cor, 1, 3, 5][i], "chapeu": [eu.chapeu, 4, 3, 8][i], "roupa": [eu.roupa, 3, 2, 5][i], "pernas": [eu.pernas, 3, 2, 5][i]})
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Som.musica("sala"); Rede.falhou.connect(func(m): _aviso(m)); Rede.lista_mudou.connect(_entrou); Procura.mudou.connect(_listar)
	var c := CanvasLayer.new(); add_child(c); _ui = Control.new(); _ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _ui.theme = T.tema(); c.add_child(_ui)
	_ver = T.botao("", func(): Atualiza.conferir(true), 0, 18); _ui.add_child(_ver); Atualiza.mudou.connect(_versao); _versao()
	if DisplayServer.get_name() != "headless": Atualiza.conferir.call_deferred()
	var p := PanelContainer.new(); p.position = Vector2(80, 14); p.custom_minimum_size = Vector2(560, 0); _ui.add_child(p); var v := T.coluna(14); p.add_child(v)
	v.add_child(T.rotulo("GRAVIDADE", 60, T.LINHA, true)); v.add_child(T.rotulo("SUSPEITA", 46, T.VERMELHO, true))
	_cx = T.coluna(12); v.add_child(_cx); _msg = T.rotulo("", 18, T.VERMELHO, true); _msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _msg.custom_minimum_size.x = 500; v.add_child(_msg)
	_inicio()
	if Rede.ultimo_erro != "": _aviso(Rede.ultimo_erro); Rede.ultimo_erro = ""


## Canto de baixo: versão e se é a mais nova. Clicar procura de novo.
var _ver: Button
func _versao() -> void:
	_ver.text = "versão %s%s" % [Rede.versao(), "" if Atualiza.estado == "" else "  -  " + Atualiza.estado]; _ver.reset_size(); _ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 14)

func _limpar() -> void:
	for c in _cx.get_children(): c.queue_free()
	_msg.text = ""

func _inicio() -> void:
	_limpar(); Procura.parar()
	_cx.add_child(T.botao("CRIAR SALA", _criar, 0, 28)); _cx.add_child(T.botao("ENTRAR NA SALA / LAN", _entrar, 0, 28)); _cx.add_child(T.botao("CONFIGURAÇÕES", func(): _ui.add_child(preload("res://scripts/configuracoes.gd").new()), 0, 28))

func _criar() -> void:
	_limpar(); _cx.add_child(T.rotulo("Configure a sua sala", 22, Color.WHITE, true)); _cx.add_child(REGRAS_UI.new()); _cx.add_child(VPN.quadro(true, func(m): _aviso(m, T.AMARELO)))
	_cx.add_child(T.botao("CRIAR SALA", func():
		Config.salvar(); _aviso("Criando a sala...", T.AMARELO)
		if await Rede.criar(): get_tree().change_scene_to_file("res://scenes/lobby.tscn"), 0, 26))
	_cx.add_child(T.botao("Voltar", _inicio))

func _entrar() -> void:
	_limpar(); Procura.buscar(); _cx.add_child(T.rotulo("Salas encontradas (sua rede e VPN)", 22, Color.WHITE, true))
	var rola := ScrollContainer.new(); rola.custom_minimum_size = Vector2(520, 176); rola.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _cx.add_child(rola); _salas = T.coluna(6); _salas.size_flags_horizontal = Control.SIZE_EXPAND_FILL; rola.add_child(_salas); _listar()
	_cx.add_child(T.rotulo("Não apareceu? Cole o código da sala ou o IP do Radmin do seu amigo", 16, Color(0.75, 0.82, 0.95), true))
	var l := T.linha(); _cx.add_child(l); var e := LineEdit.new(); e.placeholder_text = "Código ou IP"; e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; e.add_theme_font_size_override("font_size", 24); l.add_child(e)
	var ir := func(): _aviso("Procurando a sala...", T.AMARELO); Rede.entrar(e.text.get_slice("código:", e.text.get_slice_count("código:") - 1))
	l.add_child(T.botao("Colar", func(): e.text = DisplayServer.clipboard_get().get_slice("código:", DisplayServer.clipboard_get().get_slice_count("código:") - 1).strip_edges())); l.add_child(T.botao("ENTRAR", ir)); e.text_submitted.connect(func(_x): ir.call())
	_cx.add_child(VPN.quadro(false, func(m): _aviso(m, T.AMARELO))); _cx.add_child(T.botao("Voltar", func(): Rede.cancelar(); _inicio()))

## Salas que apareceram sozinhas: é só clicar.
var _salas: VBoxContainer
func _listar() -> void:
	if not is_instance_valid(_salas) or _salas.is_queued_for_deletion(): return
	for c in _salas.get_children(): c.queue_free()
	if Procura.salas.is_empty(): _salas.add_child(T.rotulo("Procurando salas...", 20, T.AMARELO, true)); return
	for k in Procura.salas:
		var s: Dictionary = Procura.salas[k]; var motivo := "partida em andamento" if s.jogando else ("sala cheia" if s.n >= s.max else ("versão %s, a sua é %s" % [s.v, Rede.versao()] if s.v != Rede.versao() else ""))
		var b := T.botao("Sala de %s    %d/%d%s" % [s.nome, s.n, s.max, "" if motivo == "" else "  (%s)" % motivo], func(): _aviso("Entrando na sala de %s..." % s.nome, T.AMARELO); Rede.entrar_ip(s.ip), 0, 22); b.disabled = motivo != ""; b.set_meta("sala", k); _salas.add_child(b)

func _exit_tree() -> void:
	if Procura.buscando: Procura.parar()

func _entrou() -> void:
	if Rede.jogadores.has(Rede.meu_id()) and not Rede.em_partida and Rede.conectado() and not Rede.anfitriao(): get_tree().change_scene_to_file("res://scenes/lobby.tscn")

func _aviso(t: String, cor := Color(1.0, 0.45, 0.4)) -> void: _msg.text = t; _msg.add_theme_color_override("font_color", cor)

func _process(d: float) -> void:
	_seg += d; _cam.look_at_from_position(Vector3(1.2 + sin(_seg * 0.15) * 0.5, 1.75, 6.2), Vector3(1.2, 1.25, 0))
