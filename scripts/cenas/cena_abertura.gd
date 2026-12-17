class_name CenaAbertura
extends Node
## Cutscene de abertura.
##
## Zaion e Aurora já são amigos há tempos e se encontram escondidos no poço da
## Vila Baixa. Ele é apaixonado por ela; ela gosta dele, mas não fica claro se
## é como amigo ou algo a mais. Quando ele finalmente tenta dizer, trombetas: o
## rei desce com os guardas, humilha os dois e leva Aurora para ser trancada
## na torre do palácio. Para entregar a carta, Zaion terá que entrar no castelo.
##
## As falas ficam em dados/dialogos.json ("encontro_chegada", "encontro_poco",
## "encontro_rei", "encontro_torre" e "encontro_fim"). Ações que as falas podem
## usar (veja docs/COMO_CRIAR.md):
##   "gesto:princesa:rir"   "corar:protagonista:1"   "feliz:princesa:1"
##   "rosto:rei:malvado"    "lagrimas:princesa"      "coracoes:princesa"
##   "exclamacao:protagonista"   "olhar:princesa:ceu"   "olhar:princesa:"
##   "plano:dois" / "plano:perto" / "plano:rei"
##   "plano:poco" / "plano:ceu" / "plano:multidao" / "plano:manter" (não mexe a câmera)
##   "cena:pao"  "cena:dividir_pao"  "cena:comer:protagonista"  "cena:guardar_pao:protagonista"
##   "cena:tirar_veu"   "cena:multidao"   "cena:empurrar"   "cena:sino"
## Atores: protagonista, princesa, rei, guarda.
## Planos extras: "plano:rei" (de baixo, o rei fica enorme) e "plano:humilhacao"
## (por cima do ombro do rei, olhando Zaion de joelhos).

signal acabou

const POCO := Vector3(0.0, 0.0, 32.0)                # o poço é o lugar de sempre
const RAIO_ASSENTO := 1.55                           # distância do centro do poço até quem senta na borda
const ANGULO_ZAION := -0.36                          # lugar dele na borda (radianos; 0 = lado sul)
const ANGULO_AURORA := 0.36
const FRENTE_ZAION := Vector3(-0.65, 0.0, 34.6)      # em pé, na frente do poço
const FRENTE_AURORA := Vector3(0.65, 0.0, 34.6)
const REI_PARADO := Vector3(0.0, 0.0, 37.1)
const LADEIRA := Vector3(0.0, 1.6, 18.0)             # por onde o rei desce
const TORRE := Vector3(0.0, 19.0, -47.0)
const CAMINHO_DESCIDA: Array[Vector3] = [Vector3(1.8, 0, 24.5), Vector3(2.8, 0, 30.0), Vector3(2.6, 0, 34.4)]
const CAMINHO_SUBIDA: Array[Vector3] = [Vector3(2.5, 0, 34.2), Vector3(2.8, 0, 30.5), Vector3(1.6, 0, 26.5), Vector3(0.2, 0, 21.0), Vector3(0, 1.2, 16), Vector3(0, 2, 11)]

var jogador: Jogador
var princesa: Npc
var camera_jogo: CameraTerceiraPessoa
var hud: Hud
var dia_noite: DiaNoite
## Moradores que vêm ver a cena: [{"npc": Npc, "alvo": Vector3, "casa": Vector3}]
var plateia: Array = []

var rei: Npc = null
var guardas_cena: Array[Npc] = []
var _pao: Node3D = null

var cam: Camera3D
var _atributos: CameraAttributesPractical
var _cam_pos := Vector3.ZERO
var _cam_olhar := Vector3.ZERO
var _tween_cam: Tween
var _seguir: Node3D = null              # a câmera acompanha este personagem
var _tremor := 0.0
var _tempo := 0.0

var _camada: CanvasLayer
var _faixa_cima: ColorRect
var _faixa_baixo: ColorRect
var _legenda: Label

var _quem_fala := ""                    # "protagonista", "princesa", "rei", "guarda", "plateia" ou ""
var _falante_plateia: Npc = null
var _digitando := false
var _travar_proxima := false            # a fala seguinte já tem um plano escolhido
var _olhar_extra := {}                  # ator -> Vector3 (olhar para outro lugar por um tempo)
var _sentados := false

static var _tex_coracao: ImageTexture
static var _tex_brilho: ImageTexture
static var _tex_gota: ImageTexture


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# a câmera da cena anda no _process, então não usa a interpolação de física
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam = Camera3D.new()
	cam.fov = 42.0
	cam.near = 0.05
	cam.far = 400.0
	_atributos = CameraAttributesPractical.new()
	_atributos.dof_blur_far_enabled = true
	_atributos.dof_blur_amount = 0.06
	cam.attributes = _atributos
	add_child(cam)
	_construir_faixas()


# =========================================================================
#  Roteiro
# =========================================================================

func rodar() -> void:
	Jogo.bloqueado = true
	Jogo.em_cena = true
	Dialogo.pausar_jogo = false
	Dialogo.acao.connect(executar)
	Dialogo.fala_iniciada.connect(_ao_iniciar_fala)
	Dialogo.fala_completa.connect(_ao_completar_fala)
	hud.interface_de_jogo(false)

	# Zaion já está sentado na borda do poço, esperando, mexendo nas mãos.
	_sentar_agora(jogador, ANGULO_ZAION)
	jogador.figura.gesto = "maos_juntas"
	jogador.figura.olhar_alvo = Vector3(2.5, 1.0, 29.0)
	princesa.interativo = false
	princesa.global_position = Vector3(0.6, 0.2, 21.5)
	princesa.rotation.y = 0.3
	princesa.reset_physics_interpolation()

	# 1. Plano geral: a câmera desce do céu sobre a Vila Baixa até o poço.
	_cortar(Vector3(16, 13, 47), Vector3(1, 4, 28))
	cam.current = true
	_faixas(true, 1.2)
	_mover(Vector3(3.6, 1.7, 39.2), POCO + Vector3(0.2, 1.1, 1.4), 7.0, 40.0)
	await _esperar(1.2)
	_mostrar_legenda(Jogo.formatar("{vila}  ·  " + Jogo.periodo(dia_noite.hora)))

	# 2. Aurora desce a ladeira com pressa e dá a volta no poço.
	await _esperar(0.8)
	princesa.andar_por(_caminho_ate([Vector3(2.4, 0, 25.5), Vector3(2.9, 0, 31.0), Vector3(1.9, 0, 35.0), FRENTE_AURORA + Vector3(0.2, 0, 0.3)]), 2.6)
	await _esperar(2.6)
	jogador.figura.olhar_alvo = null
	_exclamacao(jogador.figura)
	jogador.figura.gesto = ""
	await _esperar(0.5)
	# ele se levanta de um pulo e acena
	await _levantar(jogador, FRENTE_ZAION)
	jogador.olhar_cena = princesa.global_position
	jogador.figura.gesto = "acenar"
	jogador.figura.olhos_felizes = true
	princesa.figura.gesto = "acenar"
	await _esperar_npc(princesa, 5.0)
	jogador.figura.gesto = ""
	jogador.figura.olhos_felizes = false
	princesa.figura.gesto = ""
	jogador.olhar_cena = princesa.global_position
	princesa.olhar_cena = jogador.global_position
	_plano("dois")
	await _esperar(0.8)

	# 3. A chegada e o pão dividido.
	await Dialogo.falar("encontro_chegada")
	if _pao and _pao.get_child_count() > 1:
		_dividir_pao()       # se nenhuma fala dividiu, divide agora

	# 4. Os dois se sentam na borda do poço, como sempre.
	await _sentar_os_dois()
	await Dialogo.falar("encontro_poco")
	Jogo.compor_carta()          # a carta é escrita depois, mas o tom já foi decidido

	# 5. Trombetas! Os dois se levantam. O rei desce com os guardas.
	_tocar_trombeta()
	_exclamacao(jogador.figura)
	_exclamacao(princesa.figura)
	_guardar_pao()
	_sentados = false
	_levantar(princesa, FRENTE_AURORA)
	await _levantar(jogador, FRENTE_ZAION)
	jogador.figura.gesto = "surpresa"
	princesa.figura.gesto = "surpresa"
	princesa.figura.expressao = "triste"
	_olhar_extra["protagonista"] = LADEIRA + Vector3(0, 0.5, 2)
	_olhar_extra["princesa"] = LADEIRA + Vector3(0, 0.5, 2)
	_chegada_do_rei()
	_plateia_se_aproxima()
	_cortar(Vector3(4.6, 1.0, 37.6), Vector3(1.8, 2.0, 25.5))
	cam.fov = 44.0
	_seguir = rei
	await _esperar(4.0)
	# por cima do poço, entre os dois: o rei aparece no meio
	_seguir = null
	_cortar(Vector3(0.0, 1.45, 33.2), REI_PARADO + Vector3(0, 1.6, 0))
	cam.fov = 40.0
	_mover(Vector3(0.0, 1.3, 33.6), REI_PARADO + Vector3(0, 1.5, 0), 3.0, 44.0)
	jogador.olhar_cena = REI_PARADO
	princesa.olhar_cena = REI_PARADO
	await _esperar_npc(rei, 6.0)
	_olhar_extra.clear()
	princesa.figura.gesto = "maos_juntas"
	jogador.figura.gesto = ""

	# 6. A humilhação.
	await Dialogo.falar("encontro_rei")

	# 7. Os guardas levam Aurora. Zaion fica de joelhos; a vila inteira olha.
	_levar_aurora()
	_seguir = princesa
	_mover(jogador.global_position + Vector3(-0.9, 0.95, 1.6), princesa.global_position + Vector3(0, 1.3, 0), 1.6, 44.0)
	await _esperar(4.6)
	_seguir = null
	_mover(jogador.global_position + Vector3(1.1, 0.9, 1.3), jogador.global_position + Vector3(0, 1.0, 0), 2.5, 36.0)
	jogador.figura.olhar_alvo = TORRE
	await _esperar(2.6)

	# 8. Naquela noite...
	await hud.escurecer(1.2)
	for n in [princesa, rei] + guardas_cena:
		if is_instance_valid(n):
			n.visible = false
			n.process_mode = Node.PROCESS_MODE_DISABLED
	_plateia_volta_para_casa()
	var hora_noite := float(Jogo.cfg("tempo", "hora_apos_abertura", dia_noite.hora))
	if hora_noite > dia_noite.hora:
		dia_noite.hora = hora_noite
		dia_noite.aplicar()
	jogador.figura.gesto = ""
	jogador.figura.expressao = ""
	# A torre, de longe, com a janela acesa debaixo das estrelas.
	_cortar(Vector3(7, 3.5, 6), Vector3(0, 15, -47))
	cam.fov = 40.0
	_mover(Vector3(5, 5.5, 2), Vector3(0, 17.5, -47), 7.0, 34.0)
	await hud.clarear(1.2)
	await Dialogo.falar("encontro_torre")
	await hud.escurecer(1.0)
	await Dialogo.falar("encontro_fim")

	_encerrar()
	await hud.clarear(1.2)
	acabou.emit()


# ------------------------------------------------------------------ poço

func _assento(angulo: float) -> Vector3:
	return POCO + Vector3(sin(angulo), 0.0, cos(angulo)) * RAIO_ASSENTO


## Coloca o personagem sentado na borda do poço, de costas para a água.
func _sentar_agora(quem: Node3D, angulo: float) -> void:
	var pos := _assento(angulo)
	quem.global_position = pos
	quem.rotation.y = angulo
	quem.reset_physics_interpolation()
	quem.set("olhar_cena", pos + Vector3(sin(angulo), 0, cos(angulo)) * 3.0)
	(quem.get("figura") as Figura).sentado = true


## Os dois chegam de lado até o lugar de sempre na borda, viram de costas para
## a água sem pressa e se sentam (a Figura anima a descida: veja _animar_sentar).
func _sentar_os_dois() -> void:
	_plano("dois")
	jogador.olhar_cena = null
	princesa.olhar_cena = null
	# chegam pela lateral: assim a virada final é de 90°, não uma meia-volta
	var passo_z := _assento(ANGULO_ZAION) + Vector3(-0.5, 0, 0.3)
	var passo_a := _assento(ANGULO_AURORA) + Vector3(0.5, 0, 0.3)
	_ir(princesa, [passo_a, _assento(ANGULO_AURORA)], 1.3)
	await _ir(jogador, [passo_z, _assento(ANGULO_ZAION)], 1.3)
	await _esperar_npc(princesa, 2.0)
	# virar de costas para o poço
	for par in [[jogador, ANGULO_ZAION], [princesa, ANGULO_AURORA]]:
		var quem: Node3D = par[0]
		var assento := _assento(par[1])
		quem.set("olhar_cena", assento + Vector3(sin(par[1]), 0, cos(par[1])) * 3.0)
		var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(quem, "global_position", assento, 0.5)   # acerta os últimos centímetros
	await _esperar(0.55)
	# ela senta primeiro, ele logo depois
	princesa.figura.sentado = true
	await _esperar(0.25)
	jogador.figura.sentado = true
	await _esperar(Figura.DURACAO_SENTAR)
	_sentados = true
	_travar_proxima = true
	_plano("poco")
	await _esperar(1.2)


## Levanta da borda do poço (inclina, apoia as mãos, sobe) e dá uns passos.
func _levantar(quem: Node3D, destino: Vector3) -> void:
	var f: Figura = quem.get("figura")
	f.sentado = false
	await _esperar(Figura.DURACAO_LEVANTAR * 0.85)
	await _ir(quem, [Vector3(destino.x, quem.global_position.y, destino.z)], 1.5, 2.5)


# ------------------------------------------------------------------ pão

func _dar_pao() -> void:
	if _pao == null:
		_pao = Objetos.pao()
	princesa.figura.segurar(_pao, 1)


func _dividir_pao() -> void:
	if _pao == null or _pao.get_child_count() < 2:
		return
	var metade := _pao.get_node("metade_b") as Node3D
	_pao.remove_child(metade)
	var pedaco := Node3D.new()
	pedaco.add_child(metade)
	metade.position = Vector3.ZERO
	jogador.figura.segurar(pedaco, 1)
	_migalhas(_cabeca_de(princesa.figura) - Vector3(0, 0.6, 0))


func _comer(f: Figura) -> void:
	var pedaco := f.objeto_na_mao(1)
	if pedaco == null:
		return
	var t := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(pedaco, "scale", pedaco.scale * 0.72, 0.25)
	_migalhas(pedaco.global_position)


func _guardar_pao() -> void:
	for f in [jogador.figura, princesa.figura]:
		var o: Node3D = (f as Figura).soltar(1)
		if o:
			o.queue_free()
	_pao = null


func _migalhas(origem: Vector3) -> void:
	for i in 7:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.008
		s.height = 0.016
		s.radial_segments = 6
		s.rings = 3
		m.mesh = s
		m.material_override = Figura._mat(Objetos.COR_MIOLO, false)
		add_child(m)
		m.global_position = origem
		var destino := origem + Vector3(randf_range(-0.15, 0.15), -origem.y + 0.02, randf_range(-0.15, 0.15))
		var t := create_tween()
		t.tween_property(m, "global_position", destino, randf_range(0.5, 0.8)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_interval(1.5)
		t.tween_callback(m.queue_free)


# ------------------------------------------------------------------ rei, guardas e plateia

func _chegada_do_rei() -> void:
	rei = _ator("rei", "{rei}", LADEIRA)
	# as crianças param de brincar e olham as trombetas
	get_tree().call_group("brincadeiras", "parar", LADEIRA + Vector3(0, 1.5, 0))
	var caminho := CAMINHO_DESCIDA.duplicate()
	caminho.append(REI_PARADO)
	rei.andar_por(_caminho_ate(caminho), 2.4)
	var destinos := [Vector3(-1.9, 0, 36.6), Vector3(1.9, 0, 36.6), Vector3(0.3, 0, 38.6)]
	for i in 3:
		var g := _ator("guarda", "Guarda", LADEIRA + Vector3(-0.9 + i * 0.9, 0, -1.2 - i * 0.6))
		var cg: Array[Vector3] = []
		for p in CAMINHO_DESCIDA:
			cg.append(p + Vector3(-0.6 + i * 0.6, 0, -0.8))
		cg.append(destinos[i])
		g.andar_por(_caminho_ate(cg), 2.5)
		guardas_cena.append(g)


func _plateia_se_aproxima() -> void:
	for p in plateia:
		var n: Npc = p["npc"]
		if not is_instance_valid(n):
			continue
		n.interativo = false
		n.andar_por(_caminho_ate([n.global_position.lerp(p["alvo"], 0.5), p["alvo"]]), randf_range(1.8, 2.6))
		n.olhar_cena = REI_PARADO


## A vila inteira descobre quem ela é.
func _multidao_chocada() -> void:
	var i := 0
	for p in plateia:
		var n: Npc = p["npc"]
		if not is_instance_valid(n):
			continue
		var f := n.figura
		get_tree().create_timer(i * 0.12).timeout.connect(func() -> void:
			if is_instance_valid(f):
				_exclamacao(f)
				f.gesto = ["surpresa", "maos_juntas", "surpresa", "estender_mao"][i % 4]
				f.olhar_alvo = _cabeca_de(princesa.figura))
		n.olhar_cena = princesa.global_position
		i += 1


func _plateia_volta_para_casa() -> void:
	for p in plateia:
		var n: Npc = p["npc"]
		if not is_instance_valid(n):
			continue
		n.andar_por([], 1.0)
		n.global_position = p["casa"]
		n.reset_physics_interpolation()
		n.olhar_cena = null
		n.figura.gesto = ""
		n.figura.olhar_alvo = null
		n.interativo = true


func _levar_aurora() -> void:
	princesa.figura.gesto = "estender_mao"
	princesa.olhar_cena = null
	var subida := CAMINHO_SUBIDA.duplicate()
	princesa.andar_por(subida, 1.7)
	var offs := [Vector3(-0.8, 0, -0.5), Vector3(0.8, 0, -0.5)]
	for i in 2:
		var cam_g: Array[Vector3] = []
		for p in subida:
			cam_g.append(p + offs[i])
		guardas_cena[i].olhar_cena = null
		guardas_cena[i].andar_por(cam_g, 1.7)
	var cam_rei: Array[Vector3] = [Vector3(2.4, 0, 36.0)]
	for p in subida:
		cam_rei.append(p + Vector3(0.3, 0, 1.6))
	rei.olhar_cena = null
	rei.andar_por(cam_rei, 2.0)
	guardas_cena[2].andar_por(cam_rei.duplicate(), 2.0)
	jogador.figura.expressao = "triste"
	for p in plateia:
		var n: Npc = p["npc"]
		if is_instance_valid(n):
			n.olhar_cena = null
			n.figura.gesto = "olhar_baixo"


## Cria um personagem só para a cena (rei e guardas da escolta).
func _ator(tipo: String, nome: String, pos: Vector3) -> Npc:
	var n := Npc.new()
	n.tipo = tipo
	n.id = "cena_" + tipo
	n.nome_exibicao = nome
	n.interativo = false
	get_parent().add_child(n)
	n.global_position = pos
	n.rotation.y = 0.0
	n.reset_physics_interpolation()
	return n


## Converte uma lista comum em caminho de NPC (ele freia e para em cima do último ponto).
func _caminho_ate(pontos: Array) -> Array[Vector3]:
	var r: Array[Vector3] = []
	for p in pontos:
		r.append(p)
	return r


## Faz o Zaion ou um NPC andar pelos pontos (com passos de verdade) e espera chegar.
func _ir(quem: Node3D, pontos: Array, vel: float, limite: float = 5.0) -> void:
	if quem == jogador:
		jogador.velocidade_cena = vel
		for p in pontos:
			jogador.destino_cena = p
			var fim := _tempo + limite
			while jogador.destino_cena != null and _tempo < fim:
				await get_tree().process_frame
		jogador.destino_cena = null
		jogador.velocidade_cena = 2.0
	else:
		(quem as Npc).andar_por(_caminho_ate(pontos), vel)
		await _esperar_npc(quem as Npc, limite)


func _encerrar() -> void:
	Dialogo.acao.disconnect(executar)
	Dialogo.fala_iniciada.disconnect(_ao_iniciar_fala)
	Dialogo.fala_completa.disconnect(_ao_completar_fala)
	Dialogo.pausar_jogo = true
	get_tree().call_group("brincadeiras", "retomar")
	_guardar_pao()
	var f := jogador.figura
	f.gesto = ""
	f.corar = 0.0
	f.olhos_felizes = false
	f.falando = false
	f.olhar_alvo = null
	f.expressao = ""
	f.sentado = false
	jogador.olhar_cena = null
	jogador.destino_cena = null
	for n in [rei] + guardas_cena:
		if is_instance_valid(n):
			n.queue_free()
	guardas_cena.clear()
	camera_jogo.alvo = jogador
	camera_jogo.pular_para_alvo()
	camera_jogo.camera.current = true
	_faixas(false, 0.8)
	hud.interface_de_jogo(true)
	Jogo.em_cena = false


# =========================================================================
#  Ações vindas do dialogos.json
# =========================================================================

## Executa uma ação de cena. Devolve false se a ação não for de cena.
func executar(nome: String) -> bool:
	var p := nome.split(":")
	var ator := p[1] if p.size() > 1 else ""
	var valor := p[2] if p.size() > 2 else ""
	match p[0]:
		"gesto":
			var f := _figura(ator)
			if f:
				f.gesto = valor
		"corar":
			var f := _figura(ator)
			if f:
				f.corar = float(valor) if valor != "" else 1.0
		"feliz":
			var f := _figura(ator)
			if f:
				f.olhos_felizes = valor != "0"
		"rosto":
			var f := _figura(ator)
			if f:
				f.expressao = valor
		"lagrimas":
			var f := _figura(ator)
			if f:
				_lagrimas(f, 5.0)
		"olhar":
			# "olhar:princesa:ceu" olha para as estrelas; "olhar:princesa:" volta a olhar o outro
			var f := _figura(ator)
			if f == null:
				pass
			elif valor == "ceu":
				_olhar_extra[ator] = _cabeca_de(f) + Vector3(0.0, 6.0, 2.5)   # para cima e para a frente (sentados de costas para o poço)
			elif valor == "chao":
				_olhar_extra[ator] = _cabeca_de(f) + Vector3(0.0, -1.6, 1.2)
			else:
				_olhar_extra.erase(ator)
		"coracoes":
			var f := _figura(ator)
			if f:
				_coracoes(f)
		"exclamacao":
			var f := _figura(ator)
			if f:
				_exclamacao(f)
		"plano":
			_travar_proxima = true
			_plano(ator if ator != "" else "dois")
		"cena":
			match ator:
				"sino":
					_tocar_sino()
				"tirar_veu":
					_tirar_veu()
				"empurrar":
					_empurrar()
				"pao":
					_dar_pao()
				"dividir_pao":
					_dividir_pao()
				"comer":
					var fc := _figura(valor if valor != "" else "protagonista")
					if fc:
						_comer(fc)
				"guardar_pao":
					# ele guarda a metade dele no bolso (some da mão)
					var fg := _figura(valor if valor != "" else "protagonista")
					if fg:
						var o := fg.soltar(1)
						if o:
							o.queue_free()
				"multidao":
					_multidao_chocada()
				"segurar_maos":
					var dir := (jogador.global_position - princesa.global_position).normalized()
					princesa.andar_por([princesa.global_position + dir * 0.45], 0.8)
		_:
			return false
	return true


func _figura(ator: String) -> Figura:
	var n := _no_do_ator(ator)
	if n and n.get("figura"):
		return n.get("figura")
	return null


func _no_do_ator(ator: String) -> Node3D:
	match ator:
		"protagonista":
			return jogador
		"princesa":
			return princesa if is_instance_valid(princesa) else null
		"rei":
			return rei if is_instance_valid(rei) else null
		"guarda":
			return guardas_cena[0] if not guardas_cena.is_empty() else null
	return null


## Um guarda empurra Zaion, que cai de joelhos.
func _empurrar() -> void:
	if guardas_cena.is_empty():
		return
	var g := guardas_cena[0]
	var dir := jogador.global_position - g.global_position
	dir.y = 0.0
	dir = dir.normalized()
	g.olhar_cena = jogador.global_position
	g.andar_por([jogador.global_position - dir * 0.75], 3.0)
	await _esperar(0.35)
	g.figura.gesto = "estender_mao"
	await _esperar(0.2)
	_tremor = 0.45
	var t := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(jogador, "global_position", jogador.global_position + dir * 0.45, 0.25)
	jogador.figura.gesto = "ajoelhado"
	jogador.figura.expressao = "triste"
	jogador.figura.corar = 0.0
	await _esperar(0.9)
	g.figura.gesto = "bracos_cruzados"


# =========================================================================
#  Câmera
# =========================================================================

func _process(delta: float) -> void:
	_tempo += delta
	if Jogo.em_cena:
		_atualizar_olhares()

	if not cam.current:
		return
	if _seguir and is_instance_valid(_seguir) and _seguir.visible:
		var alvo := _seguir.global_position + Vector3(0, 1.3, 0)
		_cam_olhar = _cam_olhar.lerp(alvo, 1.0 - exp(-delta * 4.0))
	# "Câmera na mão": um balanço bem leve deixa o plano vivo.
	var balanco := Vector3(sin(_tempo * 0.63) * 0.035, sin(_tempo * 0.81 + 1.3) * 0.025, sin(_tempo * 0.47) * 0.02)
	_tremor = maxf(0.0, _tremor - delta * 1.5)
	var tremor := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _tremor * 0.06
	var pos := _cam_pos + balanco + tremor
	if pos.distance_to(_cam_olhar) > 0.01:
		cam.look_at_from_position(pos, _cam_olhar)
	var foco := pos.distance_to(_cam_olhar)
	_atributos.dof_blur_far_distance = foco + 2.5
	_atributos.dof_blur_far_transition = maxf(4.0, foco * 1.5)


## Quem fala recebe os olhares; Zaion e Aurora se olham; o rei encara os dois.
func _atualizar_olhares() -> void:
	var cab_z := _cabeca_de(jogador.figura)
	var princesa_ok := is_instance_valid(princesa) and princesa.visible
	var cab_a := _cabeca_de(princesa.figura) if princesa_ok else cab_z
	var rei_ok := is_instance_valid(rei) and rei.visible
	var cab_r := _cabeca_de(rei.figura) if rei_ok else cab_z
	# Para quem cada um olha
	if _olhar_extra.has("protagonista"):
		jogador.figura.olhar_alvo = _olhar_extra["protagonista"]
	elif jogador.olhar_cena != null:
		jogador.figura.olhar_alvo = cab_r if (rei_ok and _quem_fala == "rei") else cab_a
	if princesa_ok:
		if _olhar_extra.has("princesa"):
			princesa.figura.olhar_alvo = _olhar_extra["princesa"]
		elif princesa.olhar_cena != null:
			princesa.figura.olhar_alvo = cab_r if (rei_ok and _quem_fala == "rei") else cab_z
	if rei_ok and rei.esta_parado():
		var alvo_rei := cab_a if _quem_fala == "princesa" or _falando_com == "princesa" else cab_z
		rei.figura.olhar_alvo = alvo_rei
		rei.olhar_cena = alvo_rei
	if rei_ok and jogador.olhar_cena != null and rei.esta_parado():
		jogador.olhar_cena = rei.global_position if _quem_fala == "rei" else (princesa.global_position if princesa_ok else rei.global_position)
	# Boca mexendo em quem está falando
	jogador.figura.falando = _digitando and _quem_fala == "protagonista"
	if princesa_ok:
		princesa.figura.falando = _digitando and _quem_fala == "princesa"
	if rei_ok:
		rei.figura.falando = _digitando and _quem_fala == "rei"
	if not guardas_cena.is_empty() and is_instance_valid(guardas_cena[0]):
		guardas_cena[0].figura.falando = _digitando and _quem_fala == "guarda"
	if is_instance_valid(_falante_plateia):
		_falante_plateia.figura.falando = _digitando and _quem_fala == "plateia"


var _falando_com := ""                  # com quem o rei está falando ("princesa" ou "")


func _cortar(pos: Vector3, olhar: Vector3) -> void:
	if _tween_cam:
		_tween_cam.kill()
	_cam_pos = pos
	_cam_olhar = olhar


## Desliza a câmera até um novo plano, acelerando e freando com suavidade.
## Com "centro", ela gira em arco em volta desse ponto (assim nunca atravessa
## a cabeça dos personagens ao trocar de lado).
func _mover(pos: Vector3, olhar: Vector3, duracao: float, fov: float = -1.0, centro: Variant = null) -> void:
	if _tween_cam:
		_tween_cam.kill()
	var de_pos := _cam_pos
	var de_olhar := _cam_olhar
	var passo := func(t: float) -> void:
		if centro is Vector3:
			var c: Vector3 = centro
			var a := Vector2(de_pos.x - c.x, de_pos.z - c.z)
			var b := Vector2(pos.x - c.x, pos.z - c.z)
			var ang := lerp_angle(a.angle(), b.angle(), t)
			var raio := lerpf(a.length(), b.length(), t)
			_cam_pos = Vector3(c.x + cos(ang) * raio, lerpf(de_pos.y, pos.y, t), c.z + sin(ang) * raio)
		else:
			_cam_pos = de_pos.lerp(pos, t)
		if _seguir == null:
			_cam_olhar = de_olhar.lerp(olhar, t)
	_tween_cam = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_cam.tween_method(passo, 0.0, 1.0, duracao)
	if fov > 0.0:
		_tween_cam.parallel().tween_property(cam, "fov", fov, duracao)


func _meio_de(a: Node3D, b: Node3D) -> Vector3:
	return (a.global_position + b.global_position) * 0.5


## Lado da câmera em relação à linha entre dois personagens. Fica sempre do
## lado sul (regra dos 180°), assim os cortes nunca confundem quem está onde.
func _lado_de(a: Node3D, b: Node3D) -> Vector3:
	var eixo := b.global_position - a.global_position
	eixo.y = 0.0
	if eixo.length() < 0.01:
		return Vector3.BACK
	var l := eixo.normalized().cross(Vector3.UP)
	return l if l.z >= 0.0 else -l


func _plano(nome: String) -> void:
	var a: Node3D = jogador
	var b: Node3D = princesa if is_instance_valid(princesa) and princesa.visible else jogador
	match nome:
		"dois":
			var m := _meio_de(a, b)
			_mover(m + _lado_de(a, b) * 2.6 + Vector3(0, 1.45, 0), m + Vector3(0, 1.35, 0), 1.4, 40.0, m)
		"perto":
			var m := _meio_de(a, b)
			_mover(m + _lado_de(a, b) * 1.75 + Vector3(0, 1.5, 0), m + Vector3(0, 1.42, 0), 1.6, 34.0, m)
		"castelo":
			var m := _meio_de(a, b)
			_mover(m + _lado_de(a, b) * 3.8 + Vector3(0, 0.55, 0), Vector3(0, 13, -40), 2.2, 46.0)
		"poco":
			# de frente para o poço: os dois sentados, o castelo lá no alto atrás
			_mover(POCO + Vector3(0.0, 1.05, 4.6), POCO + Vector3(0.0, 1.35, 1.2), 1.8, 36.0)
		"ceu":
			# de dentro do poço, por trás deles: as costas dos dois, o mar e a
			# lua nascendo com as primeiras estrelas
			_cortar(POCO + Vector3(-0.2, 1.2, -0.2), POCO + Vector3(-1.0, 4.2, 14.0))
			cam.fov = 54.0
			_mover(POCO + Vector3(-0.2, 1.25, -0.5), POCO + Vector3(-1.2, 4.6, 14.0), 7.0, 60.0)
		"multidao":
			# aberto, atrás do rei: a princesa no meio e a vila em volta
			if is_instance_valid(rei):
				_mover(REI_PARADO + Vector3(1.6, 2.6, 3.4), princesa.global_position + Vector3(0, 1.0, 0), 1.3, 50.0)
		"rei":
			# de baixo para cima: o rei parece enorme
			if is_instance_valid(rei):
				var m := _meio_de(jogador, rei)
				var pos := jogador.global_position + _lado_de(jogador, rei) * 1.1 + Vector3(0, 0.55, 0) - (rei.global_position - jogador.global_position).normalized() * 0.6
				_mover(pos, _cabeca_de(rei.figura), 1.0, 40.0, m)
		"humilhacao":
			# por cima do ombro do rei, olhando Zaion de joelhos lá embaixo
			if is_instance_valid(rei):
				var dir := (jogador.global_position - rei.global_position)
				dir.y = 0.0
				dir = dir.normalized()
				var pos := rei.global_position - dir * 0.7 + _lado_de(rei, jogador) * 0.6 + Vector3(0, 2.35, 0)
				_mover(pos, jogador.global_position + Vector3(0, 0.9, 0), 1.2, 40.0, _meio_de(jogador, rei))
		"protagonista", "princesa", "rei_ombro":
			_plano_ombro(nome)
		"manter":
			pass        # a próxima fala continua no plano atual


## Por cima do ombro de quem escuta, olhando para o rosto de quem fala.
func _plano_ombro(quem: String) -> void:
	var fala := _no_do_ator(quem)
	if fala == null:
		return
	var ouve: Node3D = jogador
	if quem == "protagonista":
		ouve = rei if is_instance_valid(rei) and rei.visible else princesa
	if ouve == null or ouve == fala:
		return
	var dir := fala.global_position - ouve.global_position
	dir.y = 0.0
	dir = dir.normalized()
	var pos := ouve.global_position - dir * 1.55 + _lado_de(ouve, fala) * 0.85 + Vector3(0, 1.62, 0)
	_mover(pos, _cabeca_de(fala.get("figura")) - Vector3(0, 0.1, 0), 1.1, 32.0, _meio_de(ouve, fala))


func _ao_iniciar_fala(quem: String) -> void:
	_digitando = true
	var antes := _quem_fala
	if quem == "":
		_quem_fala = ""
	elif quem == Jogo.nome("protagonista"):
		_quem_fala = "protagonista"
	elif quem == Jogo.nome("rei"):
		_quem_fala = "rei"
	elif quem == "Guarda":
		_quem_fala = "guarda"
	elif _npc_da_plateia(quem) != null:
		# um morador comenta: a boca dele mexe e a câmera fica onde está
		_quem_fala = "plateia"
		_falante_plateia = _npc_da_plateia(quem)
		_travar_proxima = false
		return
	else:
		_quem_fala = "princesa"
	if _quem_fala == "princesa" and is_instance_valid(rei):
		_falando_com = "princesa"
	elif _quem_fala == "protagonista":
		_falando_com = ""
	if _travar_proxima:
		_travar_proxima = false
		return
	if _seguir != null:
		return
	if _quem_fala != "" and _quem_fala != antes:
		if _sentados and _quem_fala in ["protagonista", "princesa"]:
			_plano_sentado(_quem_fala)
		else:
			_plano_ombro(_quem_fala)


## Sentados lado a lado: close de frente em quem fala, com o outro na beira do quadro.
func _plano_sentado(quem: String) -> void:
	var fala := _no_do_ator(quem)
	var outro: Node3D = princesa if quem == "protagonista" else jogador
	var frente := fala.global_position - POCO
	frente.y = 0.0
	frente = frente.normalized()
	var para_o_outro := (outro.global_position - fala.global_position).normalized()
	var pos := fala.global_position + frente * 1.7 - para_o_outro * 0.35 + Vector3(0, 1.15, 0)
	_mover(pos, _cabeca_de(fala.get("figura")) - Vector3(0, 0.08, 0) + para_o_outro * 0.2, 1.3, 34.0)


func _npc_da_plateia(nome: String) -> Npc:
	for p in plateia:
		var n: Npc = p["npc"]
		if is_instance_valid(n) and Jogo.formatar(n.nome_exibicao) == nome:
			return n
	return null


func _ao_completar_fala() -> void:
	_digitando = false


# =========================================================================
#  Efeitos: faixas de cinema, legenda, corações, "!", brilho, sino
# =========================================================================

func _construir_faixas() -> void:
	_camada = CanvasLayer.new()
	_camada.layer = 15
	add_child(_camada)
	_faixa_cima = ColorRect.new()
	_faixa_cima.color = Color.BLACK
	_faixa_cima.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_faixa_cima.offset_bottom = 0.0
	_faixa_cima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada.add_child(_faixa_cima)
	_faixa_baixo = ColorRect.new()
	_faixa_baixo.color = Color.BLACK
	_faixa_baixo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_faixa_baixo.offset_top = 0.0
	_faixa_baixo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada.add_child(_faixa_baixo)
	_legenda = Label.new()
	_legenda.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_legenda.offset_left = -500
	_legenda.offset_right = 500
	_legenda.offset_top = 120
	_legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legenda.add_theme_font_size_override("font_size", 34)
	_legenda.add_theme_color_override("font_color", Color("#fff0d8"))
	_legenda.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.1, 0.8))
	_legenda.add_theme_constant_override("outline_size", 8)
	_legenda.modulate.a = 0.0
	_camada.add_child(_legenda)


func _faixas(mostrar: bool, duracao: float) -> void:
	var altura := 86.0 if mostrar else 0.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_faixa_cima, "offset_bottom", altura, duracao)
	t.tween_property(_faixa_baixo, "offset_top", -altura, duracao)


func _mostrar_legenda(texto: String) -> void:
	_legenda.text = texto
	var t := create_tween()
	t.tween_property(_legenda, "modulate:a", 1.0, 1.0)
	t.tween_interval(2.6)
	t.tween_property(_legenda, "modulate:a", 0.0, 1.2)


func _cabeca_de(f: Figura) -> Vector3:
	if f.cabeca:
		return f.cabeca.global_position
	return f.global_position + Vector3(0, 1.6, 0)


## Coraçõezinhos que sobem flutuando e somem (bem anime).
func _coracoes(f: Figura) -> void:
	if _tex_coracao == null:
		_tex_coracao = _desenhar_coracao()
	var origem := _cabeca_de(f)
	for i in 4:
		var s := Sprite3D.new()
		s.texture = _tex_coracao
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.no_depth_test = true
		s.pixel_size = 0.0028
		s.modulate = Color.WHITE if i % 2 == 0 else Color("#ffd0e0")
		add_child(s)
		var inicio := origem + Vector3(randf_range(-0.25, 0.25), 0.15, randf_range(-0.1, 0.1))
		s.global_position = inicio
		s.scale = Vector3.ONE * 0.01
		var t := create_tween()
		t.tween_interval(i * 0.22)
		t.tween_property(s, "scale", Vector3.ONE * randf_range(0.8, 1.1), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(s, "global_position", inicio + Vector3(randf_range(-0.2, 0.2), 0.75, 0), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(s, "modulate:a", 0.0, 0.6).set_delay(1.0)
		t.tween_callback(s.queue_free)


## Um "!" que salta em cima da cabeça.
func _exclamacao(f: Figura) -> void:
	var l := Label3D.new()
	l.text = "!"
	l.font_size = 96
	l.outline_size = 22
	l.modulate = Color("#ffd640")
	l.outline_modulate = Color("#40202a")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.004
	add_child(l)
	l.global_position = _cabeca_de(f) + Vector3(0.12, 0.42, 0)
	l.scale = Vector3.ONE * 0.01
	var t := create_tween()
	t.tween_property(l, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.9)
	t.tween_property(l, "modulate:a", 0.0, 0.3)
	t.tween_callback(l.queue_free)


## Ela tira o véu: uma nuvem de brilhinhos e o cabelo solto ao vento.
func _tirar_veu() -> void:
	if _tex_brilho == null:
		_tex_brilho = _desenhar_brilho()
	var origem := _cabeca_de(princesa.figura)
	for i in 14:
		var s := Sprite3D.new()
		s.texture = _tex_brilho
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.pixel_size = 0.0022
		s.modulate = Color("#fff2b0") if i % 3 else Color("#ffc0e0")
		add_child(s)
		s.global_position = origem
		var a := TAU * i / 14.0
		var destino := origem + Vector3(cos(a) * 0.6, sin(a) * 0.45 + 0.1, randf_range(-0.3, 0.3))
		var t := create_tween()
		t.tween_property(s, "global_position", destino, 0.7).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(s, "rotation:z", randf_range(-2.0, 2.0), 0.9)
		t.parallel().tween_property(s, "modulate:a", 0.0, 0.5).set_delay(0.45)
		t.tween_callback(s.queue_free)
	princesa.trocar_visual("princesa_sem_veu")
	princesa.nome_exibicao = "{princesa}"


## Gera a textura de um coração (sem precisar de imagens no projeto).
static func _desenhar_coracao() -> ImageTexture:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var px := (x - n * 0.5) / (n * 0.36)
			var py := -(y - n * 0.47) / (n * 0.36)
			var v := pow(px * px + py * py - 1.0, 3.0) - px * px * py * py * py
			var borda := clampf(-v * 6.0, 0.0, 1.0)
			# rosa com um brilho branco no canto, como coração de mangá
			var c := Color("#ff4d86").lerp(Color("#ff8ab0"), clampf(py * 0.5 + 0.5, 0.0, 1.0))
			if Vector2(px + 0.45, py - 0.3).length() < 0.2:
				c = Color.WHITE
			c.a = borda
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## Estrelinha de quatro pontas.
static func _desenhar_brilho() -> ImageTexture:
	var n := 48
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2(x - n * 0.5, y - n * 0.5) / (n * 0.5)
			var d := absf(p.x) * absf(p.y) * 14.0 + p.length() * 1.2
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


## O sino do castelo: um som sintetizado (vários tons que somem devagar).
func _tocar_sino() -> void:
	_tremor = 0.25
	var som := AudioStreamWAV.new()
	var taxa := 22050
	var dur := 3.2
	var amostras := int(taxa * dur)
	var dados := PackedByteArray()
	dados.resize(amostras * 2)
	var base := 330.0
	var parciais := [[0.5, 0.35, 1.2], [1.0, 0.5, 1.8], [2.0, 0.28, 2.6], [2.4, 0.2, 3.4], [3.0, 0.14, 4.0], [4.2, 0.08, 5.5]]
	for i in amostras:
		var t := float(i) / taxa
		var v := 0.0
		for p in parciais:
			v += sin(TAU * base * p[0] * t) * p[1] * exp(-t * p[2])
		v *= minf(1.0, t * 200.0) * 0.55
		dados.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	som.data = dados
	som.format = AudioStreamWAV.FORMAT_16_BITS
	som.mix_rate = taxa
	for k in 3:
		var player := AudioStreamPlayer.new()
		player.stream = som
		player.volume_db = -8.0 - k * 2.0
		add_child(player)
		get_tree().create_timer(k * 1.25).timeout.connect(player.play)
		get_tree().create_timer(k * 1.25 + dur + 0.1).timeout.connect(player.queue_free)




## Lágrimas escorrendo do rosto (gotinhas azuis que caem e somem).
func _lagrimas(f: Figura, segundos: float) -> void:
	if _tex_gota == null:
		_tex_gota = _desenhar_gota()
	var fim := _tempo + segundos
	while _tempo < fim and is_instance_valid(f) and f.cabeca:
		for lado in [-1.0, 1.0]:
			var s := Sprite3D.new()
			s.texture = _tex_gota
			s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			s.shaded = false
			s.pixel_size = 0.0016
			s.modulate = Color("#a8dcff")
			add_child(s)
			var inicio := f.cabeca.to_global(Vector3(lado * 0.075, -0.06, 0.17))
			s.global_position = inicio
			var t := create_tween()
			t.tween_property(s, "global_position", inicio + Vector3(0, -0.22, 0), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.parallel().tween_property(s, "modulate:a", 0.0, 0.3).set_delay(0.4)
			t.tween_callback(s.queue_free)
		await _esperar(randf_range(0.35, 0.6))


static func _desenhar_gota() -> ImageTexture:
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var px := (x - n * 0.5) / (n * 0.5)
			var py := (y - n * 0.5) / (n * 0.5)
			# gota: círculo embaixo que afina para cima
			var largura := clampf((py + 1.0) * 0.5, 0.0, 1.0) * 0.55
			var dentro := absf(px) < largura and py < 0.6
			if py > 0.15:
				dentro = Vector2(px, py - 0.25).length() < 0.42
			img.set_pixel(x, y, Color(1, 1, 1, 1.0 if dentro else 0.0))
	return ImageTexture.create_from_image(img)


## Trombetas reais: duas notas de metal sintetizadas.
func _tocar_trombeta() -> void:
	_tremor = 0.2
	var taxa := 22050
	var notas := [[392.0, 0.0, 0.35], [392.0, 0.42, 0.2], [523.25, 0.66, 1.1]]
	var total := 1.9
	var amostras := int(taxa * total)
	var dados := PackedByteArray()
	dados.resize(amostras * 2)
	for i in amostras:
		var t := float(i) / taxa
		var v := 0.0
		for nota in notas:
			var t0: float = nota[1]
			var dur: float = nota[2]
			if t < t0 or t > t0 + dur + 0.15:
				continue
			var tl := t - t0
			var env := minf(1.0, tl * 30.0) * (1.0 if tl < dur else exp(-(tl - dur) * 25.0))
			var f: float = nota[0] * (1.0 + 0.004 * sin(TAU * 5.5 * tl))
			# vários harmônicos dão o "brilho" de metal
			for h in [[1.0, 0.5], [2.0, 0.32], [3.0, 0.22], [4.0, 0.13], [5.0, 0.08]]:
				v += sin(TAU * f * h[0] * tl) * h[1] * env
		dados.encode_s16(i * 2, int(clampf(v * 0.35, -1.0, 1.0) * 32000.0))
	var som := AudioStreamWAV.new()
	som.data = dados
	som.format = AudioStreamWAV.FORMAT_16_BITS
	som.mix_rate = taxa
	var player := AudioStreamPlayer.new()
	player.stream = som
	player.volume_db = -6.0
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


# =========================================================================
#  Esperas
# =========================================================================

func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


func _esperar_npc(npc: Npc, limite: float) -> void:
	var fim := _tempo + limite
	while _tempo < fim and is_instance_valid(npc) and not npc.esta_parado():
		await get_tree().process_frame
