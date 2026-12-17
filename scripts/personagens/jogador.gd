class_name Jogador
extends CharacterBody3D
## O protagonista. Anda em relação à câmera (estilo Zelda), pode correr,
## agachar (faz menos barulho e fica menor) e se esconder em arbustos.

const GRAVIDADE := 22.0
const QUEDA_MAIS_RAPIDA := 1.6     # na descida a gravidade pesa mais: o pulo fica "firme"
const TEMPO_COIOTE := 0.12         # ainda dá para pular logo depois de sair da beirada
const MEMORIA_DO_BOTAO := 0.12     # apertou um pouco antes de tocar o chão? pula assim mesmo
const DISTANCIA_INTERACAO := 2.4

var camera: CameraTerceiraPessoa
var figura: Figura

var agachado := false
var correndo := false
var esconderijos := 0                 # quantos arbustos estão em volta agora
var escondido: bool:
	get:
		return agachado and esconderijos > 0

var alvo_interacao: Node = null       # NPC mais próximo com quem dá para falar

# Usados pelas cutscenes (só funcionam com Jogo.bloqueado = true)
signal chegou_destino
var destino_cena: Variant = null      # Vector3: anda sozinho até aqui
var olhar_cena: Variant = null        # Vector3: parado, vira o corpo para cá
var velocidade_cena := 2.0

# Pulo
signal pousou(forca: float)        # forca = velocidade da queda ao tocar o chão
var _tempo_fora_do_chao := 0.0
var _pulo_guardado := 0.0
var _subindo_do_pulo := false
var _velocidade_queda := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4 | 8
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(50)
	wall_min_slide_angle = 0.0       # mesmo batendo quase de frente, escorrega pela parede
	var cs := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3          # do tamanho do corpo: não "bate" antes de encostar
	capsula.height = 1.6
	cs.shape = capsula
	cs.position.y = 0.8
	add_child(cs)
	figura = Figura.new()
	add_child(figura)
	figura.construir("jogador")
	Jogo.jogador = self


func _physics_process(delta: float) -> void:
	var entrada := Vector2.ZERO
	if not Jogo.bloqueado:
		entrada = Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
		if Input.is_action_just_pressed("agachar"):
			agachado = not agachado
	correndo = not Jogo.bloqueado and Input.is_action_pressed("correr") and entrada.length() > 0.2
	if escondido:
		Jogo.contar("tempo_escondido", delta)   # a carta lembra de quanto tempo ele passou nas moitas
	if correndo:
		agachado = false

	var vel_max := float(Jogo.cfg("jogador", "velocidade_andando", 4.2))
	if agachado:
		vel_max = float(Jogo.cfg("jogador", "velocidade_agachado", 2.2))
	elif correndo:
		vel_max = float(Jogo.cfg("jogador", "velocidade_correndo", 6.8))

	var direcao := Vector3.ZERO
	if camera:
		direcao = camera.base_horizontal() * Vector3(entrada.x, 0, entrada.y)
	else:
		direcao = Vector3(entrada.x, 0, entrada.y)
	if Jogo.bloqueado and destino_cena is Vector3:
		var falta: Vector3 = (destino_cena as Vector3) - global_position
		falta.y = 0.0
		if falta.length() < 0.08:
			destino_cena = null
			chegou_destino.emit()
		else:
			direcao = falta.normalized()
			vel_max = minf(velocidade_cena, 0.5 + falta.length() * 2.2)
	var alvo := direcao * vel_max

	var aceleracao := 7.0 if direcao.length() > 0.05 else 9.0
	if not is_on_floor():
		aceleracao *= 0.55          # no ar, dá para corrigir a direção, mas menos
	velocity.x = move_toward(velocity.x, alvo.x, aceleracao * vel_max * delta)
	velocity.z = move_toward(velocity.z, alvo.z, aceleracao * vel_max * delta)
	_gravidade_e_pulo(delta)
	var estava_no_ar := not is_on_floor()
	move_and_slide()
	if estava_no_ar and is_on_floor():
		_ao_pousar()
	elif not is_on_floor():
		_velocidade_queda = maxf(0.0, -velocity.y)

	if direcao.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(direcao.x, direcao.z), 1.0 - exp(-delta * 11.0))
	elif olhar_cena is Vector3:
		var p: Vector3 = (olhar_cena as Vector3) - global_position
		if Vector2(p.x, p.z).length() > 0.05:
			rotation.y = lerp_angle(rotation.y, atan2(p.x, p.z), 1.0 - exp(-delta * 5.0))
	var vel_h := Vector2(velocity.x, velocity.z).length()
	figura.no_ar = not is_on_floor() and _tempo_fora_do_chao > 0.06
	figura.vel_vertical = velocity.y
	figura.animar(delta, vel_h, agachado)

	_procurar_interacao()
	if alvo_interacao and Input.is_action_just_pressed("interagir") and Jogo.pode_interagir():
		alvo_interacao.call("interagir", self)


func _procurar_interacao() -> void:
	alvo_interacao = null
	if Jogo.bloqueado:
		return
	var melhor := DISTANCIA_INTERACAO
	for n in get_tree().get_nodes_in_group("interagivel"):
		var no := n as Node3D
		if no == null or not no.call("pode_interagir"):
			continue
		var d := no.global_position.distance_to(global_position)
		if d < melhor:
			melhor = d
			alvo_interacao = no


## Gravidade, pulo e os "truques" que deixam o controle gostoso.
func _gravidade_e_pulo(delta: float) -> void:
	if is_on_floor():
		_tempo_fora_do_chao = 0.0
		_subindo_do_pulo = false
		velocity.y = -0.5
	else:
		_tempo_fora_do_chao += delta
		var g := GRAVIDADE
		if velocity.y < 0.0:
			g *= QUEDA_MAIS_RAPIDA
		velocity.y -= g * delta

	# Memória do botão: o aperto vale por alguns instantes.
	_pulo_guardado = maxf(0.0, _pulo_guardado - delta)
	if not Jogo.bloqueado and Input.is_action_just_pressed("pular"):
		_pulo_guardado = MEMORIA_DO_BOTAO

	if _pulo_guardado > 0.0 and _tempo_fora_do_chao <= TEMPO_COIOTE and not _subindo_do_pulo:
		_pulo_guardado = 0.0
		_subindo_do_pulo = true
		_tempo_fora_do_chao = TEMPO_COIOTE + 0.01   # não deixa pular de novo no ar
		agachado = false
		# Altura desejada (metros) -> velocidade inicial: v = raiz(2 * g * h)
		var altura := float(Jogo.cfg("jogador", "altura_pulo", 1.1))
		velocity.y = sqrt(2.0 * GRAVIDADE * altura)
		figura.pular()
		Jogo.contar("pulos")

	# Altura variável: soltar o botão cedo corta a subida (pulinho curto).
	if _subindo_do_pulo and velocity.y > 0.0 and not Input.is_action_pressed("pular"):
		velocity.y *= 0.5
		_subindo_do_pulo = false


func _ao_pousar() -> void:
	var forca := _velocidade_queda
	_velocidade_queda = 0.0
	if forca < 2.0:
		return                      # degrauzinho: nem conta
	figura.pousar(clampf(forca / 9.0, 0.2, 1.0))
	_poeira(clampf(forca / 9.0, 0.3, 1.0))
	pousou.emit(forca)
	# O baque faz barulho: guardas por perto viram para olhar.
	var raio := float(Jogo.cfg("jogador", "barulho_do_pulo", 6.0)) * clampf(forca / 7.0, 0.5, 1.3)
	for g in get_tree().get_nodes_in_group("guardas"):
		g.call("ouvir_barulho", global_position, raio)


## Nuvenzinha de poeira nos pés (bem desenho animado).
func _poeira(forca: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.95, 0.9, 0.82, 0.85)
	var esfera := SphereMesh.new()
	esfera.radius = 0.09
	esfera.height = 0.18
	esfera.radial_segments = 8
	esfera.rings = 4
	for i in 7:
		var p := MeshInstance3D.new()
		p.mesh = esfera
		p.material_override = mat
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(p)
		var a := TAU * i / 7.0 + randf() * 0.4
		var inicio := global_position + Vector3(cos(a) * 0.2, 0.08, sin(a) * 0.2)
		p.global_position = inicio
		var t := p.create_tween().set_parallel()
		t.tween_property(p, "global_position", inicio + Vector3(cos(a), 0.25, sin(a)) * (0.45 + 0.35 * forca), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(p, "scale", Vector3.ONE * (1.6 + forca), 0.45)
		t.tween_property(mat, "albedo_color:a", 0.0, 0.45)
		t.chain().tween_callback(p.queue_free)


## Leva o jogador para um lugar (usado ao ser capturado).
func teleportar(pos: Vector3, rot_y: float) -> void:
	global_position = pos + Vector3(0, 0.2, 0)
	rotation.y = rot_y
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	agachado = false
	esconderijos = 0
