extends CanvasLayer
## "Dialogo" — mostra as conversas escritas em dados/dialogos.json (autoload).
##
## Uso em qualquer script:
##     await Dialogo.falar("encontro_princesa")
##
## Cada fala é um objeto com:
##   "quem"     → nome de quem fala (aceita {protagonista}, {princesa}...)
##   "texto"    → o que é dito
##   "escolhas" → (opcional) lista de respostas que o jogador pode escolher
##   "acao"     → (opcional) nome de um evento que o jogo executa nessa hora,
##                ou uma lista de nomes: ["gesto:princesa:rir", "corar:protagonista:1"]

signal terminou(id: String)
signal acao(nome: String)
signal fala_iniciada(quem: String)    # uma fala começou a ser escrita (quem já formatado)
signal fala_completa                  # o texto da fala terminou de aparecer

const CAMINHO := "res://dados/dialogos.json"
const LETRAS_POR_SEGUNDO := 48.0

var dados: Dictionary = {}
var ativo := false
## Nas conversas normais o mundo congela. Nas cutscenes ele continua vivo
## (os personagens se mexem enquanto falam), então a cena desliga isto.
var pausar_jogo := true
var fim_ms := 0

var _fila: Array = []
var _id := ""
var _linha: Dictionary = {}
var _digitando := false
var _letras := 0.0

const ALTURA_MINIMA := 214.0         # altura da caixa sem escolhas (pixels)

var _painel: PanelContainer
var _nome: Label
var _texto: RichTextLabel
var _escolhas: VBoxContainer
var _seta: Label


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	dados = Jogo.ler_json(CAMINHO)
	_construir_interface()
	_painel.hide()


## Inicia um diálogo e espera ele acabar.
func falar(id: String) -> void:
	iniciar(id)
	await terminou


func iniciar(id: String) -> void:
	_id = id
	if dados.has(id) and dados[id] is Array:
		_fila = (dados[id] as Array).duplicate(true)
	else:
		_fila = [{"quem": "???", "texto": "(O diálogo \"%s\" não existe em dialogos.json)" % id}]
	ativo = true
	if pausar_jogo:
		get_tree().paused = true
	_painel.show()
	_proxima()


func _proxima() -> void:
	for filho in _escolhas.get_children():
		filho.queue_free()
	_escolhas.hide()
	_seta.hide()
	if _fila.is_empty():
		_encerrar()
		return
	var linha: Dictionary = _fila.pop_front()
	if linha.has("memoria"):
		Jogo.lembrar(str(linha["memoria"]))      # a carta vai se lembrar disto
	if linha.has("acao"):
		_emitir_acoes(linha["acao"])
	if not linha.has("texto"):
		_proxima()
		return
	_linha = linha
	var quem := Jogo.formatar(str(linha.get("quem", "")))
	_nome.text = quem
	_nome.get_parent().visible = quem != ""
	_texto.text = Jogo.formatar(str(linha["texto"]))
	_texto.visible_characters = 0
	_letras = 0.0
	_digitando = true
	_ajustar_altura.call_deferred()
	fala_iniciada.emit(quem)


func _emitir_acoes(a: Variant) -> void:
	if a is Array:
		for item in a:
			acao.emit(str(item))
	else:
		acao.emit(str(a))


func _process(delta: float) -> void:
	if not ativo or not _digitando:
		return
	_letras += delta * LETRAS_POR_SEGUNDO
	_texto.visible_characters = int(_letras)
	if _texto.visible_characters >= _texto.get_total_character_count():
		_terminar_digitacao()


func _terminar_digitacao() -> void:
	_digitando = false
	_texto.visible_characters = -1
	fala_completa.emit()
	if _linha.has("escolhas"):
		_mostrar_escolhas(_linha["escolhas"], str(_linha.get("quem", "")))
	else:
		_seta.show()


func _mostrar_escolhas(opcoes: Array, quem: String) -> void:
	Jogo.capturar_mouse(false)
	_escolhas.show()
	var primeiro: Button = null
	for op in opcoes:
		if not escolha_disponivel(op):
			continue
		var b := Button.new()
		b.text = "›  " + Jogo.formatar(str(op.get("texto", "...")))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # opção longa quebra a linha
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(_escolher.bind(op, quem))
		_escolhas.add_child(b)
		if primeiro == null:
			primeiro = b
	if primeiro:
		primeiro.call_deferred("grab_focus")
	_ajustar_altura.call_deferred()


## Uma escolha pode exigir algo da jornada ("requer") ou sumir por causa de algo
## ("evita"), com as mesmas condições da carta. Ex.: "requer": ["memoria:pao_no_bolso"]
## só mostra "dar o pão" se o Zaion guardou o pão.
func escolha_disponivel(op: Dictionary) -> bool:
	for c in op.get("requer", []):
		if not Jogo._condicao_valida(str(c), -1.0):
			return false
	for c in op.get("evita", []):
		if Jogo._condicao_valida(str(c), -1.0):
			return false
	return true


## A caixa fica presa ao pé da tela e cresce PARA CIMA até caber tudo
## (fala + escolhas). Quando a fala seguinte é curta, ela volta a encolher.
func _ajustar_altura() -> void:
	var altura := maxf(ALTURA_MINIMA, _painel.get_combined_minimum_size().y)
	_painel.offset_top = _painel.offset_bottom - altura


func _escolher(op: Dictionary, quem: String) -> void:
	if op.has("tom"):
		Jogo.adicionar_tom(str(op["tom"]))
	if op.has("memoria"):
		Jogo.lembrar(str(op["memoria"]))
	if op.has("acao"):
		_emitir_acoes(op["acao"])
	var minha := {"quem": "{protagonista}", "texto": op.get("texto", "")}
	if op.has("acao_fala"):
		minha["acao"] = op["acao_fala"]
	var novas: Array = [minha]
	if op.has("resposta"):
		var resposta := {"quem": op.get("quem_responde", quem), "texto": op["resposta"]}
		if op.has("acao_resposta"):
			resposta["acao"] = op["acao_resposta"]
		novas.append(resposta)
	_fila = novas + _fila
	Jogo.capturar_mouse(true)
	_proxima()


func _encerrar() -> void:
	ativo = false
	_painel.hide()
	if pausar_jogo:
		get_tree().paused = false
	fim_ms = Time.get_ticks_msec()
	terminou.emit(_id)


func _unhandled_input(evento: InputEvent) -> void:
	if not ativo:
		return
	var avancar := evento.is_action_pressed("interagir") or evento.is_action_pressed("ui_accept")
	if evento is InputEventMouseButton and evento.is_pressed() \
			and (evento as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT \
			and not _escolhas.visible:
		avancar = true
	if not avancar:
		return
	get_viewport().set_input_as_handled()
	if _digitando:
		_letras = 99999.0
	elif _escolhas.visible:
		var foco := get_viewport().gui_get_focus_owner()
		if foco is Button:
			(foco as Button).pressed.emit()
	else:
		_proxima()


# -------------------------------------------------------------------------
func _construir_interface() -> void:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)

	_painel = PanelContainer.new()
	_painel.anchor_left = 0.15
	_painel.anchor_right = 0.85
	_painel.anchor_top = 1.0
	_painel.anchor_bottom = 1.0
	_painel.offset_bottom = -36
	_painel.offset_top = _painel.offset_bottom - ALTURA_MINIMA
	_painel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.07, 0.06, 0.13, 0.88)
	estilo.border_color = Color(0.95, 0.78, 0.5, 0.9)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(18)
	estilo.content_margin_left = 28
	estilo.content_margin_right = 28
	estilo.content_margin_top = 18
	estilo.content_margin_bottom = 18
	_painel.add_theme_stylebox_override("panel", estilo)
	raiz.add_child(_painel)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	_painel.add_child(coluna)

	var etiqueta := PanelContainer.new()
	var estilo_nome := StyleBoxFlat.new()
	estilo_nome.bg_color = Color(0.95, 0.72, 0.42)
	estilo_nome.set_corner_radius_all(10)
	estilo_nome.content_margin_left = 12
	estilo_nome.content_margin_right = 12
	estilo_nome.content_margin_top = 2
	estilo_nome.content_margin_bottom = 2
	etiqueta.add_theme_stylebox_override("panel", estilo_nome)
	etiqueta.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	coluna.add_child(etiqueta)
	_nome = Label.new()
	_nome.add_theme_font_size_override("font_size", 20)
	_nome.add_theme_color_override("font_color", Color(0.15, 0.08, 0.1))
	etiqueta.add_child(_nome)

	_texto = RichTextLabel.new()
	_texto.fit_content = true
	_texto.scroll_active = false
	_texto.add_theme_font_size_override("normal_font_size", 24)
	_texto.custom_minimum_size = Vector2(0, 70)
	coluna.add_child(_texto)

	_escolhas = VBoxContainer.new()
	_escolhas.add_theme_constant_override("separation", 4)
	coluna.add_child(_escolhas)

	_seta = Label.new()
	_seta.text = "▼"
	_seta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_seta.add_theme_color_override("font_color", Color(0.95, 0.78, 0.5))
	coluna.add_child(_seta)
