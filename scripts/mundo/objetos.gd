class_name Objetos
extends RefCounted
## Objetos pequenos feitos por código, no mesmo estilo anime dos personagens
## (cor chapada, sombra de desenho e contorno). Para usar:
##
##   var pao := Objetos.pao()
##   aurora.figura.segurar(pao, 1)        # coloca na mão direita
##
## Para criar um objeto novo, copie a função pao() e troque as peças.

const COR_CASCA := Color("#d08a3a")
const COR_CASCA_ESCURA := Color("#a8602a")
const COR_MIOLO := Color("#f8e6b8")
const COR_ACUCAR := Color("#fff8ec")


## Pão doce redondo, já partido em duas metades ("metade_a" e "metade_b")
## encostadas uma na outra. Dá para entregar uma metade a outra pessoa.
static func pao() -> Node3D:
	var pao := Node3D.new()
	pao.name = "Pao"
	for lado in [1.0, -1.0]:
		var metade := _metade_de_pao(lado)
		metade.name = "metade_a" if lado > 0.0 else "metade_b"
		metade.position = Vector3(lado * 0.003, 0, 0)
		pao.add_child(metade)
	return pao


## Meio pão: uma cúpula de casca dourada com o miolo à mostra no corte.
static func _metade_de_pao(lado: float) -> Node3D:
	var n := Node3D.new()
	var r := 0.058
	var cupula := SphereMesh.new()
	cupula.radius = r
	cupula.height = r * 2.0
	cupula.is_hemisphere = true
	cupula.radial_segments = 20
	cupula.rings = 8
	var casca := _peca(n, cupula, Figura._mat(COR_CASCA))
	casca.rotation.z = -lado * PI * 0.5      # a cúpula aponta para fora do corte
	casca.scale = Vector3(1.0, 1.35, 0.92)    # pão alongado e um pouco achatado
	# o miolo, no lado do corte
	var corte := CylinderMesh.new()
	corte.top_radius = r * 0.97
	corte.bottom_radius = r * 0.97
	corte.height = 0.004
	corte.radial_segments = 20
	var miolo := _peca(n, corte, Figura._mat(COR_MIOLO, false))
	miolo.rotation.z = PI * 0.5
	miolo.scale = Vector3(1.0, 1.0, 0.92)
	miolo.position.x = lado * 0.001
	# casca mais tostada em cima, com dois cortes de padeiro e açúcar
	var topo := SphereMesh.new()
	topo.radius = r * 0.62
	topo.height = r * 0.5
	topo.radial_segments = 14
	topo.rings = 6
	var tostado := _peca(n, topo, Figura._mat(COR_CASCA_ESCURA, false))
	tostado.position = Vector3(lado * r * 0.55, r * 0.62, 0)
	tostado.scale = Vector3(1.4, 1.0, 1.0)
	var risco := BoxMesh.new()
	risco.size = Vector3(0.006, 0.004, r * 1.1)
	var marca := _peca(n, risco, Figura._mat(COR_MIOLO, false))
	marca.position = Vector3(lado * r * 0.6, r * 0.9, 0)
	marca.rotation.x = 0.15
	for i in 5:
		var grao := SphereMesh.new()
		grao.radius = 0.0045
		grao.height = 0.009
		grao.radial_segments = 6
		grao.rings = 3
		var a := i * 1.3
		var p := _peca(n, grao, Figura._mat(COR_ACUCAR, false))
		p.position = Vector3(lado * (0.02 + (i % 3) * 0.02), r * 0.86, sin(a) * 0.025)
	return n


static func _peca(pai: Node3D, malha: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


# =========================================================================
#  Ferramentas e coisas do dia a dia (os trabalhadores seguram na mão)
# =========================================================================
# A mão fica na origem do objeto. O braço pendurado aponta para -Y e a frente
# do personagem é +Z, então "para frente e para baixo" é (0, -1, 1).

const COR_CABO := Color("#9a6a3a")
const COR_FERRO_FERRAMENTA := Color("#6a6a74")
const COR_PALHA := Color("#e0b860")
const COR_PANO := Color("#e8dcc0")


## Devolve o objeto pelo nome usado no mapa.json ("segurar": "enxada").
static func por_nome(nome: String) -> Node3D:
	match nome:
		"enxada": return enxada()
		"cesto": return cesto()
		"balde": return balde()
		"vassoura": return vassoura()
		"martelo": return martelo()
		"vara": return vara_de_pesca()
		"saco": return saco()
		"caixote": return caixote()
		"tigela": return tigela()
		"bebe": return bebe()
		"concha": return concha()
		"pao": return pao()
	return null


## Cabo reto saindo da mão na direção "dir" (em coordenadas do braço).
static func _cabo(pai: Node3D, dir: Vector3, comprimento: float, raio: float, atras: float, cor: Color) -> Node3D:
	var eixo := Node3D.new()
	pai.add_child(eixo)
	eixo.basis = _base_olhando(dir.normalized())
	var m := CylinderMesh.new()
	m.top_radius = raio
	m.bottom_radius = raio
	m.height = comprimento
	m.radial_segments = 8
	m.rings = 1
	var mi := _peca(eixo, m, Figura._mat(cor))
	mi.position.y = comprimento * 0.5 - atras
	return eixo


## Uma base cujo eixo Y aponta para "dir".
static func _base_olhando(dir: Vector3) -> Basis:
	var y := dir
	var x := Vector3.RIGHT if absf(y.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var z := x.cross(y).normalized()
	x = y.cross(z).normalized()
	return Basis(x, y, z)


static func _caixinha(pai: Node3D, pos: Vector3, tam: Vector3, cor: Color) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = tam
	var mi := _peca(pai, m, Figura._mat(cor))
	mi.position = pos
	return mi


static func _bola(pai: Node3D, pos: Vector3, r: float, cor: Color, contorno: bool = true) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 12
	m.rings = 6
	var mi := _peca(pai, m, Figura._mat(cor, contorno))
	mi.position = pos
	return mi


static func _tubo(pai: Node3D, pos: Vector3, r_baixo: float, r_cima: float, alt: float, cor: Color) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = r_baixo
	m.top_radius = r_cima
	m.height = alt
	m.radial_segments = 12
	m.rings = 1
	var mi := _peca(pai, m, Figura._mat(cor))
	mi.position = pos
	return mi


static func enxada() -> Node3D:
	var n := Node3D.new()
	n.name = "Enxada"
	var eixo := _cabo(n, Vector3(0, -0.55, 1.0), 1.25, 0.018, 0.3, COR_CABO)
	# lâmina na ponta, de lado para o chão
	var lamina := _caixinha(eixo, Vector3(0, 0.95, 0.06), Vector3(0.16, 0.03, 0.13), COR_FERRO_FERRAMENTA)
	lamina.rotation.x = 0.3
	return n


static func vassoura() -> Node3D:
	var n := Node3D.new()
	n.name = "Vassoura"
	var eixo := _cabo(n, Vector3(0, -1.0, 0.55), 1.2, 0.016, 0.3, COR_CABO)
	var palha := _tubo(eixo, Vector3(0, 0.98, 0), 0.03, 0.11, 0.28, COR_PALHA)
	palha.scale.z = 0.4
	return n


static func martelo() -> Node3D:
	var n := Node3D.new()
	n.name = "Martelo"
	var eixo := _cabo(n, Vector3(0, -0.2, 1.0), 0.32, 0.014, 0.05, COR_CABO)
	var cabeca := _caixinha(eixo, Vector3(0, 0.26, 0), Vector3(0.05, 0.05, 0.13), COR_FERRO_FERRAMENTA)
	cabeca.rotation.y = PI * 0.5
	return n


static func vara_de_pesca() -> Node3D:
	var n := Node3D.new()
	n.name = "Vara"
	_cabo(n, Vector3(0, 0.45, 1.0), 2.2, 0.012, 0.3, Color("#c8a060"))
	# a linha cai da ponta (que fica a 1,9 m da mão, na direção do cabo)
	var ponta := Vector3(0, 0.45, 1.0).normalized() * 1.9
	_tubo(n, ponta - Vector3(0, 0.8, 0), 0.004, 0.004, 1.6, Color("#f0f0f0"))
	return n


static func cesto() -> Node3D:
	var n := Node3D.new()
	n.name = "Cesto"
	var corpo := _tubo(n, Vector3(0, -0.14, 0.04), 0.13, 0.17, 0.2, COR_PALHA.darkened(0.15))
	corpo.scale.z = 0.8
	var alca := _tubo(n, Vector3(0, -0.02, 0.04), 0.012, 0.012, 0.22, COR_PALHA.darkened(0.3))
	alca.rotation.x = PI * 0.5
	for i in 4:
		_bola(n, Vector3(-0.06 + i * 0.04, -0.03, 0.04 + (i % 2) * 0.04), 0.035, [Color("#e8c040"), Color("#c83a2a"), Color("#8ac040"), Color("#e8c040")][i], false)
	return n


static func balde() -> Node3D:
	var n := Node3D.new()
	n.name = "Balde"
	_tubo(n, Vector3(0, -0.17, 0), 0.1, 0.13, 0.22, Color("#8a6a48"))
	_tubo(n, Vector3(0, -0.1, 0), 0.132, 0.132, 0.02, Color("#4a4a50"))
	var agua := _tubo(n, Vector3(0, -0.07, 0), 0.12, 0.12, 0.005, Color("#5a9ad0"))
	agua.material_override = Figura._mat(Color("#6aaae0"), false, 0.4)
	return n


static func saco() -> Node3D:
	var n := Node3D.new()
	n.name = "Saco"
	var s := _bola(n, Vector3(0, 0.05, 0.16), 0.2, COR_PANO.darkened(0.08))
	s.scale = Vector3(1.1, 1.3, 0.85)
	_tubo(n, Vector3(0, 0.33, 0.16), 0.04, 0.06, 0.08, COR_PANO.darkened(0.2))
	return n


static func caixote() -> Node3D:
	var n := Node3D.new()
	n.name = "Caixote"
	_caixinha(n, Vector3(-0.03, 0.06, 0.2), Vector3(0.42, 0.3, 0.32), Color("#a07a4a"))
	for i in 3:
		_bola(n, Vector3(-0.13 + i * 0.1, 0.24, 0.2), 0.05, Color("#e07030"), false)
	return n


static func tigela() -> Node3D:
	var n := Node3D.new()
	n.name = "Tigela"
	var t := SphereMesh.new()
	t.radius = 0.08
	t.height = 0.08
	t.is_hemisphere = true
	t.radial_segments = 14
	t.rings = 4
	var mi := _peca(n, t, Figura._mat(Color("#b07a4a")))
	mi.rotation.x = PI
	mi.position = Vector3(0, -0.02, 0.08)
	var sopa := _tubo(n, Vector3(0, -0.025, 0.08), 0.07, 0.07, 0.006, Color("#d89a4a"))
	sopa.material_override = Figura._mat(Color("#e0a050"), false)
	return n


## Um bebê enrolado num pano, no colo (use com o gesto "ninar").
static func bebe() -> Node3D:
	var n := Node3D.new()
	n.name = "Bebe"
	var pano := _bola(n, Vector3(0.12, 0.0, 0.06), 0.13, Color("#f4e0c8"))
	pano.scale = Vector3(1.6, 0.8, 0.9)
	_bola(n, Vector3(0.3, 0.04, 0.06), 0.065, Color("#ffd8c0"))
	_bola(n, Vector3(0.31, 0.08, 0.06), 0.05, Color("#e8c8a8"))
	return n


static func concha() -> Node3D:
	var n := Node3D.new()
	n.name = "Concha"
	var eixo := _cabo(n, Vector3(0, -1.0, 0.25), 0.5, 0.012, 0.05, Color("#7a6a5a"))
	var c := SphereMesh.new()
	c.radius = 0.05
	c.height = 0.05
	c.is_hemisphere = true
	c.radial_segments = 10
	c.rings = 3
	var mi := _peca(eixo, c, Figura._mat(Color("#7a6a5a")))
	mi.rotation.x = PI
	mi.position.y = 0.46
	return n
