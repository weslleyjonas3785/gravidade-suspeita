extends Node
## Acha salas sozinho na rede de casa e na VPN (Radmin, Hamachi...).
## Quem tem sala responde às perguntas e também avisa de tempos em tempos; quem procura pergunta a todos.

signal mudou
const PORTA_SALA := 24871      # o dono da sala escuta aqui
const PORTA_AVISO := 24872     # quem procura escuta aqui
const PERGUNTA := "GRAVIDADE?"
var salas := {}                # código da sala -> {nome, n, max, v, jogando, ip, quando}
var buscando := false
var _sala_id := ""
var _ouvido: PacketPeerUDP     # dono: perguntas / quem procura: avisos
var _bocas := {}               # ip deste computador -> PacketPeerUDP
var _t := 9.0
var _vizinhos := []
var _tarefa := -1
var _t_viz := 99.0


## Endereços de todos os jeitos de "gritar" para a rede inteira a partir de um ip.
static func todos_de(ip: String) -> Array:
	var q := ip.split("."); var r := ["255.255.255.255", "%s.%s.%s.255" % [q[0], q[1], q[2]]]
	if q[0] in ["10", "25", "26"]: r.append(q[0] + ".255.255.255")
	if q[0] in ["172", "10"]: r.append("%s.%s.255.255" % [q[0], q[1]])
	return r

static func meus_ips() -> Array:
	var r := []
	for ip in IP.get_local_addresses(): if ip.count(".") == 3 and not ip.begins_with("127.") and not ip.begins_with("169.254."): r.append(ip)
	return r

func _abrir_bocas() -> void:
	var ips := meus_ips()
	for ip in _bocas.keys(): if not ip in ips: _bocas[ip].close(); _bocas.erase(ip)
	for ip in ips:
		if _bocas.has(ip): continue
		var u := PacketPeerUDP.new()
		if u.bind(0, ip) == OK: u.set_broadcast_enabled(true); _bocas[ip] = u

func _mandar(u: PacketPeerUDP, ip: String, porta: int, txt: String) -> void:
	if u.set_dest_address(ip, porta) == OK: u.put_packet(txt.to_utf8_buffer())

# ---------- dono da sala ----------
func servir() -> void:
	parar(); _sala_id = "%08x" % (randi() & 0x7fffffff); _ouvido = PacketPeerUDP.new()
	if _ouvido.bind(PORTA_SALA) != OK: _ouvido = null

func _cartao() -> String:
	var eu: Dictionary = Rede.jogadores.get(1, {})
	return "GRAVIDADE!" + JSON.stringify({"id": _sala_id, "nome": eu.get("nome", "?"), "n": Rede.jogadores.size(), "max": Rede.MAXIMO, "v": Rede.versao(), "jogando": Rede.em_partida})

# ---------- quem procura ----------
func buscar() -> void:
	if buscando: return
	parar(); buscando = true; salas = {}; _t = 9.0; _t_viz = 99.0; _ouvido = PacketPeerUDP.new()
	if _ouvido.bind(PORTA_AVISO) != OK: _ouvido = null

func parar() -> void:
	buscando = false; _sala_id = ""
	if _ouvido: _ouvido.close(); _ouvido = null
	for ip in _bocas: _bocas[ip].close()
	_bocas = {}

func _process(d: float) -> void:
	if _tarefa >= 0 and WorkerThreadPool.is_task_completed(_tarefa): WorkerThreadPool.wait_for_task_completion(_tarefa); _tarefa = -1
	if _sala_id != "":
		if not Rede.anfitriao(): parar(); return
		if _ouvido:
			while _ouvido.get_available_packet_count() > 0:
				var b := _ouvido.get_packet()
				if b.size() < 40 and b.get_string_from_utf8() == PERGUNTA: _mandar(_ouvido, _ouvido.get_packet_ip(), _ouvido.get_packet_port(), _cartao())
		_t += d
		if _t > 1.5:
			_t = 0.0; _abrir_bocas(); var c := _cartao()
			for ip in _bocas: for x in todos_de(ip): _mandar(_bocas[ip], x, PORTA_AVISO, c)
	elif buscando:
		_t += d; _t_viz += d
		if _t_viz > 8.0: _t_viz = 0.0; _ver_vizinhos()
		if _t > 1.2:
			_t = 0.0; _abrir_bocas()
			for ip in _bocas:
				for x in todos_de(ip): _mandar(_bocas[ip], x, PORTA_SALA, PERGUNTA)
				for x in _vizinhos: if x.get_slice(".", 0) == ip.get_slice(".", 0): _mandar(_bocas[ip], x, PORTA_SALA, PERGUNTA)
			var agora := Time.get_ticks_msec(); var velhas := salas.keys().filter(func(k): return agora - salas[k].quando > 6000)
			for k in velhas: salas.erase(k)
			if velhas.size() > 0: mudou.emit()
		for u in _bocas.values(): _ler(u)
		if _ouvido: _ler(_ouvido)

func _ler(u: PacketPeerUDP) -> void:
	while u.get_available_packet_count() > 0:
		var b := u.get_packet(); var ip := u.get_packet_ip()
		if b.size() > 600: continue
		var t := b.get_string_from_utf8()
		if not t.begins_with("GRAVIDADE!"): continue
		var j = JSON.parse_string(t.substr(10))
		if not j is Dictionary or not j.get("id") is String: continue
		if salas.size() > 30 and not salas.has(j.id): continue
		var velha: Dictionary = salas.get(j.id, {})
		salas[j.id] = {"nome": str(j.get("nome", "?")).left(14), "n": int(j.get("n", 0)), "max": int(j.get("max", 10)), "v": str(j.get("v", "")), "jogando": bool(j.get("jogando", false)), "ip": velha.get("ip", ip), "quando": Time.get_ticks_msec()}
		if velha.is_empty() or velha.n != salas[j.id].n or velha.jogando != salas[j.id].jogando: mudou.emit()

## O Windows lembra os computadores com quem já falou na VPN: pergunta direto a cada um (nem toda VPN repassa o "grito").
func _ver_vizinhos() -> void:
	if OS.get_name() != "Windows" or _tarefa >= 0: return
	_tarefa = WorkerThreadPool.add_task(func(): var s := []; OS.execute("arp", ["-a"], s); _achou_vizinhos.call_deferred(ler_arp(s[0] if s.size() > 0 else "")))
func _achou_vizinhos(l: Array) -> void: _vizinhos = l

static func ler_arp(t: String) -> Array:
	var r := []; var rx := RegEx.create_from_string("\\b(\\d{1,3}\\.\\d{1,3}\\.\\d{1,3}\\.\\d{1,3})\\b")
	for m in rx.search_all(t):
		var ip := m.get_string(1); var a := int(ip.get_slice(".", 0))
		if a > 0 and a < 224 and a != 127 and a != 169 and not ip.ends_with(".255") and not ip in r and r.size() < 80: r.append(ip)
	return r

func _exit_tree() -> void:
	parar()
	if _tarefa >= 0: WorkerThreadPool.wait_for_task_completion(_tarefa)
