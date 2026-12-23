extends Node3D
## Task "Chão maluco": quadrados acendem pela sala, um de cada vez. Pise em todos e termine no painel.
## Só quem está fazendo vê os quadrados.

signal terminou(ok: bool)
const QTD := 6
const TEMPO := 7.0
var p: Node3D
var sala := ""
var volta := Vector3.ZERO
var _n := 0
var _t := TEMPO
var _tile: MeshInstance3D
var _mat: StandardMaterial3D
var _txt: Label3D


func _ready() -> void:
	_tile = MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(1.5, 0.05, 1.5); _tile.mesh = b; _mat = StandardMaterial3D.new(); _mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _tile.material_override = _mat; add_child(_tile)
	_txt = Label3D.new(); _txt.font_size = 90; _txt.outline_size = 24; _txt.pixel_size = 0.006; _txt.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _txt.no_depth_test = true; add_child(_txt); _novo()

func _novo() -> void:
	_t = TEMPO; var de: Vector3 = p.eu().global_position; var c: Array = p.mapa.salas[sala].centro; var pos := volta
	if _n < QTD:
		var q := PhysicsShapeQueryParameters3D.new(); var b := BoxShape3D.new(); b.size = Vector3(1.3, 1.5, 1.3); q.shape = b; q.collision_mask = 3; var sp := get_world_3d().direct_space_state
		for i in 300:
			var v := Vector3(c[0] + randf_range(-13, 13), 0, c[1] + randf_range(-9, 9)); var l := Vector2(v.x - de.x, v.z - de.z).length(); q.transform.origin = v + Vector3.UP * 0.95
			if p.sala_de(v) == sala and l > 3.0 and l < 11.0 and sp.intersect_shape(q, 1).is_empty(): pos = v; break
	_tile.global_position = pos + Vector3.UP * 0.04; _txt.text = ("%d" % (_n + 1) if _n < QTD else "PAINEL") + "\n▼"

func _process(d: float) -> void:
	var j: Node3D = p.eu(); _t -= d
	if j == null or p.fase != "jogo" or p.sala_de(j.global_position) == "" and _t < -4.0: terminou.emit(false); return
	var k := clampf(_t / TEMPO, 0.0, 1.0); _mat.albedo_color = Color(Color("ff3a2a").lerp(Color("4dff7c"), k), 0.55 + 0.35 * sin(Time.get_ticks_msec() * 0.012)); _txt.modulate = Color(_mat.albedo_color, 1.0); _txt.global_position = _tile.global_position + Vector3(0, 1.7 + sin(Time.get_ticks_msec() * 0.006) * 0.15, 0)
	if Vector2(j.global_position.x - _tile.global_position.x, j.global_position.z - _tile.global_position.z).length() < (0.95 if _n < QTD else 1.7):
		_n += 1; Som.tocar("voto", 0.0, 0.8 + _n * 0.1)
		if _n > QTD: terminou.emit(true); set_process(false); return
		_novo()
	elif _t <= 0.0: # demorou: começa de novo (três vezes seguidas sem se mexer cancela)
		Som.tocar("erro"); _vezes += 1; _n = 0
		if _vezes >= 3: terminou.emit(false); set_process(false); return
		_novo()
var _vezes := 0
