class_name Npc
extends CharacterBody3D
## Personagem com quem dá para conversar. Os NPCs vêm de dados/mapa.json.
##
## Três jeitos de um NPC se mexer:
##  - andar_por(pontos, velocidade): anda por um caminho e para (usado nas cutscenes);
##  - rotina: uma lista de tarefas que ele repete o dia todo (o lavrador capina,
##    anda até outro canteiro, colhe, volta...). Vem do "rotina" no mapa.json;
##  - vel_conduzida: alguém de fora diz a velocidade a cada quadro (as brincadeiras
##    das crianças usam isto para correr de verdade).

signal interagido(npc: Npc)
signal chegou

var id := ""
var nome_exibicao := ""
var tipo := "jogador"
var dialogo := ""
var interativo := true
var olhar_cena: Variant = null    # Vector3: nas cutscenes, para onde o corpo vira

## Rotina de trabalho. Cada passo é um Dictionary:
##   {"ir": Vector3 (opcional), "fazer": "capinar", "segundos": 8.0,
##    "olhar": Vector3 (opcional), "segurar": "enxada" (opcional), "andando": "carregar" (opcional)}
var rotina: Array = []
var velocidade_rotina := 1.3
var vel_conduzida: Variant = null   # Vector3 (só x e z contam)

var figura: Figura
var _caminho: Array[Vector3] = []
var _velocidade := 3.0
var _rotacao_inicial := 0.0
var _travado := 0.0                # segundos sem sair do lugar tentando andar
var _passo := -1
var _fazendo := false
var _tempo_passo := 0.0
var _segurando := ""
var _em_conversa := false
var _gesto_antes_da_conversa := ""


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 8
	var cs := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3          # do tamanho do corpo: não "bate" antes de encostar
	capsula.height = 1.6
	cs.shape = capsula
	cs.position.y = 0.8
	add_child(cs)
	figura = Figura.new()
	add_child(figura)
	figura.construir(tipo)
	add_to_group("interagivel")
	_rotacao_inicial = rotation.y


func trocar_visual(novo_tipo: String) -> void:
	tipo = novo_tipo
	var antiga := figura
	figura = Figura.new()
	add_child(figura)
	figura.construir(tipo)
	# a expressão continua a mesma depois da troca de roupa
	figura.gesto = antiga.gesto
	figura.corar = antiga.corar
	figura.olhos_felizes = antiga.olhos_felizes
	figura.olhar_alvo = antiga.olhar_alvo
	figura.expressao = antiga.expressao
	figura.altura_assento = antiga.altura_assento
	if antiga.sentado:
		figura.sentar_ja()
	antiga.queue_free()


func esta_parado() -> bool:
	return _caminho.is_empty()


func pode_interagir() -> bool:
	if vel_conduzida is Vector3 and (vel_conduzida as Vector3).length() > 0.2:
		return false        # correndo na brincadeira: não dá para parar para conversar
	return interativo and visible and _caminho.is_empty()


func interagir(_jogador: Node) -> void:
	interagido.emit(self)


## Faz o NPC andar por uma lista de pontos.
func andar_por(caminho: Array[Vector3], velocidade: float) -> void:
	_caminho = caminho.duplicate()
	_velocidade = velocidade


## Chamado pelo main.gd quando o jogador puxa conversa: larga o trabalho
## (a enxada para no ar não fica bonito) e retoma depois.
func comecar_conversa() -> void:
	_em_conversa = true
	_gesto_antes_da_conversa = figura.gesto
	if not figura.sentado:
		figura.gesto = ""


func terminar_conversa() -> void:
	_em_conversa = false
	figura.gesto = _gesto_antes_da_conversa


func _physics_process(delta: float) -> void:
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 22.0 * delta
	_seguir_rotina(delta)
	if not _caminho.is_empty():
		var d := _caminho[0] - global_position
		d.y = 0.0
		# pontos do meio: passa por perto. O último: chega certinho, freando.
		var ultimo := _caminho.size() == 1
		if d.length() < (0.06 if ultimo else 0.4) or _travado > 0.6:
			_travado = 0.0          # (se algo bloqueia o caminho, desiste do ponto)
			_caminho.pop_front()
			if _caminho.is_empty():
				chegou.emit()
		else:
			var dir := d.normalized()
			var vel := _velocidade
			if ultimo:
				vel = minf(_velocidade, 0.35 + d.length() * 2.2)
			velocity.x = move_toward(velocity.x, dir.x * vel, 14.0 * delta)
			velocity.z = move_toward(velocity.z, dir.z * vel, 14.0 * delta)
			rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 8.0)
	elif vel_conduzida is Vector3 and not _em_conversa:
		# conduzido (brincadeira): acelera rápido, como criança correndo
		var alvo: Vector3 = vel_conduzida
		velocity.x = move_toward(velocity.x, alvo.x, 18.0 * delta)
		velocity.z = move_toward(velocity.z, alvo.z, 18.0 * delta)
		var v := Vector2(velocity.x, velocity.z)
		if olhar_cena is Vector3:
			_virar_para(olhar_cena, delta, 8.0)      # ex.: na ciranda, de frente para a roda
		elif v.length() > 0.4:
			rotation.y = lerp_angle(rotation.y, atan2(v.x, v.y), 1.0 - exp(-delta * 10.0))
	else:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
		# Olha para o jogador quando ele chega perto (ou para onde a cena mandar).
		var j := Jogo.jogador
		if olhar_cena is Vector3:
			_virar_para(olhar_cena, delta, 5.0)
		elif _fazendo and _passo >= 0 and (rotina[_passo] as Dictionary).get("olhar") is Vector3:
			_virar_para(rotina[_passo]["olhar"], delta, 5.0)
		elif not figura.sentado and not _fazendo and j and j.global_position.distance_to(global_position) < 4.0:
			_virar_para(j.global_position, delta, 4.0)
	move_and_slide()
	var real := get_real_velocity()
	if not _caminho.is_empty() and Vector2(real.x, real.z).length() < 0.15:
		_travado += delta
	else:
		_travado = 0.0
	figura.animar(delta, Vector2(velocity.x, velocity.z).length(), false)


func _virar_para(ponto: Vector3, delta: float, rapidez: float) -> void:
	var q := ponto - global_position
	if Vector2(q.x, q.z).length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(q.x, q.z), delta * rapidez)


## Passo a passo da rotina: ir até o lugar, fazer o trabalho por alguns segundos, próximo passo.
func _seguir_rotina(delta: float) -> void:
	if rotina.is_empty() or _em_conversa or olhar_cena is Vector3:
		return
	if _passo < 0 or (_fazendo and _tempo_passo <= 0.0):
		_passo = (_passo + 1) % rotina.size()
		_fazendo = false
		var p: Dictionary = rotina[_passo]
		if p.has("segurar"):
			_trocar_objeto(str(p["segurar"]))
		figura.gesto = str(p.get("andando", ""))
		if p.get("ir") is Vector3:
			var destino: Array[Vector3] = [p["ir"]]
			andar_por(destino, float(p.get("velocidade", velocidade_rotina)))
		return
	if not _fazendo and _caminho.is_empty():
		var p: Dictionary = rotina[_passo]
		_fazendo = true
		_tempo_passo = float(p.get("segundos", 5.0)) * randf_range(0.85, 1.2)
		figura.gesto = str(p.get("fazer", ""))
	elif _fazendo:
		_tempo_passo -= delta


func _trocar_objeto(nome: String) -> void:
	if nome == _segurando:
		return
	_segurando = nome
	var velho := figura.soltar(1)
	if velho:
		velho.queue_free()
	if nome != "":
		var obj := Objetos.por_nome(nome)
		if obj:
			figura.segurar(obj, 1)
