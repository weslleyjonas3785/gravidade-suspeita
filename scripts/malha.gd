extends MultiplayerPeerExtension
## Conexão por meio do servidor de salas (WebSocket). Funciona em qualquer internet, sem abrir porta no roteador.

signal fechou(codigo: int)

const JUNTAR := 0.05      # segundos: junta os pacotes para mandar poucas mensagens

var _ws := WebSocketPeer.new()
var _id := 0
var _estado := MultiplayerPeer.CONNECTION_CONNECTING
var _alvo := 0
var _modo := MultiplayerPeer.TRANSFER_MODE_RELIABLE
var _canal := 0
var _entrada := []        # [origem, modo, canal, bytes]
var _saida := []          # [destino, StreamPeerBuffer]
var _ult := 0
var _avisou := false


func abrir(url: String) -> bool:
	_ws.inbound_buffer_size = 1 << 20; _ws.outbound_buffer_size = 1 << 20; _ws.max_queued_packets = 8192
	return _ws.connect_to_url(url) == OK


func _poll() -> void:
	_ws.poll()
	match _ws.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			while _ws.get_available_packet_count() > 0:
				var b := _ws.get_packet()
				if _ws.was_string_packet(): _aviso(JSON.parse_string(b.get_string_from_utf8()))
				else: _receber(b)
			if Time.get_ticks_msec() - _ult > JUNTAR * 1000.0: _enviar()
		WebSocketPeer.STATE_CLOSED:
			if not _avisou:
				_avisou = true; var antes := _estado; _estado = MultiplayerPeer.CONNECTION_DISCONNECTED; fechou.emit(_ws.get_close_code())
				if antes == MultiplayerPeer.CONNECTION_CONNECTED and _id != 1: peer_disconnected.emit(1)


func _aviso(d) -> void:
	if not d is Dictionary: return
	if d.has("eu"):
		_id = int(d.eu); _estado = MultiplayerPeer.CONNECTION_CONNECTED
		for o in d.outros: peer_connected.emit(int(o))
	elif d.has("entrou"): peer_connected.emit(int(d.entrou))
	elif d.has("saiu"): peer_disconnected.emit(int(d.saiu))


func _receber(b: PackedByteArray) -> void:
	var de := b.decode_s32(0); var i := 4
	while i + 6 <= b.size():
		var n := b.decode_u32(i); _entrada.append([de, b[i + 4], b[i + 5], b.slice(i + 6, i + 6 + n)]); i += 6 + n


func _enviar() -> void:
	_ult = Time.get_ticks_msec()
	for s in _saida: _ws.put_packet(s[1].data_array)
	_saida = []


func _put_packet_script(p: PackedByteArray) -> Error:
	if _estado != MultiplayerPeer.CONNECTION_CONNECTED: return ERR_UNCONFIGURED
	if _saida.is_empty() or _saida[-1][0] != _alvo or _saida[-1][1].get_size() > 60000:
		var n := StreamPeerBuffer.new(); n.put_32(_alvo); _saida.append([_alvo, n])
	var s: StreamPeerBuffer = _saida[-1][1]; s.put_u32(p.size()); s.put_u8(_modo); s.put_u8(_canal); s.put_data(p); return OK

func _get_packet_script() -> PackedByteArray: return _entrada.pop_front()[3]
func _get_available_packet_count() -> int: return _entrada.size()
func _get_packet_peer() -> int: return _entrada[0][0] if _entrada.size() > 0 else 0
func _get_packet_mode() -> MultiplayerPeer.TransferMode: return _entrada[0][1]
func _get_packet_channel() -> int: return _entrada[0][2]
func _get_max_packet_size() -> int: return 1 << 18
func _get_connection_status() -> MultiplayerPeer.ConnectionStatus: return _estado
func _get_unique_id() -> int: return _id
func _is_server() -> bool: return _id == 1
func _is_server_relay_supported() -> bool: return false
func _set_target_peer(p: int) -> void: _alvo = p
func _set_transfer_mode(m: MultiplayerPeer.TransferMode) -> void: _modo = m
func _get_transfer_mode() -> MultiplayerPeer.TransferMode: return _modo
func _set_transfer_channel(c: int) -> void: _canal = c
func _get_transfer_channel() -> int: return _canal
func _set_refuse_new_connections(_r: bool) -> void: pass
func _is_refusing_new_connections() -> bool: return false
func _close() -> void:
	_enviar(); _ws.poll(); _avisou = true; _ws.close(); _estado = MultiplayerPeer.CONNECTION_DISCONNECTED
	for i in 3: _ws.poll()
func _disconnect_peer(_p: int, _f: bool) -> void: pass
