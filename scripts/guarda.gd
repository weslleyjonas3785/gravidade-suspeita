extends Node
## Proteção contra trapaça.
## 1) Neste computador: procura programas de cheat abertos e "speedhack". Só compara nomes de programas; nada é enviado a ninguém.
## 2) No dono da sala: confere o que cada jogador pede (velocidade, tasks, papel) e remove quem tenta o impossível.

const PROGRAMAS := ["cheatengine", "cheat engine", "artmoney", "wemod", "gameconqueror", "game conqueror", "extremeinjector", "extreme injector", "xenos.exe", "xenos64", "reclass", "tsearch", "x64dbg", "x32dbg", "ollydbg", "speedhack", "gamehacker", "sbgamehacker", "plitch", "squalr", "processinjector", "dllinjector"]
const VEL_MAX := 16.0      # m/s, com folga (correndo é 9,5)
const FOLGA := 16.0        # metros que a internet ruim pode "juntar"
const LIMITE := 4          # faltas leves antes de sair
var achado := ""
var _tarefa := -1
var _relogio := 0.0
var _u0 := 0.0
var _m0 := 0
var _rapido := 0
var _pos := {}             # jogador -> {p, t, saldo, livre}
var _faltas := {}          # jogador -> [momentos]
var banidos := {}
var aparelhos := {}


func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; _u0 = Time.get_unix_time_from_system(); _m0 = Time.get_ticks_msec(); _varrer()

func _process(d: float) -> void:
	_relogio += d
	if _tarefa >= 0 and WorkerThreadPool.is_task_completed(_tarefa): WorkerThreadPool.wait_for_task_completion(_tarefa); _tarefa = -1
	if _relogio < 8.0: return
	_relogio = 0.0; _varrer()
	# o relógio do jogo correndo mais que o do computador, várias vezes seguidas = speedhack
	var u := Time.get_unix_time_from_system(); var m := Time.get_ticks_msec(); var real := u - _u0; var jogo := (m - _m0) / 1000.0; _u0 = u; _m0 = m
	_rapido = _rapido + 1 if real > 1.0 and jogo > real * 1.3 else 0
	if _rapido >= 3 and Rede.conectado(): fechar("Um programa está acelerando o jogo.")

func _exit_tree() -> void:
	if _tarefa >= 0: WorkerThreadPool.wait_for_task_completion(_tarefa)

# ---------- neste computador ----------
func _varrer() -> void:
	if OS.get_name() != "Windows" or _tarefa >= 0: return
	_tarefa = WorkerThreadPool.add_task(func():
		var saida := []; OS.execute("tasklist", ["/fo", "csv", "/nh"], saida); _resultado.call_deferred(procurar(saida[0] if saida.size() > 0 else "")))

## Devolve o nome do programa proibido encontrado na lista, ou "".
static func procurar(lista: String) -> String:
	for linha in lista.split("\n"):
		var nome := linha.get_slice("\"", 1).to_lower() if linha.begins_with("\"") else linha.strip_edges().to_lower()
		for q in PROGRAMAS: if nome.contains(q): return nome
	return ""

func _resultado(n: String) -> void:
	achado = n
	if n != "" and Rede.conectado(): fechar("Programa de trapaça aberto: %s" % n)

func motivo_bloqueio() -> String: return "Feche o programa \"%s\" para poder jogar." % achado if achado != "" else ""

## Sai da sala, explica e fecha o jogo.
func fechar(motivo: String) -> void:
	set_process(false)
	if Rede.conectado(): multiplayer.multiplayer_peer.close()
	print("JOGO FECHADO: ", motivo)
	if DisplayServer.get_name() != "headless": OS.alert(motivo + "\n\nO jogo foi fechado.", "Gravidade Suspeita")
	get_tree().quit()

func aparelho() -> String: return ("gravidade" + OS.get_unique_id()).sha256_text().left(20)

# ---------- no dono da sala ----------
func limpar() -> void: _pos = {}; _faltas = {}; banidos = {}; aparelhos = {}

## O próprio jogo mudou a pessoa de lugar: não conta como teletransporte.
func soltar(id: int) -> void: _pos[id] = {"p": null, "t": 0, "saldo": FOLGA, "livre": Time.get_ticks_msec() + 2000}

func andou(id: int, p: Vector3) -> void:
	var agora := Time.get_ticks_msec()
	if not _pos.has(id): soltar(id)
	var e: Dictionary = _pos[id]
	if e.p == null or agora < e.livre: e.p = p; e.t = agora; return
	e.saldo = minf(e.saldo + VEL_MAX * (agora - e.t) / 1000.0, FOLGA) - Vector2(p.x - e.p.x, p.z - e.p.z).length(); e.p = p; e.t = agora
	if e.saldo < 0.0: e.saldo = FOLGA; falta(id, "andar rápido demais")

func falta(id: int, motivo: String, peso := 1) -> void:
	var agora := Time.get_ticks_msec(); var l: Array = _faltas.get(id, []).filter(func(t): return agora - t < 25000); for i in peso: l.append(agora)
	_faltas[id] = l
	if l.size() >= LIMITE: expulsar(id, motivo)

func expulsar(id: int, motivo: String) -> void:
	if not Rede.anfitriao() or id == 1 or Rede.jogadores.get(id, {}).get("bot", false) or not id in multiplayer.get_peers() or banidos.has(id): return
	banidos[id] = true
	if aparelhos.has(id): banidos[aparelhos[id]] = true
	print("EXPULSO: ", id, " por ", motivo); _expulso.rpc_id(id, motivo)
	var nome: String = Rede.jogadores.get(id, {}).get("nome", "?"); _aviso.rpc(nome)
	await get_tree().create_timer(0.6).timeout
	if Rede.conectado() and id in multiplayer.get_peers(): multiplayer.multiplayer_peer.disconnect_peer(id)

@rpc("authority", "reliable")
func _expulso(motivo: String) -> void: fechar("Você foi removido da sala por trapaça: %s." % motivo)

@rpc("authority", "call_local", "reliable")
func _aviso(nome: String) -> void:
	var c := get_tree().current_scene
	if c and c.get("hud"): c.hud.aviso("%s foi removido por trapaça!" % nome, Color("ff5a4a"))
