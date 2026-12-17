extends Node
## "Jogo" — estado global da partida (autoload).
##
## Guarda tudo o que precisa sobreviver entre cenas e ser lido de qualquer lugar:
## configurações (dados/config.json), textos de interface (dados/textos.json),
## a carta de amor (dados/carta.json), o "tom" que o jogador escolheu nas
## conversas, o número de capturas e o último ponto de controle.

const CAMINHO_CONFIG := "res://dados/config.json"
const CAMINHO_TEXTOS := "res://dados/textos.json"
const CAMINHO_CARTA := "res://dados/carta.json"

var config: Dictionary = {}
var textos: Dictionary = {}
var dados_carta: Dictionary = {}

# --- Estado da partida ---------------------------------------------------
var capturas := 0
var pontos_de_tom := {"poetico": 0, "timido": 0, "ousado": 0, "sincero": 0}
var partes_da_carta: Array[String] = []   # escolhidas quando a carta é "escrita"
var carta_escrita := false
var tom_da_carta := ""

## Memórias: coisas que aconteceram (ou foram ditas) e que a carta pode lembrar.
## São marcadas pelo dialogos.json com "memoria": "nome" numa fala ou escolha,
## ou pelo código com Jogo.lembrar("nome").
var memorias := {}
## O que aconteceu no caminho até a torre (também vira parte da carta).
var jornada := {}
## Frases curtas explicando o que deixou a carta assim (mostradas no final).
var marcas_da_carta: Array[String] = []
var ponto_controle := Vector3.ZERO
var ponto_controle_rotacao := 0.0
var bloqueado := true                      # true = jogador não se move (títulos, cenas)
var em_cena := false                       # true durante uma cutscene (sem pausa, sem HUD)

# Referências preenchidas pela cena principal.
var jogador: Jogador
var dia_noite: DiaNoite

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	config = ler_json(CAMINHO_CONFIG)
	textos = ler_json(CAMINHO_TEXTOS)
	dados_carta = ler_json(CAMINHO_CARTA)
	_configurar_controles()


func reiniciar_partida() -> void:
	capturas = 0
	for k in pontos_de_tom.keys():
		pontos_de_tom[k] = 0
	partes_da_carta.clear()
	carta_escrita = false
	tom_da_carta = ""
	memorias.clear()
	marcas_da_carta.clear()
	jornada = {
		"conversas": {},          # id do NPC -> true
		"pulos": 0,
		"tempo_escondido": 0.0,   # segundos agachado dentro de um esconderijo
		"perseguicoes": 0,        # vezes que um guarda saiu correndo atrás
		"segundos": 0.0,          # duração da jornada (do fim da abertura até a torre)
	}
	bloqueado = true
	em_cena = false


# =========================================================================
#  Leitura de dados
# =========================================================================

func ler_json(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		push_error("Arquivo não encontrado: " + caminho)
		return {}
	var texto := FileAccess.get_file_as_string(caminho)
	var json := JSON.new()
	var erro := json.parse(texto)
	if erro != OK:
		# Mensagem amigável: diz a linha exata do erro no JSON.
		push_error("Erro no arquivo %s, linha %d: %s" % [caminho, json.get_error_line(), json.get_error_message()])
		return {}
	if json.data is Dictionary:
		return json.data
	return {}


## Lê um valor de config.json com segurança: cfg("guardas", "alcance_visao_dia", 12.0)
func cfg(secao: String, chave: String, padrao: Variant) -> Variant:
	var s: Variant = config.get(secao, {})
	if s is Dictionary:
		return s.get(chave, padrao)
	return padrao


## Lê um texto de textos.json já com os {marcadores} trocados.
func texto(chave: String) -> String:
	var t: Variant = textos.get(chave, chave)
	if t is Array:
		t = t[_rng.randi_range(0, t.size() - 1)] if t.size() > 0 else chave
	return formatar(str(t))


## Troca {protagonista}, {princesa}, {reino}, {capturas} pelos valores reais.
func formatar(t: String) -> String:
	var nomes: Dictionary = config.get("nomes", {})
	for chave in nomes.keys():
		t = t.replace("{" + str(chave) + "}", str(nomes[chave]))
	t = t.replace("{capturas}", str(capturas))
	return t


func nome(chave: String) -> String:
	var nomes: Dictionary = config.get("nomes", {})
	return str(nomes.get(chave, chave))


# =========================================================================
#  A carta de amor
# =========================================================================

func lembrar(memoria: String) -> void:
	if memoria != "":
		memorias[memoria] = true


func lembra(memoria: String) -> bool:
	return memorias.has(memoria)


## Soma algo na jornada: Jogo.contar("pulos") ou Jogo.contar("tempo_escondido", delta).
func contar(chave: String, quanto: float = 1.0) -> void:
	if em_cena or bloqueado:
		return
	jornada[chave] = jornada.get(chave, 0) + quanto


func adicionar_tom(tom: String) -> void:
	if pontos_de_tom.has(tom):
		pontos_de_tom[tom] += 1


func tom_dominante() -> String:
	var melhor := "sincero"
	var maior := -1
	# Em caso de empate, sorteia entre os empatados.
	var candidatos: Array[String] = []
	for tom in pontos_de_tom.keys():
		var p: int = pontos_de_tom[tom]
		if p > maior:
			maior = p
			candidatos = [str(tom)]
		elif p == maior:
			candidatos.append(str(tom))
	if candidatos.size() > 0:
		melhor = candidatos[_rng.randi_range(0, candidatos.size() - 1)]
	return melhor


## O tom usado quando a carta foi escrita (decide a reação da princesa no final).
func tom_dominante_final() -> String:
	return tom_da_carta if tom_da_carta != "" else tom_dominante()


## Sorteia um parágrafo de cada seção de carta.json, favorecendo o tom do jogador.
## O jogador NÃO vê o resultado: ele só é lido no final, pela princesa.
##
## Cada seção pode ser de dois tipos:
##  - normal: sorteia UMA variante. Variantes com "requer" (memórias ou condições
##    da jornada) só entram se tudo for verdade, e aí têm prioridade alta.
##  - "tipo": "fragmentos": junta até "maximo" frases que valem para esta
##    jornada, num parágrafo só (ex.: o caminho até a torre).
func compor_carta(hora: float = -1.0) -> void:
	var tom := tom_dominante()
	tom_da_carta = tom
	partes_da_carta.clear()
	marcas_da_carta.clear()
	for secao in dados_carta.get("secoes", []):
		var variantes: Array = secao.get("variantes", [])
		var escolhida := ""
		if str(secao.get("tipo", "")) == "fragmentos":
			escolhida = _juntar_fragmentos(secao, tom, hora)
		else:
			escolhida = _sortear_variante(variantes, tom, hora)
		if escolhida != "":
			partes_da_carta.append(escolhida)
	carta_escrita = true


## Diz se a variante pode entrar na carta e quanto ela "pesa" no sorteio.
func _peso_da_variante(v: Dictionary, tom: String, hora: float) -> float:
	for r in v.get("requer", []):
		if not _condicao_valida(str(r), hora):
			return 0.0
	for e in v.get("evita", []):
		if _condicao_valida(str(e), hora):
			return 0.0
	var tons: Array = v.get("tons", [])
	var peso := 0.0
	if tons.is_empty():
		peso = 2.0          # serve para qualquer tom
	elif tom in tons:
		peso = 5.0          # combina com o jeito do jogador
	if not (v.get("requer", []) as Array).is_empty():
		# lembra de algo que REALMENTE aconteceu: quase sempre ganha
		peso = maxf(peso, 2.0) * 6.0
	return peso


func _sortear_variante(variantes: Array, tom: String, hora: float) -> String:
	var pesos: Array[float] = []
	var total := 0.0
	for v in variantes:
		var peso := _peso_da_variante(v, tom, hora)
		pesos.append(peso)
		total += peso
	if total <= 0.0:
		return ""
	var sorteio := _rng.randf() * total
	for i in variantes.size():
		sorteio -= pesos[i]
		if sorteio <= 0.0:
			_anotar_marca(variantes[i])
			return str(variantes[i].get("texto", ""))
	_anotar_marca(variantes[-1])
	return str(variantes[-1].get("texto", ""))


func _juntar_fragmentos(secao: Dictionary, tom: String, hora: float) -> String:
	var validos: Array = []
	for v in secao.get("variantes", []):
		var peso := _peso_da_variante(v, tom, hora)
		if peso > 0.0:
			validos.append({"v": v, "peso": peso + _rng.randf() * 2.0})
	# os mais "pesados" primeiro (os que lembram algo verdadeiro), sem repetir grupo
	validos.sort_custom(func(a, b): return a["peso"] > b["peso"])
	var frases: Array[String] = []
	var grupos := {}
	for item in validos:
		var v: Dictionary = item["v"]
		var grupo := str(v.get("grupo", ""))
		if grupo != "" and grupos.has(grupo):
			continue
		grupos[grupo] = true
		frases.append(str(v.get("texto", "")))
		_anotar_marca(v)
		if frases.size() >= int(secao.get("maximo", 3)):
			break
	if frases.is_empty():
		return ""
	return str(secao.get("inicio", "")) + " ".join(frases)


func _anotar_marca(v: Dictionary) -> void:
	var m := str(v.get("marca", ""))
	if m != "" and not marcas_da_carta.has(m):
		marcas_da_carta.append(m)


## Monta o texto final, incluindo os P.S. que dependem de como foi a jornada.
func texto_final_da_carta(hora: float) -> String:
	# A carta é (re)escrita na hora da entrega: assim ela lembra da jornada inteira.
	compor_carta(hora)
	var blocos: Array[String] = []
	for p in partes_da_carta:
		blocos.append(formatar(p))
	var ps: Dictionary = dados_carta.get("pos_escritos", {})
	for grupo in ps.keys():
		var opcoes: Array = []
		for item in ps[grupo]:
			if _condicao_valida(str(item.get("condicao", "")), hora) and _peso_da_variante(item, "", hora) > 0.0:
				opcoes.append(item)
		if opcoes.size() > 0:
			var item: Dictionary = opcoes[_rng.randi_range(0, opcoes.size() - 1)]
			blocos.append(formatar(str(item.get("texto", ""))))
			_anotar_marca(item)
	return "\n\n".join(blocos)


## Condições usadas pela carta. Dá para juntar várias com "+" (todas precisam valer)
## e negar com "!" na frente. Exemplos: "memoria:pao_no_bolso", "conversou:dona_ana",
## "pulos>=20", "escondido>=60", "noite+nunca_capturado", "!memoria:calou".
func _condicao_valida(condicao: String, hora: float) -> bool:
	if condicao.contains("+"):
		for parte in condicao.split("+"):
			if not _condicao_valida(parte.strip_edges(), hora):
				return false
		return true
	if condicao.begins_with("!"):
		return not _condicao_valida(condicao.substr(1), hora)
	if condicao.begins_with("memoria:"):
		return lembra(condicao.substr(8))
	if condicao.begins_with("conversou:"):
		return (jornada.get("conversas", {}) as Dictionary).has(condicao.substr(10))
	for chave in ["pulos", "escondido", "perseguicoes", "minutos", "conversas", "capturas"]:
		if condicao.begins_with(chave + ">=") or condicao.begins_with(chave + "<"):
			var maior := condicao.contains(">=")
			var limite := float(condicao.split(">=" if maior else "<")[1])
			var valor := _valor_da_jornada(chave)
			return valor >= limite if maior else valor < limite
	if hora < 0.0 and condicao in ["noite", "entardecer", "amanhecer", "dia"]:
		return false        # ainda não se sabe a hora da entrega
	match condicao:
		"nunca_capturado": return capturas == 0
		"capturado_pouco": return capturas >= 1 and capturas <= 3
		"capturado_muito": return capturas >= 4
		"noite": return hora >= 19.5 or hora < 5.0
		"entardecer": return hora >= 17.0 and hora < 19.5
		"amanhecer": return hora >= 5.0 and hora < 8.0
		"dia": return hora >= 8.0 and hora < 17.0
		"sempre", "": return true
	push_warning("Condição desconhecida em carta.json: " + condicao)
	return false


func _valor_da_jornada(chave: String) -> float:
	match chave:
		"pulos": return float(jornada.get("pulos", 0))
		"escondido": return float(jornada.get("tempo_escondido", 0.0))
		"perseguicoes": return float(jornada.get("perseguicoes", 0))
		"minutos": return float(jornada.get("segundos", 0.0)) / 60.0
		"conversas": return float((jornada.get("conversas", {}) as Dictionary).size())
		"capturas": return float(capturas)
	return 0.0


## Quantas cartas diferentes são possíveis (só para mostrar no final).
## Conta as variantes de cada seção; nas de fragmentos, as combinações de até "maximo".
func combinacoes_possiveis() -> int:
	var n := 1
	for secao in dados_carta.get("secoes", []):
		var qtd := (secao.get("variantes", []) as Array).size()
		if str(secao.get("tipo", "")) == "fragmentos":
			var k := int(secao.get("maximo", 3))
			var soma := 1
			for i in range(1, k + 1):
				soma += _combinacao(qtd, i)
			n *= soma
		else:
			n *= max(1, qtd)
	return n


func _combinacao(n: int, k: int) -> int:
	if k > n:
		return 0
	var r := 1
	for i in k:
		r = r * (n - i) / (i + 1)
	return r


# =========================================================================
#  Utilidades
# =========================================================================

func pode_interagir() -> bool:
	return not bloqueado and Time.get_ticks_msec() - Dialogo.fim_ms > 350


func capturar_mouse(sim: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if sim else Input.MOUSE_MODE_VISIBLE


func hora_formatada(hora: float) -> String:
	var h := int(hora) % 24
	var m := int((hora - floor(hora)) * 60.0)
	return "%02d:%02d" % [h, m]


func periodo(hora: float) -> String:
	if hora < 5.0: return texto("periodo_madrugada")
	if hora < 7.0: return texto("periodo_amanhecer")
	if hora < 12.0: return texto("periodo_manha")
	if hora < 17.0: return texto("periodo_tarde")
	if hora < 19.5: return texto("periodo_entardecer")
	return texto("periodo_noite")


# =========================================================================
#  Controles (teclado, mouse e controle de console)
# =========================================================================
## Os controles são criados aqui por código para ficarem fáceis de ler/mudar.

func _configurar_controles() -> void:
	_acao("mover_esquerda", [KEY_A, KEY_LEFT], [], JOY_AXIS_LEFT_X, -1.0)
	_acao("mover_direita", [KEY_D, KEY_RIGHT], [], JOY_AXIS_LEFT_X, 1.0)
	_acao("mover_frente", [KEY_W, KEY_UP], [], JOY_AXIS_LEFT_Y, -1.0)
	_acao("mover_tras", [KEY_S, KEY_DOWN], [], JOY_AXIS_LEFT_Y, 1.0)
	_acao("camera_esquerda", [], [], JOY_AXIS_RIGHT_X, -1.0)
	_acao("camera_direita", [], [], JOY_AXIS_RIGHT_X, 1.0)
	_acao("camera_cima", [], [], JOY_AXIS_RIGHT_Y, -1.0)
	_acao("camera_baixo", [], [], JOY_AXIS_RIGHT_Y, 1.0)
	_acao("interagir", [KEY_E], [JOY_BUTTON_A])
	_acao("agachar", [KEY_C, KEY_CTRL], [JOY_BUTTON_B])
	_acao("pular", [KEY_SPACE], [JOY_BUTTON_X])
	_acao("correr", [KEY_SHIFT], [JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_SHOULDER])
	_acao("centralizar_camera", [KEY_Q], [JOY_BUTTON_LEFT_SHOULDER])
	_acao("pausar", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START])


func _acao(nome_acao: String, teclas: Array, botoes: Array, eixo: int = -1, direcao: float = 0.0) -> void:
	if not InputMap.has_action(nome_acao):
		InputMap.add_action(nome_acao, 0.25)
	for k in teclas:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(nome_acao, ev)
	for b in botoes:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		InputMap.action_add_event(nome_acao, jb)
	if eixo >= 0:
		var jm := InputEventJoypadMotion.new()
		jm.axis = eixo
		jm.axis_value = direcao
		InputMap.action_add_event(nome_acao, jm)
