extends RigidBody3D
## Objeto que a arma de gravidade levanta. O anfitrião calcula a física; os outros só acompanham.

var indice := -1
var pesado := false
var seguro_por_mim := false    # confirmação local da minha arma
var tamanho := Vector3.ONE
var ultimo_dono := 0
var ultima_vez := 0
var quem := []                # quem está segurando (todos os jogadores sabem)
var seguro_por := {}          # jogador -> ponto para onde ele puxa (só no anfitrião)
var alvo_pos := Vector3.ZERO  # posição recebida da rede
var alvo_rot := Quaternion.IDENTITY
var cliente := false
var rapidez := 0.0
var _som_ate := 0
var teto := -1.0              # com gente em cima, não passa desta altura (peso)
var carona_t := 0
var aviso_t := 0
var _brilho: ShaderMaterial


func _ready() -> void:
	contact_monitor = true; max_contacts_reported = 2; _som_ate = Time.get_ticks_msec() + 3000
	pesado = mass >= 150.0
	var s: Shape3D = $Collision.shape
	tamanho = s.size if s is BoxShape3D else Vector3(s.radius * 2, s.height, s.radius * 2)
	body_entered.connect(func(_b): bater())


func centro() -> Vector3: return to_global($Collision.position)


func virar_cliente() -> void:
	cliente = true; freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; freeze = true; alvo_pos = global_position; alvo_rot = global_basis.get_rotation_quaternion()


func _integrate_forces(st: PhysicsDirectBodyState3D) -> void:
	rapidez = maxf(st.linear_velocity.length(), rapidez * 0.8)


func _physics_process(delta: float) -> void:
	if not cliente or global_position.distance_squared_to(alvo_pos) < 0.000004: return
	var k := 1.0 - exp(-14.0 * delta)
	var antes := global_position
	global_transform = Transform3D(Basis(global_basis.get_rotation_quaternion().slerp(alvo_rot, k)), global_position.lerp(alvo_pos, k))
	rapidez = antes.distance_to(global_position) / delta


func brilhar(b: bool) -> void:
	if b and _brilho == null: _brilho = ShaderMaterial.new(); _brilho.shader = preload("res://materials/levitando.gdshader")
	$Mesh.material_overlay = _brilho if b else null


func bater() -> void:
	var agora := Time.get_ticks_msec()
	if rapidez < 1.8 or agora < _som_ate: return
	_som_ate = agora + 200
	Som.tocar_em(self, centro(), "impacto", linear_to_db(clampf(rapidez / 8.0, 0.15, 1.0)), 45.0, clampf(1.5 - mass * 0.012, 0.6, 1.4) * randf_range(0.93, 1.07))
	var p := get_tree().current_scene
	if not cliente and p and p.has_method("objeto_bateu"): p.objeto_bateu(self, rapidez)
	rapidez = 0.0


## O jogador está em cima deste objeto?
func em_cima(p: Vector3) -> bool:
	var l := global_transform.affine_inverse() * p; var c: Vector3 = $Collision.position
	return absf(l.x - c.x) < tamanho.x * 0.5 + 0.35 and absf(l.z - c.z) < tamanho.z * 0.5 + 0.35 and p.y > centro().y and absf(p.y - (centro().y + tamanho.y * 0.5)) < 0.45
