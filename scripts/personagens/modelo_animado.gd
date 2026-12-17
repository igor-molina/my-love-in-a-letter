class_name ModeloAnimado
extends Node3D
## Personagem feito no VRoid Studio (arquivo .vrm) animado por código.
##
## O modelo chega em "pose T" (braços abertos). A cada quadro este script
## gira os ossos do esqueleto para criar o andar: coxa, joelho e pé de cada
## perna, quadril balançando, coluna inclinando, braços soltos ao lado do
## corpo balançando ao contrário das pernas, cotovelos levemente dobrados.
## A altura do quadril é calculada pela inclinação das pernas, então o pé de
## apoio fica sempre no chão. Cabelo e saia balançam sozinhos (física de
## molas do próprio VRM). O personagem também pisca.

const PASSO := 0.75          # metros andados a cada passo

# Nomes dos ossos (padrão humanoide da Godot e, como reserva, os nomes do VRoid)
const OSSOS := {
	"quadril": ["Hips", "J_Bip_C_Hips"],
	"coluna": ["Spine", "J_Bip_C_Spine"],
	"peito": ["Chest", "J_Bip_C_Chest"],
	"peito_alto": ["UpperChest", "J_Bip_C_UpperChest"],
	"pescoco": ["Neck", "J_Bip_C_Neck"],
	"cabeca": ["Head", "J_Bip_C_Head"],
	"coxa_e": ["LeftUpperLeg", "J_Bip_L_UpperLeg"],
	"canela_e": ["LeftLowerLeg", "J_Bip_L_LowerLeg"],
	"pe_e": ["LeftFoot", "J_Bip_L_Foot"],
	"coxa_d": ["RightUpperLeg", "J_Bip_R_UpperLeg"],
	"canela_d": ["RightLowerLeg", "J_Bip_R_LowerLeg"],
	"pe_d": ["RightFoot", "J_Bip_R_Foot"],
	"ombro_e": ["LeftShoulder", "J_Bip_L_Shoulder"],
	"braco_e": ["LeftUpperArm", "J_Bip_L_UpperArm"],
	"antebraco_e": ["LeftLowerArm", "J_Bip_L_LowerArm"],
	"mao_e": ["LeftHand", "J_Bip_L_Hand"],
	"ombro_d": ["RightShoulder", "J_Bip_R_Shoulder"],
	"braco_d": ["RightUpperArm", "J_Bip_R_UpperArm"],
	"antebraco_d": ["RightLowerArm", "J_Bip_R_LowerArm"],
	"mao_d": ["RightHand", "J_Bip_R_Hand"],
}

var esqueleto: Skeleton3D
var _osso := {}                 # nome -> índice no esqueleto
var _rest_global: Array[Basis] = []
var _rest_quadril := Vector3.ZERO
var _comp_coxa := 0.4
var _comp_canela := 0.4
var _frente := Basis.IDENTITY   # converte "frente do personagem" para o espaço do esqueleto
var _olhos: Array[Dictionary] = []   # {malha, indice} das formas de piscar
var _ordem: Array[int] = []     # ossos em ordem de pai para filho

var _fase := 0.0
var _vel_suave := 0.0
var _agachar := 0.0
var _respirar := 0.0
var _piscar := 2.5
var _altura_escala := 1.0


## Carrega o .vrm. Retorna false se não deu certo (aí o jogo usa o boneco simples).
func carregar(caminho: String) -> bool:
	var cena := load(caminho) as PackedScene
	if cena == null:
		push_warning("Não consegui abrir o modelo " + caminho)
		return false
	var modelo := cena.instantiate()
	add_child(modelo)
	esqueleto = _achar_esqueleto(modelo)
	if esqueleto == null:
		push_warning("O modelo " + caminho + " não tem esqueleto.")
		return false
	for chave in OSSOS:
		for nome in OSSOS[chave]:
			var i := esqueleto.find_bone(nome)
			if i >= 0:
				_osso[chave] = i
				break
	for chave in ["quadril", "coxa_e", "canela_e", "pe_e", "coxa_d", "canela_d", "pe_d", "braco_e", "braco_d"]:
		if not _osso.has(chave):
			push_warning("O modelo " + caminho + " não tem o osso " + chave)
			return false

	for i in esqueleto.get_bone_count():
		_rest_global.append(esqueleto.get_bone_global_rest(i).basis.orthonormalized())
	_ordenar_ossos()
	_rest_quadril = esqueleto.get_bone_rest(_osso["quadril"]).origin
	var p_coxa := esqueleto.get_bone_global_rest(_osso["coxa_e"]).origin
	var p_canela := esqueleto.get_bone_global_rest(_osso["canela_e"]).origin
	var p_pe := esqueleto.get_bone_global_rest(_osso["pe_e"]).origin
	_comp_coxa = p_coxa.distance_to(p_canela)
	_comp_canela = p_canela.distance_to(p_pe)
	# Para que lado o modelo olha? Olhando para +Z, a perna esquerda fica em +X.
	# Se estiver de costas, viramos o modelo para olhar para a frente do personagem.
	if p_coxa.x < esqueleto.get_bone_global_rest(_osso["coxa_d"]).origin.x:
		_frente = Basis(Vector3.UP, PI)
		(modelo as Node3D).rotation.y = PI
	_altura_escala = maxf(esqueleto.get_bone_global_rest(_osso["quadril"]).origin.y, 0.1)
	_achar_piscar(modelo)
	return true


func _achar_esqueleto(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _achar_esqueleto(c)
		if s:
			return s
	return null


func _achar_piscar(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh:
			for nome in ["Fcl_EYE_Close", "Blink", "blink", "Fcl_EYE_Close_L"]:
				var idx := mi.find_blend_shape_by_name(nome)
				if idx >= 0:
					_olhos.append({"malha": mi, "indice": idx})
					break
	for c in n.get_children():
		_achar_piscar(c)


func _ordenar_ossos() -> void:
	var visitado := {}
	for i in esqueleto.get_bone_count():
		_visitar(i, visitado)


func _visitar(i: int, visitado: Dictionary) -> void:
	if visitado.has(i):
		return
	var pai := esqueleto.get_bone_parent(i)
	if pai >= 0:
		_visitar(pai, visitado)
	visitado[i] = true
	_ordem.append(i)


func _rx(a: float) -> Basis:
	return Basis(Vector3.RIGHT, a)


func animar(delta: float, velocidade: float, agachado: bool) -> void:
	if esqueleto == null:
		return
	_vel_suave = lerpf(_vel_suave, velocidade, 1.0 - exp(-delta * 10.0))
	var v := _vel_suave
	var andando := clampf(v / 3.0, 0.0, 1.0)
	var correndo := clampf((v - 4.5) / 2.0, 0.0, 1.0)
	_agachar = lerpf(_agachar, 1.0 if agachado else 0.0, 1.0 - exp(-delta * 10.0))
	_respirar += delta

	var escala_passo := PASSO * (_altura_escala / 0.9) * (1.0 + correndo * 0.4)
	_fase = fmod(_fase + delta * v / escala_passo * PI, TAU)
	var s := sin(_fase)
	var c := cos(_fase)
	var amp := (0.42 + correndo * 0.25) * andando

	# Rotação de cada osso em relação à pose inicial, no espaço do personagem
	# (+Z = frente, +X = esquerda do personagem).
	var rot := {}
	var torcao := Basis(Vector3.UP, s * 0.12 * andando) * Basis(Vector3.BACK, s * 0.04 * andando)
	rot["quadril"] = torcao

	# Pernas: coxa vai e volta, joelho dobra quando a perna vem para frente.
	var alturas: Array[float] = []
	for lado in ["e", "d"]:
		var sinal := 1.0 if lado == "e" else -1.0
		var balanco := s * sinal
		var vindo := maxf(0.0, c * sinal)                     # perna no ar, vindo para frente
		var coxa := -balanco * amp - 0.75 * _agachar
		var joelho := (0.1 + vindo * (0.55 + correndo * 0.55)) * andando + 1.45 * _agachar
		var canela := coxa + joelho
		var pe := -0.15 * vindo * andando
		rot["coxa_" + lado] = torcao * _rx(coxa)
		rot["canela_" + lado] = torcao * _rx(canela)
		rot["pe_" + lado] = torcao * _rx(pe)
		alturas.append(_comp_coxa * cos(coxa) + _comp_canela * cos(canela))
	var altura_pernas := maxf(alturas[0], alturas[1])
	var descida := (_comp_coxa + _comp_canela) - altura_pernas

	# Tronco: inclina para frente ao andar/correr/agachar e respira parado.
	var inclinacao := 0.05 * andando + correndo * 0.15 + _agachar * 0.35
	var respiracao := sin(_respirar * 2.0) * 0.015 * (1.0 - andando)
	var tronco := Basis(Vector3.UP, -s * 0.08 * andando) * _rx(inclinacao * 0.5 + respiracao)
	rot["coluna"] = tronco
	rot["peito"] = tronco * _rx(inclinacao * 0.3)
	rot["peito_alto"] = rot["peito"]
	rot["pescoco"] = Basis(Vector3.UP, s * 0.05 * andando) * _rx(inclinacao * 0.2)
	rot["cabeca"] = rot["pescoco"] * _rx(-respiracao * 0.5)

	# Braços: descem da pose T e balançam ao contrário das pernas.
	var peito: Basis = rot["peito"]
	for lado in ["e", "d"]:
		var sinal := 1.0 if lado == "e" else -1.0
		var descer := Basis(Vector3.BACK, -sinal * (1.22 - _agachar * 0.15))
		var balanco := s * sinal * amp * 1.1 - correndo * 0.15 * andando
		var cotovelo := 0.18 + andando * 0.2 + correndo * 1.1 + _agachar * 0.3
		rot["ombro_" + lado] = peito
		rot["braco_" + lado] = peito * _rx(balanco) * descer
		rot["antebraco_" + lado] = peito * _rx(balanco - cotovelo) * descer
		rot["mao_" + lado] = rot["antebraco_" + lado]

	_aplicar(rot, descida)

	# Piscar
	_piscar -= delta
	if _piscar < 0.0:
		_piscar = randf_range(2.0, 5.0)
	var fechado := clampf(1.0 - absf(_piscar - 0.08) / 0.08, 0.0, 1.0) if _piscar < 0.16 else 0.0
	for o in _olhos:
		(o["malha"] as MeshInstance3D).set_blend_shape_value(o["indice"], fechado)


## Converte as rotações (espaço do personagem) em poses locais de cada osso.
func _aplicar(rot: Dictionary, descida: float) -> void:
	var por_indice := {}
	for chave in rot:
		if _osso.has(chave):
			por_indice[_osso[chave]] = _frente * (rot[chave] as Basis) * _frente.inverse()
	var atual := {}     # índice -> rotação aplicada (espaço do esqueleto)
	for i in _ordem:
		var pai := esqueleto.get_bone_parent(i)
		var r_pai: Basis = atual.get(pai, Basis.IDENTITY) if pai >= 0 else Basis.IDENTITY
		var r: Basis = por_indice.get(i, r_pai)
		atual[i] = r
		var g: Basis = r * _rest_global[i]
		var local := g
		if pai >= 0:
			local = (r_pai * _rest_global[pai]).inverse() * g
		esqueleto.set_bone_pose_rotation(i, local.get_rotation_quaternion())
	var q: int = _osso["quadril"]
	esqueleto.set_bone_pose_position(q, _rest_quadril - Vector3(0, descida, 0))
