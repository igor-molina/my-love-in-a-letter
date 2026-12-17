class_name Hud
extends CanvasLayer
## Interface na tela: título, objetivo, relógio, alerta dos guardas,
## mensagens, tela de pausa e a leitura da carta no final.

signal _confirmou

var jogador: Jogador
var dia_noite: DiaNoite
var guardas: Array[Guarda] = []

var _esperando_confirmacao := false
var _lendo_carta := false
var _digitando_carta := false
var _letras_carta := 0.0
var _em_titulo := false

var _fonte_carta: SystemFont
var _titulo: Control
var _objetivo: Label
var _relogio: Label
var _estado: Label
var _prompt: Label
var _dica: Label
var _mensagem: Label
var _alerta: ProgressBar
var _alerta_estilo: StyleBoxFlat
var _escuro: ColorRect
var _carta: Control
var _carta_texto: RichTextLabel
var _carta_rodape: Label
var _pausa: Control
var _fim: Control
var _fim_texto: Label
var _tween_dica: Tween
var _tween_msg: Tween


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fonte_carta = SystemFont.new()
	_fonte_carta.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Book Antiqua", "Times New Roman", "serif"])
	_construir()


func _process(delta: float) -> void:
	if dia_noite:
		_relogio.text = "%s  ·  %s" % [Jogo.hora_formatada(dia_noite.hora), Jogo.periodo(dia_noite.hora)]
	if jogador:
		if jogador.escondido:
			_estado.text = "✦ " + Jogo.texto("estado_escondido")
		elif jogador.agachado:
			_estado.text = Jogo.texto("estado_agachado")
		else:
			_estado.text = ""
		var alvo := jogador.alvo_interacao
		if alvo and not Dialogo.ativo and not Jogo.bloqueado:
			var chave := "prompt_entregar" if str(alvo.get("id")) == "princesa" else "prompt_falar"
			_prompt.text = Jogo.texto(chave).replace("{alvo}", Jogo.formatar(str(alvo.get("nome_exibicao"))))
			_prompt.show()
		else:
			_prompt.hide()
	# Barra de alerta: mostra o guarda mais desconfiado.
	var maior := 0.0
	var perseguindo := false
	for g in guardas:
		maior = maxf(maior, g.suspeita)
		if g.estado == Guarda.Estado.PERSEGUINDO:
			perseguindo = true
	_alerta.value = maior
	_alerta.visible = maior > 0.01 and not Jogo.bloqueado
	_alerta_estilo.bg_color = Color("#ff4a3a") if perseguindo else Color("#ffd040").lerp(Color("#ff8a3a"), maior)

	if _lendo_carta and _digitando_carta:
		_letras_carta += delta * 38.0
		_carta_texto.visible_characters = int(_letras_carta)
		if _carta_texto.visible_characters >= _carta_texto.get_total_character_count():
			_digitando_carta = false
			_carta_texto.visible_characters = -1
			_carta_rodape.show()


func _unhandled_input(evento: InputEvent) -> void:
	var confirmar := evento.is_action_pressed("interagir") or evento.is_action_pressed("ui_accept")
	if _lendo_carta and confirmar:
		get_viewport().set_input_as_handled()
		if _digitando_carta:
			_letras_carta = 999999.0
		else:
			_confirmou.emit()
		return
	if _esperando_confirmacao and confirmar:
		get_viewport().set_input_as_handled()
		_esperando_confirmacao = false
		_confirmou.emit()
		return
	if evento.is_action_pressed("pausar") and not _em_titulo and not Jogo.em_cena and not _lendo_carta and not Dialogo.ativo and not _fim.visible:
		get_viewport().set_input_as_handled()
		alternar_pausa()


# =========================================================================
#  API usada pelo main.gd
# =========================================================================

func mostrar_titulo() -> void:
	_em_titulo = true
	_titulo.show()
	_esperando_confirmacao = true
	await _confirmou
	var t := create_tween()
	t.tween_property(_titulo, "modulate:a", 0.0, 0.8)
	await t.finished
	_titulo.hide()
	_em_titulo = false


## Esconde objetivo, relógio e estado durante as cutscenes.
func interface_de_jogo(visivel: bool) -> void:
	for c in [_objetivo, _relogio, _estado]:
		var t := create_tween()
		t.tween_property(c, "modulate:a", 1.0 if visivel else 0.0, 0.5)


func objetivo(texto: String) -> void:
	_objetivo.text = "◆  " + texto


func dica(texto: String, segundos: float = 6.0) -> void:
	_dica.text = texto
	_dica.modulate.a = 0.0
	if _tween_dica:
		_tween_dica.kill()
	_tween_dica = create_tween()
	_tween_dica.tween_property(_dica, "modulate:a", 1.0, 0.4)
	_tween_dica.tween_interval(segundos)
	_tween_dica.tween_property(_dica, "modulate:a", 0.0, 0.8)


func mensagem_grande(texto: String, segundos: float = 1.6) -> void:
	_mensagem.text = texto
	_mensagem.modulate.a = 0.0
	if _tween_msg:
		_tween_msg.kill()
	_tween_msg = create_tween()
	_tween_msg.tween_property(_mensagem, "modulate:a", 1.0, 0.25)
	_tween_msg.tween_interval(segundos)
	_tween_msg.tween_property(_mensagem, "modulate:a", 0.0, 0.6)


func escurecer(duracao: float = 0.6) -> void:
	var t := create_tween()
	t.tween_property(_escuro, "color:a", 1.0, duracao)
	await t.finished


func clarear(duracao: float = 0.8) -> void:
	var t := create_tween()
	t.tween_property(_escuro, "color:a", 0.0, duracao)
	await t.finished


## Mostra a carta sendo "lida", letra por letra. Termina quando o jogador confirma.
func mostrar_carta(texto: String) -> void:
	get_tree().paused = true
	_carta_texto.text = texto
	_carta_texto.visible_characters = 0
	_letras_carta = 0.0
	_digitando_carta = true
	_carta_rodape.hide()
	_carta.modulate.a = 0.0
	_carta.show()
	_lendo_carta = true
	create_tween().tween_property(_carta, "modulate:a", 1.0, 1.0)
	await _confirmou
	_lendo_carta = false
	var t := create_tween()
	t.tween_property(_carta, "modulate:a", 0.0, 0.6)
	await t.finished
	_carta.hide()
	get_tree().paused = false


func mostrar_fim(texto: String) -> void:
	get_tree().paused = true
	_fim_texto.text = texto
	_fim.modulate.a = 0.0
	_fim.show()
	create_tween().tween_property(_fim, "modulate:a", 1.0, 1.5)
	await get_tree().create_timer(1.5, true).timeout
	_esperando_confirmacao = true
	await _confirmou
	get_tree().paused = false


func alternar_pausa() -> void:
	var pausar := not _pausa.visible
	_pausa.visible = pausar
	get_tree().paused = pausar
	Jogo.capturar_mouse(not pausar)
	if pausar:
		(_pausa.find_child("Continuar", true, false) as Button).grab_focus()


# =========================================================================
#  Construção da interface
# =========================================================================

func _construir() -> void:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)

	_objetivo = _label(raiz, 22, Color("#fff2d8"))
	_objetivo.position = Vector2(32, 26)

	_relogio = _label(raiz, 20, Color("#ffe0a8"))
	_relogio.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_relogio.offset_left = -360
	_relogio.offset_right = -32
	_relogio.offset_top = 26
	_relogio.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_estado = _label(raiz, 22, Color("#b8f0a8"))
	_estado.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_estado.offset_left = 32
	_estado.offset_top = -60

	_alerta = ProgressBar.new()
	_alerta.max_value = 1.0
	_alerta.show_percentage = false
	_alerta.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_alerta.offset_left = -150
	_alerta.offset_right = 150
	_alerta.offset_top = 30
	_alerta.offset_bottom = 44
	_alerta_estilo = StyleBoxFlat.new()
	_alerta_estilo.set_corner_radius_all(7)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0, 0, 0, 0.45)
	fundo.set_corner_radius_all(7)
	_alerta.add_theme_stylebox_override("fill", _alerta_estilo)
	_alerta.add_theme_stylebox_override("background", fundo)
	raiz.add_child(_alerta)

	_prompt = _label(raiz, 24, Color.WHITE)
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_left = -400
	_prompt.offset_right = 400
	_prompt.offset_top = -150
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_dica = _label(raiz, 21, Color("#fff6e4"))
	_dica.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dica.offset_left = -560
	_dica.offset_right = 560
	_dica.offset_top = -100
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica.modulate.a = 0.0

	_mensagem = _label(raiz, 44, Color("#ffe2b0"))
	_mensagem.set_anchors_preset(Control.PRESET_CENTER)
	_mensagem.offset_left = -700
	_mensagem.offset_right = 700
	_mensagem.offset_top = -140
	_mensagem.offset_bottom = -40
	_mensagem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mensagem.modulate.a = 0.0

	_escuro = ColorRect.new()
	_escuro.color = Color(0.02, 0.02, 0.06, 0.0)
	_escuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_escuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_escuro)

	_construir_titulo(raiz)
	_construir_carta(raiz)
	_construir_pausa(raiz)
	_construir_fim(raiz)


func _label(pai: Control, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	return l


func _construir_titulo(raiz: Control) -> void:
	_titulo = Control.new()
	_titulo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_titulo)
	var faixa := ColorRect.new()
	faixa.color = Color(0.03, 0.03, 0.1, 0.55)
	faixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	faixa.anchor_top = 0.28
	faixa.anchor_bottom = 0.62
	_titulo.add_child(faixa)
	var nome := _label(_titulo, 76, Color("#ffe6b8"))
	nome.add_theme_font_override("font", _fonte_carta)
	nome.text = Jogo.texto("titulo")
	nome.set_anchors_preset(Control.PRESET_CENTER)
	nome.offset_left = -800
	nome.offset_right = 800
	nome.offset_top = -170
	nome.offset_bottom = -70
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := _label(_titulo, 26, Color("#d8c8f0"))
	sub.add_theme_font_override("font", _fonte_carta)
	sub.text = Jogo.texto("subtitulo")
	sub.set_anchors_preset(Control.PRESET_CENTER)
	sub.offset_left = -800
	sub.offset_right = 800
	sub.offset_top = -60
	sub.offset_bottom = -20
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var comecar := _label(_titulo, 22, Color.WHITE)
	comecar.text = Jogo.texto("comecar")
	comecar.set_anchors_preset(Control.PRESET_CENTER)
	comecar.offset_left = -800
	comecar.offset_right = 800
	comecar.offset_top = 40
	comecar.offset_bottom = 80
	comecar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pisca := comecar.create_tween().set_loops()
	pisca.tween_property(comecar, "modulate:a", 0.35, 0.9)
	pisca.tween_property(comecar, "modulate:a", 1.0, 0.9)
	_titulo.hide()


func _construir_carta(raiz: Control) -> void:
	_carta = Control.new()
	_carta.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(_carta)
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.02, 0.08, 0.6)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_carta.add_child(fundo)

	var papel := PanelContainer.new()
	papel.anchor_left = 0.5
	papel.anchor_right = 0.5
	papel.anchor_top = 0.05
	papel.anchor_bottom = 0.95
	papel.offset_left = -420
	papel.offset_right = 420
	papel.rotation_degrees = -0.6
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#f4e7c8")
	estilo.border_color = Color("#b98a5a")
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(6)
	estilo.shadow_color = Color(0, 0, 0, 0.5)
	estilo.shadow_size = 18
	estilo.content_margin_left = 56
	estilo.content_margin_right = 56
	estilo.content_margin_top = 44
	estilo.content_margin_bottom = 30
	papel.add_theme_stylebox_override("panel", estilo)
	_carta.add_child(papel)

	var coluna := VBoxContainer.new()
	papel.add_child(coluna)
	_carta_texto = RichTextLabel.new()
	_carta_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_carta_texto.scroll_following = true
	_carta_texto.add_theme_font_override("normal_font", _fonte_carta)
	_carta_texto.add_theme_font_size_override("normal_font_size", 21)
	_carta_texto.add_theme_color_override("default_color", Color("#3a2418"))
	_carta_texto.add_theme_constant_override("line_separation", 5)
	coluna.add_child(_carta_texto)
	_carta_rodape = Label.new()
	_carta_rodape.text = Jogo.texto("carta_continuar")
	_carta_rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_carta_rodape.add_theme_color_override("font_color", Color("#9a6a4a"))
	_carta_rodape.add_theme_font_size_override("font_size", 16)
	coluna.add_child(_carta_rodape)
	_carta.hide()


func _construir_pausa(raiz: Control) -> void:
	_pausa = Control.new()
	_pausa.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(_pausa)
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.02, 0.08, 0.65)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pausa.add_child(fundo)
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_CENTER)
	caixa.offset_left = -160
	caixa.offset_right = 160
	caixa.offset_top = -120
	caixa.offset_bottom = 120
	caixa.add_theme_constant_override("separation", 14)
	_pausa.add_child(caixa)
	var t := _label(caixa, 40, Color("#ffe6b8"))
	t.text = Jogo.texto("pausa")
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for par in [["Continuar", "continuar"], ["Recomecar", "recomecar"], ["Sair", "sair"]]:
		var b := Button.new()
		b.name = par[0]
		b.text = Jogo.texto(par[1])
		b.add_theme_font_size_override("font_size", 24)
		caixa.add_child(b)
		b.pressed.connect(_botao_pausa.bind(str(par[0])))
	_pausa.hide()


func _botao_pausa(qual: String) -> void:
	match qual:
		"Continuar":
			alternar_pausa()
		"Recomecar":
			get_tree().paused = false
			get_tree().reload_current_scene()
		"Sair":
			get_tree().quit()


func _construir_fim(raiz: Control) -> void:
	_fim = Control.new()
	_fim.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(_fim)
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.02, 0.08, 0.8)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fim.add_child(fundo)
	var t := _label(_fim, 72, Color("#ffe6b8"))
	t.add_theme_font_override("font", _fonte_carta)
	t.text = Jogo.texto("fim")
	t.set_anchors_preset(Control.PRESET_CENTER)
	t.offset_left = -600
	t.offset_right = 600
	t.offset_top = -330
	t.offset_bottom = -230
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fim_texto = _label(_fim, 21, Color("#f0e4ff"))
	_fim_texto.set_anchors_preset(Control.PRESET_CENTER)
	_fim_texto.offset_left = -620
	_fim_texto.offset_right = 620
	_fim_texto.offset_top = -210
	_fim_texto.offset_bottom = 420
	_fim_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fim_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fim.hide()
