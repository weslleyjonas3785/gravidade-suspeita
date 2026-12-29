extends Node
## Configurações do jogo (teclas, áudio, vídeo, jogador e regras). Salvas em user://config.json.

signal mudou

const ARQUIVO := "user://config.json"
const VERSAO := 3
## ação: [nome na tela, tecla padrão]. Valores negativos são botões do mouse.
const ACOES := {
	"frente": ["Andar para frente", KEY_W], "tras": ["Andar para trás", KEY_S], "esquerda": ["Andar para esquerda", KEY_A], "direita": ["Andar para direita", KEY_D],
	"correr": ["Correr", KEY_SHIFT], "pular": ["Pular / fantasma sobe", KEY_SPACE], "descer": ["Fantasma desce", KEY_C], "interagir": ["Interagir", KEY_E], "matar": ["Matar (sabotador)", KEY_Q],
	"mapa": ["Abrir mapa", KEY_TAB], "arma": ["Arma de gravidade", -MOUSE_BUTTON_LEFT], "arremessar": ["Arremessar objeto", -MOUSE_BUTTON_RIGHT],
	"voz": ["Falar na votação (segurar)", KEY_CAPSLOCK], "chat": ["Escrever no chat", KEY_T], "sala": ["Configurar a sala (anfitrião)", KEY_G],
}
## regra: [nome na tela, mínimo, máximo, passo, unidade, padrão]
const REGRAS := {
	"tempo_partida": ["Tempo da partida", 5, 15, 1, "min", 15],
	"tempo_discussao": ["Tempo de discussão", 10, 180, 5, "s", 45],
	"tempo_voto": ["Tempo de votação", 15, 180, 5, "s", 60],
	"tarefas": ["Tasks por jogador", 1, 5, 1, "", 5],
	"sabotadores": ["Sabotadores", 1, 2, 1, "", 1],
}
## Regras que não aparecem na engrenagem.
const FIXAS := {"tarefas_coop": 2, "recarga_matar": 60, "recarga_sabotagem": 20, "reunioes": 1, "emergencia": 90, "velocidade": 100, "revelar": 1, "voz_perto": 1}
const CORES := [Color("e8762a"), Color("2f7be8"), Color("35b454"), Color("e0323f"), Color("f0cf33"), Color("9147d8"), Color("ff7ac0"), Color("29c9cf"), Color("f2f4f8"), Color("3a3d4c"), Color("8a5a32"), Color("a6ec3f")]
const NOMES_CORES := ["Laranja", "Azul", "Verde", "Vermelho", "Amarelo", "Roxo", "Rosa", "Ciano", "Branco", "Preto", "Marrom", "Limão"]
const CHAPEUS := ["Sem chapéu", "Capacete", "Boné", "Cozinheiro", "Cartola", "Coroa", "Alien", "Festa", "Viking", "Macaco", "Cervo", "Boi", "Veado", "Cavalo", "Porco", "Panda", "Sapo", "Galinha", "Coelho", "Leão"]
const ROUPAS := ["Só o macacão", "Operário", "Jaleco", "Terno", "Colete", "Herói", "Mergulhador", "Vaquinha", "Abelha", "Onça", "Mochila a jato", "Poncho", "Tartaruga"]
## Mesma ordem das roupas: cada conjunto é dividido em peitoral (com braços e costas) e pernas (com sapatos).
const PERNAS := ["Só o macacão", "Operário", "Calça social cinza", "Terno", "Jeans", "Herói", "Pé de pato", "Vaquinha", "Abelha", "Onça", "Piloto", "Calça bege", "Tartaruga"]

var dados := {
	"jogador": {"nome": "Jogador", "cor": 0, "chapeu": 1, "roupa": 1, "pernas": 1},
	"audio": {"geral": 80, "efeitos": 90, "musica": 45, "voz": 100, "microfone": 100, "modo_voz": 0, "aparelho": "Default"},
	"video": {"tela_cheia": false, "vsync": true, "escala": 100, "sombras": true, "msaa": 1, "brilho": 100, "campo": 70, "sensibilidade": 100, "inverter": false, "limite": 0},
	"teclas": {}, "regras": {}, "versao": 0,
}


func _ready() -> void:
	for b in ["Efeitos", "Musica", "Voz", "Mic"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Mic"), true)
	for a in ACOES:
		dados.teclas[a] = ACOES[a][1]
	for r in REGRAS:
		dados.regras[r] = REGRAS[r][5]
	dados.jogador.nome = "Jogador%d" % randi_range(10, 99)
	var lido = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO)) if FileAccess.file_exists(ARQUIVO) else null
	if lido is Dictionary:
		if int(lido.get("versao", 0)) != VERSAO:
			lido.erase("regras")
			if lido.get("teclas") is Dictionary: lido.teclas.erase("voz")
			if lido.get("audio") is Dictionary: lido.audio.erase("modo_voz")
		for g in dados:
			if not lido.has(g): continue
			if dados[g] is Dictionary and lido[g] is Dictionary:
				for k in dados[g]:
					if lido[g].has(k): dados[g][k] = type_convert(lido[g][k], typeof(dados[g][k]))
			elif typeof(dados[g]) == typeof(lido[g]): dados[g] = lido[g]
	for r in REGRAS:
		dados.regras[r] = clampi(dados.regras[r], REGRAS[r][1], REGRAS[r][2])
	dados.versao = VERSAO; aplicar()
	# qualquer cena que for rodada no editor leva à tela inicial
	if OS.get_cmdline_user_args().is_empty(): _inicio.call_deferred()


func _inicio() -> void:
	var c := get_tree().current_scene
	if c == null or c.scene_file_path != "res://scenes/menu.tscn": get_tree().change_scene_to_file.call_deferred("res://scenes/menu.tscn")


func salvar() -> void:
	var f := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(dados, "\t"))
	aplicar()


func aplicar() -> void:
	for a in ACOES:
		if not InputMap.has_action(a): InputMap.add_action(a)
		InputMap.action_erase_events(a)
		InputMap.action_add_event(a, evento(dados.teclas[a]))
	var au: Dictionary = dados.audio
	for b in [["Master", au.geral], ["Efeitos", au.efeitos], ["Musica", au.musica], ["Voz", au.voz]]:
		var i := AudioServer.get_bus_index(b[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(b[1] / 100.0, 0.0001)))
		AudioServer.set_bus_mute(i, b[1] <= 0)
	if au.aparelho in AudioServer.get_input_device_list(): AudioServer.input_device = au.aparelho
	var v: Dictionary = dados.video
	if DisplayServer.get_name() != "headless":
		var modo := DisplayServer.WINDOW_MODE_FULLSCREEN if v.tela_cheia else DisplayServer.WINDOW_MODE_WINDOWED
		if (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN) != v.tela_cheia: DisplayServer.window_set_mode(modo)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = v.limite
	get_viewport().scaling_3d_scale = v.escala / 100.0
	get_viewport().msaa_3d = v.msaa
	mudou.emit()


static func evento(c: int) -> InputEvent:
	if c < 0:
		var m := InputEventMouseButton.new(); m.button_index = -c as MouseButton; return m
	var k := InputEventKey.new(); k.physical_keycode = c as Key; return k


static func nome_tecla(c: int) -> String:
	if c < 0: return {1: "Mouse esquerdo", 2: "Mouse direito", 3: "Mouse do meio", 4: "Roda para cima", 5: "Roda para baixo"}.get(-c, "Mouse %d" % -c)
	return {KEY_SPACE: "Espaço", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt"}.get(c, OS.get_keycode_string(c))


func tecla(a: String) -> String:
	return nome_tecla(dados.teclas[a])


func regras_padrao() -> Dictionary:
	var d := {}
	for r in REGRAS: d[r] = REGRAS[r][5]
	return d.merged(FIXAS)
