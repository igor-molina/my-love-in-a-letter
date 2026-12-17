class_name Guarda
extends CharacterBody3D
## Guarda do reino. Patrulha entre pontos, olha em volta quando para e tem um
## cone de visão. Se enxergar o jogador por tempo suficiente, persegue; se
## encostar nele, captura.
##
## O quanto ele enxerga depende da luz: de dia, longe; à noite, perto —
## a não ser que o jogador esteja embaixo de um lampião aceso.

signal capturou_jogador(guarda: Guarda)

enum Estado { PATRULHA, DESCONFIADO, PERSEGUINDO, VOLTANDO }

const GRAVIDADE := 22.0

var nome_guarda := "Guarda"
var pontos: Array[Vector3] = []
var espera := 2.0

var estado := Estado.PATRULHA
var suspeita := 0.0                   # 0 = tranquilo, 1 = viu você!

var figura: Figura
var cone: MeshInstance3D
var mat_cone: StandardMaterial3D
var aviso: Label3D

var _indice := 0
var _espera_restante := 0.0
var _olhar_base := 0.0
var _ultima_pos_vista := Vector3.ZERO
var _sem_ver := 0.0
var _posicao_inicial := Vector3.ZERO
var _tempo := 0.0


func configurar(nome_g: String, lista_pontos: Array[Vector3], tempo_espera: float) -> void:
	nome_guarda = nome_g
	pontos = lista_pontos
	espera = tempo_espera


func _ready() -> void:
	add_to_group("guardas")
	collision_layer = 4
	collision_mask = 1 | 8
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(50)
	var cs := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3          # do tamanho do corpo: não "bate" antes de encostar
	capsula.height = 1.7
	cs.shape = capsula
	cs.position.y = 0.85
	add_child(cs)

	figura = Figura.new()
	add_child(figura)
	figura.construir("guarda")

	_criar_cone()
	aviso = Label3D.new()
	aviso.position.y = 2.6
	aviso.font_size = 96
	aviso.outline_size = 18
	aviso.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	aviso.no_depth_test = true
	aviso.modulate = Color("#ffd040")
	add_child(aviso)

	_posicao_inicial = global_position
	if pontos.is_empty():
		pontos = [global_position]


func reiniciar() -> void:
	global_position = _posicao_inicial
	reset_physics_interpolation()
	velocity = Vector3.ZERO
	estado = Estado.PATRULHA
	suspeita = 0.0
	_indice = 0
	_espera_restante = 0.0
	aviso.text = ""


func _physics_process(delta: float) -> void:
	_tempo += delta
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVIDADE * delta

	var jogador := Jogo.jogador
	var taxa := 0.0
	if not Jogo.bloqueado and jogador:
		taxa = _taxa_de_deteccao(jogador)

	var segs := maxf(0.2, float(Jogo.cfg("guardas", "segundos_para_detectar", 1.1)))
	if taxa > 0.0:
		suspeita = minf(1.0, suspeita + taxa * delta / segs)
		_ultima_pos_vista = jogador.global_position
		_sem_ver = 0.0
	else:
		_sem_ver += delta
		if estado != Estado.PERSEGUINDO:
			suspeita = maxf(0.0, suspeita - delta * 0.3)

	match estado:
		Estado.PATRULHA:
			_patrulhar(delta)
			if suspeita > 0.08:
				estado = Estado.DESCONFIADO
		Estado.DESCONFIADO:
			_parar(delta)
			_virar_para(_ultima_pos_vista, delta, 4.0)
			if suspeita > 0.55:
				_andar_ate(_ultima_pos_vista, float(Jogo.cfg("guardas", "velocidade_patrulha", 2.0)) * 0.6, delta)
			if suspeita >= 1.0:
				estado = Estado.PERSEGUINDO
				Jogo.contar("perseguicoes")
			elif suspeita <= 0.0:
				estado = Estado.VOLTANDO
		Estado.PERSEGUINDO:
			var vel := float(Jogo.cfg("guardas", "velocidade_perseguicao", 5.4))
			_andar_ate(_ultima_pos_vista, vel, delta)
			if jogador and not Jogo.bloqueado and global_position.distance_to(jogador.global_position) < 1.25:
				capturou_jogador.emit(self)
			if _sem_ver > float(Jogo.cfg("guardas", "desistem_depois_de_segundos", 3.5)):
				suspeita = 0.5
				estado = Estado.DESCONFIADO
		Estado.VOLTANDO:
			if _andar_ate(pontos[_indice], float(Jogo.cfg("guardas", "velocidade_patrulha", 2.0)), delta):
				estado = Estado.PATRULHA

	move_and_slide()
	figura.animar(delta, Vector2(velocity.x, velocity.z).length(), false)
	_atualizar_visual()


# -------------------------------------------------------------------------
func _taxa_de_deteccao(j: Jogador) -> float:
	if j.escondido:
		return 0.0
	var para := j.global_position - global_position
	var dist := para.length()
	var ouvir := float(Jogo.cfg("guardas", "distancia_para_ouvir", 2.2))
	if dist < ouvir and not j.agachado and absf(para.y) < 1.5:
		return 3.0   # ouviu os passos bem do lado
	var alcance := alcance_visao_em(j.global_position)
	if j.agachado:
		alcance *= 0.65
	if estado == Estado.PERSEGUINDO:
		alcance *= 1.6
	if dist > alcance:
		return 0.0
	var frente := global_transform.basis.z
	frente.y = 0.0
	var plano := Vector3(para.x, 0.0, para.z)
	var angulo := float(Jogo.cfg("guardas", "angulo_visao", 80.0))
	if estado == Estado.PERSEGUINDO:
		angulo = 200.0
	if plano.length() > 0.1 and rad_to_deg(frente.angle_to(plano)) > angulo * 0.5:
		return 0.0
	# Tem parede no meio?
	var espaco := get_world_3d().direct_space_state
	var consulta := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.5, 0), j.global_position + Vector3(0, 0.9 if not j.agachado else 0.6, 0), 1)
	if not espaco.intersect_ray(consulta).is_empty():
		return 0.0
	return lerpf(2.4, 0.7, dist / alcance)


## Um barulho (como o baque de um pulo) chama a atenção do guarda.
## Ele não descobre você na hora: fica desconfiado e vira para olhar.
func ouvir_barulho(pos: Vector3, raio: float) -> void:
	if estado == Estado.PERSEGUINDO or Jogo.bloqueado:
		return
	if global_position.distance_to(pos) > raio:
		return
	suspeita = maxf(suspeita, 0.45)
	_ultima_pos_vista = pos
	_sem_ver = 0.0
	estado = Estado.DESCONFIADO


func alcance_visao_em(pos: Vector3) -> float:
	var dia := float(Jogo.cfg("guardas", "alcance_visao_dia", 13.0))
	var noite := float(Jogo.cfg("guardas", "alcance_visao_noite", 6.5))
	var luz := 1.0
	if Jogo.dia_noite:
		luz = Jogo.dia_noite.luz_em(pos)
	return lerpf(noite, dia, luz)


func _patrulhar(delta: float) -> void:
	if _espera_restante > 0.0:
		_espera_restante -= delta
		_parar(delta)
		# Olha para os lados enquanto espera.
		rotation.y = lerp_angle(rotation.y, _olhar_base + sin(_tempo * 1.3) * 0.9, delta * 3.0)
		if _espera_restante <= 0.0:
			_indice = (_indice + 1) % pontos.size()
		return
	if _andar_ate(pontos[_indice], float(Jogo.cfg("guardas", "velocidade_patrulha", 2.0)), delta):
		_espera_restante = espera
		_olhar_base = rotation.y
		if pontos.size() == 1:
			_espera_restante = 9999.0


func _andar_ate(destino: Vector3, vel: float, delta: float) -> bool:
	var d := destino - global_position
	d.y = 0.0
	if d.length() < 0.4:
		_parar(delta)
		return true
	var dir := d.normalized()
	velocity.x = move_toward(velocity.x, dir.x * vel, 20.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * vel, 20.0 * delta)
	_virar_para(destino, delta, 7.0)
	return false


func _parar(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)


func _virar_para(p: Vector3, delta: float, rapidez: float) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() < 0.05:
		return
	rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), delta * rapidez)


# -------------------------------------------------------------------------
func _criar_cone() -> void:
	# Leque no chão mostrando para onde o guarda olha (raio 1, escalado depois).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var angulo := deg_to_rad(float(Jogo.cfg("guardas", "angulo_visao", 80.0)))
	var fatias := 16
	for i in fatias:
		var a0 := -angulo * 0.5 + angulo * i / fatias
		var a1 := -angulo * 0.5 + angulo * (i + 1) / fatias
		st.set_color(Color(1, 1, 1, 0.55))
		st.add_vertex(Vector3.ZERO)
		st.set_color(Color(1, 1, 1, 0.0))
		st.add_vertex(Vector3(sin(a1), 0, cos(a1)))
		st.set_color(Color(1, 1, 1, 0.0))
		st.add_vertex(Vector3(sin(a0), 0, cos(a0)))
	cone = MeshInstance3D.new()
	cone.mesh = st.commit()
	mat_cone = StandardMaterial3D.new()
	mat_cone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_cone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_cone.vertex_color_use_as_albedo = true
	mat_cone.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_cone.albedo_color = Color(1.0, 0.95, 0.6, 0.5)
	cone.material_override = mat_cone
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cone.position.y = 0.06
	add_child(cone)


func _atualizar_visual() -> void:
	var r := alcance_visao_em(global_position)
	cone.scale = Vector3(r, 1, r)
	var cor := Color(1.0, 0.95, 0.6, 0.75).lerp(Color(1.0, 0.25, 0.2, 1.0), suspeita)
	mat_cone.albedo_color = cor
	match estado:
		Estado.PERSEGUINDO:
			aviso.text = "!"
			aviso.modulate = Color("#ff4a3a")
		Estado.DESCONFIADO:
			aviso.text = "?"
			aviso.modulate = Color("#ffd040")
		_:
			aviso.text = ""
