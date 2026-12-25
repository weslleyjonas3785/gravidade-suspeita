extends Camera3D
## Câmera em terceira pessoa (por cima do ombro), com modos fixos para duto, reunião e armário.

const RAIO := 0.22
const ALTURA := 1.6
const OMBRO := 0.85
const DIST := 5.0

var alvo: CharacterBody3D
var modo := "seguir"     # seguir, fixo (olha de um ponto, com giro limitado)
var yaw := 0.0
var pitch := -0.1
var fixo := Transform3D.IDENTITY
var giro_max := Vector2(0.6, 0.35)
var campo_fixo := 70.0
var _off := Vector2.ZERO
var virada := false      # sabotagem: tudo de ponta-cabeça
var tremor := 0.0
var baixinho := false
var _braco := DIST
var _lado := OMBRO
var _q := PhysicsShapeQueryParameters3D.new()
var _t := Transform3D.IDENTITY


func _ready() -> void:
	var b := SphereShape3D.new(); b.radius = RAIO; _q.shape = b; _q.collision_mask = 1
	near = 0.08; far = 220.0; current = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func seguir(j: CharacterBody3D) -> void:
	if alvo != j: alvo = j; yaw = j.rotation.y - PI; _q.exclude = [j.get_rid()]
	modo = "seguir"


func fixar(t: Transform3D, giro := Vector2(0.6, 0.35), campo := 70.0) -> void:
	modo = "fixo"; fixo = t; giro_max = giro; campo_fixo = campo; _off = Vector2.ZERO


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s: float = 0.003 * Config.dados.video.sensibilidade / 100.0; var iy := -1.0 if Config.dados.video.inverter else 1.0
		if modo == "seguir": yaw = wrapf(yaw - e.relative.x * s, -PI, PI); pitch = clampf(pitch - e.relative.y * s * iy, -1.15, 1.0)
		else: _off = (_off + Vector2(-e.relative.x * s, -e.relative.y * s * iy)).clamp(-giro_max, giro_max)


func _process(delta: float) -> void:
	if modo == "fixo":
		if (alvo and alvo.no_duto >= 0) or Input.mouse_mode == Input.MOUSE_MODE_VISIBLE: # dentro do duto o cursor fica solto: espia para o lado em que ele está
			var m := (get_viewport().get_mouse_position() / get_viewport().get_visible_rect().size - Vector2(0.5, 0.5)).clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5)); _off = _off.lerp(-m * 2.0 * giro_max, 1.0 - exp(-7.0 * delta))
		global_transform = fixo * Transform3D(Basis.from_euler(Vector3(_off.y, _off.x, 0)), Vector3.ZERO); fov = campo_fixo; return
	if alvo == null: return
	fov = Config.dados.video.campo
	var pes: Vector3 = alvo.posicao_visual(); var piv := pes + Vector3.UP * (0.7 if alvo.atordoado or baixinho else ALTURA); var b := Basis.from_euler(Vector3(pitch, yaw, 0)); var esp := get_world_3d().direct_space_state
	if alvo.vivo:
		var dir := Basis.from_euler(Vector3(0, yaw, 0)).x
		_q.transform = Transform3D(Basis(), piv); _q.motion = dir * OMBRO; _lado = esp.cast_motion(_q)[0] * OMBRO
		_q.transform = Transform3D(Basis(), piv + dir * _lado); _q.motion = b.z * DIST; var livre := esp.cast_motion(_q)[0] * DIST
		_braco = livre if livre < _braco else lerpf(_braco, livre, 1.0 - exp(-7.0 * delta))
	else: # anjinho: também desvia das paredes (e das vigas do teto, quando voa alto)
		piv.y = minf(piv.y, 5.5); _lado = 0.0; _q.transform = Transform3D(Basis(), piv); _q.motion = b.z * DIST; var livre := esp.cast_motion(_q)[0] * DIST; _braco = lerpf(_braco, maxf(livre, 1.2), 1.0 - exp(-9.0 * delta))
	if tremor > 0.0: piv += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.07 * tremor
	global_transform = Transform3D(b * Basis(Vector3.BACK, PI) if virada else b, piv + b.x * _lado + b.z * _braco)
	alvo.boneco.visible = alvo.no_duto < 0 and _braco > 0.75
