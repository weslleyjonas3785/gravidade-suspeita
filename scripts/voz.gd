extends Node
## Conversa por voz: capta o microfone, compacta (16 kHz, 8 bits) e manda aos outros jogadores.

const TAXA := 16000
const BLOCO := 640     # 40 ms

var falando := {}      # id -> momento da última fala
var nivel := 0.0       # volume atual do microfone, para o medidor
var testar := false    # medidor ligado na tela de configurações
var _captura: AudioEffectCapture
var _mic: AudioStreamPlayer
var _fila := PackedByteArray()
var _fase := 0.0
var _soma := 0.0
var _n := 0
var _saidas := {}


func _ready() -> void:
	_captura = AudioEffectCapture.new(); _captura.buffer_length = 0.5
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Mic"), _captura)
	_mic = AudioStreamPlayer.new(); _mic.stream = AudioStreamMicrophone.new(); _mic.bus = "Mic"; add_child(_mic)


func _quer_falar() -> bool:
	return Config.dados.audio.modo_voz != 2 and Input.is_action_pressed("voz")

## O microfone só é liberado na mesa de votação.
func liberada() -> bool:
	var c := get_tree().current_scene
	return Rede.conectado() and c != null and c.has_method("voz_liberada") and c.voz_liberada()


func _process(delta: float) -> void:
	var ligar = (liberada() and Config.dados.audio.modo_voz != 2) or testar
	if DisplayServer.get_name() == "headless": ligar = false
	if ligar != _mic.playing:
		if ligar: _mic.play()
		else: _mic.stop()
	nivel = maxf(nivel - delta * 1.5, 0.0)
	var q := _captura.get_buffer(_captura.get_frames_available()) if ligar else PackedVector2Array()
	if q.size() > 0:
		var passo := TAXA / AudioServer.get_mix_rate(); var ganho: float = Config.dados.audio.microfone / 100.0 * 1.6; var pico := 0.0
		var fala := _quer_falar() and liberada()
		for f in q:
			_soma += (f.x + f.y) * 0.5; _n += 1; _fase += passo
			if _fase >= 1.0:
				_fase -= 1.0; var s := clampf(_soma / _n * ganho, -1.0, 1.0); _soma = 0.0; _n = 0; pico = maxf(pico, absf(s))
				if fala: _fila.append(_mu(s))
		nivel = maxf(nivel, pico)
		while _fila.size() >= BLOCO:
			_pacote.rpc(_fila.slice(0, BLOCO)); falando[Rede.meu_id()] = Time.get_ticks_msec()
			_fila = _fila.slice(BLOCO)
	for id in _saidas.keys():
		if not Rede.jogadores.has(id): _saidas[id].queue_free(); _saidas.erase(id)
		else: _saidas[id].volume_db = linear_to_db(maxf(_volume(id), 0.0001))


static func _mu(s: float) -> int:
	return int((signf(s) * log(1.0 + 255.0 * absf(s)) / log(256.0) + 1.0) * 127.5)

static func _de_mu(b: int) -> float:
	var y := b / 127.5 - 1.0
	return signf(y) * (pow(256.0, absf(y)) - 1.0) / 255.0


@rpc("any_peer", "unreliable_ordered", "call_remote", 2)
func _pacote(b: PackedByteArray) -> void:
	var id := multiplayer.get_remote_sender_id()
	if b.size() > 2048 or not Rede.jogadores.has(id) or DisplayServer.get_name() == "headless": return
	if _volume(id) <= 0.001: return
	falando[id] = Time.get_ticks_msec()
	if not _saidas.has(id):
		var g := AudioStreamGenerator.new(); g.mix_rate = TAXA; g.buffer_length = 0.4
		var p := AudioStreamPlayer.new(); p.stream = g; p.bus = "Voz"; add_child(p); p.play(); _saidas[id] = p
	var pb: AudioStreamGeneratorPlayback = _saidas[id].get_stream_playback()
	if pb.get_frames_available() < b.size(): return
	for x in b: var v := _de_mu(x); pb.push_frame(Vector2(v, v))


## Volume de cada um: só na votação; mortos só são ouvidos por mortos.
func _volume(id: int) -> float:
	var c := get_tree().current_scene
	return c.volume_voz(id) if c and c.has_method("volume_voz") else 1.0


func esta_falando(id: int) -> bool:
	return Time.get_ticks_msec() - falando.get(id, -9999) < 250
