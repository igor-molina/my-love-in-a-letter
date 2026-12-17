extends Node3D
## Cena principal: monta a maquete, coloca os personagens que estão em
## dados/mapa.json e conduz a história:
##
##   1. Título
##   2. Cutscene: Zaion e Aurora (velhos amigos) no poço da Vila Baixa; o rei
##      chega, humilha os dois e tranca Aurora na torre (cena_abertura.gd)
##   3. A carta é escrita (em segredo!)
##   4. Furtividade: dar a volta pelas barricadas, entrar no castelo e no
##      palácio sem ser pego pelos guardas
##   5. Entrega da carta no quarto da torre: só agora o jogador descobre o que escreveu

const CAMINHO_MAPA := "res://dados/mapa.json"

var dia_noite: DiaNoite
var maquete: Maquete
var jogador: Jogador
var camera: CameraTerceiraPessoa
var hud: Hud
var guardas: Array[Guarda] = []
var npcs := {}                     # id -> Npc

var cena: CenaAbertura = null
var _capturando := false
var _final_iniciado := false
var _plateia := {}                      # id do NPC -> onde ele assiste a cutscene


func _ready() -> void:
	Jogo.reiniciar_partida()

	dia_noite = DiaNoite.new()
	add_child(dia_noite)
	maquete = Maquete.new()
	add_child(maquete)
	maquete.construir(dia_noite)

	var mapa := Jogo.ler_json(CAMINHO_MAPA)
	_criar_cenario_do_mapa(mapa)
	_criar_jogador(mapa)
	_criar_npcs(mapa)
	_criar_brincadeiras(mapa)
	_criar_animais(mapa)
	_criar_guardas(mapa)

	hud = Hud.new()
	add_child(hud)
	hud.jogador = jogador
	hud.dia_noite = dia_noite
	hud.guardas = guardas

	Dialogo.acao.connect(_ao_acao_dialogo)
	Dialogo.fala_iniciada.connect(_ao_iniciar_fala_npc)
	Dialogo.fala_completa.connect(_ao_completar_fala_npc)
	_comecar()


func _comecar() -> void:
	Jogo.bloqueado = true
	Jogo.capturar_mouse(false)
	await hud.mostrar_titulo()
	Jogo.capturar_mouse(true)
	await _cena_de_abertura()
	maquete.barricadas()
	_criar_aviso_do_palacio()
	Jogo.bloqueado = false
	Jogo.ponto_controle = jogador.global_position
	Jogo.ponto_controle_rotacao = jogador.rotation.y
	hud.objetivo(Jogo.texto("objetivo_carta"))
	hud.dica(Jogo.texto("dica_barricadas"), 7.0)
	await get_tree().create_timer(7.5).timeout
	hud.dica(Jogo.texto("dica_controles"), 7.0)
	await get_tree().create_timer(7.5).timeout
	hud.dica(Jogo.texto("dica_furtividade"), 9.0)
	await get_tree().create_timer(12.0).timeout
	hud.dica(Jogo.texto("dica_noite"), 8.0)


func _cena_de_abertura() -> void:
	var moca: Npc = npcs.get("princesa_capuz")
	if moca == null:
		push_warning("mapa.json não tem a princesa_capuz: pulando a cutscene de abertura.")
		return
	cena = CenaAbertura.new()
	cena.jogador = jogador
	cena.princesa = moca
	cena.camera_jogo = camera
	cena.hud = hud
	cena.dia_noite = dia_noite
	# moradores com "plateia" no mapa.json vêm ver o rei chegar
	for id in _plateia:
		var n: Npc = npcs.get(id)
		if n:
			cena.plateia.append({"npc": n, "alvo": _plateia[id], "casa": n.global_position})
	add_child(cena)
	await cena.rodar()
	# Aurora foi levada: agora ela espera trancada no quarto da torre.
	moca.queue_free()
	npcs.erase("princesa_capuz")
	var final: Npc = npcs.get("princesa")
	if final:
		final.visible = true
		final.process_mode = Node.PROCESS_MODE_INHERIT
	cena.queue_free()
	cena = null


func _process(delta: float) -> void:
	# Na tela de título a câmera gira devagar em volta do jogador.
	if hud and hud._em_titulo:
		camera.yaw += delta * 0.08
	elif not _final_iniciado:
		Jogo.contar("segundos", delta)      # duração da jornada (vira parte da carta)


# =========================================================================
#  Criação a partir do mapa.json
# =========================================================================

func _vec(v: Variant, padrao: Vector3 = Vector3.ZERO) -> Vector3:
	if v is Array and (v as Array).size() >= 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	return padrao


func _criar_cenario_do_mapa(mapa: Dictionary) -> void:
	for p in mapa.get("arbustos", []):
		maquete.arbusto(_vec(p))
	for p in mapa.get("lampioes", []):
		maquete.lampiao(_vec(p))
	for pc in mapa.get("pontos_de_controle", []):
		var ponto := PontoDeControle.new()
		ponto.tamanho = _vec(pc.get("tamanho"), Vector3(6, 3, 2.5))
		ponto.rotacao_graus = float(pc.get("rotacao", 180.0))
		ponto.position = _vec(pc.get("posicao"))
		ponto.ativado.connect(func(_p): hud.mensagem_grande(Jogo.texto("ponto_controle"), 1.0))
		add_child(ponto)


func _criar_jogador(mapa: Dictionary) -> void:
	jogador = Jogador.new()
	jogador.position = _vec(mapa.get("jogador_inicio"), Vector3(0, 0, 42))
	jogador.rotation.y = PI      # olhando para o norte (castelo)
	add_child(jogador)
	Jogo.ponto_controle = jogador.position
	Jogo.ponto_controle_rotacao = PI

	camera = CameraTerceiraPessoa.new()
	add_child(camera)
	camera.alvo = jogador
	jogador.camera = camera
	camera.pular_para_alvo()
	camera.braco.add_excluded_object(jogador.get_rid())


func _criar_npcs(mapa: Dictionary) -> void:
	for d in mapa.get("npcs", []):
		var npc := _criar_npc(d)
		if d.get("oculto_no_inicio", false):
			npc.visible = false
			npc.process_mode = Node.PROCESS_MODE_DISABLED
		npc.interagido.connect(_ao_interagir)
		npcs[npc.id] = npc
		if d.has("plateia"):
			_plateia[npc.id] = _vec(d["plateia"])


## Cria um NPC a partir de um bloco do mapa.json. Além do básico (id, nome, tipo,
## posicao, rotacao, dialogo), entende:
##   "gesto": "pedir"            pose fixa (veja a lista no COMO_CRIAR.md)
##   "segurar": "tigela"         objeto na mão direita (veja Objetos.por_nome)
##   "sentado": true, "assento": 0.15   sentado (0.15 = no chão, 0.45 = num caixote)
##   "rotina": [ {"ir": [x,y,z], "fazer": "capinar", "segundos": 8, "olhar": [x,y,z]}, ... ]
func _criar_npc(d: Dictionary) -> Npc:
	var npc := Npc.new()
	npc.id = str(d.get("id", ""))
	npc.nome_exibicao = str(d.get("nome", npc.id))
	npc.tipo = str(d.get("tipo", "jogador"))
	npc.dialogo = str(d.get("dialogo", npc.id))
	npc.position = _vec(d.get("posicao"))
	npc.rotation.y = deg_to_rad(float(d.get("rotacao", 0.0)))
	for passo in d.get("rotina", []):
		var p: Dictionary = (passo as Dictionary).duplicate()
		for chave in ["ir", "olhar"]:
			if p.has(chave):
				p[chave] = _vec(p[chave])
		npc.rotina.append(p)
	add_child(npc)
	if d.has("gesto"):
		npc.figura.gesto = str(d["gesto"])
	if d.has("segurar"):
		var obj := Objetos.por_nome(str(d["segurar"]))
		if obj:
			npc.figura.segurar(obj, 1)
	if d.get("sentado", false):
		npc.figura.altura_assento = float(d.get("assento", 0.9))
		npc.figura.sentar_ja()
	return npc


## Crianças brincando (pega-pega, ciranda, bola). Cada criança é um NPC normal:
## dá para conversar quando você chega pertinho.
func _criar_brincadeiras(mapa: Dictionary) -> void:
	for b in mapa.get("brincadeiras", []):
		var grupo := Brincadeira.new()
		grupo.tipo = str(b.get("tipo", "pega_pega"))
		grupo.centro = _vec(b.get("centro"))
		grupo.raio = float(b.get("raio", 3.5))
		grupo.com_cachorro = bool(b.get("cachorro", false))
		var n := (b.get("criancas", []) as Array).size()
		var i := 0
		for c in b.get("criancas", []):
			var d: Dictionary = (c as Dictionary).duplicate()
			if not d.has("posicao"):
				var a := TAU * i / maxf(n, 1)
				var p := grupo.centro + Vector3(cos(a), 0, sin(a)) * grupo.raio * 0.7
				d["posicao"] = [p.x, p.y + 0.1, p.z]
			var npc := _criar_npc(d)
			npc.interagido.connect(_ao_interagir)
			npcs[npc.id] = npc
			grupo.criancas.append(npc)
			i += 1
		add_child(grupo)


## Bichos: {"tipo": "vaca", "posicao": [x,y,z], "raio": 4, "quantos": 3, "seguir": "id_do_npc"}
func _criar_animais(mapa: Dictionary) -> void:
	for a in mapa.get("animais", []):
		for k in int(a.get("quantos", 1)):
			var bicho := Animal.new()
			bicho.tipo = str(a.get("tipo", "galinha"))
			bicho.centro = _vec(a.get("posicao"))
			bicho.raio = float(a.get("raio", 3.0))
			var ang := randf() * TAU
			bicho.position = bicho.centro + Vector3(cos(ang), 0.05, sin(ang)) * randf() * bicho.raio * 0.8
			if a.has("seguir") and npcs.has(str(a["seguir"])):
				bicho.seguir = npcs[str(a["seguir"])]
			add_child(bicho)


func _criar_guardas(mapa: Dictionary) -> void:
	for d in mapa.get("guardas", []):
		var pts: Array[Vector3] = []
		for p in d.get("pontos", []):
			pts.append(_vec(p))
		if pts.is_empty():
			continue
		var g := Guarda.new()
		g.configurar(str(d.get("nome", "Guarda")), pts, float(d.get("espera", 2.0)))
		g.position = pts[0] + Vector3(0, 0.1, 0)
		add_child(g)
		g.capturou_jogador.connect(_ao_capturar)
		guardas.append(g)


# =========================================================================
#  História
# =========================================================================

func _ao_interagir(npc: Npc) -> void:
	_virar_para_conversa(npc)
	match npc.id:
		"princesa":
			await _final(npc)
		_:
			(Jogo.jornada["conversas"] as Dictionary)[npc.id] = true
			await Dialogo.falar(npc.dialogo)
	_terminar_conversa()


# ------------------------------------------------------------ conversa cara a cara
# O diálogo pausa o jogo, mas os dois continuam vivos: viram um para o outro,
# se olham nos olhos e a boca de quem fala mexe.

var _conversando_com: Npc = null


func _virar_para_conversa(npc: Npc) -> void:
	_conversando_com = npc
	npc.comecar_conversa()
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)     # roda mesmo com o jogo pausado
	for par in [[jogador, npc], [npc, jogador]]:
		var quem: Node3D = par[0]
		var outro: Node3D = par[1]
		var d := outro.global_position - quem.global_position
		if Vector2(d.x, d.z).length() < 0.05:
			continue
		var de := quem.rotation.y
		var para := de + angle_difference(de, atan2(d.x, d.z))
		t.tween_property(quem, "rotation:y", para, 0.45)
		(quem.get("figura") as Figura).olhar_alvo = (outro.get("figura") as Figura).cabeca.global_position


func _terminar_conversa() -> void:
	if is_instance_valid(_conversando_com):
		_conversando_com.figura.olhar_alvo = null
		_conversando_com.figura.falando = false
		_conversando_com.terminar_conversa()
	jogador.figura.olhar_alvo = null
	jogador.figura.falando = false
	_conversando_com = null


func _ao_iniciar_fala_npc(quem: String) -> void:
	if Jogo.em_cena or not is_instance_valid(_conversando_com):
		return
	var e_o_npc := quem == Jogo.formatar(_conversando_com.nome_exibicao)
	_conversando_com.figura.falando = e_o_npc
	jogador.figura.falando = quem == Jogo.nome("protagonista")


func _ao_completar_fala_npc() -> void:
	if Jogo.em_cena or not is_instance_valid(_conversando_com):
		return
	_conversando_com.figura.falando = false
	jogador.figura.falando = false


## Eventos disparados por "acao" dentro do dialogos.json.
func _ao_acao_dialogo(nome_acao: String) -> void:
	if is_instance_valid(cena) and Jogo.em_cena:
		return                    # a cutscene trata as próprias ações
	match nome_acao:
		_:
			push_warning("Ação de diálogo desconhecida: " + nome_acao)


## Ao entrar no palácio, o objetivo muda.
func _criar_aviso_do_palacio() -> void:
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2       # camada do jogador
	var cs := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(19, 9.5, 8)
	cs.shape = caixa
	area.add_child(cs)
	area.position = Vector3(0, 8.75, -47)
	add_child(area)
	area.body_entered.connect(func(corpo: Node3D) -> void:
		if corpo == jogador and not _final_iniciado:
			hud.objetivo(Jogo.texto("objetivo_palacio")))


func _ao_capturar(_guarda: Guarda) -> void:
	if _capturando or _final_iniciado:
		return
	_capturando = true
	Jogo.bloqueado = true
	Jogo.capturas += 1
	hud.mensagem_grande(Jogo.texto("capturado"), 1.2)
	await get_tree().create_timer(1.3).timeout
	await hud.escurecer()
	jogador.teleportar(Jogo.ponto_controle, Jogo.ponto_controle_rotacao)
	for g in guardas:
		g.reiniciar()
	camera.pular_para_alvo()
	await get_tree().create_timer(0.3).timeout
	await hud.clarear()
	Jogo.bloqueado = false
	_capturando = false


func _final(npc: Npc) -> void:
	if _final_iniciado:
		return
	_final_iniciado = true
	npc.interativo = false
	Jogo.bloqueado = true
	dia_noite.parado = true
	hud.objetivo(Jogo.texto("objetivo_final"))
	await Dialogo.falar("final_chegada")
	var texto := Jogo.texto_final_da_carta(dia_noite.hora)
	await hud.mostrar_carta(texto)
	await Dialogo.falar("final_reacao_" + Jogo.tom_dominante_final())
	# Se Zaion trouxe algo da jornada (um presente, uma lembrança), ela comenta.
	for chave in Dialogo.dados.keys():
		if str(chave).begins_with("final_memoria_") and Jogo.lembra(str(chave).substr(14)):
			await Dialogo.falar(chave)
			break
	var fim := Jogo.texto("fim_unica").replace("{n}", _formatar_numero(Jogo.combinacoes_possiveis()))
	if not Jogo.marcas_da_carta.is_empty():
		fim += "\n\n" + Jogo.texto("fim_marcas") + "\n· " + "\n· ".join(Jogo.marcas_da_carta.map(func(m): return Jogo.formatar(m)))
	if Jogo.capturas > 0:
		fim += "\n\n" + Jogo.texto("fim_capturas")
	fim += "\n\n" + Jogo.texto("fim_recomecar")
	Jogo.capturar_mouse(false)
	await hud.mostrar_fim(fim)
	get_tree().reload_current_scene()


func _formatar_numero(n: int) -> String:
	var s := str(n)
	var r := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		r = s[i] + r
		c += 1
		if c % 3 == 0 and i > 0:
			r = "." + r
	return r
