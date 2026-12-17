class_name CameraTerceiraPessoa
extends Node3D
## Câmera em terceira pessoa (estilo Zelda) que segue o jogador.
## O "efeito maquete" vem da profundidade de campo: o que está longe e o que
## está muito perto da lente fica desfocado, como numa foto de miniatura.

var alvo: Node3D
var yaw := 0.0                       # giro horizontal (radianos)
var pitch := deg_to_rad(-13.0)       # inclinação (negativo = olhando para baixo)
var distancia := 8.0

var braco: SpringArm3D
var camera: Camera3D
var atributos: CameraAttributesPractical

var _yaw_alvo: Variant = null        # usado para recentralizar com suavidade


func _ready() -> void:
	# A câmera se move no _process (a cada quadro desenhado), então não usa a
	# interpolação de física: ela mesma segue a posição já suavizada do alvo.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	distancia = float(Jogo.cfg("camera", "distancia", 8.0))
	braco = SpringArm3D.new()
	braco.spring_length = distancia
	braco.collision_mask = 1
	braco.margin = 0.3
	var esfera := SphereShape3D.new()
	esfera.radius = 0.3
	braco.shape = esfera
	add_child(braco)

	camera = Camera3D.new()
	camera.fov = 48.0
	camera.near = 0.1
	camera.far = 400.0
	braco.add_child(camera)

	atributos = CameraAttributesPractical.new()
	atributos.dof_blur_far_enabled = true
	atributos.dof_blur_near_enabled = true
	atributos.dof_blur_amount = float(Jogo.cfg("camera", "efeito_maquete", 0.07))
	atributos.dof_blur_near_distance = 2.5
	atributos.dof_blur_near_transition = 1.5
	camera.attributes = atributos
	camera.current = true


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens := float(Jogo.cfg("camera", "sensibilidade_mouse", 0.18)) * 0.01
		var rel := (evento as InputEventMouseMotion).relative
		yaw -= rel.x * sens
		pitch -= rel.y * sens
		_yaw_alvo = null


func _process(delta: float) -> void:
	if alvo == null:
		return
	if not get_tree().paused:
		var sens := float(Jogo.cfg("camera", "sensibilidade_controle", 2.6))
		var giro := Input.get_axis("camera_esquerda", "camera_direita")
		var incl := Input.get_axis("camera_cima", "camera_baixo")
		if absf(giro) > 0.01 or absf(incl) > 0.01:
			_yaw_alvo = null
		yaw -= giro * sens * delta
		pitch -= incl * sens * 0.6 * delta
		if Input.is_action_just_pressed("centralizar_camera"):
			recentralizar()
	if _yaw_alvo != null:
		yaw = lerp_angle(yaw, float(_yaw_alvo), delta * 8.0)
		if absf(angle_difference(yaw, float(_yaw_alvo))) < 0.01:
			_yaw_alvo = null
	pitch = clampf(pitch, deg_to_rad(-65.0), deg_to_rad(25.0))
	rotation = Vector3(pitch, yaw, 0.0)

	var destino := alvo.get_global_transform_interpolated().origin + Vector3(0, 1.3, 0)
	global_position = global_position.lerp(destino, 1.0 - exp(-delta * 10.0))

	# Foco acompanha a distância real (o braço encolhe quando bate em paredes).
	var dist_real := braco.get_hit_length()
	atributos.dof_blur_far_distance = dist_real + 7.0
	atributos.dof_blur_far_transition = 14.0


## Coloca a câmera atrás do jogador (botão Q / LB).
func recentralizar() -> void:
	if alvo:
		_yaw_alvo = alvo.rotation.y + PI


func pular_para_alvo() -> void:
	if alvo:
		global_position = alvo.global_position + Vector3(0, 1.3, 0)
		yaw = alvo.rotation.y + PI
		_yaw_alvo = null


## Base que só gira na horizontal: usada para o jogador andar "para onde a câmera olha".
func base_horizontal() -> Basis:
	return Basis(Vector3.UP, yaw)
