extends Node3D
## Cabo (ou mangueira) esticado pela sala. Segue o caminho de quem puxa e tem colisão:
## os outros precisam pular por cima.

const LONGE := 40.0       # distância máxima entre o carretel e quem puxa
const COMPRIDO := 60.0    # comprimento máximo
var dono: CharacterBody3D
var id := 0
var el := ""
var tipo := "cabo"
var fim := Vector3.ZERO   # onde encaixar
var _pts: Array[Vector3] = []
var _seg: Array[Node3D] = []
var _ponta: MeshInstance3D
var _plug: MeshInstance3D
var _mat: StandardMaterial3D
var _seta: Label3D
var _tam := 0.0


func montar(j: CharacterBody3D, elem: String, tp: String, a: Vector3, b: Vector3) -> void:
	dono = j; id = j.id; el = elem; tipo = tp; fim = b; _pts = [Vector3(a.x, 0.09, a.z)]
	_mat = StandardMaterial3D.new(); _mat.albedo_color = Color("ff9a1e") if tp == "cabo" else Color("2fbf5a"); _mat.roughness = 0.5; _mat.emission_enabled = true; _mat.emission = _mat.albedo_color; _mat.emission_energy_multiplier = 0.25
	_ponta = _tubo(1.0); add_child(_ponta); _plug = MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.07 if tp == "cabo" else 0.045; c.bottom_radius = 0.09; c.height = 0.26; _plug.mesh = c; var m := StandardMaterial3D.new(); m.albedo_color = Color("2a2d3a") if tp == "cabo" else Color("e8b83a"); _plug.material_override = m; add_child(_plug)
	if j.local:
		_seta = Label3D.new(); _seta.text = "LIGUE AQUI\n▼" if tp == "cabo" else "REGUE AQUI\n▼"; _seta.font_size = 72; _seta.outline_size = 20; _seta.pixel_size = 0.005; _seta.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _seta.no_depth_test = true; _seta.modulate = Color("5dff8a"); add_child(_seta)


func _tubo(l: float) -> MeshInstance3D:
	var n := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.06; c.bottom_radius = 0.06; c.height = l; c.radial_segments = 8; c.rings = 0; n.mesh = c; n.material_override = _mat; return n

func _deitar(n: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a; var l := d.length()
	if l < 0.01: return
	var y := d / l; var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized(); n.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)

func _por(p: Vector3) -> void:
	var a: Vector3 = _pts[-1]; var l := a.distance_to(p); var s := StaticBody3D.new(); s.collision_mask = 0; s.collision_layer = 16 if dono.vivo else 0; var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(0.14, l, 0.5); cs.shape = b; s.add_child(cs); s.add_child(_tubo(l + 0.06)); _deitar(s, a, p); s.basis = s.basis.orthonormalized(); add_child(s); _seg.append(s); _pts.append(p); _tam += l

func _physics_process(_d: float) -> void:
	if not is_instance_valid(dono): queue_free(); return
	visible = dono.visible
	var p := dono.global_position; var q := Vector3(p.x, 0.09, p.z); var u: Vector3 = _pts[-1]
	if _pts.size() > 1 and q.distance_to(_pts[-2]) < 1.0: # voltou: recolhe
		_tam -= _pts[-2].distance_to(_pts[-1]); _seg.pop_back().queue_free(); _pts.pop_back()
	elif q.distance_to(u) > 1.0: _por(q if q.distance_to(u) < 3.0 else u + (q - u))

func _process(_d: float) -> void:
	if not is_instance_valid(dono): return
	var mao := dono.global_transform * Vector3(0.34, 0.85, 0.32); _deitar(_ponta, _pts[-1], mao); _ponta.scale.y = 1.0; _ponta.mesh.height = _pts[-1].distance_to(mao); _plug.global_transform = Transform3D(dono.global_basis * Basis(Vector3.RIGHT, PI / 2), mao)
	if _seta: _seta.visible = get_viewport().get_camera_3d().global_position.distance_to(fim) > 3.5; _seta.global_position = fim + Vector3(0, 2.5 + sin(Time.get_ticks_msec() * 0.005) * 0.15, 0)

func esticou() -> bool: return _tam > COMPRIDO or dono.global_position.distance_to(_pts[0]) > LONGE
func tamanho() -> float: return _tam
