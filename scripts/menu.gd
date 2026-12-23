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
		var b: Node3D = load("res://scenes/personagem.tscn").instantiate(); add_child(b); b.position = Vector3(1.9 + i * 1.15, 0, 2.6 - absf(i - 1.5) * 0.5); b.rotation.y = -0.25 - i * 0.08; b.aplicar({"cor": [eu.cor, 1, 3, 5][i], "chapeu": [eu.chapeu, 4, 3, 8][i], "roupa": [eu.roupa, 3, 2, 5][i]})
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Som.musica("sala"); Rede.falhou.connect(func(m): _aviso(m)); Rede.lista_mudou.connect(_entrou)
	var c := CanvasLayer.new(); add_child(c); _ui = Control.new(); _ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _ui.theme = T.tema(); c.add_child(_ui)
	var p := PanelContainer.new(); p.position = Vector2(80, 14); p.custom_minimum_size = Vector2(560, 0); _ui.add_child(p); var v := T.coluna(14); p.add_child(v)
	v.add_child(T.rotulo("GRAVIDADE", 60, T.LINHA, true)); v.add_child(T.rotulo("SUSPEITA", 46, T.VERMELHO, true))
	_cx = T.coluna(12); v.add_child(_cx); _msg = T.rotulo("", 18, T.VERMELHO, true); _msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _msg.custom_minimum_size.x = 500; v.add_child(_msg)
	_inicio()
	if Rede.ultimo_erro != "": _aviso(Rede.ultimo_erro); Rede.ultimo_erro = ""


func _limpar() -> void:
	for c in _cx.get_children(): c.queue_free()
	_msg.text = ""

func _inicio() -> void:
	_limpar()
	_cx.add_child(T.botao("CRIAR PARTIDA", _criar, 0, 28)); _cx.add_child(T.botao("ENTRAR NA SALA", _entrar, 0, 28)); _cx.add_child(T.botao("CONFIGURAÇÕES", func(): _ui.add_child(preload("res://scripts/configuracoes.gd").new()), 0, 28))

func _criar() -> void:
	_limpar(); _cx.add_child(T.rotulo("Configure a sua sala", 22, Color.WHITE, true)); _cx.add_child(REGRAS_UI.new()); _cx.add_child(VPN.quadro(true, func(m): _aviso(m, T.AMARELO)))
	_cx.add_child(T.botao("CRIAR SALA", func():
		Config.salvar(); _aviso("Criando a sala...", T.AMARELO)
		if await Rede.criar(): get_tree().change_scene_to_file("res://scenes/lobby.tscn"), 0, 26))
	_cx.add_child(T.botao("Voltar", _inicio))

func _entrar() -> void:
	_limpar(); _cx.add_child(T.rotulo("Código da sala", 22, Color.WHITE, true)); var e := LineEdit.new(); e.placeholder_text = "Cole aqui o código do seu amigo"; e.alignment = HORIZONTAL_ALIGNMENT_CENTER; e.add_theme_font_size_override("font_size", 28); _cx.add_child(e); e.grab_focus.call_deferred()
	var ir := func(): _aviso("Procurando a sala...", T.AMARELO); Rede.entrar(e.text.get_slice("código:", e.text.get_slice_count("código:") - 1))
	_cx.add_child(T.botao("Colar", func(): e.text = DisplayServer.clipboard_get().get_slice("código:", DisplayServer.clipboard_get().get_slice_count("código:") - 1).strip_edges())); _cx.add_child(T.botao("ENTRAR", ir, 0, 26)); e.text_submitted.connect(func(_x): ir.call()); _cx.add_child(VPN.quadro(false, func(m): _aviso(m, T.AMARELO))); _cx.add_child(T.botao("Voltar", func(): Rede.cancelar(); _inicio()))


func _entrou() -> void:
	if Rede.jogadores.has(Rede.meu_id()) and not Rede.em_partida and Rede.conectado() and not Rede.anfitriao(): get_tree().change_scene_to_file("res://scenes/lobby.tscn")

func _aviso(t: String, cor := Color(1.0, 0.45, 0.4)) -> void: _msg.text = t; _msg.add_theme_color_override("font_color", cor)

func _process(d: float) -> void:
	_seg += d; _cam.look_at_from_position(Vector3(1.2 + sin(_seg * 0.15) * 0.5, 1.75, 6.2), Vector3(1.2, 1.25, 0))
