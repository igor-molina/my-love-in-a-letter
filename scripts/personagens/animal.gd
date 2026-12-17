class_name Animal
extends CharacterBody3D
## Bichos da vila, feitos de bolinhas e cilindros no mesmo traço anime das pessoas.
## Vêm do "animais" em dados/mapa.json:
##
##   {"tipo": "galinha", "posicao": [-61, 0, 41], "raio": 2.5}
##   {"tipo": "cachorro", "posicao": [44, 0, 24], "raio": 6, "seguir": "zeca"}
##
## Tipos: galinha, vaca, ovelha, porco, cachorro, gato.
## Cada um passeia dentro do seu círculo (posicao + raio), para, pasta, olha em volta.
## As galinhas fogem se o Zaion chega perto; o cachorro abana o rabo e pode
## seguir alguém (o id de um NPC). Para criar um bicho novo, copie um _montar_*.

const DADOS := {
	# vel = velocidade andando; corre = velocidade fugindo/seguindo; come = chance de pastar
	"galinha":  {"vel": 0.9, "corre": 3.2, "come": 0.7, "solido": false, "foge": 2.3},
	"vaca":     {"vel": 0.6, "corre": 1.2, "come": 0.8, "solido": true, "foge": 0.0},
	"ovelha":   {"vel": 0.7, "corre": 1.6, "come": 0.75, "solido": true, "foge": 1.4},
	"porco":    {"vel": 0.7, "corre": 1.4, "come": 0.7, "solido": true, "foge": 0.0},
	"cachorro": {"vel": 1.4, "corre": 4.6, "come": 0.15, "solido": false, "foge": 0.0},
	"gato":     {"vel": 0.8, "corre": 3.0, "come": 0.0, "solido": false, "foge": 1.6},
}

var tipo := "galinha"
var centro := Vector3.ZERO
var raio := 3.0
var seguir: Node3D = null            # o cachorro vai atrás desta pessoa

var _d: Dictionary
var _corpo: Node3D                   # tudo que balança junto (tronco, cabeça, rabo)
var _cabeca: Node3D
var _rabo: Node3D
var _asas: Array[Node3D] = []
var _pernas: Array[Node3D] = []
var _alvo := Vector3.ZERO
var _estado := "parado"              # parado, andando, comendo, fugindo, deitado
var _tempo_estado := 1.0
var _fase := 0.0
var _t := 0.0
var _cabeca_baixa := 0.0            # 0 = cabeça erguida, 1 = focinho no chão


func _ready() -> void:
	_d = DADOS.get(tipo, DADOS["galinha"])
	collision_layer = 4 if _d["solido"] else 0
	collision_mask = 1 | 8
	_corpo = Node3D.new()
	add_child(_corpo)
	var forma := BoxShape3D.new()
	match tipo:
		"vaca": forma.size = Vector3(0.6, 1.0, 1.5); _montar_vaca()
		"ovelha": forma.size = Vector3(0.55, 0.7, 0.9); _montar_ovelha()
		"porco": forma.size = Vector3(0.5, 0.55, 0.9); _montar_porco()
		"cachorro": forma.size = Vector3(0.3, 0.5, 0.6); _montar_cachorro()
		"gato": forma.size = Vector3(0.2, 0.3, 0.4); _montar_gato()
		_: forma.size = Vector3(0.25, 0.4, 0.3); _montar_galinha()
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.position.y = forma.size.y * 0.5
	add_child(cs)
	_t = randf() * 10.0
	_tempo_estado = randf_range(0.5, 3.0)
	rotation.y = randf() * TAU


func _physics_process(delta: float) -> void:
	_t += delta
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 22.0 * delta
	var desejada := _decidir(delta)
	velocity.x = move_toward(velocity.x, desejada.x, 8.0 * delta)
	velocity.z = move_toward(velocity.z, desejada.z, 8.0 * delta)
	var v := Vector2(velocity.x, velocity.z)
	if v.length() > 0.15:
		rotation.y = lerp_angle(rotation.y, atan2(v.x, v.y), 1.0 - exp(-delta * 6.0))
	move_and_slide()
	_animar(delta, v.length())


## Escolhe o que fazer e devolve a velocidade desejada.
func _decidir(delta: float) -> Vector3:
	var j := Jogo.jogador
	# fugir do Zaion (galinhas, ovelhas medrosas, gatos)
	if float(_d["foge"]) > 0.0 and j and j.global_position.distance_to(global_position) < float(_d["foge"]):
		_estado = "fugindo"
		_tempo_estado = randf_range(0.6, 1.0)
		var fuga := global_position - j.global_position
		fuga.y = 0.0
		# e sem sair do seu cantinho
		var volta := centro - global_position
		volta.y = 0.0
		if volta.length() > raio:
			fuga += volta.normalized() * 1.5
		return fuga.normalized() * float(_d["corre"])
	# o cachorro acompanha alguém
	if is_instance_valid(seguir):
		var para := seguir.global_position - global_position
		para.y = 0.0
		if para.length() > 2.2:
			_estado = "andando"
			var vel := float(_d["corre"]) if para.length() > 4.0 else float(_d["vel"]) * 1.6
			return para.normalized() * vel
		if _estado == "andando":
			_estado = "parado"
			_tempo_estado = randf_range(0.5, 1.5)
	_tempo_estado -= delta
	match _estado:
		"andando":
			var falta := _alvo - global_position
			falta.y = 0.0
			if falta.length() < 0.25 or _tempo_estado < -6.0:
				_proximo_estado()
				return Vector3.ZERO
			return falta.normalized() * float(_d["vel"])
		_:
			if _tempo_estado <= 0.0:
				_proximo_estado()
	return Vector3.ZERO


func _proximo_estado() -> void:
	var r := randf()
	if is_instance_valid(seguir):
		_estado = "comendo" if r < 0.2 else "parado"
		_tempo_estado = randf_range(1.0, 3.0)
		return
	if tipo == "gato" and r < 0.35:
		_estado = "deitado"
		_tempo_estado = randf_range(6.0, 14.0)
	elif r < float(_d["come"]) * 0.6:
		_estado = "comendo"
		_tempo_estado = randf_range(2.0, 6.0) if tipo != "galinha" else randf_range(0.8, 2.0)
	elif r < 0.85:
		_estado = "andando"
		var a := randf() * TAU
		_alvo = centro + Vector3(cos(a), 0, sin(a)) * randf() * raio
		_tempo_estado = 0.0
	else:
		_estado = "parado"
		_tempo_estado = randf_range(1.0, 3.5)


func _animar(delta: float, vel: float) -> void:
	var andando := clampf(vel / maxf(float(_d["vel"]), 0.1), 0.0, 1.6)
	var passo := 0.45 if tipo in ["vaca", "porco", "ovelha"] else 0.22
	_fase = fmod(_fase + delta * vel / passo * PI, TAU)
	# pernas: em diagonal (frente-esquerda com trás-direita), como bicho de verdade
	for i in _pernas.size():
		var lado := 1.0 if i % 3 == 0 else -1.0
		_pernas[i].rotation.x = sin(_fase) * lado * 0.5 * minf(andando, 1.2)
	# o corpo sobe e desce no passo; deitado, encosta no chão
	var deitar := 1.0 if _estado == "deitado" else 0.0
	_corpo.position.y = lerpf(_corpo.position.y, absf(sin(_fase)) * 0.03 * minf(andando, 1.0) - deitar * 0.1, 1.0 - exp(-delta * 8.0))
	for p in _pernas:
		p.scale.y = lerpf(p.scale.y, 1.0 - deitar * 0.6, 1.0 - exp(-delta * 6.0))
	# cabeça: pastando, ciscando ou olhando em volta
	var alvo_cabeca := 0.0
	if _estado == "comendo":
		alvo_cabeca = 1.0
		if tipo == "galinha":
			alvo_cabeca = 0.5 + 0.5 * signf(sin(_t * 9.0))      # cisca: bica, bica, bica
	_cabeca_baixa = lerpf(_cabeca_baixa, alvo_cabeca, 1.0 - exp(-delta * (14.0 if tipo == "galinha" else 3.0)))
	if _cabeca:
		_cabeca.rotation.x = _cabeca_baixa * (1.0 if tipo != "galinha" else 1.1)
		_cabeca.rotation.y = sin(_t * 0.7) * 0.35 * (1.0 - _cabeca_baixa) if _estado == "parado" else 0.0
		if _estado == "comendo" and tipo in ["vaca", "ovelha"]:
			_cabeca.rotation.z = sin(_t * 3.0) * 0.06          # mastigando
	if _rabo:
		var abana := 1.0
		if tipo == "cachorro":
			var j := Jogo.jogador
			abana = 3.0 if (j and j.global_position.distance_to(global_position) < 4.0) else 1.5
			_rabo.rotation.y = sin(_t * 9.0 * abana) * 0.5
		elif tipo == "gato":
			_rabo.rotation.z = sin(_t * 1.3) * 0.4
		elif tipo == "vaca":
			_rabo.rotation.z = sin(_t * 1.7) * 0.3          # espantando mosca
		else:
			_rabo.rotation.y = sin(_t * 2.0) * 0.2
	for i in _asas.size():
		var lado := -1.0 if i == 0 else 1.0
		var bate := (0.6 + 0.5 * sin(_t * 30.0)) if _estado == "fugindo" else 0.0
		_asas[i].rotation.z = lado * bate


# =========================================================================
#  Montagem dos bichos (todos olham para +Z)
# =========================================================================

func _bola(pai: Node3D, pos: Vector3, r: float, cor: Color, escala: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 14
	m.rings = 7
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Figura._mat(cor)
	mi.position = pos
	mi.scale = escala
	pai.add_child(mi)
	return mi


func _tubo(pai: Node3D, pos: Vector3, r1: float, r2: float, alt: float, cor: Color) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = r1
	m.top_radius = r2
	m.height = alt
	m.radial_segments = 10
	m.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Figura._mat(cor)
	mi.position = pos
	pai.add_child(mi)
	return mi


## Perna que gira no quadril (pivô em "topo", desce "comprimento").
func _perna(pos_topo: Vector3, comprimento: float, r: float, cor: Color, casco: Color) -> void:
	var p := Node3D.new()
	p.position = pos_topo
	add_child(p)
	_tubo(p, Vector3(0, -comprimento * 0.5, 0), r * 0.85, r, comprimento, cor)
	_bola(p, Vector3(0, -comprimento + r * 0.4, 0.01), r * 1.05, casco, Vector3(1, 0.6, 1.2))
	_pernas.append(p)


func _pivo(pai: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	pai.add_child(n)
	return n


func _olhinhos(pai: Node3D, pos: Vector3, separacao: float, r: float) -> void:
	for lado in [-1.0, 1.0]:
		_bola(pai, pos + Vector3(lado * separacao, 0, 0), r, Color("#1a1a22"))
		_bola(pai, pos + Vector3(lado * separacao + 0.3 * r, 0.35 * r, 0.6 * r), r * 0.35, Color.WHITE)


func _montar_galinha() -> void:
	var branco := Color("#f8f2e8") if randf() < 0.6 else Color("#c8743a")
	_bola(_corpo, Vector3(0, 0.25, 0), 0.15, branco, Vector3(0.9, 0.9, 1.15))
	_rabo = _pivo(_corpo, Vector3(0, 0.3, -0.14))
	_bola(_rabo, Vector3(0, 0.06, -0.03), 0.08, branco.darkened(0.1), Vector3(0.5, 1.2, 0.9))
	for lado in [-1.0, 1.0]:
		var asa := _pivo(_corpo, Vector3(lado * 0.12, 0.3, 0))
		_bola(asa, Vector3(lado * 0.02, -0.04, 0), 0.08, branco.darkened(0.08), Vector3(0.4, 0.8, 1.3))
		_asas.append(asa)
	_cabeca = _pivo(_corpo, Vector3(0, 0.34, 0.12))
	_bola(_cabeca, Vector3(0, 0.08, 0.03), 0.07, branco)
	var bico := _tubo(_cabeca, Vector3(0, 0.07, 0.11), 0.022, 0.0, 0.05, Color("#f0a030"))
	bico.rotation.x = PI * 0.5
	_bola(_cabeca, Vector3(0, 0.16, 0.03), 0.03, Color("#e03030"), Vector3(0.6, 1.2, 1.4))   # crista
	_bola(_cabeca, Vector3(0, 0.02, 0.08), 0.02, Color("#e03030"), Vector3(0.7, 1.3, 0.7))   # barbela
	_olhinhos(_cabeca, Vector3(0, 0.1, 0.07), 0.045, 0.012)
	for lado in [-1.0, 1.0]:
		_perna(Vector3(lado * 0.05, 0.16, 0.0), 0.16, 0.014, Color("#f0a030"), Color("#f0a030"))


func _montar_vaca() -> void:
	var branco := Color("#f6f0e6")
	var mancha := Color("#3a2e2a") if randf() < 0.6 else Color("#8a5030")
	var tronco := _bola(_corpo, Vector3(0, 0.95, 0), 0.4, branco, Vector3(0.8, 0.85, 1.55))
	tronco.name = "tronco"
	for m in [Vector3(0.2, 1.0, 0.2), Vector3(-0.22, 0.92, -0.3), Vector3(0.05, 1.2, -0.1), Vector3(-0.18, 1.05, 0.35)]:
		_bola(_corpo, m, 0.14, mancha, Vector3(0.6, 0.8, 1.2))
	_bola(_corpo, Vector3(0, 0.65, -0.2), 0.1, Color("#f2a0a8"), Vector3(1.0, 0.6, 1.0))    # úbere
	_rabo = _pivo(_corpo, Vector3(0, 1.15, -0.6))
	var r := _tubo(_rabo, Vector3(0, -0.3, -0.03), 0.02, 0.02, 0.6, branco.darkened(0.1))
	r.rotation.x = 0.1
	_bola(_rabo, Vector3(0, -0.6, -0.05), 0.05, mancha)
	_cabeca = _pivo(_corpo, Vector3(0, 1.15, 0.6))
	_bola(_cabeca, Vector3(0, 0.0, 0.15), 0.2, branco, Vector3(0.9, 1.0, 1.15))
	_bola(_cabeca, Vector3(0, -0.08, 0.34), 0.13, Color("#f2b8b0"), Vector3(1.1, 0.8, 0.7))   # focinho
	for lado in [-1.0, 1.0]:
		_bola(_cabeca, Vector3(lado * 0.04, -0.06, 0.44), 0.02, Color("#5a3a3a"))
		var chifre := _tubo(_cabeca, Vector3(lado * 0.13, 0.17, 0.08), 0.03, 0.01, 0.14, Color("#f0e4c4"))
		chifre.rotation.z = -lado * 0.7
		var orelha := _bola(_cabeca, Vector3(lado * 0.2, 0.07, 0.06), 0.06, branco.darkened(0.05), Vector3(1.6, 0.6, 0.8))
		orelha.rotation.z = lado * 0.3
	_olhinhos(_cabeca, Vector3(0, 0.08, 0.3), 0.1, 0.03)
	for p in [Vector3(0.18, 0.72, 0.42), Vector3(-0.18, 0.72, 0.42), Vector3(0.18, 0.72, -0.42), Vector3(-0.18, 0.72, -0.42)]:
		_perna(p, 0.72, 0.065, branco.darkened(0.05), Color("#3a2e2a"))


func _montar_ovelha() -> void:
	var la := Color("#fbf8ef")
	var cara := Color("#3a3030") if randf() < 0.7 else Color("#f0e6d8")
	for p in [Vector3(0, 0.58, 0), Vector3(0.12, 0.62, 0.18), Vector3(-0.12, 0.62, 0.15), Vector3(0.12, 0.6, -0.18),
			Vector3(-0.12, 0.6, -0.2), Vector3(0, 0.72, 0.0), Vector3(0, 0.66, -0.25), Vector3(0, 0.67, 0.25)]:
		_bola(_corpo, p, 0.2, la)
	_rabo = _pivo(_corpo, Vector3(0, 0.62, -0.4))
	_bola(_rabo, Vector3(0, 0, -0.03), 0.07, la)
	_cabeca = _pivo(_corpo, Vector3(0, 0.7, 0.38))
	_bola(_cabeca, Vector3(0, 0, 0.08), 0.12, cara, Vector3(0.85, 1.0, 1.25))
	_bola(_cabeca, Vector3(0, 0.1, 0.02), 0.1, la)                                          # topete de lã
	for lado in [-1.0, 1.0]:
		var orelha := _bola(_cabeca, Vector3(lado * 0.13, 0.03, 0.02), 0.05, cara, Vector3(1.7, 0.5, 0.8))
		orelha.rotation.z = lado * 0.4
	_olhinhos(_cabeca, Vector3(0, 0.04, 0.17), 0.06, 0.022)
	for p in [Vector3(0.12, 0.42, 0.22), Vector3(-0.12, 0.42, 0.22), Vector3(0.12, 0.42, -0.22), Vector3(-0.12, 0.42, -0.22)]:
		_perna(p, 0.42, 0.035, cara, cara.darkened(0.3))


func _montar_porco() -> void:
	var rosa := Color("#f4b0b0")
	_bola(_corpo, Vector3(0, 0.42, 0), 0.3, rosa, Vector3(0.9, 0.85, 1.4))
	if randf() < 0.5:
		_bola(_corpo, Vector3(0.12, 0.52, -0.1), 0.12, Color("#5a4038"), Vector3(0.8, 0.7, 1.0))   # mancha
	_rabo = _pivo(_corpo, Vector3(0, 0.5, -0.42))
	var enrolado := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.03
	toro.outer_radius = 0.05
	enrolado.mesh = toro
	enrolado.material_override = Figura._mat(rosa.darkened(0.08))
	enrolado.rotation.z = PI * 0.5
	_rabo.add_child(enrolado)
	_cabeca = _pivo(_corpo, Vector3(0, 0.48, 0.38))
	_bola(_cabeca, Vector3(0, 0, 0.05), 0.18, rosa)
	var focinho := _tubo(_cabeca, Vector3(0, -0.03, 0.22), 0.07, 0.07, 0.06, rosa.darkened(0.1))
	focinho.rotation.x = PI * 0.5
	for lado in [-1.0, 1.0]:
		_bola(_cabeca, Vector3(lado * 0.025, -0.03, 0.255), 0.014, Color("#8a4a4a"))
		var orelha := _bola(_cabeca, Vector3(lado * 0.11, 0.15, 0.02), 0.06, rosa.darkened(0.05), Vector3(1.0, 0.4, 1.2))
		orelha.rotation = Vector3(0.5, 0, lado * 0.4)
	_olhinhos(_cabeca, Vector3(0, 0.06, 0.15), 0.07, 0.02)
	for p in [Vector3(0.13, 0.26, 0.22), Vector3(-0.13, 0.26, 0.22), Vector3(0.13, 0.26, -0.22), Vector3(-0.13, 0.26, -0.22)]:
		_perna(p, 0.26, 0.045, rosa, rosa.darkened(0.3))


func _montar_cachorro() -> void:
	var pelo: Color = [Color("#c08850"), Color("#e8d8b8"), Color("#5a4030"), Color("#d8a050")][randi() % 4]
	_bola(_corpo, Vector3(0, 0.4, 0), 0.17, pelo, Vector3(0.85, 0.85, 1.6))
	_bola(_corpo, Vector3(0, 0.38, 0.12), 0.1, pelo.lightened(0.3), Vector3(0.8, 0.9, 1.0))   # peito
	_rabo = _pivo(_corpo, Vector3(0, 0.48, -0.25))
	var r := _tubo(_rabo, Vector3(0, 0.08, -0.06), 0.025, 0.035, 0.2, pelo)
	r.rotation.x = -0.7
	_cabeca = _pivo(_corpo, Vector3(0, 0.55, 0.26))
	_bola(_cabeca, Vector3(0, 0.02, 0.03), 0.12, pelo)
	_bola(_cabeca, Vector3(0, -0.03, 0.14), 0.07, pelo.lightened(0.25), Vector3(0.9, 0.8, 1.2))
	_bola(_cabeca, Vector3(0, 0.0, 0.22), 0.025, Color("#1a1a1a"))                           # nariz
	for lado in [-1.0, 1.0]:
		var orelha := _bola(_cabeca, Vector3(lado * 0.09, 0.07, -0.01), 0.05, pelo.darkened(0.25), Vector3(0.6, 1.4, 0.6))
		orelha.rotation.z = lado * 0.6
	_olhinhos(_cabeca, Vector3(0, 0.05, 0.11), 0.05, 0.02)
	for p in [Vector3(0.07, 0.3, 0.14), Vector3(-0.07, 0.3, 0.14), Vector3(0.07, 0.3, -0.14), Vector3(-0.07, 0.3, -0.14)]:
		_perna(p, 0.3, 0.03, pelo, pelo.darkened(0.2))


func _montar_gato() -> void:
	var pelo: Color = [Color("#e89040"), Color("#3a3a40"), Color("#f0ece4"), Color("#8a8a90")][randi() % 4]
	_bola(_corpo, Vector3(0, 0.22, 0), 0.1, pelo, Vector3(0.85, 0.85, 1.7))
	_rabo = _pivo(_corpo, Vector3(0, 0.26, -0.15))
	var r := _tubo(_rabo, Vector3(0, 0.13, -0.03), 0.015, 0.02, 0.28, pelo)
	r.rotation.x = -0.25
	_cabeca = _pivo(_corpo, Vector3(0, 0.32, 0.15))
	_bola(_cabeca, Vector3(0, 0.0, 0.02), 0.08, pelo, Vector3(1.1, 0.95, 1.0))
	for lado in [-1.0, 1.0]:
		var orelha := _tubo(_cabeca, Vector3(lado * 0.045, 0.08, 0.01), 0.028, 0.0, 0.06, pelo)
		orelha.rotation.z = -lado * 0.25
	_bola(_cabeca, Vector3(0, -0.02, 0.09), 0.012, Color("#e88a9a"))
	_olhinhos(_cabeca, Vector3(0, 0.02, 0.07), 0.035, 0.016)
	for p in [Vector3(0.045, 0.17, 0.08), Vector3(-0.045, 0.17, 0.08), Vector3(0.045, 0.17, -0.08), Vector3(-0.045, 0.17, -0.08)]:
		_perna(p, 0.17, 0.018, pelo, pelo)
