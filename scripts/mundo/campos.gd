class_name Campos
extends RefCounted
## Os Campos: a fazenda a oeste da Vila Baixa (x de -73 a -33, chão no nível 0).
## Trigo, milho, horta, abóboras, moinho, celeiro, pasto, galinheiro e chiqueiro.
## Os bichos e os trabalhadores vêm de dados/mapa.json ("animais" e "npcs").
##
## Para mudar o lugar de alguma coisa, mexa nas constantes abaixo.
## Para criar uma construção nova, copie uma função (o _espantalho é a mais simples).

const ESTRADA_Z := 33.5                        # a estrada de terra que vem da vila
const MOINHO := Vector3(-37.5, 0, 20.5)
const TRIGO := Rect2(-60, 16.5, 18, 12.5)       # x, z, largura, fundo
const MILHO := Rect2(-41, 24.2, 5.5, 6.0)
const REPOLHO := Rect2(-50, 37.6, 7.0, 8.0)
const ABOBORA := Rect2(-57.5, 37.6, 6.0, 8.0)
const PASTO := Rect2(-72.3, 15.6, 10.3, 15.0)
const GALINHEIRO := Rect2(-64.4, 37.2, 5.0, 8.6)
const CHIQUEIRO := Rect2(-72.3, 43.3, 5.6, 4.6)
const CELEIRO := Vector3(-69.6, 0, 38.9)
const CASA_DA_FAZENDA := Vector3(-37.8, 0, 42.6)

static var m: Maquete


static func construir(maquete: Maquete) -> void:
	m = maquete
	_estrada()
	_trigo()
	_milho()
	_horta()
	_moinho(MOINHO)
	_celeiro(CELEIRO)
	_pasto()
	_galinheiro()
	_chiqueiro()
	_espantalho(Vector3(-51, 0, 22.6))
	_espantalho(Vector3(-46.5, 0, 41.5))
	for p in [Vector3(-44.5, 0, 30.6), Vector3(-46.6, 0, 30.9), Vector3(-61.2, 0, 34.9)]:
		_fardo(p, m._rng.randf() * PI)
	_monte_de_feno(Vector3(-65.2, 0, 34.9))
	m._carroca_de_feno(Vector3(-34.5, 0, 29.6), 90.0)
	m.casa(CASA_DA_FAZENDA, Vector3(4.6, 4.8, 4.2), Color("#e8d8b8"), Color("#8a5a3a"), 180.0)
	_lenha(Vector3(-41.6, 0, 40.4))
	for p in [Vector3(-46, 0, 47.2), Vector3(-52, 0, 47.4), Vector3(-58, 0, 47.1)]:
		_arvore_frutifera(p)
	for p in [Vector3(-71.5, 0, 33.8), Vector3(-36, 0, 47), Vector3(-55, 0, 14.9)]:
		m.arvore(p, "redonda")


static func _estrada() -> void:
	m._registrar = false
	m.caixa(m, Vector3(-50, 0.012, ESTRADA_Z), Vector3(46, 0.04, 3.0), Maquete.COR_TERRA, false, Vector3.ZERO, Materiais.TERRA)
	# trilhas que saem da estrada
	m.caixa(m, Vector3(-37.8, 0.012, 37.9), Vector3(1.6, 0.04, 5.6), Maquete.COR_TERRA, false, Vector3.ZERO, Materiais.TERRA)
	m.caixa(m, Vector3(-37.5, 0.012, 27.4), Vector3(1.6, 0.04, 9.0), Maquete.COR_TERRA, false, Vector3.ZERO, Materiais.TERRA)
	m._registrar = true
	m._marcar_retangulo(Rect2(-73, ESTRADA_Z - 1.6, 46, 3.2))
	m._marcar_retangulo(Rect2(-38.7, 35, 1.8, 5.8))
	m._marcar_retangulo(Rect2(-38.4, 22.8, 1.8, 9.4))


## Terra arada em listras (sulcos), por baixo das plantações.
static func _terra_arada(r: Rect2, cor: Color) -> void:
	m._registrar = false
	m.caixa(m, Vector3(r.get_center().x, 0.015, r.get_center().y), Vector3(r.size.x, 0.05, r.size.y), cor, false, Vector3.ZERO, Materiais.TERRA, 0.0, 0.8)
	var z := r.position.y + 0.3
	while z < r.end.y:
		m.caixa(m, Vector3(r.get_center().x, 0.06, z), Vector3(r.size.x - 0.2, 0.08, 0.22), cor.darkened(0.12), false, Vector3.ZERO, Materiais.TERRA, 0.0, 0.8)
		z += 0.9
	m._registrar = true


static func _trigo() -> void:
	_terra_arada(TRIGO, Color("#a8844a"))
	var mat := m.mat_capim(Color("#9a7a2a"), Color("#f8dc78"), Color("#e8c050"))
	var tufo := m.malha_tufo()
	var mmi := m.plantacao(TRIGO.grow(-0.2), tufo, mat, 0.3, 0.42, Vector3(1.2, 2.7, 1.2), 0.0, 0.12)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# espigas: uma segunda camada mais alta e mais clara, só aqui e ali
	var espigas := m.plantacao(TRIGO.grow(-0.6), tufo, m.mat_capim(Color("#c8a040"), Color("#fff0a8"), Color("#f0d070")), 0.7, 0.8, Vector3(0.6, 3.4, 0.6), 0.0, 0.3)
	espigas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Pés de milho: talo + folhas (verde) e espigas (amarelo), nas mesmas posições.
static func _milho() -> void:
	_terra_arada(MILHO, Color("#9a7a48"))
	var talo := CylinderMesh.new()
	talo.top_radius = 0.02
	talo.bottom_radius = 0.035
	talo.height = 1.9
	talo.radial_segments = 6
	var folha := PrismMesh.new()
	folha.size = Vector3(0.5, 0.9, 0.04)
	var espiga := CapsuleMesh.new()
	espiga.radius = 0.045
	espiga.height = 0.26
	espiga.radial_segments = 8
	espiga.rings = 2
	var verde := Materiais.cor(Color("#5a9a3a"), Materiais.LISO)
	var lista: Array[Transform3D] = []
	var z := MILHO.position.y + 0.35
	while z < MILHO.end.y:
		var x := MILHO.position.x + 0.3
		while x < MILHO.end.x:
			var b := Basis(Vector3.UP, m._rng.randf() * TAU).scaled(Vector3.ONE * m._rng.randf_range(0.85, 1.15))
			lista.append(Transform3D(b, Vector3(x + m._rng.randf_range(-0.08, 0.08), 0, z)))
			x += 0.55
		z += 0.9
	_multi(lista, talo, verde, Vector3(0, 0.95, 0), Basis.IDENTITY)
	_multi(lista, folha, verde, Vector3(0.18, 1.0, 0), Basis(Vector3.BACK, -0.7))
	_multi(lista, folha, Materiais.cor(Color("#6aaa44")), Vector3(-0.16, 1.35, 0.05), Basis(Vector3.BACK, 0.8))
	_multi(lista, espiga, Materiais.cor(Color("#f0c840")), Vector3(0.07, 1.25, 0.04), Basis(Vector3.BACK, -0.35))
	m._marcar_retangulo(MILHO)


## Várias cópias de uma malha, com um deslocamento/giro igual em todas.
static func _multi(lista: Array[Transform3D], malha: Mesh, mat: Material, desloca: Vector3, giro: Basis) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = lista.size()
	for i in lista.size():
		var t := lista[i]
		mm.set_instance_transform(i, Transform3D(t.basis * giro, t.origin + t.basis * desloca))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	m.add_child(mmi)


static func _horta() -> void:
	# repolhos: folhas de fora escuras e o "miolo" claro
	_terra_arada(REPOLHO, Color("#8a6a40"))
	var fora := SphereMesh.new()
	fora.radius = 0.24
	fora.height = 0.26
	fora.radial_segments = 10
	fora.rings = 5
	var miolo := SphereMesh.new()
	miolo.radius = 0.14
	miolo.height = 0.24
	miolo.radial_segments = 10
	miolo.rings = 5
	var lista := _grade(REPOLHO, 0.6, 0.9)
	_multi(lista, fora, Materiais.cor(Color("#3f8a4a")), Vector3(0, 0.1, 0), Basis.IDENTITY)
	_multi(lista, miolo, Materiais.cor(Color("#a8d878")), Vector3(0, 0.18, 0), Basis.IDENTITY)
	m._marcar_retangulo(REPOLHO)
	# abóboras: gordinhas, com cabinho, entre folhas largas
	_terra_arada(ABOBORA, Color("#8a6a40"))
	var ab := SphereMesh.new()
	ab.radius = 0.26
	ab.height = 0.34
	ab.radial_segments = 12
	ab.rings = 6
	var cabo := CylinderMesh.new()
	cabo.top_radius = 0.02
	cabo.bottom_radius = 0.035
	cabo.height = 0.12
	var folha := SphereMesh.new()
	folha.radius = 0.25
	folha.height = 0.08
	var lista2 := _grade(ABOBORA, 1.1, 1.3)
	_multi(lista2, ab, Materiais.cor(Color("#f08a2a")), Vector3(0, 0.16, 0), Basis.IDENTITY)
	_multi(lista2, cabo, Materiais.cor(Color("#5a7a2a")), Vector3(0, 0.36, 0), Basis.IDENTITY)
	_multi(lista2, folha, Materiais.cor(Color("#4a8a3a")), Vector3(0.35, 0.05, 0.2), Basis.IDENTITY)
	m._marcar_retangulo(ABOBORA)


static func _grade(r: Rect2, espaco: float, fileira: float) -> Array[Transform3D]:
	var lista: Array[Transform3D] = []
	var z := r.position.y + fileira * 0.5
	while z < r.end.y:
		var x := r.position.x + espaco * 0.5
		while x < r.end.x:
			var b := Basis(Vector3.UP, m._rng.randf() * TAU).scaled(Vector3.ONE * m._rng.randf_range(0.8, 1.15))
			lista.append(Transform3D(b, Vector3(x + m._rng.randf_range(-0.06, 0.06), 0, z)))
			x += espaco
		z += fileira
	return lista


## Moinho de vento: torre caiada, telhado cônico e as pás girando devagar.
static func _moinho(pos: Vector3) -> void:
	m.cilindro(m, pos + Vector3(0, 0.3, 0), 2.6, 2.6, 0.6, Maquete.COR_PEDRA_ESCURA, true, 18, Materiais.PEDRA, 0.06, 0.6)
	m.cilindro(m, pos + Vector3(0, 3.3, 0), 2.3, 1.7, 5.6, Color("#f2ead8"), true, 18, Materiais.REBOCO, 0.1)
	m.cone(m, pos + Vector3(0, 7.0, 0), 2.1, 2.2, Color("#9a4a34"), Materiais.TELHA)
	# porta e janelinhas viradas para a estrada (+z)
	m.caixa(m, pos + Vector3(0, 1.1, 2.25), Vector3(1.0, 1.9, 0.12), Maquete.COR_MADEIRA_ESCURA, false, Vector3(0.08, 0, 0), Materiais.MADEIRA, 0.05)
	m.placa(m, pos + Vector3(0.0, 3.8, 2.0), Vector2(0.55, 0.7), m.mat_janela, Vector3(0.1, 0, 0))
	m.placa(m, pos + Vector3(1.6, 2.6, 1.3), Vector2(0.5, 0.6), m.mat_janela, Vector3(0, 0.9, 0))
	# eixo + pás de lona
	var cubo := Node3D.new()
	cubo.position = pos + Vector3(0, 5.9, 2.05)
	m.add_child(cubo)
	var eixo := m.cilindro(cubo, Vector3.ZERO, 0.28, 0.28, 0.4, Maquete.COR_MADEIRA_ESCURA, false, 12)
	eixo.rotation.x = PI * 0.5
	for i in 4:
		var braco := Node3D.new()
		braco.rotation.z = TAU * i / 4.0 + 0.3
		cubo.add_child(braco)
		m.caixa(braco, Vector3(0, 2.2, 0.18), Vector3(0.12, 4.3, 0.08), Maquete.COR_MADEIRA, false, Vector3.ZERO, Materiais.MADEIRA)
		m.caixa(braco, Vector3(0.36, 2.5, 0.2), Vector3(0.62, 3.4, 0.03), Color("#f4ecd8"), false, Vector3.ZERO, Materiais.TECIDO)
		for k in 4:
			m.caixa(braco, Vector3(0.36, 1.1 + k * 0.95, 0.23), Vector3(0.7, 0.05, 0.04), Maquete.COR_MADEIRA, false)
	var gira := cubo.create_tween().set_loops()
	gira.tween_property(cubo, "rotation:z", -TAU, 14.0).from(0.0)
	# sacos de farinha na porta
	for i in 3:
		var s := m.esfera(m, pos + Vector3(-1.4 + i * 0.5, 0.28, 2.6), 0.3, Color("#ece2cc"), 1.2)
		s.scale = Vector3(0.9, 1.0, 0.8)


## Celeiro vermelho de portas grandes (a porta olha para o leste).
static func _celeiro(pos: Vector3) -> void:
	var g := m.grupo(pos, 90.0)
	var vermelho := Color("#b0483a")
	m.caixa(g, Vector3(0, 0.15, 0), Vector3(5.9, 0.3, 6.2), Maquete.COR_PEDRA_ESCURA, true, Vector3.ZERO, Materiais.PEDRA, Maquete.TORTO, 0.5)
	m.caixa(g, Vector3(0, 1.85, 0), Vector3(5.6, 3.4, 6.0), vermelho, true, Vector3.ZERO, Materiais.MADEIRA, Maquete.TORTO)
	m.prisma(g, Vector3(0, 4.55, 0), Vector3(5.6, 2.0, 6.0), vermelho, Vector3.ZERO, Materiais.MADEIRA, Maquete.TORTO)
	for s in [-1.0, 1.0]:
		var telha := m.caixa(g, Vector3(s * 1.55, 4.65, 0), Vector3(3.6, 0.14, 6.5), Color("#5a4038"), false, Vector3(0, 0, -s * 0.62), Materiais.TELHA, Maquete.TORTO)
		telha.position.y = 4.6
	# portas: duas folhas com o "X" branco, e a janela do palheiro em cima
	for s in [-1.0, 1.0]:
		m.caixa(g, Vector3(s * 0.75, 1.35, 3.04), Vector3(1.45, 2.5, 0.08), vermelho.darkened(0.15), false, Vector3.ZERO, Materiais.MADEIRA, Maquete.TORTO)
		for d in [-1.0, 1.0]:
			m.caixa(g, Vector3(s * 0.75, 1.35, 3.1), Vector3(0.1, 2.7, 0.04), Color("#f4ecdc"), false, Vector3(0, 0, d * 0.5))
	m.caixa(g, Vector3(0, 2.68, 3.08), Vector3(3.2, 0.12, 0.06), Color("#f4ecdc"), false)
	m.caixa(g, Vector3(0, 4.0, 3.04), Vector3(1.1, 1.0, 0.06), Color("#2a1a16"), false)
	var feno := Materiais.folhagem(Color("#b8862a"), Color("#f4d870"), 0.25)
	m._copa_em(g, Vector3(0, 3.75, 3.0), 0.45, 0.6, feno)
	m.caixa(g, Vector3(0, 4.62, 3.25), Vector3(0.12, 0.12, 0.6), Maquete.COR_MADEIRA_ESCURA, false)   # viga da roldana
	m._marcar_retangulo(Rect2(pos.x - 3.4, pos.z - 3.2, 6.8, 6.4))


static func _pasto() -> void:
	var r := PASTO
	m.cerca([Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0, r.position.y),
			Vector3(r.end.x, 0, r.end.y), Vector3(r.position.x, 0, r.end.y)], true)
	# cocho de água e uma árvore de sombra
	var c := Vector3(r.end.x - 1.6, 0, r.end.y - 1.5)
	m.caixa(m, c + Vector3(0, 0.25, 0), Vector3(1.9, 0.5, 0.7), Maquete.COR_MADEIRA, true, Vector3(0, 0.2, 0), Materiais.MADEIRA, 0.05)
	m.caixa(m, c + Vector3(0, 0.46, 0), Vector3(1.7, 0.04, 0.5), Color("#6a9ad0"), false, Vector3(0, 0.2, 0))
	m.arvore(Vector3(r.position.x + 2.0, 0, r.position.y + 2.2), "redonda")


static func _galinheiro() -> void:
	var r := GALINHEIRO
	# a porteira fica do lado da estrada (trecho 0, no norte)
	m.cerca([Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0, r.position.y),
			Vector3(r.end.x, 0, r.end.y), Vector3(r.position.x, 0, r.end.y)], true, -1, Color("#b08a5a"))
	var casinha := Vector3(r.position.x + 1.3, 0, r.position.y + 1.4)
	for x in [-0.65, 0.65]:
		for z in [-0.5, 0.5]:
			m.caixa(m, casinha + Vector3(x, 0.4, z), Vector3(0.1, 0.8, 0.1), Maquete.COR_MADEIRA_ESCURA, false)
	m.caixa(m, casinha + Vector3(0, 1.2, 0), Vector3(1.5, 0.8, 1.2), Color("#d8b070"), true, Vector3.ZERO, Materiais.MADEIRA, 0.06)
	m.prisma(m, casinha + Vector3(0, 1.85, 0), Vector3(1.8, 0.5, 1.5), Color("#9a4a34"), Vector3.ZERO, Materiais.TELHA, 0.06)
	var rampa := m.caixa(m, casinha + Vector3(0.95, 0.45, 0.2), Vector3(0.35, 0.04, 1.1), Maquete.COR_MADEIRA, false, Vector3(0, 0, 0), Materiais.MADEIRA)
	rampa.rotation = Vector3(0, PI * 0.5, 0.6)
	m.caixa(m, casinha + Vector3(0.76, 1.15, 0), Vector3(0.04, 0.32, 0.26), Color("#2a1a16"), false)
	# comedouro de milho
	m.caixa(m, Vector3(r.end.x - 1.2, 0.12, r.end.y - 1.4), Vector3(1.0, 0.18, 0.35), Maquete.COR_MADEIRA, false, Vector3.ZERO, Materiais.MADEIRA)
	m._marcar_retangulo(r)


static func _chiqueiro() -> void:
	var r := CHIQUEIRO
	m.cerca([Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0, r.position.y),
			Vector3(r.end.x, 0, r.end.y), Vector3(r.position.x, 0, r.end.y)], true, -1, Color("#7a5a3a"))
	m._registrar = false
	m.caixa(m, Vector3(r.get_center().x, 0.015, r.get_center().y), Vector3(r.size.x, 0.04, r.size.y), Color("#7a5a3a"), false, Vector3.ZERO, Materiais.TERRA)
	m.cilindro(m, Vector3(r.get_center().x + 0.8, 0.03, r.get_center().y + 0.5), 1.3, 1.3, 0.04, Color("#4a3424"), false, 18)  # lama
	m._registrar = true
	m.caixa(m, Vector3(r.position.x + 1.0, 0.18, r.position.y + 0.6), Vector3(1.4, 0.3, 0.45), Maquete.COR_MADEIRA_ESCURA, false, Vector3.ZERO, Materiais.MADEIRA)
	m._marcar_retangulo(r)


static func _espantalho(pos: Vector3) -> void:
	m.caixa(m, pos + Vector3(0, 1.0, 0), Vector3(0.1, 2.0, 0.1), Maquete.COR_MADEIRA, true, Vector3.ZERO, Materiais.MADEIRA)
	m.caixa(m, pos + Vector3(0, 1.45, 0), Vector3(1.5, 0.08, 0.08), Maquete.COR_MADEIRA, false, Vector3(0, 0, 0.06), Materiais.MADEIRA)
	m.caixa(m, pos + Vector3(0, 1.25, 0), Vector3(0.55, 0.65, 0.3), Color("#5a7aa8"), false, Vector3(0, 0, 0.05), Materiais.TECIDO, 0.05)
	m.caixa(m, pos + Vector3(0.1, 1.2, 0.16), Vector3(0.15, 0.15, 0.02), Color("#c8483a"), false, Vector3(0, 0, 0.3), Materiais.TECIDO)
	var cabeca := m.esfera(m, pos + Vector3(0, 1.85, 0), 0.2, Color("#d8b880"))
	cabeca.rotation.z = 0.15
	for lado in [-1.0, 1.0]:
		m.esfera(m, pos + Vector3(lado * 0.07, 1.9, 0.18), 0.03, Color("#2a1a16"))
		var palha := m.cone(m, pos + Vector3(lado * 0.8, 1.42, 0), 0.08, 0.25, Color("#f0d070"))
		palha.rotation.z = lado * PI * 0.5
	m.cilindro(m, pos + Vector3(0, 2.02, 0), 0.38, 0.38, 0.03, Color("#ecc870"), false)
	m.cilindro(m, pos + Vector3(0, 2.1, 0), 0.17, 0.15, 0.16, Color("#ecc870"), false)


## Fardo de feno enrolado (deitado).
static func _fardo(pos: Vector3, giro: float) -> void:
	var f := m.cilindro(m, pos + Vector3(0, 0.55, 0), 0.55, 0.55, 1.0, Color("#e0b850"), true, 16, Materiais.TECIDO, 0.04, 0.6)
	f.rotation = Vector3(0, giro, PI * 0.5)
	for lado in [-0.5, 0.5]:
		m.cilindro(f, Vector3(0, lado * 1.01, 0), 0.4, 0.4, 0.02, Color("#c89a38"), false, 16)   # a espiral na ponta


static func _monte_de_feno(pos: Vector3) -> void:
	var feno := Materiais.folhagem(Color("#b8862a"), Color("#f4d870"), 0.25)
	m._copa(pos + Vector3(0, 0.7, 0), 1.3, 0.8, feno)
	m._copa(pos + Vector3(0.3, 1.4, 0.2), 0.8, 0.9, feno)
	var forcado := m.caixa(m, pos + Vector3(1.0, 1.0, 0.6), Vector3(0.05, 1.8, 0.05), Maquete.COR_MADEIRA, false)
	forcado.rotation.z = -0.4
	m.parede_invisivel(pos + Vector3(0, 0.8, 0), Vector3(2.0, 1.6, 2.0))
	m._marcar_retangulo(Rect2(pos.x - 1.4, pos.z - 1.4, 2.8, 2.8))


static func _lenha(pos: Vector3) -> void:
	for camada in 3:
		for i in 4 - camada:
			var tora := m.cilindro(m, pos + Vector3(-0.45 + i * 0.3 + camada * 0.15, 0.14 + camada * 0.25, 0), 0.13, 0.13, 1.2, Color("#8a5a34"), false, 10, Materiais.MADEIRA)
			tora.rotation.x = PI * 0.5
	m.cilindro(m, pos + Vector3(1.3, 0.25, 0.3), 0.3, 0.32, 0.5, Color("#8a5a34"), true, 12, Materiais.MADEIRA)   # toco de rachar
	var machado := m.caixa(m, pos + Vector3(1.3, 0.75, 0.3), Vector3(0.04, 0.6, 0.04), Maquete.COR_MADEIRA, false)
	machado.rotation.z = 0.3
	m.caixa(m, pos + Vector3(1.38, 0.52, 0.3), Vector3(0.18, 0.12, 0.03), Color("#7a7a84"), false, Vector3(0, 0, 0.3))


static func _arvore_frutifera(pos: Vector3) -> void:
	m.arvore(pos, "redonda")
	for i in 9:
		var a := i * 2.3
		m.esfera(m, pos + Vector3(cos(a) * 1.5, 2.6 + sin(i * 1.7) * 0.6, sin(a) * 1.4), 0.1, Color("#e0303a"))
