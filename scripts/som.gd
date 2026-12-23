extends Node
## Toca efeitos e músicas por nome (arquivos de res://sons).

var _cache := {}
var _musica: AudioStreamPlayer
var _atual := ""
var _lacos := {}


func _ready() -> void:
	_musica = AudioStreamPlayer.new(); _musica.bus = "Musica"; add_child(_musica)


func fluxo(nome: String) -> AudioStream:
	if not _cache.has(nome): _cache[nome] = load("res://sons/%s.res" % nome)
	return _cache[nome]


func tocar(nome: String, db := 0.0, tom := 1.0) -> void:
	var p := AudioStreamPlayer.new(); p.stream = fluxo(nome); p.volume_db = db; p.pitch_scale = tom; p.bus = "Efeitos"
	add_child(p); p.finished.connect(p.queue_free); p.play()


func tocar_em(pai: Node, pos: Vector3, nome: String, db := 0.0, alcance := 30.0, tom := 1.0) -> void:
	if pai == null or not pai.is_inside_tree(): return
	var p := AudioStreamPlayer3D.new(); p.stream = fluxo(nome); p.volume_db = db; p.pitch_scale = tom; p.bus = "Efeitos"; p.unit_size = 8.0; p.max_distance = alcance
	pai.add_child(p); p.global_position = pos; p.finished.connect(p.queue_free); p.play()


## Sons contínuos (alarme, água, choque): liga e desliga pelo nome.
func laco(nome: String, ligado: bool, db := -6.0) -> void:
	if ligado == _lacos.has(nome): return
	if ligado:
		var p := AudioStreamPlayer.new(); p.stream = fluxo(nome); p.volume_db = db; p.bus = "Efeitos"; add_child(p); p.play(); _lacos[nome] = p
	else:
		_lacos[nome].queue_free(); _lacos.erase(nome)


func parar_lacos() -> void:
	for n in _lacos.keys(): laco(n, false)


func musica(nome: String) -> void:
	if nome == _atual: return
	_atual = nome
	if nome == "": _musica.stop(); return
	_musica.stream = fluxo("musica_" + nome); _musica.play()
