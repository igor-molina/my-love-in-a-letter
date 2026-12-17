class_name Beco
extends RefCounted
## O Beco da Maré: o canto mais pobre da Vila Baixa, a leste (x de 33 a 55).
## Barracos de lona e tábua, uma sopa servida de graça, um oratório com vela
## acesa e muita gente que o rei finge que não existe.
## As pessoas e os bichos vêm de dados/mapa.json; aqui ficam só as construções.

const ESTRADA_Z := 27.5
const SOPA := Vector3(45.5, 0, 32.4)            # a panela grande da Irmã Clara
const CAMPINHO := Vector3(45.0, 0, 22.5)        # onde as crianças jogam bola

const LONAS := [Color("#a86a5a"), Color("#6a7a9a"), Color("#9a9a6a"), Color("#8a6a8a"), Color("#c8a070"), Color("#5a8a7a")]

static var m: Maquete


static func construir(maquete: Maquete) -> void:
	m = maquete
	_chao()
	# barracos do lado do mar (olhando para o sul) e do lado da praia (olhando para o norte)
	var i := 0
	for p in [[Vector3(36.6, 0, 16.7), 0.0], [Vector3(41.6, 0, 16.5), -6.0], [Vector3(50.6, 0, 16.9), 8.0],
			[Vector3(38.2, 0, 41.2), 180.0], [Vector3(44.6, 0, 45.3), 175.0], [Vector3(51.2, 0, 44.6), 200.0],
			[Vector3(53.2, 0, 34.6), -95.0]]:
		_puxadinho(p[0], p[1], LONAS[i % LONAS.size()])
		i += 1
	m._barraco(Vector3(36.2, 0, 34.8), 92.0)
	_panela_de_sopa(SOPA)
	_oratorio(Vector3(54.0, 0, 21.6), -90.0)
	m._fogueira(Vector3(48.8, 0, 39.4))
	m._varal(Vector3(40.4, 0, 36.6), Vector3(46.2, 0, 37.3))
	m._varal(Vector3(48.0, 0, 20.0), Vector3(53.2, 0, 19.4))
	for p in [Vector3(39.4, 0, 29.8), Vector3(52.6, 0, 30.6), Vector3(34.6, 0, 22.4), Vector3(47.8, 0, 46.8),
			Vector3(54.0, 0, 41.0), Vector3(40.0, 0, 45.6)]:
		m._caixote_ou_barril(p)
	m.arvore(Vector3(53.4, 0, 47.2), "redonda")


static func _chao() -> void:
	m._registrar = false
	m.caixa(m, Vector3(38.3, 0.012, ESTRADA_Z), Vector3(32.0, 0.04, 2.6), Color("#8a6a48"), false, Vector3.ZERO, Materiais.TERRA)
	# terra batida e poças de lama onde a grama já não cresce
	m.caixa(m, CAMPINHO + Vector3(0, 0.01, 0), Vector3(8.0, 0.03, 7.2), Color("#9a7a52"), false, Vector3.ZERO, Materiais.TERRA, 0.0, 0.7)
	m.caixa(m, SOPA + Vector3(-1.0, 0.01, 0.4), Vector3(9.0, 0.03, 5.0), Color("#9a7a52"), false, Vector3.ZERO, Materiais.TERRA, 0.0, 0.7)
	for p in [Vector3(40.5, 0.025, 26.2), Vector3(49.6, 0.025, 28.6), Vector3(43.2, 0.025, 40.2), Vector3(36.4, 0.025, 25.0)]:
		var poca := m.cilindro(m, p, 0.9, 0.9, 0.02, Color("#4a3a2c"), false, 16)
		poca.scale = Vector3(1.4, 1.0, 0.8)
	m._registrar = true
	m._marcar_retangulo(Rect2(22, ESTRADA_Z - 1.4, 32.5, 2.8))
	m._marcar_retangulo(Rect2(CAMPINHO.x - 4, CAMPINHO.z - 3.6, 8, 7.2))
	m._marcar_retangulo(Rect2(SOPA.x - 5.5, SOPA.z - 2.1, 9, 5))


## Barraco de pobre: parede de tábua atrás, lona fazendo de telhado e de parede,
## dois paus segurando a frente. Dentro, uma esteira de palha e uma panela.
static func _puxadinho(pos: Vector3, rot: float, lona: Color) -> void:
	var g := m.grupo(pos, rot)
	var tabua := Color("#8a6a48")
	m.caixa(g, Vector3(0, 1.0, -1.15), Vector3(3.0, 2.0, 0.12), tabua, true, Vector3.ZERO, Materiais.MADEIRA, Maquete.BEM_TORTO)
	m.caixa(g, Vector3(-1.45, 0.85, -0.2), Vector3(0.12, 1.7, 1.9), tabua.darkened(0.12), true, Vector3.ZERO, Materiais.MADEIRA, Maquete.BEM_TORTO)
	for x in [-1.4, 1.4]:
		m.caixa(g, Vector3(x, 0.75, 1.05), Vector3(0.1, 1.5, 0.1), Maquete.COR_MADEIRA_ESCURA, true, Vector3(0, 0, x * 0.03), Materiais.MADEIRA, 0.08)
	# a lona: telhado caindo para a frente e uma ponta pendurada do lado
	m.caixa(g, Vector3(0, 1.72, 0.0), Vector3(3.3, 0.04, 2.6), lona, false, Vector3(0.24, 0, 0), Materiais.TECIDO, Maquete.BEM_TORTO)
	m.caixa(g, Vector3(1.5, 1.1, 0.3), Vector3(0.03, 1.1, 1.4), lona.darkened(0.1), false, Vector3(0, 0, -0.05), Materiais.TECIDO, Maquete.BEM_TORTO)
	m.caixa(g, Vector3(0.2, 1.95, -0.4), Vector3(0.9, 0.05, 0.7), LONAS[(int(pos.x) + 2) % LONAS.size()], false, Vector3(0.24, 0.3, 0), Materiais.TECIDO, 0.1)   # remendo
	# dentro
	m.caixa(g, Vector3(0.3, 0.07, -0.5), Vector3(1.5, 0.14, 0.8), Color("#c8a860"), false, Vector3.ZERO, Materiais.TECIDO, 0.05)
	m.caixa(g, Vector3(0.3, 0.17, -0.75), Vector3(0.5, 0.12, 0.3), Color("#e8dcc0"), false, Vector3.ZERO, Materiais.TECIDO, 0.05)
	m.cilindro(g, Vector3(-0.9, 0.15, 0.4), 0.17, 0.2, 0.28, Color("#3a3434"), false, 12)
	m.caixa(g, Vector3(-0.95, 0.2, -0.6), Vector3(0.4, 0.4, 0.4), Color("#a07a4a"), false, Vector3(0, 0.3, 0), Materiais.MADEIRA, 0.05)


static func _panela_de_sopa(pos: Vector3) -> void:
	# pedras, fogo e o caldeirão
	for i in 6:
		var a := TAU * i / 6.0
		m.esfera(m, pos + Vector3(cos(a) * 0.65, 0.12, sin(a) * 0.65), 0.18, Maquete.COR_PEDRA_ESCURA, 0.7, m.mat_rocha)
	var fogo := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.35
	cm.height = 0.5
	fogo.mesh = cm
	fogo.material_override = m.mat_fogo
	fogo.position = pos + Vector3(0, 0.25, 0)
	m.add_child(fogo)
	m.cilindro(m, pos + Vector3(0, 0.72, 0), 0.5, 0.58, 0.62, Color("#2a2628"), true, 18)
	m.cilindro(m, pos + Vector3(0, 1.04, 0), 0.6, 0.6, 0.05, Color("#3a3436"), false, 18)
	m.cilindro(m, pos + Vector3(0, 1.0, 0), 0.52, 0.52, 0.02, Color("#d8944a"), false, 18)     # a sopa
	var luz := OmniLight3D.new()
	luz.light_color = Color("#ff8a3a")
	luz.omni_range = 6.0
	luz.position = pos + Vector3(0, 0.9, 0)
	m.add_child(luz)
	m.dia_noite.registrar_lampiao(luz, luz.position)
	# fumacinha de vapor subindo devagar
	for i in 3:
		var vapor := m.esfera(m, pos + Vector3(0.1 * i, 1.3 + i * 0.3, 0), 0.1, Color("#f4f0ec"))
		vapor.material_override = Materiais.transparente(Color(1, 1, 1, 0.16), true)
		var t := vapor.create_tween().set_loops()
		t.tween_interval(i * 1.1)
		t.tween_property(vapor, "position:y", pos.y + 2.2, 3.3).from(pos.y + 1.1)
		t.parallel().tween_property(vapor, "scale", Vector3.ONE * 2.2, 3.3).from(Vector3.ONE * 0.5)
	# mesa comprida com as tigelas e um banco
	var mesa := pos + Vector3(2.5, 0, -0.1)
	m.caixa(m, mesa + Vector3(0, 0.72, 0), Vector3(0.9, 0.08, 2.4), Maquete.COR_MADEIRA, true, Vector3.ZERO, Materiais.MADEIRA, 0.05)
	for z in [-1.0, 1.0]:
		m.caixa(m, mesa + Vector3(0, 0.35, z), Vector3(0.7, 0.7, 0.1), Maquete.COR_MADEIRA_ESCURA, false)
	for k in 5:
		var tigela := m.esfera(m, mesa + Vector3(m._rng.randf_range(-0.2, 0.2), 0.8, -0.9 + k * 0.45), 0.09, Color("#b07a4a"), 0.6)
		tigela.rotation.x = PI
	m.caixa(m, mesa + Vector3(1.0, 0.25, 0), Vector3(0.35, 0.08, 2.2), Maquete.COR_MADEIRA, false, Vector3.ZERO, Materiais.MADEIRA, 0.05)
	for k in 3:
		m._caixote_ou_barril(pos + Vector3(-1.4, 0, -1.4 + k * 0.1 + (k * 1.2 if k > 0 else 0.0)))


## Oratório de pedra com uma vela que fica acesa a noite toda.
static func _oratorio(pos: Vector3, rot: float) -> void:
	var g := m.grupo(pos, rot)
	m.caixa(g, Vector3(0, 0.65, 0), Vector3(0.7, 1.3, 0.55), Maquete.COR_PEDRA, true, Vector3.ZERO, Materiais.PEDRA, 0.06, 0.4)
	m.caixa(g, Vector3(0, 1.0, 0.24), Vector3(0.4, 0.45, 0.1), Color("#2a1a16"), false)
	m.prisma(g, Vector3(0, 1.45, 0), Vector3(0.85, 0.32, 0.7), Color("#9a4a34"), Vector3.ZERO, Materiais.TELHA)
	m.cilindro(g, Vector3(0, 0.88, 0.22), 0.025, 0.025, 0.12, Color("#f8f0e0"), false, 8)
	var chama := m.esfera(g, Vector3(0, 0.97, 0.22), 0.025, Color("#ffd080"), 1.6, m.mat_lampada)
	chama.scale = Vector3(1.0, 1.6, 1.0)
	var luz := OmniLight3D.new()
	luz.light_color = Color("#ffb060")
	luz.omni_range = 2.5
	luz.light_energy = 0.8
	luz.position = Vector3(0, 1.0, 0.4)
	g.add_child(luz)
	for k in 5:
		m.esfera(g, Vector3(-0.3 + k * 0.15, 0.08, 0.45), 0.06, [Color("#f8f0f0"), Color("#e8a0c0"), Color("#f0d040")][k % 3])
