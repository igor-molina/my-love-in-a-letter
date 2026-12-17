class_name Maquete
extends Node3D
## Constrói o reino inteiro: uma ilha em degraus no meio do mar, com
## a Vila Baixa (porto de pescadores), a Cidade do Mercado e, no alto,
## a Cidade Alta com o castelo. Estilo "pintado à mão": tudo um pouco torto,
## cheio de detalhes de madeira, pedra e telha.
##
## Mapa (vista de cima):          z negativo = norte = castelo
##   z -54 .. -12  → Cidade Alta e Castelo   (chão na altura y = 4)
##   z -12 ..  14  → Cidade do Mercado       (chão na altura y = 2)
##   z  14 ..  49  → Vila Baixa              (chão na altura y = 0)
##   z  49 ..  57  → Praia e píer, depois o mar


const NIVEL_AGUA := -0.4
const FUNDO_MAR := -2.8

const COR_GRAMA := Color("#5f9a3a")
const COR_GRAMA_ALTA := Color("#6aa646")
const COR_PENHASCO := Color("#9a8a70")
const COR_AREIA := Color("#ecd49a")
const COR_TERRA := Color("#a8804f")
const COR_CALCADA := Color("#c9b898")
const COR_PEDRA := Color("#d4c6a6")
const COR_PEDRA_ESCURA := Color("#8f8470")
const COR_TIJOLO := Color("#b8644a")
const COR_MADEIRA := Color("#8c5a34")
const COR_MADEIRA_ESCURA := Color("#4a2e1c")
const COR_FERRO := Color("#2a2424")
const COR_FOLHA_BASE := Color("#1f4f2c")
const COR_FOLHA_TOPO := Color("#9cc84a")
const CORES_PERSIANA := [Color("#3f7ab0"), Color("#4a9a5a"), Color("#c8484a"), Color("#e0a030"), Color("#7a5aa8")]

const TORTO := 0.12          # quanto as construções entortam (metros)
const BEM_TORTO := 0.22      # barracos da Vila Baixa

var dia_noite: DiaNoite
var mat_janela: ShaderMaterial
var mat_janela_torta: ShaderMaterial
var mat_vitral: ShaderMaterial
var mat_lampada: ShaderMaterial
var mat_fogo: ShaderMaterial
var mat_grama: ShaderMaterial
var mat_rocha: ShaderMaterial
var mat_tronco: ShaderMaterial

var _rng := RandomNumberGenerator.new()
var _barcos: Array[Node3D] = []
var _barcos_base: Array[Vector3] = []

# Até onde vai o chão da Vila Baixa (nível 0) para os lados: a oeste ficam os
## Campos (fazenda, moinho, pasto) e a leste o Beco da Maré (o bairro mais pobre).
const OESTE_VILA := -73.0
const LESTE_VILA := 55.0

var _mats_que_dobram: Array[ShaderMaterial] = []   # grama e trigo que se abrem quando o Zaion passa

# Grade que marca onde já tem construção (para não nascer grama dentro das casas).
const GRADE_ORIGEM := Vector2(-74.0, -56.0)
const GRADE_PASSO := 0.5
var _grade_w := 0
var _grade_h := 0
var _ocupado := PackedByteArray()
var _registrar := true


func construir(dn: DiaNoite) -> void:
	dia_noite = dn
	_rng.seed = 2026   # mesma "aleatoriedade" sempre: o reino fica igual a cada partida
	_grade_w = int(130.0 / GRADE_PASSO)
	_grade_h = int(112.0 / GRADE_PASSO)
	_ocupado.resize(_grade_w * _grade_h)
	_ocupado.fill(0)

	mat_janela = Materiais.brilhante(Color("#3a3050"), Color("#ffb257"), TORTO)
	mat_janela_torta = Materiais.brilhante(Color("#3a3050"), Color("#ffa04a"), BEM_TORTO)
	mat_vitral = Materiais.brilhante(Color("#2c3c70"), Color("#5f9bff"), TORTO)
	mat_lampada = Materiais.brilhante(Color("#ffe2a6"), Color("#ffbf6a"))
	mat_fogo = Materiais.brilhante(Color("#ff8a3a"), Color("#ff7a2a"))
	dn.registrar_material_noturno(mat_janela, 3.5)
	dn.registrar_material_noturno(mat_janela_torta, 3.0)
	dn.registrar_material_noturno(mat_vitral, 2.8)
	dn.registrar_material_noturno(mat_lampada, 8.0)
	dn.registrar_material_noturno(mat_fogo, 7.0)

	mat_rocha = Materiais.cor(COR_PEDRA_ESCURA, Materiais.PEDRA, 0.0, 1.6).duplicate() as ShaderMaterial
	mat_rocha.set_shader_parameter("deformar", 0.35)
	mat_rocha.set_shader_parameter("freq_deformacao", 0.9)
	mat_tronco = Materiais.cor(Color("#6a4428"), Materiais.MADEIRA, 0.0, 0.5).duplicate() as ShaderMaterial
	mat_tronco.set_shader_parameter("deformar", 0.18)
	mat_tronco.set_shader_parameter("freq_deformacao", 0.8)

	_mar_e_terrenos()
	_vila_baixa()
	_porto()
	_cidade_do_mercado()
	_cidade_alta()
	_castelo()
	Campos.construir(self)
	Beco.construir(self)
	_cenario_de_fundo()
	_plantar_grama()
	_vagalumes(Vector3(0, 1.2, 32), Vector3(28, 1.0, 15))
	_vagalumes(Vector3(-53, 1.2, 31), Vector3(18, 1.0, 15))
	_vagalumes(Vector3(44, 1.2, 31), Vector3(10, 1.0, 15))
	_vagalumes(Vector3(-18, 3.2, 0), Vector3(12, 1.0, 11))
	_vagalumes(Vector3(-12, 5.2, -36), Vector3(14, 1.0, 10))


func _process(_delta: float) -> void:
	if Jogo.jogador:
		var pj := Jogo.jogador.get_global_transform_interpolated().origin
		for m in _mats_que_dobram:
			m.set_shader_parameter("pos_jogador", pj)
	var t := Time.get_ticks_msec() / 1000.0
	for i in _barcos.size():
		var b := _barcos[i]
		var base := _barcos_base[i]
		b.position.y = base.y + sin(t * 1.1 + i) * 0.08
		b.rotation.z = sin(t * 0.8 + i * 2.0) * 0.035
		b.rotation.x = sin(t * 0.6 + i) * 0.02


# =========================================================================
#  Peças básicas (use estas funções para construir coisas novas!)
# =========================================================================

func peca(pai: Node3D, malha: Mesh, pos: Vector3, mat: Material, forma: Shape3D = null, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)
	if forma:
		var corpo := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = forma
		corpo.add_child(cs)
		mi.add_child(corpo)
		if _registrar:
			_marcar_aabb(mi.global_transform * malha.get_aabb())
	return mi


## Caixa pintada. padrao = Materiais.PEDRA, Materiais.MADEIRA..., deformar = quanto entorta.
func caixa(pai: Node3D, pos: Vector3, tam: Vector3, c: Color, colide: bool = true, rot: Vector3 = Vector3.ZERO,
		padrao: int = 0, deformar: float = 0.0, escala: float = 1.0) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = tam
	if deformar > 0.0:
		m.subdivide_width = clampi(int(tam.x / 1.0), 0, 10)
		m.subdivide_height = clampi(int(tam.y / 1.0), 0, 10)
		m.subdivide_depth = clampi(int(tam.z / 1.0), 0, 10)
	var f: Shape3D = null
	if colide:
		f = forma_caixa(tam, deformar)
	return peca(pai, m, pos, Materiais.cor(c, padrao, deformar, escala), f, rot)


## Forma de colisão de uma caixa que o personagem contorna com suavidade:
## - "deformar" entorta o desenho até essa medida para dentro ou para fora, então a
##   colisão encolhe um pouco (senão ele bate num canto invisível que já foi "comido");
## - as quinas verticais são chanfradas: em vez de enganchar no canto, ele escorrega
##   em volta dele. Pisos baixos e finos continuam caixas normais (não abrem frestas).
static func forma_caixa(tam: Vector3, deformar: float = 0.0) -> Shape3D:
	var encolher := deformar * 0.6
	var x := maxf(tam.x * 0.5 - encolher, minf(0.05, tam.x * 0.5))
	var z := maxf(tam.z * 0.5 - encolher, minf(0.05, tam.z * 0.5))
	var y := tam.y * 0.5
	var chanfro := clampf(minf(x, z) * 0.35, 0.0, 0.22)
	var achatada := tam.y < 0.3 or tam.y < 0.2 * minf(tam.x, tam.z)   # piso, rampa, degrau largo
	if achatada or chanfro < 0.03:
		var b := BoxShape3D.new()
		b.size = Vector3(x * 2.0, tam.y, z * 2.0)
		return b
	var pontos := PackedVector3Array()
	for altura in [-y, y]:
		for canto in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
			# cada canto vira dois pontos (o "corte" da quina)
			pontos.append(Vector3(canto.x * (x - chanfro), altura, canto.y * z))
			pontos.append(Vector3(canto.x * x, altura, canto.y * (z - chanfro)))
	var s := ConvexPolygonShape3D.new()
	s.points = pontos
	return s


func cilindro(pai: Node3D, pos: Vector3, r_baixo: float, r_cima: float, alt: float, c: Color, colide: bool = true,
		lados: int = 16, padrao: int = 0, deformar: float = 0.0, escala: float = 1.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = r_baixo
	m.top_radius = r_cima
	m.height = alt
	m.radial_segments = lados
	m.rings = clampi(int(alt / 1.0), 1, 8) if deformar > 0.0 else 1
	var f: Shape3D = null
	if colide:
		var s := CylinderShape3D.new()
		s.radius = maxf(r_baixo, r_cima) - deformar * 0.6   # (mesmo motivo da forma_caixa)
		s.height = alt
		f = s
	return peca(pai, m, pos, Materiais.cor(c, padrao, deformar, escala), f)


func esfera(pai: Node3D, pos: Vector3, r: float, c: Color, achatar: float = 1.0, mat: Material = null) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0 * achatar
	m.radial_segments = 14
	m.rings = 7
	return peca(pai, m, pos, mat if mat else Materiais.cor(c))


func prisma(pai: Node3D, pos: Vector3, tam: Vector3, c: Color, rot: Vector3 = Vector3.ZERO, padrao: int = 0, deformar: float = 0.0) -> MeshInstance3D:
	var m := PrismMesh.new()
	m.size = tam
	if deformar > 0.0:
		m.subdivide_width = clampi(int(tam.x), 1, 8)
		m.subdivide_height = clampi(int(tam.y), 1, 6)
		m.subdivide_depth = clampi(int(tam.z), 1, 8)
	return peca(pai, m, pos, Materiais.cor(c, padrao, deformar), null, rot)


func cone(pai: Node3D, pos: Vector3, raio: float, alt: float, c: Color, padrao: int = 0) -> MeshInstance3D:
	return cilindro(pai, pos, raio, 0.0, alt, c, false, 14, padrao)


func placa(pai: Node3D, pos: Vector3, tam: Vector2, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = Vector3(tam.x, tam.y, 0.06)
	return peca(pai, m, pos, mat, null, rot)


func grupo(pos: Vector3, rot_y_graus: float = 0.0, pai: Node3D = null) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = deg_to_rad(rot_y_graus)
	(pai if pai else self).add_child(n)
	return n


func parede_invisivel(pos: Vector3, tam: Vector3) -> void:
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 8   # só os personagens batem (a câmera atravessa)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	cs.shape = b
	corpo.add_child(cs)
	corpo.position = pos
	add_child(corpo)


func rampa(de: Vector3, ate: Vector3, largura: float, c: Color, padrao: int = 0, muretas: bool = true, escala: float = 1.0) -> void:
	var d := (ate - de).normalized()
	var comp := de.distance_to(ate) + 0.9
	var lado := d.cross(Vector3.UP).normalized()
	var n := lado.cross(d).normalized()
	var espessura := 0.6
	var centro := (de + ate) * 0.5 - n * espessura * 0.5
	var mi := caixa(self, centro, Vector3(largura, espessura, comp), c, true, Vector3.ZERO, padrao, 0.0, escala)
	mi.basis = Basis(lado, n, lado.cross(n))
	_marcar_aabb(mi.global_transform * mi.mesh.get_aabb())
	if muretas:
		for s in [-1.0, 1.0]:
			var m := caixa(self, centro + lado * s * (largura * 0.5 + 0.2) + n * 0.5, Vector3(0.4, 0.7, comp), COR_PEDRA_ESCURA, true, Vector3.ZERO, Materiais.PEDRA, 0.0, 0.5)
			m.basis = Basis(lado, n, lado.cross(n))


func rocha(pos: Vector3, raio: float, colide: bool = false) -> void:
	var m := SphereMesh.new()
	m.radius = raio
	m.height = raio * _rng.randf_range(1.1, 1.6)
	m.radial_segments = 16
	m.rings = 8
	var f: Shape3D = null
	if colide:
		var s := SphereShape3D.new()
		s.radius = raio * 0.8
		f = s
	var mi := peca(self, m, pos, mat_rocha, f, Vector3(0, _rng.randf() * TAU, 0))
	mi.scale = Vector3(_rng.randf_range(0.9, 1.4), 1.0, _rng.randf_range(0.9, 1.3))


# =========================================================================
#  Mar, penhascos, terrenos e praia
# =========================================================================

func _mar_e_terrenos() -> void:
	_registrar = false
	# Fundo do mar
	caixa(self, Vector3(0, FUNDO_MAR - 0.5, 0), Vector3(500, 1, 500), Color("#c8b07a"), false, Vector3.ZERO, Materiais.TERRA, 0.0, 3.0)

	# Os três andares da ilha: penhasco de pedra + camada de grama por cima.
	_plato(Vector3(0, 0, 31.5), Vector2(66, 35), 0.0)
	# a Vila Baixa continua para os lados: Campos (oeste) e Beco da Maré (leste)
	_plato(Vector3((OESTE_VILA - 33.0) * 0.5, 0, 31.5), Vector2(-33.0 - OESTE_VILA + 0.4, 35), 0.0)
	_plato(Vector3((LESTE_VILA + 33.0) * 0.5, 0, 31.5), Vector2(LESTE_VILA - 33.0 + 0.4, 35), 0.0)
	_plato(Vector3(0, 0, 1), Vector2(66, 26), 2.0)
	_plato(Vector3(0, 0, -33), Vector2(66, 42), 4.0)

	# Praia ao sul
	var meio_x := (OESTE_VILA + LESTE_VILA) * 0.5
	rampa(Vector3(meio_x, 0.0, 48.6), Vector3(meio_x, -1.9, 57.5), LESTE_VILA - OESTE_VILA, COR_AREIA, Materiais.TERRA, false, 1.5)

	# Caminhos de terra e ruas de pedra (sem grama)
	caixa(self, Vector3(0, 0.01, 33), Vector3(4.6, 0.04, 26), COR_TERRA, false, Vector3.ZERO, Materiais.TERRA)
	caixa(self, Vector3(20, 0.01, 27), Vector3(3.2, 0.04, 10), COR_TERRA, false, Vector3.ZERO, Materiais.TERRA)
	caixa(self, Vector3(6, 0.01, 46.5), Vector3(10, 0.04, 3), COR_TERRA, false, Vector3.ZERO, Materiais.TERRA)
	caixa(self, Vector3(0, 2.01, 1), Vector3(6, 0.04, 26), COR_CALCADA, false, Vector3.ZERO, Materiais.PEDRA, 0.0, 0.45)
	cilindro(self, Vector3(0, 2.01, 4), 7.5, 7.5, 0.04, COR_CALCADA, false, 40, Materiais.PEDRA, 0.0, 0.45)
	caixa(self, Vector3(0, 4.01, -21), Vector3(7, 0.04, 18), Color("#ddd0b4"), false, Vector3.ZERO, Materiais.PEDRA, 0.0, 0.45)
	caixa(self, Vector3(0, 4.01, -38), Vector3(5, 0.04, 14), Color("#ddd0b4"), false, Vector3.ZERO, Materiais.PEDRA, 0.0, 0.45)
	_registrar = true
	for r in [Rect2(-2.5, 20, 5, 26), Rect2(18.4, 22, 3.2, 10), Rect2(1, 45, 10, 3), Rect2(-3, -12, 6, 26),
			Rect2(-7.5, -3.5, 15, 15), Rect2(-3.5, -30, 7, 18), Rect2(-2.5, -45, 5, 14)]:
		_marcar_retangulo(r)

	# Muros de tijolo com arcos na frente de cada degrau
	_fachada(Vector3(0, 0, 14.0), 66.0, 1.95, [0.0, 20.0])
	_fachada(Vector3(0, 2, -12.0), 66.0, 1.95, [0.0, -20.0])

	# Rampas entre os andares
	rampa(Vector3(0, 0, 22.5), Vector3(0, 2, 14), 6.0, COR_CALCADA, Materiais.PEDRA, true, 0.45)
	rampa(Vector3(20, 0, 22.5), Vector3(20, 2, 14), 3.6, COR_TERRA, Materiais.TERRA)
	rampa(Vector3(0, 2, -3.5), Vector3(0, 4, -12), 6.0, COR_CALCADA, Materiais.PEDRA, true, 0.45)
	rampa(Vector3(-20, 2, -3.5), Vector3(-20, 4, -12), 3.6, COR_CALCADA, Materiais.PEDRA, true, 0.45)

	# Água
	var agua := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(460, 460)
	plano.subdivide_width = 180
	plano.subdivide_depth = 180
	agua.mesh = plano
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/agua.gdshader")
	agua.material_override = mat
	agua.position = Vector3(0, NIVEL_AGUA, 0)
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(agua)
	dia_noite.material_agua = mat

	# Pedras na beira da ilha
	for i in 26:
		var z := -54.0 + i * 4.0
		var x_oeste := -33.8 if z < 13.0 else OESTE_VILA - 0.8
		var x_leste := 33.8 if z < 13.0 else LESTE_VILA + 0.8
		rocha(Vector3(x_oeste + _rng.randf_range(-0.8, 0.6), NIVEL_AGUA + _rng.randf_range(-0.6, 0.2), z + _rng.randf() * 2.0), _rng.randf_range(0.9, 2.0))
		rocha(Vector3(x_leste + _rng.randf_range(-0.6, 0.8), NIVEL_AGUA + _rng.randf_range(-0.6, 0.2), z + _rng.randf() * 2.0), _rng.randf_range(0.9, 2.0))
	# pedras na beira norte dos Campos e do Beco (lá embaixo é mar)
	var x := OESTE_VILA
	while x < LESTE_VILA:
		if absf(x) > 34.0:
			rocha(Vector3(x + _rng.randf() * 2.0, NIVEL_AGUA + _rng.randf_range(-0.6, 0.1), 13.2 + _rng.randf_range(-0.6, 0.3)), _rng.randf_range(0.9, 1.8))
		x += 3.5
	for i in 14:
		rocha(Vector3(-32.0 + i * 5.0 + _rng.randf() * 2.0, NIVEL_AGUA - 0.3, -56.2 + _rng.randf_range(-1.0, 0.5)), _rng.randf_range(1.0, 2.2))
	for p in [Vector3(-24, -0.7, 53), Vector3(-26, -1.0, 55), Vector3(25, -0.8, 54), Vector3(-5, -1.3, 56.5), Vector3(28, -1.1, 56)]:
		rocha(p, _rng.randf_range(0.7, 1.4))

	# Limites (barreiras invisíveis)
	# praia (com um vão no píer)
	parede_invisivel(Vector3((OESTE_VILA - 8.6) * 0.5, 3, 51.6), Vector3(-8.6 - OESTE_VILA + 0.8, 8, 0.6))
	parede_invisivel(Vector3((LESTE_VILA + 11.6) * 0.5, 3, 51.6), Vector3(LESTE_VILA - 11.6 + 0.8, 8, 0.6))
	# lados dos andares de cima (do castelo até a Vila Baixa)
	parede_invisivel(Vector3(-33.4, 8, -20.7), Vector3(0.6, 20, 69.4))
	parede_invisivel(Vector3(33.4, 8, -20.7), Vector3(0.6, 20, 69.4))
	parede_invisivel(Vector3(0, 8, -55.4), Vector3(68, 20, 0.6))
	# Campos e Beco: a ponta de cada lado e a beira norte (penhasco sobre o mar)
	parede_invisivel(Vector3(OESTE_VILA - 0.4, 6, 33), Vector3(0.6, 14, 38))
	parede_invisivel(Vector3(LESTE_VILA + 0.4, 6, 33), Vector3(0.6, 14, 38))
	parede_invisivel(Vector3((OESTE_VILA - 33.4) * 0.5, 6, 14.2), Vector3(-33.4 - OESTE_VILA + 0.8, 14, 0.6))
	parede_invisivel(Vector3((LESTE_VILA + 33.4) * 0.5, 6, 14.2), Vector3(LESTE_VILA - 33.4 + 0.8, 14, 0.6))


func _plato(centro: Vector3, tam: Vector2, topo: float) -> void:
	var alt := topo - FUNDO_MAR
	caixa(self, Vector3(centro.x, FUNDO_MAR + alt * 0.5 - 0.06, centro.z), Vector3(tam.x, alt - 0.12, tam.y), COR_PENHASCO,
			true, Vector3.ZERO, Materiais.PEDRA, 0.18, 1.8)
	caixa(self, Vector3(centro.x, topo - 0.09, centro.z), Vector3(tam.x + 0.3, 0.18, tam.y + 0.3), COR_GRAMA if topo < 3.0 else COR_GRAMA_ALTA,
			true, Vector3.ZERO, Materiais.GRAMA, 0.08)


## Muro de tijolos com arcos na frente de cada degrau.
func _fachada(base: Vector3, largura: float, alt: float, vaos_x: Array) -> void:
	_registrar = false
	caixa(self, base + Vector3(0, alt * 0.5, 0.2), Vector3(largura, alt, 0.3), COR_TIJOLO, true, Vector3.ZERO, Materiais.TIJOLO, 0.18)
	_registrar = true
	var x := -largura * 0.5 + 3.0
	while x < largura * 0.5 - 2.0:
		var livre := true
		for v in vaos_x:
			if absf(x - float(v)) < 5.0:
				livre = false
		if livre:
			caixa(self, base + Vector3(x, alt * 0.36, 0.37), Vector3(1.2, alt * 0.6, 0.06), Color("#2a1a16"), false, Vector3.ZERO, 0, 0.18)
			var arco := cilindro(self, base + Vector3(x, alt * 0.66, 0.37), 0.6, 0.6, 0.06, Color("#2a1a16"), false, 16, 0, 0.18)
			arco.rotation.x = PI * 0.5
			caixa(self, base + Vector3(x, alt * 0.74, 0.4), Vector3(1.7, 0.2, 0.12), COR_PEDRA, false, Vector3.ZERO, Materiais.PEDRA, 0.18, 0.4)
		x += 4.0
	caixa(self, base + Vector3(0, alt + 0.1, 0.25), Vector3(largura, 0.2, 0.42), COR_PEDRA, false, Vector3.ZERO, Materiais.PEDRA, 0.18, 0.5)


func _marcar_aabb(a: AABB) -> void:
	_marcar_retangulo(Rect2(a.position.x - 0.2, a.position.z - 0.2, a.size.x + 0.4, a.size.z + 0.4))


func _marcar_retangulo(r: Rect2) -> void:
	if _ocupado.is_empty():
		return
	var x0 := clampi(int((r.position.x - GRADE_ORIGEM.x) / GRADE_PASSO), 0, _grade_w - 1)
	var x1 := clampi(int((r.end.x - GRADE_ORIGEM.x) / GRADE_PASSO), 0, _grade_w - 1)
	var z0 := clampi(int((r.position.y - GRADE_ORIGEM.y) / GRADE_PASSO), 0, _grade_h - 1)
	var z1 := clampi(int((r.end.y - GRADE_ORIGEM.y) / GRADE_PASSO), 0, _grade_h - 1)
	if (x1 - x0) * (z1 - z0) > 6000:
		return   # área enorme (terreno inteiro): ignora
	for gz in range(z0, z1 + 1):
		for gx in range(x0, x1 + 1):
			_ocupado[gz * _grade_w + gx] = 1


func _livre(x: float, z: float) -> bool:
	var gx := int((x - GRADE_ORIGEM.x) / GRADE_PASSO)
	var gz := int((z - GRADE_ORIGEM.y) / GRADE_PASSO)
	if gx < 0 or gz < 0 or gx >= _grade_w or gz >= _grade_h:
		return false
	return _ocupado[gz * _grade_w + gx] == 0


func _altura_do_chao(x: float, z: float) -> float:
	if z > 14.6 and z < 48.4:
		return 0.0 if (x > OESTE_VILA + 0.2 and x < LESTE_VILA - 0.2) else NAN
	if absf(x) > 32.8:
		return NAN
	if z > -11.6 and z < 13.6:
		return 2.0
	if z > -54.0 and z < -12.4:
		return 4.0
	return NAN


# =========================================================================
#  Grama (milhares de tufos desenhados de uma vez com MultiMesh)
# =========================================================================

func _plantar_grama() -> void:
	mat_grama = ShaderMaterial.new()
	mat_grama.shader = load("res://shaders/grama.gdshader")
	mat_grama.set_shader_parameter("cor_raiz", COR_GRAMA.darkened(0.25))
	mat_grama.set_shader_parameter("cor_ponta", Color("#b4d860"))
	var tufo := _malha_tufo()
	tufo.surface_set_material(0, mat_grama)
	_mats_que_dobram.append(mat_grama)

	var transformacoes: Array[Transform3D] = []
	var passo := 0.5
	var z := -53.5
	while z < 48.2:
		var x := OESTE_VILA + 0.4
		while x < LESTE_VILA - 0.4:
			var px := x + _rng.randf_range(-0.22, 0.22)
			var pz := z + _rng.randf_range(-0.22, 0.22)
			x += passo
			var y := _altura_do_chao(px, pz)
			if is_nan(y) or not _livre(px, pz):
				continue
			# Deixa clareiras para a grama não ficar uniforme.
			if sin(px * 0.31) * cos(pz * 0.27) + _rng.randf() * 0.6 < -0.55:
				continue
			var b := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.7, 1.35))
			transformacoes.append(Transform3D(b, Vector3(px, y, pz)))
		z += passo

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tufo
	mm.instance_count = transformacoes.size()
	for i in transformacoes.size():
		mm.set_instance_transform(i, transformacoes[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _malha_tufo() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a := TAU * i / 6.0 + _rng.randf() * 0.6
		var fora := Vector3(cos(a), 0, sin(a))
		var lado := Vector3(-sin(a), 0, cos(a)) * 0.04
		var base := fora * 0.05
		var alt := _rng.randf_range(0.25, 0.45)
		var ponta := fora * _rng.randf_range(0.12, 0.22) + Vector3(0, alt, 0)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0, 0))
		st.add_vertex(base - lado)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(1, 0))
		st.add_vertex(base + lado)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.5, 1))
		st.add_vertex(ponta)
	return st.commit()


func _vagalumes(centro: Vector3, extensao: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.amount = 70
	p.lifetime = 6.0
	p.position = centro
	p.visibility_aabb = AABB(-extensao - Vector3.ONE * 3.0, (extensao + Vector3.ONE * 3.0) * 2.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extensao
	pm.gravity = Vector3.ZERO
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.4
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.5
	pm.turbulence_noise_scale = 4.0
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(2.6, 2.3, 0.9)
	quad.material = m
	p.draw_pass_1 = quad
	p.emitting = false
	add_child(p)
	dia_noite.vagalumes.append(p)


# =========================================================================
#  Vila Baixa: barracos de pescadores, varal, poço, fogueira
# =========================================================================

## Cerca de madeira passando pelos pontos (postes + duas ripas). O personagem e
## os bichos não atravessam (parede invisível ao longo de cada trecho).
## "porteira": índice do trecho que fica aberto (-1 = nenhum).
func cerca(pontos: Array, fechar: bool = false, porteira: int = -1, cor: Color = Color("#9a7048")) -> void:
	var n := pontos.size()
	var trechos := n if fechar else n - 1
	for i in trechos:
		var a: Vector3 = pontos[i]
		var b: Vector3 = pontos[(i + 1) % n]
		if i == porteira:
			continue
		var d := b - a
		var comp := d.length()
		var giro := atan2(d.x, d.z)
		var postes := maxi(1, int(comp / 1.6))
		for k in postes + 1:
			var p := a.lerp(b, float(k) / postes)
			caixa(self, p + Vector3(0, 0.55, 0), Vector3(0.12, 1.1, 0.12), cor.darkened(0.15), false, Vector3(0, giro, 0), Materiais.MADEIRA, 0.04)
		for altura in [0.45, 0.85]:
			caixa(self, (a + b) * 0.5 + Vector3(0, altura, 0), Vector3(0.06, 0.1, comp), cor, false, Vector3(0, giro, 0), Materiais.MADEIRA, 0.04)
		var corpo := StaticBody3D.new()
		corpo.collision_layer = 8
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.2, 1.4, comp)
		cs.shape = bx
		corpo.add_child(cs)
		corpo.position = (a + b) * 0.5 + Vector3(0, 0.7, 0)
		corpo.rotation.y = giro
		add_child(corpo)


## Plantação: espalha uma malha em fileiras dentro do retângulo (desenhadas de uma
## vez só com MultiMesh, então pode ter milhares). "espaco" = distância entre plantas,
## "fileira" = distância entre fileiras (no sentido z). Devolve o MultiMeshInstance3D.
func plantacao(r: Rect2, malha: Mesh, mat: Material, espaco: float, fileira: float, escala: Vector3, y: float = 0.0,
		bagunca: float = 0.1) -> MultiMeshInstance3D:
	var lista: Array[Transform3D] = []
	var z := r.position.y + fileira * 0.5
	while z < r.end.y:
		var x := r.position.x + espaco * 0.5
		while x < r.end.x:
			var s := escala * _rng.randf_range(0.8, 1.2)
			var b := Basis(Vector3.UP, _rng.randf() * TAU).scaled(s)
			lista.append(Transform3D(b, Vector3(x + _rng.randf_range(-bagunca, bagunca), y, z + _rng.randf_range(-bagunca, bagunca))))
			x += espaco
		z += fileira
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = lista.size()
	for i in lista.size():
		mm.set_instance_transform(i, lista[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)
	_marcar_retangulo(r)
	return mmi


## Material de "capim" com outras cores (trigo, capim seco...), que também se abre
## quando o Zaion passa no meio.
func mat_capim(raiz: Color, ponta: Color, seca: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/grama.gdshader")
	m.set_shader_parameter("cor_raiz", raiz)
	m.set_shader_parameter("cor_ponta", ponta)
	m.set_shader_parameter("cor_seca", seca)
	_mats_que_dobram.append(m)
	return m


func malha_tufo() -> ArrayMesh:
	return _malha_tufo()


func _vila_baixa() -> void:
	var barracos := [
		[Vector3(-22, 0, 40), 8.0], [Vector3(-14, 0, 43.5), -5.0], [Vector3(-25, 0, 31), 15.0],
		[Vector3(-13, 0, 25), -10.0], [Vector3(15, 0, 42), 6.0], [Vector3(24, 0, 40), -12.0],
		[Vector3(10, 0, 18), 4.0], [Vector3(27, 0, 32), -80.0], [Vector3(-26, 0, 21), 80.0],
		[Vector3(-6.5, 0, 45.5), 2.0]
	]
	for b in barracos:
		_barraco(b[0], b[1])
	_tenda(Vector3(-17, 0, 30), Color("#b8483a"), 20.0)
	_tenda(Vector3(16, 0, 36), Color("#3a6ab0"), -30.0)
	_tenda(Vector3(-20, 0, 16.5), Color("#d8a030"), 0.0)

	_poco(Vector3(0, 0, 32))
	_fogueira(Vector3(-18, 0, 35.5))
	_varal(Vector3(-11, 0, 33), Vector3(-11, 0, 39))

	for p in [Vector3(-6, 0, 27), Vector3(6, 0, 41), Vector3(-9, 0, 42), Vector3(12, 0, 30), Vector3(-15, 0, 36.5), Vector3(24, 0, 20), Vector3(13, 0, 47), Vector3(4, 0, 47.5)]:
		_caixote_ou_barril(p)
	_redes(Vector3(-2, 0, 47.2))
	for p in [Vector3(-29, 0, 44), Vector3(29, 0, 46), Vector3(-30, 0, 27), Vector3(30, 0, 22), Vector3(7, 0, 22)]:
		arvore(p, "redonda")


func _barraco(pos: Vector3, rot: float) -> void:
	var g := grupo(pos, rot)
	var madeiras := [Color("#9a6a44"), Color("#86603e"), Color("#a07850"), Color("#7a5638")]
	var cor_parede: Color = madeiras[_rng.randi_range(0, madeiras.size() - 1)]
	var larg := _rng.randf_range(3.2, 4.2)
	var alt := _rng.randf_range(2.3, 2.8)
	caixa(g, Vector3(0, 0.2, 0), Vector3(larg + 0.2, 0.4, 3.4), COR_PEDRA_ESCURA, true, Vector3.ZERO, Materiais.PEDRA, BEM_TORTO, 0.5)
	caixa(g, Vector3(0, alt * 0.5 + 0.2, 0), Vector3(larg, alt, 3.2), cor_parede, true, Vector3.ZERO, Materiais.MADEIRA, BEM_TORTO)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			caixa(g, Vector3(sx * (larg * 0.5 + 0.05), alt * 0.5 + 0.2, sz * 1.65), Vector3(0.2, alt + 0.3, 0.2), COR_MADEIRA_ESCURA, false, Vector3.ZERO, Materiais.MADEIRA, BEM_TORTO)
	var cor_telhado := Color("#6a4a34") if _rng.randf() < 0.5 else Color("#5a6a5a")
	caixa(g, Vector3(0, alt + 0.45, 0.1), Vector3(larg + 0.8, 0.16, 4.1), cor_telhado, false, Vector3(deg_to_rad(12), 0, 0), Materiais.MADEIRA, BEM_TORTO)
	var remendos := [Color("#a8483a"), Color("#3a6aa0"), Color("#d8a840")]
	caixa(g, Vector3(larg * 0.2, alt + 0.56, 0.4), Vector3(1.1, 0.04, 1.0), remendos[_rng.randi_range(0, 2)], false, Vector3(deg_to_rad(12), 0.2, 0), Materiais.TECIDO, BEM_TORTO)
	caixa(g, Vector3(0.7, 1.0, 1.63), Vector3(0.9, 1.7, 0.08), COR_MADEIRA_ESCURA, false, Vector3.ZERO, Materiais.MADEIRA, BEM_TORTO)
	var j := grupo(Vector3(-0.8, 1.55, 1.62), 0.0, g)
	placa(j, Vector3.ZERO, Vector2(0.6, 0.55), mat_janela_torta)
	caixa(j, Vector3(0, 0, -0.03), Vector3(0.8, 0.75, 0.05), COR_MADEIRA_ESCURA, false, Vector3.ZERO, Materiais.MADEIRA, BEM_TORTO)
	var persiana: Color = CORES_PERSIANA[_rng.randi_range(0, 4)]
	caixa(j, Vector3(-0.5, 0, 0.03), Vector3(0.32, 0.7, 0.05), persiana.darkened(0.2), false, Vector3(0, 0.4, 0), Materiais.MADEIRA, BEM_TORTO)
	if _rng.randf() < 0.5:
		cilindro(g, Vector3(larg * 0.35, 0.45, 1.9), 0.3, 0.3, 0.9, COR_MADEIRA, true, 12, Materiais.MADEIRA)


func _tenda(pos: Vector3, c: Color, rot: float) -> void:
	var g := grupo(pos, rot)
	prisma(g, Vector3(0, 1.05, 0), Vector3(3.0, 2.1, 3.4), c, Vector3.ZERO, Materiais.TECIDO, 0.15)
	caixa(g, Vector3(0, 1.1, 1.7), Vector3(0.1, 2.2, 0.1), COR_MADEIRA, false, Vector3.ZERO, Materiais.MADEIRA)
	parede_invisivel(pos + Vector3(0, 0.7, 0), Vector3(2.0, 1.4, 3.0))
	_marcar_retangulo(Rect2(pos.x - 1.8, pos.z - 1.9, 3.6, 3.8))


func _poco(pos: Vector3) -> void:
	cilindro(self, pos + Vector3(0, 0.45, 0), 1.1, 1.2, 0.9, COR_PEDRA, true, 18, Materiais.PEDRA, 0.08, 0.5)
	cilindro(self, pos + Vector3(0, 0.86, 0), 0.9, 0.9, 0.04, Color("#1a3a5c"), false)
	caixa(self, pos + Vector3(-0.95, 1.5, 0), Vector3(0.16, 1.9, 0.16), COR_MADEIRA, false, Vector3.ZERO, Materiais.MADEIRA, 0.08)
	caixa(self, pos + Vector3(0.95, 1.5, 0), Vector3(0.16, 1.9, 0.16), COR_MADEIRA, false, Vector3.ZERO, Materiais.MADEIRA, 0.08)
	prisma(self, pos + Vector3(0, 2.8, 0), Vector3(2.8, 0.9, 1.8), Color("#a8503a"), Vector3.ZERO, Materiais.TELHA, 0.08)
	var eixo := cilindro(self, pos + Vector3(0, 2.15, 0), 0.08, 0.08, 1.9, COR_MADEIRA_ESCURA, false)
	eixo.rotation.z = PI * 0.5
	cilindro(self, pos + Vector3(0.3, 1.5, 0), 0.18, 0.16, 0.3, COR_MADEIRA, false, 10, Materiais.MADEIRA)


func _fogueira(pos: Vector3) -> void:
	for i in 7:
		var a := TAU * i / 7.0
		esfera(self, pos + Vector3(cos(a) * 0.6, 0.1, sin(a) * 0.6), 0.2, COR_PEDRA_ESCURA, 0.7, mat_rocha)
	for i in 3:
		var tora := cilindro(self, pos + Vector3(0, 0.15, 0), 0.07, 0.07, 1.0, COR_MADEIRA_ESCURA, false)
		tora.rotation = Vector3(PI * 0.5, i * 1.05, 0.3)
	var chama := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = 0.35
	m.height = 0.9
	chama.mesh = m
	chama.material_override = mat_fogo
	chama.position = pos + Vector3(0, 0.45, 0)
	add_child(chama)
	var luz := OmniLight3D.new()
	luz.light_color = Color("#ff8a3a")
	luz.omni_range = 8.0
	luz.position = pos + Vector3(0, 1.0, 0)
	add_child(luz)
	dia_noite.registrar_lampiao(luz, luz.position)
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		_caixote_ou_barril(pos + Vector3(cos(a) * 1.8, 0, sin(a) * 1.8))


func _varal(a: Vector3, b: Vector3) -> void:
	caixa(self, a + Vector3(0, 1.0, 0), Vector3(0.12, 2.0, 0.12), COR_MADEIRA, true, Vector3.ZERO, Materiais.MADEIRA, 0.1)
	caixa(self, b + Vector3(0, 1.0, 0), Vector3(0.12, 2.0, 0.12), COR_MADEIRA, true, Vector3.ZERO, Materiais.MADEIRA, 0.1)
	var meio := (a + b) * 0.5 + Vector3(0, 1.9, 0)
	var giro := Vector3(0, atan2(b.x - a.x, b.z - a.z), 0)     # a corda segue de a até b
	caixa(self, meio, Vector3(0.02, 0.02, a.distance_to(b)), Color("#dddddd"), false, giro)
	var cores := [Color("#f0e4c4"), Color("#c8484a"), Color("#3f7ab0"), Color("#e8b030")]
	for i in 4:
		var p := a.lerp(b, 0.2 + i * 0.2) + Vector3(0, 1.55, 0)
		caixa(self, p, Vector3(0.04, 0.6, 0.7), cores[i], false, giro, Materiais.TECIDO, 0.1)


func _redes(pos: Vector3) -> void:
	caixa(self, pos + Vector3(0, 0.08, 0), Vector3(2.2, 0.16, 1.4), Color("#8a7a5a"), false, Vector3(0, 0.3, 0), Materiais.TECIDO, 0.2)
	for i in 3:
		esfera(self, pos + Vector3(-0.8 + i * 0.8, 0.25, 0.3), 0.15, Color("#e8b030"))


func _caixote_ou_barril(p: Vector3) -> void:
	if _rng.randf() < 0.5:
		var c := caixa(self, Vector3(p.x, p.y + 0.35, p.z), Vector3(0.7, 0.7, 0.7), Color("#a07a4a"), true, Vector3(0, _rng.randf() * PI, 0), Materiais.MADEIRA, 0.05, 0.6)
		if _rng.randf() < 0.4:
			caixa(c, Vector3(0.05, 0.6, 0), Vector3(0.5, 0.5, 0.5), Color("#a07a4a"), true, Vector3(0, 0.5, 0), Materiais.MADEIRA, 0.05, 0.6)
	else:
		cilindro(self, Vector3(p.x, p.y + 0.45, p.z), 0.34, 0.36, 0.9, Color("#8a5a34"), true, 14, Materiais.MADEIRA, 0.03, 0.5)
		cilindro(self, Vector3(p.x, p.y + 0.7, p.z), 0.37, 0.37, 0.07, COR_FERRO, false, 14)
		cilindro(self, Vector3(p.x, p.y + 0.2, p.z), 0.37, 0.37, 0.07, COR_FERRO, false, 14)


# =========================================================================
#  Porto: píer, navio e barquinhos
# =========================================================================

func _porto() -> void:
	var x := 10.0
	_registrar = false
	rampa(Vector3(x, 0.0, 47.2), Vector3(x, 0.35, 49.8), 2.8, COR_MADEIRA, Materiais.MADEIRA, false)
	caixa(self, Vector3(x, 0.25, 56.2), Vector3(12.8, 0.2, 2.8), COR_MADEIRA, true, Vector3(0, PI * 0.5, 0), Materiais.MADEIRA, 0.06)
	var z := 50.0
	while z < 63.0:
		for s in [-1.0, 1.0]:
			cilindro(self, Vector3(x + s * 1.45, -1.1, z), 0.15, 0.17, 3.8, COR_MADEIRA_ESCURA, false, 10, Materiais.MADEIRA, 0.06)
		z += 2.1
	for s in [-1.0, 1.0]:
		caixa(self, Vector3(x + s * 1.45, 0.9, 56.2), Vector3(0.05, 0.05, 12.6), Color("#c8b48a"), false, Vector3.ZERO, 0, 0.06)
	parede_invisivel(Vector3(x - 1.55, 2, 57.2), Vector3(0.3, 4, 11.2))
	parede_invisivel(Vector3(x + 1.55, 2, 57.2), Vector3(0.3, 4, 11.2))
	parede_invisivel(Vector3(x, 2, 62.8), Vector3(3.4, 4, 0.3))
	_caixote_ou_barril(Vector3(x - 0.7, 0.35, 60.5))
	_caixote_ou_barril(Vector3(x + 0.7, 0.35, 59.0))
	_registrar = true
	_navio(Vector3(15.5, NIVEL_AGUA + 0.3, 58.5), 8.0)
	_barquinho(Vector3(-9, -0.25, 50.8), 35.0, false)
	_barquinho(Vector3(5.5, NIVEL_AGUA + 0.05, 55.5), -15.0, true)


func _navio(pos: Vector3, rot: float) -> void:
	var g := grupo(pos, rot)
	var casco := Color("#6a3a22")
	caixa(g, Vector3(0, 0.3, 0), Vector3(3.0, 1.6, 8.0), casco, true, Vector3.ZERO, Materiais.MADEIRA, 0.1)
	caixa(g, Vector3(0, -0.6, 0), Vector3(2.0, 0.8, 7.0), casco.darkened(0.2), false, Vector3.ZERO, Materiais.MADEIRA, 0.1)
	prisma(g, Vector3(0, 0.3, 5.0), Vector3(3.0, 2.0, 1.6), casco, Vector3(PI * 0.5, 0, 0), Materiais.MADEIRA, 0.1)
	caixa(g, Vector3(0, 0.9, 0), Vector3(3.1, 0.18, 8.1), Color("#c8a040"), false, Vector3.ZERO, 0, 0.1)
	caixa(g, Vector3(0, 1.12, 0.3), Vector3(2.7, 0.08, 8.6), Color("#a8784a"), false, Vector3.ZERO, Materiais.MADEIRA, 0.1)
	# castelo de popa (parte de trás, mais alta) com janelinhas
	caixa(g, Vector3(0, 1.75, -2.9), Vector3(3.0, 1.3, 2.4), casco, false, Vector3.ZERO, Materiais.MADEIRA, 0.1)
	caixa(g, Vector3(0, 2.45, -2.9), Vector3(3.1, 0.1, 2.5), Color("#c8a040"), false, Vector3.ZERO, 0, 0.1)
	for i in 3:
		placa(g, Vector3(-0.9 + i * 0.9, 1.8, -4.12), Vector2(0.5, 0.45), mat_janela)
	# amurada (parapeito) dos dois lados
	for s in [-1.0, 1.0]:
		caixa(g, Vector3(s * 1.45, 1.4, 0.6), Vector3(0.1, 0.5, 6.6), casco, false, Vector3.ZERO, Materiais.MADEIRA, 0.1)
		caixa(g, Vector3(s * 1.45, 2.75, -2.9), Vector3(0.08, 0.5, 2.4), casco, false, Vector3.ZERO, Materiais.MADEIRA, 0.1)
	# gurupés (mastro inclinado na proa)
	var gurupes := cilindro(g, Vector3(0, 1.6, 6.2), 0.08, 0.05, 2.6, COR_MADEIRA_ESCURA, false)
	gurupes.rotation.x = 1.15
	cilindro(g, Vector3(0, 5.2, 0.6), 0.16, 0.11, 8.5, COR_MADEIRA_ESCURA, false, 10, Materiais.MADEIRA)
	var verga := cilindro(g, Vector3(0, 7.4, 0.75), 0.08, 0.08, 4.6, COR_MADEIRA_ESCURA, false)
	verga.rotation.z = PI * 0.5
	caixa(g, Vector3(0, 5.5, 0.85), Vector3(4.2, 3.6, 0.06), Color("#f2e6cc"), false, Vector3.ZERO, Materiais.TECIDO, 0.25)
	caixa(g, Vector3(0.35, 9.6, 0.6), Vector3(0.7, 0.4, 0.03), Color("#b8384a"), false, Vector3.ZERO, Materiais.TECIDO)
	cilindro(g, Vector3(0, 8.4, 0.6), 0.45, 0.4, 0.5, COR_MADEIRA, false, 12, Materiais.MADEIRA)
	var luz := OmniLight3D.new()
	luz.light_color = Color("#ffb060")
	luz.omni_range = 6.0
	luz.position = Vector3(0, 2.6, -4.3)
	g.add_child(luz)
	dia_noite.registrar_lampiao(luz, pos)
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # balança no _process
	_barcos.append(g)
	_barcos_base.append(g.position)


func _barquinho(pos: Vector3, rot: float, flutuando: bool) -> void:
	var g := grupo(pos, rot)
	g.rotation.z = 0.0 if flutuando else 0.25
	caixa(g, Vector3(0, 0.2, 0), Vector3(1.2, 0.5, 2.8), Color("#3f7ab0"), false, Vector3.ZERO, Materiais.MADEIRA, 0.06)
	prisma(g, Vector3(0, 0.2, 1.75), Vector3(1.2, 0.7, 0.5), Color("#3f7ab0"), Vector3(PI * 0.5, 0, 0), Materiais.MADEIRA, 0.06)
	caixa(g, Vector3(0, 0.36, 0), Vector3(1.0, 0.25, 2.6), Color("#d8c090"), false, Vector3.ZERO, Materiais.MADEIRA)
	caixa(g, Vector3(0, 0.42, 0.2), Vector3(1.1, 0.08, 0.3), COR_MADEIRA, false, Vector3.ZERO, Materiais.MADEIRA)
	var remo := caixa(g, Vector3(0.4, 0.5, -0.3), Vector3(0.08, 0.06, 2.0), COR_MADEIRA_ESCURA, false)
	remo.rotation.y = 0.3
	if flutuando:
		g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_barcos.append(g)
		_barcos_base.append(g.position)


# =========================================================================
#  Cidade do Mercado
# =========================================================================

func _cidade_do_mercado() -> void:
	_chafariz(Vector3(0, 2, 4), 2.2)
	_barraca_feira(Vector3(-11, 2, 4), Color("#c8484a"), 90.0)
	_barraca_feira(Vector3(-11, 2, -1.5), Color("#3f7ab0"), 90.0)
	_barraca_feira(Vector3(11, 2, 4), Color("#e0a030"), -90.0)
	_barraca_feira(Vector3(11, 2, -1.5), Color("#4a9a5a"), -90.0)

	casa(Vector3(-28, 2, 8), Vector3(5, 5, 5), Color("#f2e2c0"), Color("#b8503a"), 90.0)
	casa(Vector3(-28, 2, -4), Vector3(5, 6, 6), Color("#f0d0a0"), Color("#a84a3a"), 90.0)
	casa(Vector3(-11, 2, -9.5), Vector3(5, 4.5, 4), Color("#e8d8c0"), Color("#3f6a9a"), 0.0)
	casa(Vector3(28, 2, 3), Vector3(5, 5.5, 6), Color("#f6e6c6"), Color("#9a4a3a"), -90.0)
	casa(Vector3(28, 2, -7), Vector3(5, 6, 5), Color("#e8c8a0"), Color("#4a7a5a"), -90.0)
	casa(Vector3(13, 2, -9.5), Vector3(5, 4.5, 4), Color("#f0dcc0"), Color("#b8603a"), 0.0)

	_carroca_de_feno(Vector3(4.5, 2, 7.2), 15.0)
	for p in [Vector3(-16, 2, 9), Vector3(16, 2, 10.5), Vector3(-30.5, 2, 1), Vector3(30.5, 2, -10), Vector3(25, 2, 12)]:
		arvore(p, "redonda")
	for p in [Vector3(-9.5, 2, 1.2), Vector3(9.5, 2, 1.2), Vector3(-12.5, 2, 7), Vector3(12.5, 2, -4)]:
		_caixote_ou_barril(p)


func _chafariz(pos: Vector3, raio: float) -> void:
	cilindro(self, pos + Vector3(0, 0.3, 0), raio, raio + 0.12, 0.6, COR_PEDRA, true, 24, Materiais.PEDRA, 0.05, 0.4)
	cilindro(self, pos + Vector3(0, 0.62, 0), raio - 0.15, raio - 0.15, 0.04, Color("#3fa8d0"), false, 24)
	cilindro(self, pos + Vector3(0, 1.1, 0), 0.25, 0.3, 1.2, COR_PEDRA, false, 12, Materiais.PEDRA, 0.0, 0.3)
	cilindro(self, pos + Vector3(0, 1.75, 0), 0.5, 0.9, 0.25, COR_PEDRA, false, 18, Materiais.PEDRA, 0.0, 0.3)
	cilindro(self, pos + Vector3(0, 1.89, 0), 0.75, 0.75, 0.03, Color("#3fa8d0"), false, 18)
	esfera(self, pos + Vector3(0, 2.05, 0), 0.22, COR_PEDRA)


func _barraca_feira(pos: Vector3, cor_toldo: Color, rot: float) -> void:
	var g := grupo(pos, rot)
	for x in [-1.3, 1.3]:
		for z in [-0.8, 0.8]:
			caixa(g, Vector3(x, 1.1, z), Vector3(0.12, 2.2, 0.12), COR_MADEIRA, false, Vector3.ZERO, Materiais.MADEIRA, 0.1)
	caixa(g, Vector3(0, 0.5, 0.2), Vector3(2.6, 1.0, 1.0), Color("#9a704a"), true, Vector3.ZERO, Materiais.MADEIRA, 0.1)
	for i in 6:
		var c := cor_toldo if i % 2 == 0 else Color("#f6eedc")
		caixa(g, Vector3(-1.25 + i * 0.5, 2.3, 0), Vector3(0.5, 0.06, 2.1), c, false, Vector3(deg_to_rad(-12), 0, 0), Materiais.TECIDO, 0.1)
	var frutas := [Color("#d8343a"), Color("#f0a020"), Color("#6ab030"), Color("#9a4ab0")]
	for i in 10:
		esfera(g, Vector3(-1.0 + (i % 5) * 0.5, 1.12, 0.0 + (i / 5) * 0.35), 0.13, frutas[i % 4])
	caixa(g, Vector3(0.9, 0.25, 1.0), Vector3(0.6, 0.5, 0.5), Color("#a07a4a"), false, Vector3(0, 0.3, 0), Materiais.MADEIRA)


func _carroca_de_feno(pos: Vector3, rot: float) -> void:
	var g := grupo(pos, rot)
	caixa(g, Vector3(0, 0.75, 0), Vector3(1.6, 0.3, 2.6), COR_MADEIRA, true, Vector3.ZERO, Materiais.MADEIRA, 0.08)
	var feno := Materiais.folhagem(Color("#b8862a"), Color("#f4d870"), 0.25)
	for i in 3:
		_copa_em(g, Vector3(0, 1.15, -0.8 + i * 0.8), 0.78, 0.75, feno)
	_copa_em(g, Vector3(0.1, 1.6, 0.0), 0.6, 0.8, feno)
	for x in [-0.85, 0.85]:
		for z in [-0.8, 0.8]:
			var roda := cilindro(g, Vector3(x, 0.45, z), 0.45, 0.45, 0.1, COR_MADEIRA_ESCURA, false, 14, Materiais.MADEIRA)
			roda.rotation.z = PI * 0.5


# =========================================================================
#  Casas (enxaimel: estrutura de madeira aparente, andar de cima projetado)
# =========================================================================

func casa(pos: Vector3, tam: Vector3, cor_parede: Color, cor_telhado: Color, rot: float = 0.0) -> Node3D:
	var g := grupo(pos, rot)
	var h1 := minf(tam.y * 0.5, 2.8)
	var h2 := tam.y - h1
	var balanco := 0.35
	var cor_persiana: Color = CORES_PERSIANA[_rng.randi_range(0, CORES_PERSIANA.size() - 1)]
	caixa(g, Vector3(0, 0.3, 0), Vector3(tam.x + 0.14, 0.6, tam.z + 0.14), COR_PEDRA_ESCURA, true, Vector3.ZERO, Materiais.PEDRA, TORTO, 0.5)
	caixa(g, Vector3(0, h1 * 0.5, 0), Vector3(tam.x, h1, tam.z), cor_parede, true, Vector3.ZERO, Materiais.REBOCO, TORTO)
	var larg2 := tam.x + balanco
	var prof2 := tam.z + balanco
	if h2 > 1.0:
		caixa(g, Vector3(0, h1 + h2 * 0.5, 0), Vector3(larg2, h2, prof2), cor_parede.lightened(0.06), true, Vector3.ZERO, Materiais.REBOCO, TORTO)
		caixa(g, Vector3(0, h1, 0), Vector3(larg2 + 0.1, 0.24, prof2 + 0.1), COR_MADEIRA_ESCURA, false, Vector3.ZERO, Materiais.MADEIRA, TORTO)
		_enxaimel(g, Vector3(larg2, h2, prof2), h1)
	var alt_t := maxf(1.8, tam.x * 0.5)
	var larg_t := larg2 + 0.9
	var prof_t := prof2 + 0.9
	prisma(g, Vector3(0, tam.y + alt_t * 0.5, 0), Vector3(larg_t, alt_t, prof_t), cor_telhado, Vector3.ZERO, Materiais.TELHA, TORTO)
	caixa(g, Vector3(0, tam.y + alt_t + 0.02, 0), Vector3(0.22, 0.22, prof_t + 0.1), COR_MADEIRA_ESCURA, false, Vector3.ZERO, Materiais.MADEIRA, TORTO)
	if _rng.randf() < 0.75:
		var cx := larg2 * 0.25 * (1.0 if _rng.randf() < 0.5 else -1.0)
		caixa(g, Vector3(cx, tam.y + alt_t * 0.7, -prof2 * 0.15), Vector3(0.65, alt_t * 1.1, 0.65), COR_TIJOLO, false, Vector3.ZERO, Materiais.TIJOLO, TORTO)
		caixa(g, Vector3(cx, tam.y + alt_t * 1.27, -prof2 * 0.15), Vector3(0.85, 0.15, 0.85), COR_PEDRA_ESCURA, false, Vector3.ZERO, Materiais.PEDRA, TORTO)
	var zf := tam.z * 0.5
	caixa(g, Vector3(0, 1.05, zf + 0.04), Vector3(1.1, 2.1, 0.1), COR_MADEIRA, false, Vector3.ZERO, Materiais.MADEIRA, TORTO)
	caixa(g, Vector3(0, 2.2, zf + 0.06), Vector3(1.45, 0.2, 0.16), COR_MADEIRA_ESCURA, false, Vector3.ZERO, Materiais.MADEIRA, TORTO)
	caixa(g, Vector3(0, 0.08, zf + 0.35), Vector3(1.6, 0.16, 0.6), COR_PEDRA, true, Vector3.ZERO, Materiais.PEDRA, TORTO, 0.4)
	for x in [-tam.x * 0.3, tam.x * 0.3]:
		_janela(g, Vector3(x, h1 * 0.58, zf + 0.04), cor_persiana, 0.0, _rng.randf() < 0.45)
		if h2 > 1.0:
			_janela(g, Vector3(x * 1.05, h1 + h2 * 0.5, prof2 * 0.5 + 0.04), cor_persiana, 0.0, _rng.randf() < 0.35)
	_janela(g, Vector3(tam.x * 0.5 + 0.04, h1 * 0.58, 0), cor_persiana, PI * 0.5, false)
	_janela(g, Vector3(-tam.x * 0.5 - 0.04, h1 * 0.58, 0), cor_persiana, -PI * 0.5, false)
	return g


func _enxaimel(g: Node3D, tam: Vector3, y0: float) -> void:
	var y := y0 + tam.y * 0.5
	var zf := tam.z * 0.5 + 0.03
	for x in [-tam.x * 0.5 + 0.08, -tam.x * 0.17, tam.x * 0.17, tam.x * 0.5 - 0.08]:
		caixa(g, Vector3(x, y, zf), Vector3(0.16, tam.y, 0.07), COR_MADEIRA_ESCURA, false, Vector3.ZERO, Materiais.MADEIRA, TORTO)
	caixa(g, Vector3(0, y0 + tam.y - 0.08, zf), Vector3(tam.x, 0.16, 0.07), COR_MADEIRA_ESCURA, false, Vector3.ZERO, Materiais.MADEIRA, TORTO)
	var largura_painel := tam.x * 0.33
	var ang := atan2(tam.y, largura_painel)
	var comp := sqrt(tam.y * tam.y + largura_painel * largura_painel)
	for s in [-1.0, 1.0]:
		caixa(g, Vector3(s * tam.x * 0.335, y, zf + 0.01), Vector3(0.14, comp, 0.06), COR_MADEIRA_ESCURA, false,
				Vector3(0, 0, s * (PI * 0.5 - ang)), Materiais.MADEIRA, TORTO)
	for sx in [-1.0, 1.0]:
		for z in [-tam.z * 0.5 + 0.08, 0.0, tam.z * 0.5 - 0.08]:
			caixa(g, Vector3(sx * (tam.x * 0.5 + 0.03), y, z), Vector3(0.07, tam.y, 0.16), COR_MADEIRA_ESCURA, false, Vector3.ZERO, Materiais.MADEIRA, TORTO)


func _janela(pai: Node3D, pos: Vector3, cor_persiana: Color, rot_y: float, floreira: bool) -> void:
	var j := Node3D.new()
	j.position = pos
	j.rotation.y = rot_y
	pai.add_child(j)
	caixa(j, Vector3(0, 0, -0.01), Vector3(0.9, 1.05, 0.06), COR_MADEIRA_ESCURA, false, Vector3.ZERO, Materiais.MADEIRA, TORTO)
	placa(j, Vector3(0, 0, 0.02), Vector2(0.7, 0.85), mat_janela)
	caixa(j, Vector3(0, 0, 0.05), Vector3(0.06, 0.85, 0.04), COR_MADEIRA_ESCURA, false, Vector3.ZERO, 0, TORTO)
	caixa(j, Vector3(0, 0.05, 0.05), Vector3(0.7, 0.06, 0.04), COR_MADEIRA_ESCURA, false, Vector3.ZERO, 0, TORTO)
	for s in [-1.0, 1.0]:
		caixa(j, Vector3(s * 0.62, 0, 0.04), Vector3(0.36, 0.95, 0.05), cor_persiana, false, Vector3.ZERO, Materiais.MADEIRA, TORTO)
	caixa(j, Vector3(0, -0.56, 0.08), Vector3(1.0, 0.1, 0.18), COR_PEDRA, false, Vector3.ZERO, Materiais.PEDRA, TORTO, 0.3)
	if floreira:
		caixa(j, Vector3(0, -0.7, 0.18), Vector3(0.9, 0.2, 0.26), COR_MADEIRA, false, Vector3.ZERO, Materiais.MADEIRA, TORTO)
		var flores := [Color("#e8406a"), Color("#f0c030"), Color("#f4f0f0"), Color("#ff7a3a")]
		var k := _rng.randi_range(0, 3)
		for i in 5:
			esfera(j, Vector3(-0.36 + i * 0.18, -0.56, 0.2), 0.09, flores[(i + k) % 4])
			esfera(j, Vector3(-0.36 + i * 0.18, -0.62, 0.24), 0.1, Color("#3a7a30"), 0.6)


# =========================================================================
#  Cidade Alta (nobreza)
# =========================================================================

func _cidade_alta() -> void:
	casa_nobre(Vector3(-10.5, 4, -17), Vector3(5, 7, 5), Color("#f6ead2"), Color("#3f5aa8"), false)
	casa_nobre(Vector3(-10.5, 4, -25.5), Vector3(5, 8, 5), Color("#f2dcc0"), Color("#6a4a9a"), true)
	casa_nobre(Vector3(11, 4, -17), Vector3(6, 8, 5), Color("#f8eedc"), Color("#b8403a"), true)
	casa_nobre(Vector3(11, 4, -25.5), Vector3(6, 7, 5), Color("#f2d8b8"), Color("#3a7a6a"), false)
	casa_nobre(Vector3(24, 4, -21), Vector3(6, 9, 8), Color("#eedcb8"), Color("#3f5aa8"), true)
	for p in [Vector3(-29, 4, -15), Vector3(-29, 4, -24), Vector3(-15, 4, -14.5)]:
		arvore(p, "cipreste")
	_canteiro(Vector3(-26, 4, -16), Vector2(3, 1.2))
	_canteiro(Vector3(-15, 4, -22), Vector2(1.2, 3))
	for p in [Vector3(29, 4, -14), Vector3(18, 4, -14)]:
		arvore(p, "redonda")


func casa_nobre(pos: Vector3, tam: Vector3, cor_parede: Color, cor_telhado: Color, cupula: bool) -> void:
	var g := casa(pos, tam, cor_parede, cor_telhado)
	for sx in [-1.0, 1.0]:
		var y := 0.8
		while y < tam.y - 0.3:
			caixa(g, Vector3(sx * (tam.x * 0.5 + 0.2), y, tam.z * 0.5 + 0.2), Vector3(0.5, 0.35, 0.5), COR_PEDRA, false, Vector3.ZERO, Materiais.PEDRA, TORTO, 0.4)
			y += 0.7
	placa(g, Vector3(0, tam.y - 0.9, tam.z * 0.5 + 0.25), Vector2(0.9, 1.1), mat_vitral)
	caixa(g, Vector3(0, tam.y * 0.5 + 0.2, tam.z * 0.5 + 0.7), Vector3(2.0, 0.16, 0.9), COR_PEDRA, false, Vector3.ZERO, Materiais.PEDRA, TORTO, 0.4)
	caixa(g, Vector3(0, tam.y * 0.5 + 0.55, tam.z * 0.5 + 1.1), Vector3(2.0, 0.6, 0.08), COR_FERRO, false, Vector3.ZERO, 0, TORTO)
	if cupula:
		var alt_t := maxf(1.8, tam.x * 0.5)
		cilindro(g, Vector3(0, tam.y + alt_t * 0.6, 0), 1.4, 1.4, 1.2, cor_parede, false, 18, Materiais.REBOCO, TORTO)
		var m := SphereMesh.new()
		m.radius = 1.55
		m.height = 1.55
		m.is_hemisphere = true
		m.radial_segments = 20
		m.rings = 8
		peca(g, m, Vector3(0, tam.y + alt_t * 0.6 + 0.6, 0), Materiais.cor(cor_telhado.lightened(0.1), Materiais.TELHA, TORTO))
		cone(g, Vector3(0, tam.y + alt_t * 0.6 + 2.5, 0), 0.12, 0.8, Color("#e8c050"))


func _canteiro(pos: Vector3, tam: Vector2) -> void:
	caixa(self, pos + Vector3(0, 0.1, 0), Vector3(tam.x, 0.2, tam.y), Color("#5a3e2a"), true, Vector3.ZERO, Materiais.TERRA)
	var cores := [Color("#e8406a"), Color("#f0c030"), Color("#f4f0f0"), Color("#9a6ae0"), Color("#ff7a3a")]
	var n := int(tam.x * tam.y * 4)
	for i in n:
		var p := pos + Vector3(_rng.randf_range(-tam.x, tam.x) * 0.45, 0.32, _rng.randf_range(-tam.y, tam.y) * 0.45)
		esfera(self, p, 0.1, cores[_rng.randi_range(0, cores.size() - 1)])
		esfera(self, p + Vector3(0, -0.1, 0), 0.13, Color("#3a7a30"), 0.6)


# =========================================================================
#  Castelo
# =========================================================================

func _castelo() -> void:
	var y0 := 4.0
	var h := 6.0
	var esp := 1.6
	_muro(Vector3(-24, y0, -30), Vector3(6, h, esp))
	_muro(Vector3(-10.8, y0, -30), Vector3(16.4, h, esp))
	_muro(Vector3(14.8, y0, -30), Vector3(24.4, h, esp))
	caixa(self, Vector3(0, y0 + h - 0.8, -30), Vector3(5.2, 1.6, esp), COR_PEDRA, true, Vector3.ZERO, Materiais.PEDRA, TORTO)
	caixa(self, Vector3(-20, y0 + 4.5, -30), Vector3(2.0, 3.0, esp), COR_PEDRA, true, Vector3.ZERO, Materiais.PEDRA, TORTO)
	for i in 6:
		rocha(Vector3(-21.4 + _rng.randf() * 2.8, y0 + 0.15, -28.4 - _rng.randf() * 3.0), _rng.randf_range(0.2, 0.4))
	caixa(self, Vector3(-2.9, y0 + 1.9, -28.9), Vector3(0.2, 3.8, 2.4), COR_MADEIRA, true, Vector3(0, deg_to_rad(-15), 0), Materiais.MADEIRA, TORTO)
	caixa(self, Vector3(2.9, y0 + 1.9, -28.9), Vector3(0.2, 3.8, 2.4), COR_MADEIRA, true, Vector3(0, deg_to_rad(15), 0), Materiais.MADEIRA, TORTO)
	_grade_do_portao(Vector3(0, y0, -30.0), 5.2, 4.4)
	# Escombros na rachadura do muro oeste: só passa quem pular por cima.
	caixa(self, Vector3(-20, y0 + 0.4, -30), Vector3(2.0, 0.8, 1.7), COR_PEDRA_ESCURA, true, Vector3.ZERO, Materiais.PEDRA, BEM_TORTO, 0.8)
	caixa(self, Vector3(-20.4, y0 + 0.95, -30.2), Vector3(0.7, 0.3, 0.6), COR_PEDRA, false, Vector3(0, 0.4, 0.1), Materiais.PEDRA, BEM_TORTO)
	_muro(Vector3(-27, y0, -41.5), Vector3(esp, h, 23))
	_muro(Vector3(27, y0, -41.5), Vector3(esp, h, 23))
	_muro(Vector3(0, y0, -53), Vector3(55.6, h, esp))
	for p in [Vector3(-4, y0, -30), Vector3(4, y0, -30)]:
		torre(p, 1.7, 8.0, Color("#3f5aa8"))
	for p in [Vector3(-27, y0, -30), Vector3(27, y0, -30), Vector3(-27, y0, -53), Vector3(27, y0, -53)]:
		torre(p, 2.1, 9.5, Color("#b8403a"))

	var palacio := Vector3(0, y0, -47)
	_palacio(palacio)
	for x in range(-9, 10, 2):
		caixa(self, palacio + Vector3(x, 10.35, 4.3), Vector3(0.9, 0.7, 0.5), Color("#f6ead0"), false, Vector3.ZERO, Materiais.PEDRA, TORTO, 0.6)
	torre(palacio + Vector3(0, 10, -1), 3.0, 6.0, Color("#3f5aa8"))   # a torre da princesa, em cima do telhado
	torre(palacio + Vector3(-10, 0, 4.5), 2.2, 13.0, Color("#b8403a"))
	torre(palacio + Vector3(10, 0, 4.5), 2.2, 13.0, Color("#b8403a"))
	for linha in [2.6, 5.6, 8.4]:
		for x in range(-7, 8, 2):
			if linha < 3.0 and absf(x) < 2:
				continue
			_janela(self, palacio + Vector3(x, linha, 4.54), Color("#3f5aa8"), 0.0, false)
	placa(self, palacio + Vector3(0, 8.6, 4.6), Vector2(1.4, 1.6), mat_vitral)
	caixa(self, palacio + Vector3(0, 1.5, 4.55), Vector3(2.2, 3.0, 0.1), COR_MADEIRA, false, Vector3.ZERO, Materiais.MADEIRA, TORTO)
	var arco := cilindro(self, palacio + Vector3(0, 3.0, 4.55), 1.1, 1.1, 0.1, COR_MADEIRA, false, 16, Materiais.MADEIRA, TORTO)
	arco.rotation.x = PI * 0.5
	caixa(self, palacio + Vector3(0, 6.9, 5.2), Vector3(4, 0.25, 1.4), COR_PEDRA, false, Vector3.ZERO, Materiais.PEDRA, TORTO, 0.4)
	caixa(self, palacio + Vector3(0, 7.35, 5.85), Vector3(4, 0.7, 0.12), COR_FERRO, false, Vector3.ZERO, 0, TORTO)
	for x in [-6.0, 6.0]:
		caixa(self, palacio + Vector3(x, 7.0, 4.65), Vector3(1.2, 3.0, 0.05), Color("#a02a4a"), false, Vector3.ZERO, Materiais.TECIDO, 0.2)
		caixa(self, palacio + Vector3(x, 7.4, 4.7), Vector3(0.5, 0.5, 0.03), Color("#f0c050"), false, Vector3.ZERO, 0, 0.2)

	_chafariz(Vector3(0, y0, -35.2), 1.7)
	_canteiro(Vector3(-6, y0, -38), Vector2(3, 1.2))
	_canteiro(Vector3(6, y0, -38), Vector2(3, 1.2))
	_canteiro(Vector3(-15, y0, -42), Vector2(2.5, 2.5))
	_canteiro(Vector3(15, y0, -38), Vector2(2.5, 2.5))
	for p in [Vector3(-13, y0, -46), Vector3(13, y0, -48), Vector3(-22, y0, -48), Vector3(22, y0, -44)]:
		arvore(p, "cipreste")


# =========================================================================
#  Palácio por dentro
# =========================================================================
##
##  Visto de cima (z negativo = norte, para o fundo):
##
##      z -51  +---------------------------------------------+
##             | (andar de cima: biblioteca | QUARTO DA | ...)|
##             |   pilares    lareira      |  TORRE    |     |  porta da
##      z -47  |   salão  (tapete)         +--porta----+  cozinha (leste)
##             |                                     cozinha |  <== entrada
##      z -43  | escada que sobe para o oeste  <<<<<<<<<<<<  |
##             +---------------------------------------------+
##           x -10                                          x 10
##
##  Térreo em y 4, andar de cima em y 9, teto em y 14.

const COR_PALACIO := Color("#f6ead0")
const COR_PALACIO_DENTRO := Color("#efe0c4")


func _palacio(p: Vector3) -> void:
	var y0 := p.y
	var esp := 0.5
	# Paredes de fora (ocas: agora dá para entrar)
	caixa(self, p + Vector3(0, 5, 4.25), Vector3(20, 10, esp), COR_PALACIO, true, Vector3.ZERO, Materiais.PEDRA, TORTO, 1.3)
	caixa(self, p + Vector3(0, 5, -4.25), Vector3(20, 10, esp), COR_PALACIO, true, Vector3.ZERO, Materiais.PEDRA, TORTO, 1.3)
	caixa(self, p + Vector3(-9.75, 5, 0), Vector3(esp, 10, 8.0), COR_PALACIO, true, Vector3.ZERO, Materiais.PEDRA, TORTO, 1.3)
	# parede leste com a porta da cozinha (z -50.3 a -48.7, 2,6 m de altura)
	caixa(self, Vector3(9.75, y0 + 5, -50.65), Vector3(esp, 10, 0.7), COR_PALACIO, true, Vector3.ZERO, Materiais.PEDRA, TORTO, 1.3)
	caixa(self, Vector3(9.75, y0 + 5, -45.85), Vector3(esp, 10, 5.7), COR_PALACIO, true, Vector3.ZERO, Materiais.PEDRA, TORTO, 1.3)
	caixa(self, Vector3(9.75, y0 + 6.3, -49.5), Vector3(esp, 7.4, 1.6), COR_PALACIO, true, Vector3.ZERO, Materiais.PEDRA, TORTO, 1.3)
	caixa(self, Vector3(10.05, y0 + 1.3, -49.5), Vector3(0.1, 2.7, 1.9), COR_MADEIRA_ESCURA, false, Vector3.ZERO, Materiais.MADEIRA, TORTO)
	caixa(self, Vector3(10.6, y0 + 2.75, -49.5), Vector3(1.2, 0.12, 2.2), COR_TELHA_COZINHA, false, Vector3.ZERO, Materiais.TELHA, TORTO)
	# Teto e rodapé escuro (só por fora)
	caixa(self, p + Vector3(0, 10.15, 0), Vector3(20, 0.3, 9), COR_PALACIO, true, Vector3.ZERO, Materiais.PEDRA, TORTO, 1.3)
	for lado in [-1.0, 1.0]:
		caixa(self, p + Vector3(0, 0.5, lado * 4.55), Vector3(20.3, 1.0, 0.2), COR_PEDRA_ESCURA, false, Vector3.ZERO, Materiais.PEDRA, TORTO, 0.6)
		caixa(self, p + Vector3(lado * 10.05, 0.5, 0), Vector3(0.2, 1.0, 9.3), COR_PEDRA_ESCURA, false, Vector3.ZERO, Materiais.PEDRA, TORTO, 0.6)

	# ---------------- Térreo: salão e cozinha ----------------
	_marcar_retangulo(Rect2(-10, -51.5, 20, 9))     # nada de grama aqui dentro
	caixa(self, Vector3(0, y0 + 0.012, -47), Vector3(19, 0.02, 8), Color("#cfc0a4"), false, Vector3.ZERO, Materiais.PEDRA, 0.0, 0.6)
	caixa(self, Vector3(-2, y0 + 0.02, -47), Vector3(14, 0.04, 2.2), Color("#a02a4a"), false, Vector3.ZERO, Materiais.TECIDO)
	caixa(self, Vector3(-2, y0 + 0.025, -47), Vector3(13.4, 0.04, 1.7), Color("#c8384e"), false, Vector3.ZERO, Materiais.TECIDO)
	for x in [-6.5, -3.0, 0.5]:
		cilindro(self, Vector3(x, y0 + 2.35, -48.6), 0.38, 0.32, 4.7, COR_PEDRA, true, 14, Materiais.PEDRA, TORTO, 0.6)
		cilindro(self, Vector3(x, y0 + 0.15, -48.6), 0.5, 0.5, 0.3, COR_PEDRA_ESCURA, false, 14)
	# trono vazio no fundo do salão
	caixa(self, Vector3(-4.75, y0 + 0.2, -50.3), Vector3(3, 0.4, 1.2), COR_PEDRA_ESCURA, true, Vector3.ZERO, Materiais.PEDRA, TORTO)
	caixa(self, Vector3(-4.75, y0 + 1.3, -50.6), Vector3(1.1, 1.8, 0.3), Color("#a02a4a"), true, Vector3.ZERO, Materiais.TECIDO, TORTO)
	caixa(self, Vector3(-4.75, y0 + 0.75, -50.25), Vector3(1.1, 0.3, 0.8), Color("#a02a4a"), true, Vector3.ZERO, Materiais.TECIDO, TORTO)
	esfera(self, Vector3(-4.75, y0 + 2.35, -50.6), 0.22, Color("#f0c050"))
	for x in [-8.0, -1.5]:
		caixa(self, Vector3(x, y0 + 2.6, -50.95), Vector3(1.3, 3.6, 0.05), Color("#3f5aa8"), false, Vector3.ZERO, Materiais.TECIDO, 0.2)
		caixa(self, Vector3(x, y0 + 3.3, -50.9), Vector3(0.5, 0.5, 0.03), Color("#f0c050"), false)
	# cozinha: balcão, barris, sacos e a lareira (esconderijo atrás dos barris)
	caixa(self, Vector3(6.5, y0 + 0.45, -47.2), Vector3(3.0, 0.9, 0.9), COR_MADEIRA, true, Vector3.ZERO, Materiais.MADEIRA, TORTO)
	for i in 3:
		esfera(self, Vector3(5.6 + i * 0.8, y0 + 1.0, -47.2), 0.14, [Color("#e8c060"), Color("#c84a3a"), Color("#7ab83e")][i])
	for b in [Vector3(4.6, 0, -50.4), Vector3(5.45, 0, -50.5), Vector3(5.0, 0, -49.7)]:
		cilindro(self, Vector3(b.x, y0 + 0.5, b.z), 0.36, 0.36, 1.0, COR_MADEIRA, true, 12, Materiais.MADEIRA, TORTO)
		cilindro(self, Vector3(b.x, y0 + 0.5, b.z), 0.38, 0.38, 0.08, COR_FERRO, false, 12)
	_esconderijo(Vector3(5.0, y0 + 0.6, -50.0))
	caixa(self, Vector3(7.6, y0 + 0.6, -50.75), Vector3(1.6, 1.2, 0.5), COR_PEDRA_ESCURA, true, Vector3.ZERO, Materiais.PEDRA, TORTO)
	var fogo := BoxMesh.new()
	fogo.size = Vector3(0.9, 0.45, 0.1)
	peca(self, fogo, Vector3(7.6, y0 + 0.45, -50.48), mat_fogo)
	_luz(Vector3(7.6, y0 + 1.0, -49.9), Color("#ff8a3a"), 6.0, 1.4)

	# Escada: sobe encostada na parede da frente, do leste para o oeste.
	rampa(Vector3(5.0, y0, -43.8), Vector3(-6.0, y0 + 5.0, -43.8), 1.5, COR_PEDRA, Materiais.PEDRA, false, 0.5)

	# ---------------- Andar de cima (y 9) ----------------
	var y1 := y0 + 5.0
	caixa(self, Vector3(0, y1 - 0.15, -47.8), Vector3(19, 0.3, 6.4), COR_PALACIO_DENTRO, true, Vector3.ZERO, Materiais.PEDRA, 0.0, 1.0)
	caixa(self, Vector3(7.25, y1 - 0.15, -43.8), Vector3(4.5, 0.3, 1.6), COR_PALACIO_DENTRO, true, Vector3.ZERO, Materiais.PEDRA, 0.0, 1.0)
	caixa(self, Vector3(-7.75, y1 - 0.15, -43.8), Vector3(3.5, 0.3, 1.6), COR_PALACIO_DENTRO, true, Vector3.ZERO, Materiais.PEDRA, 0.0, 1.0)   # patamar
	caixa(self, Vector3(-0.4, y1 + 0.45, -44.68), Vector3(10.8, 0.9, 0.15), COR_MADEIRA, true, Vector3.ZERO, Materiais.MADEIRA, TORTO)   # corrimão
	caixa(self, Vector3(-1.0, y1 + 0.03, -45.6), Vector3(16, 0.04, 1.1), Color("#3f5aa8"), false, Vector3.ZERO, Materiais.TECIDO)
	# o quarto da torre: paredes com uma porta no meio
	caixa(self, Vector3(-3, y1 + 2.5, -48.75), Vector3(0.3, 5, 4.5), COR_PALACIO_DENTRO, true, Vector3.ZERO, Materiais.PEDRA, TORTO, 1.0)
	caixa(self, Vector3(3, y1 + 2.5, -48.75), Vector3(0.3, 5, 4.5), COR_PALACIO_DENTRO, true, Vector3.ZERO, Materiais.PEDRA, TORTO, 1.0)
	caixa(self, Vector3(-1.85, y1 + 2.5, -46.5), Vector3(2.3, 5, 0.3), COR_PALACIO_DENTRO, true, Vector3.ZERO, Materiais.PEDRA, TORTO, 1.0)
	caixa(self, Vector3(1.85, y1 + 2.5, -46.5), Vector3(2.3, 5, 0.3), COR_PALACIO_DENTRO, true, Vector3.ZERO, Materiais.PEDRA, TORTO, 1.0)
	caixa(self, Vector3(0, y1 + 3.7, -46.5), Vector3(1.4, 2.6, 0.3), COR_PALACIO_DENTRO, true, Vector3.ZERO, Materiais.PEDRA, TORTO, 1.0)
	caixa(self, Vector3(-0.7, y1 + 1.2, -46.15), Vector3(0.08, 2.4, 0.9), COR_MADEIRA_ESCURA, false, Vector3(0, deg_to_rad(-70), 0), Materiais.MADEIRA, TORTO)
	# dentro do quarto: cama, penteadeira, janela e uma vela
	caixa(self, Vector3(-1.8, y1 + 0.3, -50.1), Vector3(1.4, 0.6, 1.7), Color("#f2e4c8"), true, Vector3.ZERO, Materiais.TECIDO, TORTO)
	caixa(self, Vector3(-1.8, y1 + 0.62, -49.75), Vector3(1.3, 0.06, 1.0), Color("#c86a9a"), false, Vector3.ZERO, Materiais.TECIDO, TORTO)
	caixa(self, Vector3(2.2, y1 + 0.45, -50.5), Vector3(1.0, 0.9, 0.5), COR_MADEIRA, true, Vector3.ZERO, Materiais.MADEIRA, TORTO)
	placa(self, Vector3(0.6, y1 + 2.3, -50.97), Vector2(0.9, 1.4), mat_janela)
	esfera(self, Vector3(2.2, y1 + 1.05, -50.5), 0.06, Color.WHITE, 1.0, mat_lampada)
	_luz(Vector3(1.6, y1 + 1.8, -49.6), Color("#ffb0c8"), 5.0, 1.3)
	# biblioteca (oeste) e quarto de vestidos (leste): cortinas para se esconder
	caixa(self, Vector3(-9.2, y1 + 1.2, -48.5), Vector3(0.5, 2.4, 3.2), COR_MADEIRA_ESCURA, true, Vector3.ZERO, Materiais.MADEIRA, TORTO)
	for i in 4:
		caixa(self, Vector3(-8.9, y1 + 0.5 + i * 0.55, -48.5), Vector3(0.1, 0.4, 2.9), [Color("#8a2a3a"), Color("#3f5aa8"), Color("#4a7a3a"), Color("#a8803a")][i], false, Vector3.ZERO, Materiais.TECIDO, 0.15)
	for x in [-6.6, 6.6]:
		caixa(self, Vector3(x, y1 + 1.6, -50.85), Vector3(1.6, 3.2, 0.12), Color("#a02a4a"), false, Vector3.ZERO, Materiais.TECIDO, 0.25)
		_esconderijo(Vector3(x, y1 + 0.6, -50.2))
	caixa(self, Vector3(8.9, y1 + 1.1, -48.3), Vector3(0.9, 2.2, 1.6), COR_MADEIRA, true, Vector3.ZERO, Materiais.MADEIRA, TORTO)

	# janelas por dentro e luzes de velas
	for z in [-49.0, -45.5]:
		placa(self, Vector3(-9.48, y0 + 2.6, z), Vector2(0.8, 1.2), mat_janela, Vector3(0, PI * 0.5, 0))
		placa(self, Vector3(-9.48, y1 + 2.4, z), Vector2(0.8, 1.2), mat_janela, Vector3(0, PI * 0.5, 0))
	for l in [Vector3(-6, y0 + 3.6, -46.5), Vector3(1, y0 + 3.6, -46.0), Vector3(-6, y1 + 3.4, -47.5), Vector3(6, y1 + 3.4, -47.5)]:
		_luz(l, Color("#ffc07a"), 8.0, 1.1)
		esfera(self, l + Vector3(0, 0.35, 0), 0.08, Color.WHITE, 1.0, mat_lampada)
		caixa(self, l + Vector3(0, 0.85, 0), Vector3(0.03, 1.0, 0.03), COR_FERRO, false)


const COR_TELHA_COZINHA := Color("#8c4a30")


func _luz(pos: Vector3, cor: Color, alcance: float, energia: float) -> void:
	var luz := OmniLight3D.new()
	luz.light_color = cor
	luz.omni_range = alcance
	luz.light_energy = energia
	luz.omni_attenuation = 1.2
	luz.position = pos
	add_child(luz)


func _esconderijo(pos: Vector3) -> void:
	var area := Esconderijo.new()
	area.position = pos
	add_child(area)


## Grade de ferro fechando o portão do castelo (desde que a princesa foi trancada).
func _grade_do_portao(base: Vector3, largura: float, alt: float) -> void:
	var n := int(largura / 0.45)
	for i in n + 1:
		var x := -largura * 0.5 + largura * float(i) / float(n)
		cilindro(self, base + Vector3(x, alt * 0.5, 0), 0.05, 0.05, alt, COR_FERRO, false, 6)
		cone(self, base + Vector3(x, 0.08, 0), 0.07, 0.16, COR_FERRO)
	for y in [0.9, 2.2, 3.5]:
		caixa(self, base + Vector3(0, y, 0), Vector3(largura, 0.1, 0.1), COR_FERRO, false)
	parede_invisivel(base + Vector3(0, alt * 0.5, 0), Vector3(largura, alt, 0.4))


## Barricadas que o rei manda pôr nas subidas principais depois da cutscene.
## Assim o caminho fica mais longo: é preciso dar a volta pelas rampas laterais.
func barricadas() -> void:
	for b in [Vector3(0, 2, 12.9), Vector3(0, 4, -12.9)]:
		var largura := 7.4
		caixa(self, b + Vector3(0, 1.2, 0), Vector3(largura, 2.4, 0.2), COR_MADEIRA, true, Vector3.ZERO, Materiais.MADEIRA, BEM_TORTO)
		for i in 5:
			var x := -largura * 0.5 + 0.2 + i * (largura - 0.4) / 4.0
			caixa(self, b + Vector3(x, 1.35, 0.15), Vector3(0.22, 2.7, 0.22), COR_MADEIRA_ESCURA, false, Vector3.ZERO, Materiais.MADEIRA, BEM_TORTO)
		for s in [-1.0, 1.0]:
			caixa(self, b + Vector3(s * 1.8, 1.2, 0.22), Vector3(3.6, 0.16, 0.1), COR_MADEIRA_ESCURA, false, Vector3(0, 0, s * 0.55), Materiais.MADEIRA, BEM_TORTO)
		caixa(self, b + Vector3(0, 1.9, 0.3), Vector3(1.4, 0.6, 0.05), Color("#a02a4a"), false, Vector3.ZERO, Materiais.TECIDO, 0.15)
		esfera(self, b + Vector3(0, 1.9, 0.34), 0.16, Color("#f0c050"), 0.3)


func _muro(centro_base: Vector3, tam: Vector3) -> void:
	caixa(self, centro_base + Vector3(0, tam.y * 0.5, 0), tam, COR_PEDRA, true, Vector3.ZERO, Materiais.PEDRA, TORTO, 1.1)
	caixa(self, centro_base + Vector3(0, 0.4, 0), tam + Vector3(0.2, -tam.y + 0.8, 0.2), COR_PEDRA_ESCURA, false, Vector3.ZERO, Materiais.PEDRA, TORTO, 0.7)
	var comprido_em_x := tam.x > tam.z
	var comp := tam.x if comprido_em_x else tam.z
	var n := int(comp / 1.6)
	for i in n:
		var d := -comp * 0.5 + 0.8 + i * 1.6
		var off := Vector3(d, tam.y + 0.35, 0) if comprido_em_x else Vector3(0, tam.y + 0.35, d)
		var tam_ameia := Vector3(0.8, 0.7, tam.z + 0.1) if comprido_em_x else Vector3(tam.x + 0.1, 0.7, 0.8)
		caixa(self, centro_base + off, tam_ameia, COR_PEDRA, false, Vector3.ZERO, Materiais.PEDRA, TORTO, 0.6)


func torre(base: Vector3, raio: float, alt: float, cor_telhado: Color) -> void:
	cilindro(self, base + Vector3(0, alt * 0.5, 0), raio, raio * 0.92, alt, COR_PEDRA, true, 20, Materiais.PEDRA, TORTO, 0.8)
	cilindro(self, base + Vector3(0, alt + 0.25, 0), raio + 0.3, raio + 0.3, 0.5, COR_PEDRA_ESCURA, false, 20, Materiais.PEDRA, TORTO, 0.5)
	cilindro(self, base + Vector3(0, alt + 0.5 + raio * 1.0, 0), raio + 0.45, 0.0, raio * 2.0, cor_telhado, false, 20, Materiais.TELHA, TORTO)
	caixa(self, base + Vector3(0, alt + raio * 2.0 + 1.0, 0), Vector3(0.06, 1.0, 0.06), COR_FERRO, false)
	caixa(self, base + Vector3(0.35, alt + raio * 2.0 + 1.3, 0), Vector3(0.7, 0.4, 0.03), Color("#f0c050"), false, Vector3.ZERO, Materiais.TECIDO, 0.15)
	placa(self, base + Vector3(0, alt * 0.7, raio * 0.95 + 0.03), Vector2(0.45, 0.8), mat_janela)


# =========================================================================
#  Vegetação, lampiões e esconderijos (chamados também pelo main.gd)
# =========================================================================

func _copa(pos: Vector3, raio: float, achatar: float, mat: Material) -> void:
	_copa_em(self, pos, raio, achatar, mat)


func _copa_em(pai: Node3D, pos: Vector3, raio: float, achatar: float, mat: Material) -> void:
	var m := SphereMesh.new()
	m.radius = raio
	m.height = raio * 2.0 * achatar
	m.radial_segments = 22
	m.rings = 12
	peca(pai, m, pos, mat)


func arvore(pos: Vector3, tipo: String) -> void:
	if tipo == "cipreste":
		var mat := Materiais.folhagem(Color("#173f26"), Color("#6a9a3a"), 0.3)
		peca(self, _tronco_malha(0.2, 0.14, 1.2), pos + Vector3(0, 0.6, 0), mat_tronco, _forma_tronco(0.25, 1.2))
		_copa(pos + Vector3(0, 2.8, 0), 0.95, 2.4, mat)
		_marcar_retangulo(Rect2(pos.x - 1, pos.z - 1, 2, 2))
		return
	var mat_folha := Materiais.folhagem(COR_FOLHA_BASE, COR_FOLHA_TOPO.lerp(Color("#c8d050"), _rng.randf() * 0.4))
	var tronco := peca(self, _tronco_malha(0.32, 0.18, 2.6), pos + Vector3(0, 1.3, 0), mat_tronco, _forma_tronco(0.3, 2.6))
	tronco.rotation = Vector3(_rng.randf_range(-0.12, 0.12), _rng.randf() * TAU, _rng.randf_range(-0.12, 0.12))
	_copa(pos + Vector3(0, 3.1, 0), 1.6, 0.8, mat_folha)
	_copa(pos + Vector3(0.9, 2.6, 0.4), 1.0, 0.85, mat_folha)
	_copa(pos + Vector3(-0.8, 2.75, -0.5), 1.1, 0.85, mat_folha)
	_copa(pos + Vector3(0.1, 3.9, -0.2), 0.95, 0.85, mat_folha)
	_marcar_retangulo(Rect2(pos.x - 1.2, pos.z - 1.2, 2.4, 2.4))


func _tronco_malha(r_baixo: float, r_cima: float, alt: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = r_baixo
	m.top_radius = r_cima
	m.height = alt
	m.radial_segments = 10
	m.rings = 6
	return m


func _forma_tronco(r: float, alt: float) -> CylinderShape3D:
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = alt
	return s


func lampiao(pos: Vector3) -> void:
	cilindro(self, pos + Vector3(0, 1.4, 0), 0.1, 0.08, 2.8, COR_MADEIRA_ESCURA, true, 8, Materiais.MADEIRA, 0.06)
	cilindro(self, pos + Vector3(0, 0.15, 0), 0.28, 0.32, 0.3, COR_PEDRA_ESCURA, false, 10, Materiais.PEDRA, 0.0, 0.3)
	caixa(self, pos + Vector3(0.25, 2.75, 0), Vector3(0.6, 0.08, 0.08), COR_FERRO, false)
	var vidro := BoxMesh.new()
	vidro.size = Vector3(0.3, 0.4, 0.3)
	peca(self, vidro, pos + Vector3(0.5, 2.4, 0), mat_lampada)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			caixa(self, pos + Vector3(0.5 + sx * 0.16, 2.4, sz * 0.16), Vector3(0.04, 0.46, 0.04), COR_FERRO, false)
	cone(self, pos + Vector3(0.5, 2.72, 0), 0.26, 0.26, COR_FERRO)
	caixa(self, pos + Vector3(0.5, 2.62, 0), Vector3(0.02, 0.2, 0.02), COR_FERRO, false)
	var luz := OmniLight3D.new()
	luz.light_color = Color("#ffae5a")
	luz.omni_range = 8.0
	luz.omni_attenuation = 1.3
	luz.light_volumetric_fog_energy = 2.0
	luz.position = pos + Vector3(0.5, 2.35, 0)
	add_child(luz)
	dia_noite.registrar_lampiao(luz, pos)


func arbusto(pos: Vector3) -> void:
	var mat := Materiais.folhagem(Color("#1f4a26"), Color("#7ab83e"), 0.5)
	for i in 3:
		var a := TAU * i / 3.0 + _rng.randf() * 0.6
		var r := _rng.randf_range(0.65, 0.85)
		var off := Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.25, 0.5)
		_copa(pos + off + Vector3(0, r * 0.55, 0), r, 0.85, mat)
	if _rng.randf() < 0.5:
		var flores := [Color("#f4f0f0"), Color("#e8406a"), Color("#f0c030")]
		var cor_flor: Color = flores[_rng.randi_range(0, 2)]
		for i in 6:
			var a := _rng.randf() * TAU
			esfera(self, pos + Vector3(cos(a) * 0.7, _rng.randf_range(0.5, 1.0), sin(a) * 0.7), 0.07, cor_flor)
	var area := Esconderijo.new()
	area.position = pos + Vector3(0, 0.6, 0)
	add_child(area)


# =========================================================================
#  Ilhas distantes no horizonte (recortes pintados)
# =========================================================================

func _cenario_de_fundo() -> void:
	var shader: Shader = load("res://shaders/recorte_papelao.gdshader")
	var a := _recorte_montanha(shader, 280.0, 34.0, 1.3, Color("#8a7aa8"), Color("#ffb45a"))
	a.position = Vector3(30, FUNDO_MAR, -150)
	var b := _recorte_montanha(shader, 220.0, 22.0, 4.1, Color("#6a8a8a"), Color("#ff9a6a"))
	b.position = Vector3(-40, FUNDO_MAR, -125)
	var c := _recorte_montanha(shader, 120.0, 16.0, 7.7, Color("#5a7a62"), Color("#7ad0a0"))
	c.position = Vector3(-120, FUNDO_MAR, -40)
	c.rotation.y = PI * 0.42
	var d := _recorte_montanha(shader, 140.0, 20.0, 9.9, Color("#7a7a9a"), Color("#ffb45a"))
	d.position = Vector3(130, FUNDO_MAR, -20)
	d.rotation.y = -PI * 0.45


func _recorte_montanha(shader: Shader, largura: float, alt: float, semente: float, cor: Color, brilho: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var passos := int(largura / 1.5)
	var pontos: Array[Vector3] = []
	for i in passos + 1:
		var x := -largura * 0.5 + largura * float(i) / float(passos)
		var borda := smoothstep(0.0, 0.18, 0.5 - absf(x / largura))
		var y := alt * borda * (0.55 + 0.25 * sin(x * 0.045 + semente) + 0.13 * sin(x * 0.13 + semente * 2.3) + 0.07 * sin(x * 0.4 + semente * 5.1))
		pontos.append(Vector3(x, maxf(y, 0.0), 0))
	for i in passos:
		var p0 := pontos[i]
		var p1 := pontos[i + 1]
		for v in [Vector3(p0.x, 0, 0), p0, p1, Vector3(p0.x, 0, 0), p1, Vector3(p1.x, 0, 0)]:
			st.set_normal(Vector3(0, 0, 1))
			st.set_uv(Vector2((v as Vector3).x / largura + 0.5, (v as Vector3).y / alt))
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("cor_base", cor)
	m.set_shader_parameter("cor_brilho", brilho)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	dia_noite.materiais_recorte.append(m)
	return mi
