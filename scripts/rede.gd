extends Node
## Conexão entre os jogadores. Quem cria a sala é o anfitrião e manda no estado do jogo.

signal lista_mudou
signal falhou(msg: String)
signal chat_recebido(id: int, texto: String)

const MALHA := preload("res://scripts/malha.gd")
const VPN := preload("res://scripts/vpn.gd")
const PORTA := 24870
const MINIMO := 4
const MAXIMO := 10
const NOMES_BOTS := ["Parafuso", "Faísca", "Bolota", "Turbina", "Pixel", "Graxa", "Nitro", "Biscoito", "Sucata"]

var jogadores := {}     # id -> {nome, cor, chapeu, roupa, pronto, bot}
var regras := {}
var em_partida := false
var ultimo_erro := ""
var ip_externo := ""
var codigo := ""
var _tentativa := 0
var _procurando := false
var carregados := {}
var _fio: Thread
var _upnp: UPNP


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_saiu)
	multiplayer.connected_to_server.connect(func(): _registrar.rpc_id(1, meus_dados()))
	multiplayer.connection_failed.connect(func(): if not _procurando: _cair("Não consegui entrar na sala."))
	multiplayer.server_disconnected.connect(func(): _cair("O dono da sala saiu e a sala foi fechada. Alguém precisa criar uma nova."))


func meu_id() -> int:
	return multiplayer.get_unique_id() if conectado() else 1


func conectado() -> bool:
	return multiplayer.multiplayer_peer != null and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer


func anfitriao() -> bool:
	return conectado() and multiplayer.is_server()


func meus_dados() -> Dictionary:
	var j: Dictionary = Config.dados.jogador
	return {"nome": j.nome, "cor": j.cor, "chapeu": j.chapeu, "roupa": j.roupa, "pernas": j.pernas, "versao": ProjectSettings.get_setting("application/config/version", ""), "aparelho": Guarda.aparelho()}


## Endereço do servidor de salas (dados/servidor.txt). Vazio = conexão direta entre os jogadores.
func servidor() -> String:
	return FileAccess.get_file_as_string("res://dados/servidor.txt").strip_edges().trim_suffix("/") if FileAccess.file_exists("res://dados/servidor.txt") else ""


func criar() -> bool:
	codigo = ""; regras = Config.dados.regras.merged(Config.FIXAS); jogadores = {}; em_partida = false; _uniforme(); Guarda.limpar()
	if Guarda.motivo_bloqueio() != "": falhou.emit(Guarda.motivo_bloqueio()); return false
	if servidor() != "": return await _criar_online()
	var p := ENetMultiplayerPeer.new()
	if p.create_server(PORTA, MAXIMO - 1) != OK:
		falhou.emit("Não consegui abrir a sala. Já existe uma aberta neste computador?"); return false
	multiplayer.multiplayer_peer = p; _incluir(1, meus_dados()); _abrir_porta(PORTA); Procura.servir(); VPN.checar()
	return true


func _criar_online() -> bool:
	for tentativa in 4:
		var c := ""
		for i in 6: c += "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"[randi() % 32]
		var m := MALHA.new(); m.abrir("%s/sala/%s?criar=1" % [servidor(), c]); multiplayer.multiplayer_peer = m; var ate := Time.get_ticks_msec() + 9000
		while m._estado == MultiplayerPeer.CONNECTION_CONNECTING and Time.get_ticks_msec() < ate: m.poll(); await get_tree().process_frame
		if m._estado == MultiplayerPeer.CONNECTION_CONNECTED:
			codigo = c; m.fechou.connect(func(_x): _cair("A conexão com o servidor de salas caiu.")); _incluir(1, meus_dados()); return true
		m.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); falhou.emit("O servidor de salas não respondeu. Confira sua internet."); return false


## Entra na sala pelo código que o amigo mandou.
func entrar(texto: String) -> void:
	_uniforme(); var c := ""; _tentativa += 1; var vez := _tentativa
	if Guarda.motivo_bloqueio() != "": falhou.emit(Guarda.motivo_bloqueio()); return
	for x in texto.to_upper(): if x in "ABCDEFGHJKLMNPQRSTUVWXYZ23456789": c += x
	if servidor() != "" and c.length() == 6:
		var m := MALHA.new(); m.fechou.connect(func(q): if vez == _tentativa: _cair({4404: "Não existe sala com esse código.", 4403: "A sala está cheia.", 4001: "O dono da sala saiu e a sala foi fechada. Alguém precisa criar uma nova."}.get(q, "Não consegui chegar à sala. Confira a internet e o código."))); m.abrir("%s/sala/%s" % [servidor(), c]); multiplayer.multiplayer_peer = m; return
	# também aceita o endereço direto (o IP que aparece no Radmin do amigo)
	var direto := RegEx.create_from_string("^\\s*(\\d{1,3}(\\.\\d{1,3}){3})\\s*$").search(texto)
	var ips := [direto.get_string(1)] if direto else _abrir_codigo(c)
	if ips.is_empty(): falhou.emit("Código inválido. Copie e cole o código inteiro."); return
	# com VPN ligada aqui, tenta primeiro por ela
	if not direto: ips = ips.filter(eh_vpn) + ips.filter(func(x): return not eh_vpn(x)) if ip_vpn() != "" else ips.filter(func(x): return not eh_vpn(x))
	for ip in ips:
		if await _tentar(ip, vez): return
		if vez != _tentativa: return
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	falhou.emit("Não achei a sala. Se vocês estão em casas diferentes, os dois precisam clicar em LIGAR VPN e estar na mesma rede do Radmin." if ip_vpn() == "" else "Não consegui entrar. No PC do dono da sala, clique em LIGAR VPN para liberar o jogo no Windows, e confira se vocês estão na mesma rede do Radmin.")

## Entra numa sala da lista (endereço já conhecido).
func entrar_ip(ip: String) -> void:
	_uniforme(); _tentativa += 1; var vez := _tentativa
	if Guarda.motivo_bloqueio() != "": falhou.emit(Guarda.motivo_bloqueio()); return
	if await _tentar(ip, vez) or vez != _tentativa: return
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); falhou.emit("A sala apareceu, mas não deixou entrar. Peça ao dono para clicar em LIGAR VPN e liberar o jogo no Windows.")

func _tentar(ip: String, vez: int) -> bool:
	var p := ENetMultiplayerPeer.new()
	if p.create_client(ip, PORTA) != OK: return false
	_procurando = true; multiplayer.multiplayer_peer = p; var ate := Time.get_ticks_msec() + 8000
	while p.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING and Time.get_ticks_msec() < ate: await get_tree().process_frame
	if vez != _tentativa: return false
	_procurando = false
	if p.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED: return true
	p.close(); return false

func versao() -> String: return str(ProjectSettings.get_setting("application/config/version", ""))


# O código guarda o endereço do anfitrião na rede local e, se houver, na internet (5 bits por letra).
const LETRAS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
func _fazer_codigo() -> void:
	var b := []
	_vpn_no_codigo = ip_vpn()
	for ip in [ip_local(), _vpn_no_codigo, ip_externo]: if ip != "": for x in ip.split("."): b.append(int(x))
	b.append(b.reduce(func(a, x): return (a * 7 + x) % 256, 31)); var acc := 0; var n := 0; codigo = ""
	for x in b:
		acc = (acc << 8) | x; n += 8
		while n >= 5: n -= 5; codigo += LETRAS[(acc >> n) & 31]
		acc &= (1 << n) - 1
	if n > 0: codigo += LETRAS[(acc << (5 - n)) & 31]
	lista_mudou.emit()

func _abrir_codigo(c: String) -> Array:
	var b := []; var acc := 0; var n := 0
	for x in c:
		acc = (acc << 5) | LETRAS.find(x); n += 5
		if n >= 8: n -= 8; b.append((acc >> n) & 255); acc &= (1 << n) - 1
	if not b.size() in [5, 9, 13]: return []
	var soma: int = b.pop_back()
	if b.reduce(func(a, x): return (a * 7 + x) % 256, 31) != soma: return []
	var r := []
	for i in range(0, b.size(), 4): r.append("%d.%d.%d.%d" % [b[i], b[i + 1], b[i + 2], b[i + 3]])
	return r


## Código em blocos, fácil de ler.
func codigo_bonito() -> String:
	if codigo.length() <= 6: return codigo
	var r := ""
	for i in codigo.length(): r += ("-" if i > 0 and i % 4 == 0 else "") + codigo[i]
	return r

func cancelar() -> void:
	_tentativa += 1; _procurando = false
	if conectado(): multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

func convite() -> String: return "Vem jogar Gravidade Suspeita comigo! Clique em ENTRAR NA SALA e cole o código: %s" % codigo_bonito()


func sair() -> void:
	_tentativa += 1; Procura.parar()
	if conectado(): multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	jogadores = {}; em_partida = false; codigo = ""
	if _upnp:
		var u := _upnp; _upnp = null; WorkerThreadPool.add_task(func(): u.delete_port_mapping(PORTA, "UDP"))
	Som.parar_lacos()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file.call_deferred("res://scenes/menu.tscn")


func _cair(msg: String) -> void:
	ultimo_erro = msg; sair()


## Tenta abrir a porta no roteador (UPnP) para amigos de fora da rede.
func _abrir_porta(porta: int) -> void:
	ip_externo = ""
	if DisplayServer.get_name() == "headless": _fazer_codigo(); return
	if _fio and _fio.is_started(): _fio.wait_to_finish()
	_fio = Thread.new()
	_fio.start(func():
		var u := UPNP.new(); var ip := ""
		if u.discover(1500, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() and u.get_gateway().is_valid_gateway():
			if u.add_port_mapping(porta, porta, "Gravidade Suspeita", "UDP") == UPNP.UPNP_RESULT_SUCCESS: ip = u.query_external_address()
		_porta_aberta.call_deferred(ip, u))

func _porta_aberta(ip: String, u: UPNP) -> void:
	ip_externo = ip; _upnp = u if ip != "" else null
	if anfitriao(): _fazer_codigo()

func _exit_tree() -> void:
	if _fio and _fio.is_started(): _fio.wait_to_finish()


## Endereço que uma VPN de jogos dá a este computador (Radmin 26.x, Hamachi 25.x, Tailscale 100.64-127.x), ou "".
static func eh_vpn(ip: String) -> bool:
	var q := ip.split(".")
	return q.size() == 4 and (q[0] == "26" or q[0] == "25" or (q[0] == "100" and int(q[1]) in range(64, 128)))

func ip_vpn() -> String:
	for ip in IP.get_local_addresses(): if eh_vpn(ip): return ip
	return ""

func ip_local() -> String:
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10."): return ip
	for ip in IP.get_local_addresses():
		if ip.count(".") == 3 and not ip.begins_with("127.") and not ip.begins_with("169.254.") and not eh_vpn(ip): return ip
	return "127.0.0.1"

## Se a VPN ligar ou desligar com a sala aberta, o código é refeito sozinho.
var _vpn_no_codigo := ""
var _olhar_vpn := 0.0
var _bloq := false
func _process(d: float) -> void:
	_olhar_vpn += d
	if _olhar_vpn < 3.0: return
	_olhar_vpn = 0.0
	if codigo == "" or em_partida or servidor() != "" or not anfitriao(): return
	if ip_vpn() != _vpn_no_codigo: _fazer_codigo()
	if VPN.bloqueado != _bloq: _bloq = VPN.bloqueado; lista_mudou.emit()
	if VPN.bloqueado: VPN.checar()

# ---------- lista de jogadores (só o anfitrião altera) ----------
func _limpar(d: Dictionary) -> Dictionary:
	var nome := str(d.get("nome", "")).strip_edges().replace("\n", " ").left(14)
	return {"nome": nome if nome != "" else "Jogador", "cor": clampi(int(d.get("cor", 0)), 0, Config.CORES.size() - 1), "chapeu": clampi(int(d.get("chapeu", 0)), 0, Config.CHAPEUS.size() - 1), "roupa": clampi(int(d.get("roupa", 0)), 0, Config.ROUPAS.size() - 1), "pernas": clampi(int(d.get("pernas", 1)), 0, Config.PERNAS.size() - 1)}

func _incluir(id: int, d: Dictionary, bot := false) -> void:
	var j := _limpar(d); j.bot = bot; j.pronto = bot or (jogadores.has(id) and jogadores[id].pronto)
	# cor e peças de roupa de alguém ninguém mais pode usar
	for c in [["cor", Config.CORES.size()], ["chapeu", Config.CHAPEUS.size()], ["roupa", Config.ROUPAS.size()], ["pernas", Config.PERNAS.size()]]:
		if usado(c[0], j[c[0]], id) and jogadores.has(id) and not usado(c[0], jogadores[id][c[0]], id): j[c[0]] = jogadores[id][c[0]]
		while usado(c[0], j[c[0]], id): j[c[0]] = (j[c[0]] + 1) % c[1]
	jogadores[id] = j; _espalhar()

## Todo mundo entra na sala vestido de operário; quem quiser troca no armário.
func _uniforme() -> void: Config.dados.jogador.chapeu = 1; Config.dados.jogador.roupa = 1; Config.dados.jogador.pernas = 1

## Por que amigos de outra casa talvez não consigam entrar (vazio = tudo certo).
func aviso_rede() -> String:
	if not anfitriao() or servidor() != "" or codigo == "": return ""
	var p := ip_externo.split("."); var fechado := p.size() != 4
	if not fechado: fechado = p[0] == "10" or (p[0] == "192" and p[1] == "168") or (p[0] == "172" and int(p[1]) in range(16, 32)) or (p[0] == "100" and int(p[1]) in range(64, 128))
	if VPN.bloqueado: return "O Windows pode estar bloqueando seus amigos. Aperte [V] para liberar o jogo."
	if _vpn_no_codigo != "": return "VPN ligada! Seus amigos veem esta sala em ENTRAR NA SALA / LAN. Seu endereço: %s" % _vpn_no_codigo
	return "Amigos de outra casa? Aperte [V] para ligar a VPN. Sem ela, só entra quem está na mesma rede." if fechado else "Sala aberta para a internet!"

## Fechar a janela também avisa os outros na hora.
func _notification(o: int) -> void:
	if o == NOTIFICATION_WM_CLOSE_REQUEST and conectado(): multiplayer.multiplayer_peer.close()

## Outra pessoa já está usando esta cor/chapéu/roupa?
func usado(campo: String, v: int, menos: int) -> bool: return quem_usa(campo, v, menos) != ""
## Nome de quem já pegou esta cor/peça (vazio = livre).
func quem_usa(campo: String, v: int, menos: int) -> String:
	if campo != "cor" and v == 1: return "" # operário é o uniforme em que todos começam: pode repetir
	for o in jogadores: if o != menos and jogadores[o][campo] == v: return jogadores[o].nome
	return ""

func _espalhar() -> void:
	_lista.rpc(jogadores, regras)

@rpc("any_peer", "reliable")
func _registrar(d: Dictionary) -> void:
	if not multiplayer.is_server(): return
	var id := multiplayer.get_remote_sender_id()
	if Guarda.banidos.has(id) or Guarda.banidos.has(str(d.get("aparelho", "-"))): _recusado.rpc_id(id, "Você foi removido desta sala."); return
	if str(d.get("versao", "")) != str(ProjectSettings.get_setting("application/config/version", "")): _recusado.rpc_id(id, "Sua versão do jogo é diferente da do dono da sala. Usem o mesmo instalador."); return
	Guarda.aparelhos[id] = str(d.get("aparelho", "-"))
	if not jogadores.has(id) and (em_partida or jogadores.size() >= MAXIMO):
		_recusado.rpc_id(id, "A partida já começou." if em_partida else "A sala está cheia."); return
	_incluir(id, d)

@rpc("authority", "reliable")
func _recusado(msg: String) -> void: _cair(msg)

@rpc("authority", "call_local", "reliable")
func _lista(j: Dictionary, r: Dictionary) -> void:
	jogadores = j; regras = r
	if j.has(meu_id()):
		for c in ["cor", "chapeu", "roupa", "pernas"]: Config.dados.jogador[c] = j[meu_id()][c]
	lista_mudou.emit()

func atualizar_meus_dados() -> void:
	if anfitriao(): _incluir(1, meus_dados())
	elif conectado(): _registrar.rpc_id(1, meus_dados())

func marcar_pronto(p: bool) -> void:
	if anfitriao(): _pronto_de(1, p)
	else: _pronto.rpc_id(1, p)

@rpc("any_peer", "reliable")
func _pronto(p: bool) -> void:
	if multiplayer.is_server(): _pronto_de(multiplayer.get_remote_sender_id(), p)

func _pronto_de(id: int, p: bool) -> void:
	if jogadores.has(id): jogadores[id].pronto = p; _espalhar()

func mudar_regra(r: String, v: int) -> void:
	if not anfitriao() or em_partida: return
	regras[r] = clampi(v, Config.REGRAS[r][1], Config.REGRAS[r][2]); Config.dados.regras[r] = regras[r]; _espalhar()

func por_bot() -> void:
	if not anfitriao() or jogadores.size() >= MAXIMO: return
	var id := 1000001
	while jogadores.has(id): id += 1
	var rp := randi_range(1, Config.ROUPAS.size() - 1)
	_incluir(id, {"nome": NOMES_BOTS[(id - 1000001) % NOMES_BOTS.size()], "cor": randi() % 12, "chapeu": randi_range(1, Config.CHAPEUS.size() - 1), "roupa": rp, "pernas": rp if randf() < 0.6 else randi_range(1, Config.PERNAS.size() - 1)}, true)

func tirar_bot() -> void:
	for id in jogadores.keys():
		if jogadores[id].bot: jogadores.erase(id); _espalhar(); return

func _saiu(id: int) -> void:
	if not multiplayer.is_server(): return
	jogadores.erase(id); carregados.erase(id)
	var p := get_tree().current_scene
	if em_partida and p and p.has_method("jogador_saiu"): p.jogador_saiu(id)
	_espalhar()

# ---------- início e fim ----------
func motivo_nao_inicia() -> String:
	if codigo == "": return "Gerando o código da sala..."
	if jogadores.size() < MINIMO: return "Faltam %d jogadores (mínimo %d)" % [MINIMO - jogadores.size(), MINIMO]
	for id in jogadores:
		if id != 1 and not jogadores[id].pronto: return "Esperando %s dar OK" % jogadores[id].nome
	return ""

func iniciar() -> void:
	if anfitriao() and motivo_nao_inicia() == "": carregados = {}; _ir.rpc("res://scenes/partida.tscn", true)

func voltar_sala() -> void:
	if not anfitriao(): return
	for id in jogadores: jogadores[id].pronto = jogadores[id].bot
	_espalhar(); _ir.rpc("res://scenes/lobby.tscn", false)

@rpc("authority", "call_local", "reliable")
func _ir(cena: String, partida: bool) -> void:
	em_partida = partida; Som.parar_lacos(); get_tree().change_scene_to_file(cena)

func cena_pronta() -> void:
	if anfitriao(): carregados[1] = true
	else: _carregou.rpc_id(1)

@rpc("any_peer", "reliable")
func _carregou() -> void: carregados[multiplayer.get_remote_sender_id()] = true

func todos_carregados() -> bool:
	for id in jogadores:
		if not jogadores[id].bot and not carregados.has(id): return false
	return true

# ---------- posição dos jogadores ----------
@rpc("any_peer", "unreliable_ordered", "call_remote", 3)
func estado(id: int, p: Vector3, y: float, v: Vector3, chao: bool, raio: bool, pt: Vector3) -> void:
	var de := multiplayer.get_remote_sender_id()
	if de != id and not (de == 1 and jogadores.has(id) and jogadores[id].bot): return
	var c := get_tree().current_scene; var j = c.jogador(id) if c and c.has_method("jogador") else null
	if anfitriao() and de == id and em_partida and j and j.vivo and j.no_duto < 0 and j.assento < 0: Guarda.andou(id, p)
	if j: j.estado(p, y, v, chao, raio, pt)

# ---------- chat escrito ----------
func dizer(t: String) -> void:
	t = t.strip_edges().left(140)
	if t != "": _chat.rpc(t)

## Fala de um bot na reunião (só o anfitrião manda).
func dizer_bot(id: int, t: String) -> void: _chat_bot.rpc(id, t)
@rpc("authority", "call_local", "reliable")
func _chat_bot(id: int, t: String) -> void: chat_recebido.emit(id, t)

@rpc("any_peer", "call_local", "reliable")
func _chat(t: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	chat_recebido.emit(id if id != 0 else meu_id(), t.left(140))
