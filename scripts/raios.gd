extends Node3D
## Raios elétricos: linhas que mudam a cada quadro, com luz piscando.

var vida := 1.5
var raio := 1.0
var _m := ImmediateMesh.new()
var _luz := OmniLight3D.new()
var _t := 0.0

func _ready() -> void:
	var mi := MeshInstance3D.new(); mi.mesh = _m; var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.vertex_color_use_as_albedo = true; mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mi.material_override = mt; add_child(mi)
	_luz.light_color = Color("8fd0ff"); _luz.omni_range = 9.0 * raio; add_child(_luz)

func _process(d: float) -> void:
	vida -= d; _t -= d
	if vida <= 0.0: queue_free(); return
	if _t > 0.0: return
	_t = 0.04; _luz.light_energy = randf_range(0.5, 6.0); _m.clear_surfaces(); _m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 7:
		var p := Vector3(randf_range(-0.3, 0.3), randf_range(-0.5, 0.5), randf_range(-0.3, 0.3)) * raio; var dir := Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-1, 1)).normalized()
		for i in 6:
			var q := p + (dir + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.8) * 0.2 * raio; var w := (q - p).cross(Vector3(randf(), randf(), randf()) - Vector3.ONE * 0.5).normalized() * 0.022 * raio
			for v in [p - w, p + w, q + w, p - w, q + w, q - w]: _m.surface_set_color(Color(0.65, 0.88, 1.0)); _m.surface_add_vertex(v)
			p = q
	_m.surface_end()
