class_name Brincadeira
extends Node3D
## Um grupo de crianças brincando. Vem do "brincadeiras" em dados/mapa.json:
##
##   {"tipo": "pega_pega", "centro": [-40, 0, 27.5], "raio": 4.0,
##    "criancas": [ {"id": "duda", "nome": "Duda", "tipo": "menina_b"}, ... ]}
##
## Tipos:
##   pega_pega  um pega, os outros fogem; quem é pego vira o pegador
##   ciranda    de mãos dadas, girando; de vez em quando todo mundo senta no chão
##   bola       chutam a bola de um para o outro ("cachorro": true põe um vira-lata atrás)
##
## Se o Zaion chega bem perto, a criança mais próxima para de brincar e olha
## para ele: aí dá para conversar. Nas cutscenes tensas, todas param (parar()).

const VEL_PEGADOR := 4.7
const VEL_FUGINDO := 4.1
const VEL_PASSEIO := 1.8
const DISTANCIA_PEGOU := 0.7
const DISTANCIA_CONVERSA := 2.2

var tipo := "pega_pega"
var centro := Vector3.ZERO
var raio := 4.0
var criancas: Array[Npc] = []
var com_cachorro := false

var _pegador := 0
var _congelado := 0.0               # o pego fica um instante parado antes de correr atrás
var _destinos: Array[Vector3] = []
var _troca_destino: Array[float] = []
var _angulo := 0.0
var _giro := 1.2
var _t := 0.0
var _sentados := 0.0                 # ciranda: tempo que falta sentados no chão
var _proxima_sentada := 12.0
var _bola: Node3D
var _vel_bola := Vector3.ZERO
var _dono_da_bola := 0
var _parado := false
var _olhar_parado := Vector3.ZERO


func _ready() -> void:
	add_to_group("brincadeiras")
	_t = randf() * 5.0
	for c in criancas:
		_destinos.append(_ponto_aleatorio())
		_troca_destino.append(randf_range(0.5, 2.5))
		c.vel_conduzida = Vector3.ZERO
	if tipo == "bola":
		_criar_bola()
	elif tipo == "ciranda":
		for c in criancas:
			c.figura.gesto = "maos_dadas"
	_pegador = randi() % maxi(criancas.size(), 1)


## Para tudo e olha para um ponto (o rei chegando, por exemplo).
func parar(olhar: Vector3) -> void:
	_parado = true
	_olhar_parado = olhar
	for c in criancas:
		c.vel_conduzida = Vector3.ZERO
		c.olhar_cena = olhar
		c.figura.gesto = ""
		c.figura.olhos_felizes = false
		c.figura.sentado = false


func retomar() -> void:
	_parado = false
	for c in criancas:
		c.olhar_cena = null
		if tipo == "ciranda":
			c.figura.gesto = "maos_dadas"


func _physics_process(delta: float) -> void:
	if _parado or criancas.is_empty():
		return
	_t += delta
	match tipo:
		"pega_pega": _pega_pega(delta)
		"ciranda": _ciranda(delta)
		"bola": _jogar_bola(delta)
	# quem está pertinho do Zaion para e olha para ele (para dar para conversar)
	var j := Jogo.jogador
	for c in criancas:
		if j and c.global_position.distance_to(j.global_position) < DISTANCIA_CONVERSA:
			c.vel_conduzida = Vector3.ZERO
			if tipo != "ciranda" or _sentados <= 0.0:
				c.olhar_cena = j.global_position
		elif c.olhar_cena != null and tipo == "pega_pega":
			c.olhar_cena = null


# ------------------------------------------------------------------ pega-pega

func _pega_pega(delta: float) -> void:
	_congelado -= delta
	var pegador := criancas[_pegador]
	for i in criancas.size():
		var c := criancas[i]
		var v := Vector3.ZERO
		if i == _pegador:
			if _congelado > 0.0:
				v = Vector3.ZERO           # contando até três...
			else:
				var alvo := _mais_perto_de(c)
				if alvo:
					var d := alvo.global_position - c.global_position
					d.y = 0.0
					v = d.normalized() * VEL_PEGADOR
					if d.length() < DISTANCIA_PEGOU:
						_pegou(i, criancas.find(alvo))
						return
		else:
			var fuga := c.global_position - pegador.global_position
			fuga.y = 0.0
			if fuga.length() < 3.5 and _congelado <= 0.0:
				# foge de lado (nunca em linha reta: fica mais engraçado e mais difícil)
				var lado := fuga.cross(Vector3.UP).normalized() * (1.0 if i % 2 == 0 else -1.0)
				v = (fuga.normalized() + lado * 0.6).normalized() * VEL_FUGINDO
			else:
				v = _passear(i, delta)
		c.vel_conduzida = _dentro_do_circulo(c, v)


func _pegou(quem_pegou: int, pego: int) -> void:
	if pego < 0:
		return
	_pegador = pego
	_congelado = 1.3
	criancas[pego].figura.gesto = "cocar_cabeca"
	criancas[quem_pegou].figura.gesto = "comemorar"
	criancas[quem_pegou].figura.pular()
	for c in criancas:
		if c != criancas[pego]:
			c.figura.olhos_felizes = true
	get_tree().create_timer(1.4).timeout.connect(func():
		for c in criancas:
			if is_instance_valid(c):
				c.figura.olhos_felizes = false)


func _mais_perto_de(c: Npc) -> Npc:
	var melhor: Npc = null
	var dist := INF
	for o in criancas:
		if o == c:
			continue
		var d := o.global_position.distance_to(c.global_position)
		if d < dist:
			dist = d
			melhor = o
	return melhor


# ------------------------------------------------------------------ ciranda

func _ciranda(delta: float) -> void:
	_proxima_sentada -= delta
	if _sentados > 0.0:
		_sentados -= delta
		if _sentados <= 0.0:
			for c in criancas:
				c.figura.sentado = false
				c.figura.olhos_felizes = false
				c.figura.gesto = "maos_dadas"
		for c in criancas:
			c.vel_conduzida = Vector3.ZERO
		return
	if _proxima_sentada <= 0.0:
		# "...e todo mundo senta!"
		_proxima_sentada = randf_range(14.0, 22.0)
		_sentados = 3.5
		for c in criancas:
			c.figura.altura_assento = 0.12
			c.figura.sentado = true
			c.figura.olhos_felizes = true
			c.figura.gesto = ""
		return
	# a roda acelera e desacelera, e às vezes troca de sentido
	_giro = lerpf(_giro, 1.1 * signf(sin(_t * 0.09)) + 0.25 * sin(_t * 0.7), 1.0 - exp(-delta * 0.8))
	_angulo += _giro * delta / maxf(raio, 0.5)
	var n := criancas.size()
	for i in n:
		var c := criancas[i]
		var a := _angulo + TAU * i / n
		var lugar := centro + Vector3(cos(a), 0, sin(a)) * raio
		var falta := lugar - c.global_position
		falta.y = 0.0
		c.vel_conduzida = falta * 4.0 if falta.length() * 4.0 < 3.5 else falta.normalized() * 3.5
		c.olhar_cena = centro           # de frente para a roda


# ------------------------------------------------------------------ bola

func _criar_bola() -> void:
	_bola = Node3D.new()
	add_child(_bola)
	var m := SphereMesh.new()
	m.radius = 0.11
	m.height = 0.22
	m.radial_segments = 14
	m.rings = 7
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Figura._mat(Color("#d84a3a"))
	_bola.add_child(mi)
	var faixa := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.1
	tm.outer_radius = 0.115
	faixa.mesh = tm
	faixa.material_override = Figura._mat(Color("#f8f0e0"), false)
	_bola.add_child(faixa)
	_bola.global_position = centro + Vector3(0, 0.11, 0)
	if com_cachorro:
		var cao := Animal.new()
		cao.tipo = "cachorro"
		cao.centro = centro
		cao.raio = raio
		cao.seguir = _bola
		get_parent().add_child.call_deferred(cao)
		cao.position = centro + Vector3(1, 0, 1)


func _jogar_bola(delta: float) -> void:
	# a bola rola, perde força no chão e quica na borda do "campinho"
	_vel_bola.y -= 18.0 * delta
	var p := _bola.global_position + _vel_bola * delta
	var chao := centro.y + 0.11
	if p.y < chao:
		p.y = chao
		_vel_bola.y = absf(_vel_bola.y) * 0.4 if absf(_vel_bola.y) > 1.0 else 0.0
		_vel_bola.x *= exp(-delta * 1.4)
		_vel_bola.z *= exp(-delta * 1.4)
	var fora := Vector3(p.x - centro.x, 0, p.z - centro.z)
	if fora.length() > raio + 1.0:
		p = centro + fora.normalized() * (raio + 1.0) + Vector3(0, p.y - centro.y, 0)
		var n := -fora.normalized()
		_vel_bola = _vel_bola - 2.0 * _vel_bola.dot(n) * n * Vector3(1, 0, 1)
		_vel_bola *= 0.6
	_bola.global_position = p
	_bola.rotate(Vector3(_vel_bola.z, 0, -_vel_bola.x).normalized() if Vector2(_vel_bola.x, _vel_bola.z).length() > 0.05 else Vector3.UP,
			Vector2(_vel_bola.x, _vel_bola.z).length() * delta / 0.11 if Vector2(_vel_bola.x, _vel_bola.z).length() > 0.05 else 0.0)
	var n_c := criancas.size()
	for i in n_c:
		var c := criancas[i]
		var v := Vector3.ZERO
		if i == _dono_da_bola:
			# corre até a bola e chuta para outra criança
			var d := _bola.global_position - c.global_position
			d.y = 0.0
			v = d.normalized() * (VEL_FUGINDO if d.length() > 1.5 else 2.2)
			if d.length() < 0.45:
				var outro := (i + 1 + randi() % maxi(n_c - 1, 1)) % n_c
				var para := criancas[outro].global_position - _bola.global_position
				para.y = 0.0
				_vel_bola = para.normalized() * clampf(para.length() * 1.3, 3.0, 7.5) + Vector3(0, randf_range(0.0, 3.0), 0)
				c.figura.pular()
				_dono_da_bola = outro
		else:
			# os outros esperam no seu canto, de olho na bola
			var casa := centro + Vector3(cos(TAU * i / n_c), 0, sin(TAU * i / n_c)) * raio * 0.75
			var falta := casa - c.global_position
			falta.y = 0.0
			v = falta.normalized() * minf(falta.length() * 2.0, VEL_PASSEIO) if falta.length() > 0.3 else Vector3.ZERO
			c.olhar_cena = _bola.global_position
		c.vel_conduzida = v
		if i == _dono_da_bola:
			c.olhar_cena = null


# ------------------------------------------------------------------ ajudantes

func _passear(i: int, delta: float) -> Vector3:
	_troca_destino[i] -= delta
	var c := criancas[i]
	var falta := _destinos[i] - c.global_position
	falta.y = 0.0
	if _troca_destino[i] <= 0.0 or falta.length() < 0.4:
		_destinos[i] = _ponto_aleatorio()
		_troca_destino[i] = randf_range(1.5, 3.5)
	return falta.normalized() * VEL_PASSEIO


func _ponto_aleatorio() -> Vector3:
	var a := randf() * TAU
	return centro + Vector3(cos(a), 0, sin(a)) * randf_range(0.3, 1.0) * raio


## Se a criança está saindo da roda, puxa de volta para dentro.
func _dentro_do_circulo(c: Npc, v: Vector3) -> Vector3:
	var fora := c.global_position - centro
	fora.y = 0.0
	if fora.length() > raio:
		var volta := -fora.normalized()
		v = (v.normalized() + volta * (fora.length() - raio + 0.5)).normalized() * v.length()
	return v
