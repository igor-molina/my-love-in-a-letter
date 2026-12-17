class_name Figura
extends Node3D
## O visual dos personagens, no estilo anime: corpo esguio de pernas longas,
## rosto de queixo fino, olhos grandes e brilhantes (desenhados por shader),
## cabelo em mechas pontudas e sombreado de desenho (duas cores + contorno).
##
## Ao andar, as pernas vão para frente e para trás, os braços balançam ao
## contrário das pernas, o corpo sobe e desce a cada passo e a cabeça
## compensa o balanço. O ritmo segue a distância andada (os pés não patinam).
##
## MODELOS DO VRoid: se dados/modelos.json disser que um tipo tem um arquivo
## .vrm na pasta personagens/, o jogo usa esse modelo (veja modelo_animado.gd).
## Os bonecos abaixo ficam só como reserva para quem ainda não tem modelo.
##
## Para criar um visual novo, adicione uma entrada em TIPOS:
##   roupa / calca / detalhe / pele / cabelo / olhos: cores (#RRGGBB)
##   cabelo_estilo: "espetado", "curto", "longo" ou "coque"
##   chapeu: "elmo", "capuz", "coroa", "boina", "palha" ou ""
##           ("capuz" é um véu no estilo hijab: emoldura o rosto, deixa a
##           franja e duas mechas à mostra e cai sobre os ombros)
##   veu / veu_borda: cores do véu e do debrum dourado (só com "capuz")
##   capa: cor de uma capa longa nas costas (que balança), como a do rei
##   sem_rubor: true tira as bochechas coradas (o rei e os guardas não coram)
##   expressao: rosto padrão: "" (normal), "triste", "bravo" ou "malvado"
##   vestido: saia longa       feminino: cílios marcados e rosto mais delicado
##   lenco_pescoco: cor do lenço    armadura / lanca / barba / barriga: true
##   escala: tamanho (1 = adulto)
##
## EXPRESSÕES (usadas nas cutscenes, mas funcionam a qualquer hora):
##   gesto = "rir", "acenar", "cocar_cabeca", "maos_juntas", "maos_atras",
##           "estender_mao", "olhar_baixo", "surpresa" ou "" (nenhum)
##   corar = 0 a 1 (bochechas vermelhas)     olhos_felizes = true (olhinhos ^ ^)
##   falando = true (a boca mexe)            olhar_alvo = Vector3 (a cabeça segue)
## Tudo muda com suavidade: os gestos se misturam com o andar e a respiração.
## Gestos "de momento" (apontar, rir, acenar...) duram alguns segundos e depois
## o braço volta sozinho para a pose anterior (veja DURACAO_GESTO).

const TIPOS := {
	"jogador":        {"roupa": "#3f8a6a", "calca": "#3a3a5a", "detalhe": "#e0b060", "pele": "#ffe0c8", "cabelo": "#8a4024", "olhos": "#2fa070", "cabelo_estilo": "espetado", "lenco_pescoco": "#d0403a"},
	"guarda":         {"roupa": "#a8303a", "calca": "#2a2a3a", "detalhe": "#e8c860", "pele": "#f8d4b8", "cabelo": "#2a2a48", "olhos": "#5a6a9a", "cabelo_estilo": "curto", "chapeu": "elmo", "lanca": true, "armadura": true, "escala": 1.06, "sem_rubor": true, "expressao": "malvado"},
	"princesa_capuz": {"roupa": "#8a78c0", "detalhe": "#f2e4c8", "pele": "#ffe6d4", "cabelo": "#f6cc66", "olhos": "#8a5ae0", "cabelo_estilo": "longo", "chapeu": "capuz", "veu": "#4a3c86", "veu_borda": "#c8b8f0", "vestido": true, "feminino": true},
	"princesa_sem_veu": {"roupa": "#8a78c0", "detalhe": "#f2e4c8", "pele": "#ffe6d4", "cabelo": "#f6cc66", "olhos": "#8a5ae0", "cabelo_estilo": "longo", "vestido": true, "feminino": true},
	"rei":            {"roupa": "#8a1f3a", "detalhe": "#f0c040", "pele": "#f4cdb0", "cabelo": "#d8d0c8", "olhos": "#5a4a3a", "cabelo_estilo": "curto", "chapeu": "coroa", "barba": true, "vestido": true, "capa": "#4a0e24", "escala": 1.1, "sem_rubor": true, "expressao": "malvado"},
	"princesa":       {"roupa": "#e88ab8", "detalhe": "#fff0c0", "pele": "#ffe6d4", "cabelo": "#f6cc66", "olhos": "#8a5ae0", "cabelo_estilo": "longo", "chapeu": "coroa", "vestido": true, "feminino": true},
	"idosa":          {"roupa": "#7a5a6a", "detalhe": "#c8b0a0", "pele": "#f4cdb0", "cabelo": "#e4e0f0", "olhos": "#7a6a5a", "cabelo_estilo": "coque", "vestido": true, "feminino": true, "escala": 0.92},
	"crianca":        {"roupa": "#e88a2a", "calca": "#5a4a3a", "detalhe": "#8a5a3a", "pele": "#ffe0c8", "cabelo": "#3a2a2a", "olhos": "#7a4a2a", "cabelo_estilo": "espetado", "escala": 0.7},
	"mercador":       {"roupa": "#3a5aa8", "calca": "#4a3a2a", "detalhe": "#f0c040", "pele": "#f4cdb0", "cabelo": "#2a1a14", "olhos": "#4a3a2a", "cabelo_estilo": "curto", "chapeu": "boina", "barba": true, "barriga": true, "escala": 1.03},
	"pescador":       {"roupa": "#4a7a9a", "calca": "#3a3a4a", "detalhe": "#e8d8b0", "pele": "#d8a078", "cabelo": "#3a2a1a", "olhos": "#3a5a7a", "cabelo_estilo": "curto", "chapeu": "palha", "barba": true},
	"lavadeira":      {"roupa": "#c8604a", "detalhe": "#f4ecd8", "pele": "#e8b890", "cabelo": "#5a2a1a", "olhos": "#6a4a2a", "cabelo_estilo": "coque", "vestido": true, "feminino": true, "lenco_pescoco": "#f0c040"},
	"menina":         {"roupa": "#e8a0c0", "detalhe": "#fff0f0", "pele": "#ffe0c8", "cabelo": "#c86a3a", "olhos": "#3a8a5a", "cabelo_estilo": "longo", "vestido": true, "feminino": true, "escala": 0.72},
	"velho":          {"roupa": "#6a5a4a", "calca": "#4a4038", "detalhe": "#a89070", "pele": "#e8c0a0", "cabelo": "#e8e8ee", "olhos": "#5a5a6a", "cabelo_estilo": "curto", "barba": true, "escala": 0.94},
	# --- Gente do campo, do beco e as crianças (veja "remendos", "lenco_cabeca" e "avental") ---
	"lavrador":       {"roupa": "#8a7a5a", "calca": "#5a5040", "detalhe": "#c8a870", "pele": "#d8a078", "cabelo": "#3a2a1a", "olhos": "#4a3a2a", "cabelo_estilo": "curto", "chapeu": "palha", "remendos": true},
	"lavradora":      {"roupa": "#a8784a", "detalhe": "#e8dcc0", "pele": "#e0a880", "cabelo": "#4a2a1a", "olhos": "#5a3a2a", "cabelo_estilo": "coque", "lenco_cabeca": "#c8604a", "avental": "#e8dcc0", "vestido": true, "feminino": true, "remendos": true},
	"moleiro":        {"roupa": "#e8e0d0", "calca": "#a89a80", "detalhe": "#c8b898", "pele": "#f0c8a8", "cabelo": "#f0f0f0", "olhos": "#5a6a7a", "cabelo_estilo": "curto", "chapeu": "boina", "barba": true, "barriga": true, "avental": "#f8f4ec"},
	"pastor":         {"roupa": "#6a8a4a", "calca": "#5a4a3a", "detalhe": "#a07a4a", "pele": "#e8b890", "cabelo": "#c8a060", "olhos": "#4a6a3a", "cabelo_estilo": "espetado", "chapeu": "palha", "escala": 0.76, "remendos": true},
	"mendigo":        {"roupa": "#6a6458", "calca": "#4a463e", "detalhe": "#8a8070", "pele": "#d0a080", "cabelo": "#8a8070", "olhos": "#5a5040", "cabelo_estilo": "curto", "barba": true, "escala": 0.96, "remendos": true, "sem_rubor": true},
	"mendiga":        {"roupa": "#6a5a5a", "detalhe": "#9a8a80", "pele": "#e0b8a0", "cabelo": "#d8d4d8", "olhos": "#6a6a6a", "cabelo_estilo": "coque", "lenco_cabeca": "#5a4a4a", "vestido": true, "feminino": true, "escala": 0.9, "remendos": true},
	"mae":            {"roupa": "#5a7a8a", "detalhe": "#e8dcc0", "pele": "#c89070", "cabelo": "#2a1a14", "olhos": "#3a2a1a", "cabelo_estilo": "longo", "lenco_cabeca": "#d8a040", "vestido": true, "feminino": true, "remendos": true},
	"irma":           {"roupa": "#3a4a6a", "detalhe": "#f4f0e8", "pele": "#f0d0b8", "cabelo": "#3a2a1a", "olhos": "#4a6a9a", "cabelo_estilo": "coque", "chapeu": "capuz", "veu": "#2a3450", "veu_borda": "#f4f0e8", "avental": "#f4f0e8", "vestido": true, "feminino": true},
	"carpinteiro":    {"roupa": "#a85a3a", "calca": "#4a4038", "detalhe": "#e0c080", "pele": "#c88a60", "cabelo": "#2a2a2a", "olhos": "#3a3a3a", "cabelo_estilo": "curto", "barba": true, "avental": "#8a6a4a"},
	"estivador":      {"roupa": "#e8e0d0", "calca": "#3a4a6a", "detalhe": "#8a5a3a", "pele": "#a8704a", "cabelo": "#1a1a1a", "olhos": "#3a2a1a", "cabelo_estilo": "curto", "lenco_pescoco": "#c8403a", "escala": 1.04},
	"menino":         {"roupa": "#3a7ab0", "calca": "#5a4a3a", "detalhe": "#e8d8b0", "pele": "#ffe0c8", "cabelo": "#e0b060", "olhos": "#3a6aa0", "cabelo_estilo": "espetado", "escala": 0.7},
	"menino_b":       {"roupa": "#c8403a", "calca": "#3a3a4a", "detalhe": "#f0e0c0", "pele": "#a8704a", "cabelo": "#1a1a1a", "olhos": "#3a2a1a", "cabelo_estilo": "curto", "escala": 0.69},
	"menina_b":       {"roupa": "#f0c040", "detalhe": "#fff8e0", "pele": "#c89070", "cabelo": "#1a1a1a", "olhos": "#3a2a1a", "cabelo_estilo": "coque", "vestido": true, "feminino": true, "escala": 0.7},
	"menino_pobre":   {"roupa": "#9a8a6a", "calca": "#6a5a48", "detalhe": "#7a6a50", "pele": "#d8a078", "cabelo": "#2a1a14", "olhos": "#4a3a2a", "cabelo_estilo": "espetado", "escala": 0.68, "remendos": true},
	"menina_pobre":   {"roupa": "#b08a7a", "detalhe": "#e0d0c0", "pele": "#e8b890", "cabelo": "#6a3a1a", "olhos": "#5a3a2a", "cabelo_estilo": "longo", "vestido": true, "feminino": true, "escala": 0.7, "remendos": true},
	"jardineiro":     {"roupa": "#6a8a3a", "calca": "#5a4a3a", "detalhe": "#a07a4a", "pele": "#e8b890", "cabelo": "#9a9aa8", "olhos": "#4a6a3a", "cabelo_estilo": "curto", "chapeu": "palha", "barba": true},
}

const ALTURA_QUADRIL := 0.86
const PASSO := 0.8           # metros andados a cada passo (personagem de tamanho 1)
const ALTURA_CABECA := 1.6
const RAIO_CABECA := 0.17

## Poses dos gestos: rotação (x, y, z) de cada parte. "braco_e" / "braco_d" são
## os ombros esquerdo e direito; x negativo leva o braço para frente.
const GESTOS := {
	"rir":          {"braco_d": Vector3(-1.8, 0, -0.6), "cabeca": Vector3(-0.14, 0, -0.12)},
	"acenar":       {"braco_d": Vector3(-0.3, 0, 2.6), "cabeca": Vector3(-0.05, 0, 0.1)},
	"cocar_cabeca": {"braco_d": Vector3(2.75, 0, -0.15), "cabeca": Vector3(0.14, 0, 0.2)},
	"maos_juntas":  {"braco_e": Vector3(-0.9, 0, 0.55), "braco_d": Vector3(-0.9, 0, -0.55), "cabeca": Vector3(0.12, 0, 0.12)},
	"maos_atras":   {"braco_e": Vector3(0.5, 0, 0.3), "braco_d": Vector3(0.5, 0, -0.3), "cabeca": Vector3(-0.04, 0, -0.14), "corpo": Vector3(-0.05, 0, 0)},
	"estender_mao": {"braco_d": Vector3(-1.35, 0, -0.12), "corpo": Vector3(0.1, 0, 0)},
	"olhar_baixo":  {"braco_e": Vector3(-0.35, 0, 0.3), "braco_d": Vector3(-0.35, 0, -0.3), "cabeca": Vector3(0.42, 0, 0.08)},
	"ajoelhado":    {"braco_e": Vector3(-0.45, 0, 0.15), "braco_d": Vector3(-0.45, 0, -0.15), "cabeca": Vector3(0.3, 0, 0)},
	"maos_na_cintura": {"braco_e": Vector3(0.35, 0, -0.75), "braco_d": Vector3(0.35, 0, 0.75), "cabeca": Vector3(-0.12, 0, 0), "corpo": Vector3(-0.08, 0, 0)},
	"apontar":      {"braco_d": Vector3(-1.55, 0, 0.1), "cabeca": Vector3(-0.1, 0, 0)},
	"bracos_cruzados": {"braco_e": Vector3(-1.05, 0, 0.95), "braco_d": Vector3(-1.15, 0, -0.95), "cabeca": Vector3(-0.08, 0, 0)},
	"surpresa":     {"braco_e": Vector3(-0.55, 0, -0.5), "braco_d": Vector3(-0.55, 0, 0.5), "cabeca": Vector3(-0.18, 0, 0), "corpo": Vector3(-0.1, 0, 0)},
	# Trabalho e vida na vila (estes se mexem sozinhos em ciclo: veja _animar_pose)
	"capinar":      {"braco_e": Vector3(-0.4, 0, 0.15), "braco_d": Vector3(-0.4, 0, -0.15), "cabeca": Vector3(0.25, 0, 0), "corpo": Vector3(0.4, 0, 0)},
	"colher":       {"braco_e": Vector3(-0.35, 0, 0.1), "braco_d": Vector3(-0.4, 0, 0), "cabeca": Vector3(0.1, 0, 0), "corpo": Vector3(0.0, 0, 0)},
	"carregar":     {"braco_e": Vector3(-1.05, 0, 0.22), "braco_d": Vector3(-1.05, 0, -0.22), "cabeca": Vector3(-0.05, 0, 0)},
	"martelar":     {"braco_e": Vector3(-0.8, 0, 0.2), "braco_d": Vector3(-1.2, 0, 0), "cabeca": Vector3(0.3, 0, 0), "corpo": Vector3(0.35, 0, 0)},
	"varrer":       {"braco_e": Vector3(-0.55, 0, 0.3), "braco_d": Vector3(-0.75, 0, -0.2), "cabeca": Vector3(0.2, 0, 0), "corpo": Vector3(0.2, 0, 0)},
	"mexer_panela": {"braco_e": Vector3(-0.3, 0, 0.1), "braco_d": Vector3(-0.95, 0, -0.15), "cabeca": Vector3(0.3, 0, 0), "corpo": Vector3(0.15, 0, 0)},
	"pescar":       {"braco_e": Vector3(-0.95, 0, 0.18), "braco_d": Vector3(-0.9, 0, -0.12), "cabeca": Vector3(0.05, 0, 0)},
	"pedir":        {"braco_e": Vector3(-0.35, 0, 0.1), "braco_d": Vector3(-0.8, 0, -0.1), "cabeca": Vector3(0.35, 0, 0.1)},
	"ninar":        {"braco_e": Vector3(-0.95, 0, 0.5), "braco_d": Vector3(-0.9, 0, -0.35), "cabeca": Vector3(0.38, 0, 0.12)},
	"jogar_milho":  {"braco_e": Vector3(-0.9, 0, 0.3), "braco_d": Vector3(-0.6, 0, 0), "cabeca": Vector3(0.25, 0, 0)},
	"lavar":        {"braco_e": Vector3(-0.9, 0, 0.2), "braco_d": Vector3(-0.9, 0, -0.2), "cabeca": Vector3(0.35, 0, 0), "corpo": Vector3(0.5, 0, 0)},
	"maos_dadas":   {"braco_e": Vector3(-0.15, 0, -0.95), "braco_d": Vector3(-0.15, 0, 0.95), "cabeca": Vector3(-0.08, 0, 0)},
	"comemorar":    {"braco_e": Vector3(-0.2, 0, -2.5), "braco_d": Vector3(-0.2, 0, 2.5), "cabeca": Vector3(-0.2, 0, 0)},
}

## Gestos de momento: depois destes segundos o personagem relaxa e volta para a
## última pose "parada" (mãos juntas, braços cruzados...) ou para pose nenhuma.
## Quer que um gesto fique para sempre? Tire-o desta lista.
const DURACAO_GESTO := {
	"rir": 2.2, "acenar": 3.5, "cocar_cabeca": 2.6, "apontar": 2.6,
	"estender_mao": 3.2, "surpresa": 3.2, "comemorar": 1.8,
}

## Sentar e levantar (segundos). A animação passa por uma "dobra" no meio:
## o tronco inclina para a frente e as mãos procuram a beirada, como gente de verdade.
const DURACAO_SENTAR := 1.0
const DURACAO_LEVANTAR := 0.85

## Limites da cabeça (radianos): por mais que o olhar e os gestos somem, o
## pescoço nunca torce além disto (evita o rosto "fora do lugar").
const LIMITE_CABECA := Vector3(0.6, 1.0, 0.35)

static var _materiais := {}
static var _modelos: Dictionary = {}
static var _modelos_lidos := false
static var _shader_anime: Shader
static var _shader_contorno: Shader
static var _shader_olho: Shader

var corpo: Node3D           # pivô no quadril: inclina e balança o tronco
var _torso: Node3D          # tronco, braços e cabeça
var cabeca: Node3D
var _bracos: Array[Node3D] = []
var _pernas: Array[Node3D] = []
var _mat_olhos: Array[ShaderMaterial] = []
var _tem_lanca := false
var _fase := 0.0            # ciclo dos passos
var _vel_suave := 0.0
var _respirar := 0.0
var _agachar := 0.0
var _piscar := 2.0
var _modelo: ModeloAnimado = null
var _cor_veu := Color.WHITE
var _cor_veu_borda := Color.WHITE

# Expressões (veja o topo do arquivo)
var gesto := "":
	set(valor):
		if valor != gesto:
			_tempo_gesto = 0.0
			if not DURACAO_GESTO.has(valor):
				_gesto_base = valor          # pose "parada": é para ela que se volta
		gesto = valor
var _tempo_gesto := 0.0
var _gesto_base := ""
var corar := 0.0
var olhos_felizes := false
var falando := false
var olhar_alvo: Variant = null

# Pulo (o jogador preenche estes valores todo quadro)
var no_ar := false
var vel_vertical := 0.0
var _ar := 0.0                          # 0 = no chão, 1 = no ar (suavizado)
var _estica := 1.0                      # "estica e achata": >1 alonga, <1 amassa
var _estica_vel := 0.0
var _agacha_pouso := 0.0                # dobrinha de joelho ao pousar
var _escala_base := Vector3.ONE

var expressao := ""                  # "", "triste", "bravo" ou "malvado" (sobrancelhas, olhos e boca)
var sentado := false                 # sentado numa beirada (como a borda do poço)
var _peso_sentado := 0.0              # 0 = em pé, 1 = sentado (já com a curva suave)
var _progresso_sentar := 0.0         # avança em linha reta; a curva é aplicada em cima
var _saia_x := 0.0
## Altura do assento em metros: 0.9 = borda do poço; perto de 0.15 = sentado no chão.
var altura_assento := 0.9
var _agachado_ultimo := false
var _estreito_atual := 0.0           # olhos apertados (bravo / malvado)
var _sem_rubor := false
var _maos_ocupadas := {}             # índice do braço -> objeto que a mão segura
var _sobrancelhas: Array[MeshInstance3D] = []
var _expressao_atual := 0.0         # -1 = bravo, 0 = normal, 1 = triste
var _peso_gesto := {}                   # nome do gesto -> peso atual (0 a 1)
var _corar_atual := 0.0
var _feliz_atual := 0.0
var _boca: MeshInstance3D
var _bochechas: Array[MeshInstance3D] = []
var _olhar := Vector2.ZERO              # giro e inclinação atuais da cabeça
var _balanco: Array[Dictionary] = []    # cabelo e capa que balançam com mola
var _saia: Array[Node3D] = []
var _yaw_anterior := 0.0
var _balanco_iniciado := false
var _tempo := 0.0
var _semente_tempo := randf() * 10.0    # cada um trabalha no seu ritmo (não ficam sincronizados)


func _ready() -> void:
	# Quando um diálogo pausa o jogo, o boneco não pode congelar no meio do passo
	# (braço lá em cima, cabeça virada): ele continua respirando e olhando.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if get_tree().paused and is_visible_in_tree():
		animar(delta, 0.0, _agachado_ultimo)


func construir(tipo: String) -> void:
	var caminho := caminho_do_modelo(tipo)
	if caminho != "":
		var m := ModeloAnimado.new()
		add_child(m)
		if m.carregar(caminho):
			_modelo = m
			return
		m.queue_free()
	var d: Dictionary = TIPOS.get(tipo, TIPOS["jogador"])
	var roupa := Color(str(d["roupa"]))
	var calca := Color(str(d.get("calca", "#3a3a4a")))
	var detalhe := Color(str(d["detalhe"]))
	var pele := Color(str(d["pele"]))
	var cabelo := Color(str(d["cabelo"]))
	var feminino := bool(d.get("feminino", false))
	var vestido := bool(d.get("vestido", false))
	_sem_rubor = bool(d.get("sem_rubor", false))
	expressao = str(d.get("expressao", ""))
	var couro := Color("#5a3424")
	var metal := Color("#b8c0cc")
	scale = Vector3.ONE * float(d.get("escala", 1.0))
	_escala_base = scale

	corpo = Node3D.new()
	corpo.position.y = ALTURA_QUADRIL
	add_child(corpo)
	_torso = Node3D.new()
	_torso.position.y = -ALTURA_QUADRIL
	corpo.add_child(_torso)

	# ---------- Pernas (giram a partir do quadril) ----------
	for lado in [-1.0, 1.0]:
		var q := Node3D.new()
		q.position = Vector3(lado * 0.085, ALTURA_QUADRIL, 0)
		add_child(q)
		_pernas.append(q)
		if not vestido:
			_cilindro(q, Vector3(0, -0.36, 0), 0.068, 0.052, 0.72, calca)
			_cilindro(q, Vector3(0, -0.68, 0), 0.062, 0.058, 0.16, couro)       # cano da bota
		var sapato := _esfera(q, Vector3(0, -0.8, 0.035), 0.06, couro if not vestido else detalhe.darkened(0.3))
		sapato.scale = Vector3(1.0, 0.75, 1.75)

	# ---------- Tronco ----------
	if vestido:
		# saia em forma de sino: justa na cintura e rodada embaixo
		var saia_cima := _cilindro(_torso, Vector3(0, 0.8, 0), 0.3, 0.15, 0.36, roupa)
		saia_cima.scale.z = 0.88
		# a saia fica num pivô na cintura para poder balançar
		var pivo_saia := Node3D.new()
		pivo_saia.position = Vector3(0, 0.62, 0)
		_torso.add_child(pivo_saia)
		var saia := _cilindro(pivo_saia, Vector3(0, -0.26, 0), 0.43, 0.3, 0.54, roupa)
		saia.scale.z = 0.88
		var babado := _cilindro(pivo_saia, Vector3(0, -0.52, 0), 0.425, 0.45, 0.1, detalhe)
		babado.scale.z = 0.88
		_saia.append(pivo_saia)
		_cilindro(_torso, Vector3(0, 0.98, 0), 0.13, 0.15, 0.1, detalhe)               # faixa na cintura
	else:
		var barra := _cilindro(_torso, Vector3(0, 0.93, 0), 0.21, 0.15, 0.26, roupa)   # túnica
		barra.scale.z = 0.82
		_cilindro(_torso, Vector3(0, 1.05, 0), 0.155, 0.155, 0.05, couro)              # cinto
		_caixa(_torso, Vector3(0, 1.05, 0.13), Vector3(0.06, 0.05, 0.02), detalhe)      # fivela
	var peito := _cilindro(_torso, Vector3(0, 1.22, 0), 0.135, 0.17, 0.32, roupa)
	peito.scale.z = 0.72
	if bool(d.get("barriga", false)):
		var barriga := _esfera(_torso, Vector3(0, 1.08, 0.05), 0.17, roupa)
		barriga.scale = Vector3(1.0, 0.9, 0.85)
	if bool(d.get("armadura", false)):
		var placa := _cilindro(_torso, Vector3(0, 1.23, 0.01), 0.145, 0.18, 0.28, metal)
		placa.scale.z = 0.76
		_caixa(_torso, Vector3(0, 1.24, 0.135), Vector3(0.1, 0.1, 0.02), detalhe)        # brasão
	if d.has("lenco_pescoco"):
		var cor_lenco := Color(str(d["lenco_pescoco"]))
		_cilindro(_torso, Vector3(0, 1.38, 0), 0.085, 0.115, 0.1, cor_lenco)
		var ponta := _caixa(_torso, Vector3(0.05, 1.3, 0.1), Vector3(0.06, 0.14, 0.02), cor_lenco)
		ponta.rotation = Vector3(0.3, 0, 0.35)
	else:
		_cilindro(_torso, Vector3(0, 1.38, 0), 0.07, 0.11, 0.04, detalhe)               # gola
	_cilindro(_torso, Vector3(0, 1.43, 0), 0.042, 0.045, 0.12, pele, false)             # pescoço

	# ---------- Braços ----------
	for lado in [-1.0, 1.0]:
		var ombro := Node3D.new()
		ombro.position = Vector3(lado * 0.2, 1.34, 0)
		_torso.add_child(ombro)
		if vestido:
			_esfera(ombro, Vector3(lado * 0.01, -0.02, 0), 0.075, detalhe)            # manga bufante
		elif bool(d.get("armadura", false)):
			var ombreira := _esfera(ombro, Vector3(lado * 0.01, 0.0, 0), 0.08, metal)
			ombreira.scale.y = 0.75
		else:
			_esfera(ombro, Vector3.ZERO, 0.062, roupa)
		var braco := _cilindro(ombro, Vector3(lado * 0.012, -0.26, 0), 0.046, 0.038, 0.5, pele if (vestido and feminino) else roupa)
		braco.rotation.z = lado * 0.05
		if not vestido:
			_cilindro(ombro, Vector3(lado * 0.025, -0.5, 0), 0.044, 0.044, 0.05, detalhe)  # punho
		var mao := _esfera(ombro, Vector3(lado * 0.03, -0.56, 0), 0.045, pele)
		mao.scale = Vector3(0.8, 1.1, 0.9)
		ombro.rotation.z = lado * 0.05
		_bracos.append(ombro)

	# ---------- Cabeça e rosto (o rosto olha para +Z) ----------
	cabeca = Node3D.new()
	cabeca.position = Vector3(0, ALTURA_CABECA, 0)
	_torso.add_child(cabeca)
	var cranio := _esfera(cabeca, Vector3.ZERO, RAIO_CABECA, pele)
	cranio.scale = Vector3(0.95, 1.0, 0.97)
	var queixo := _esfera(cabeca, Vector3(0, -0.085, 0.045), 0.1, pele)                 # queixo fino de anime
	queixo.scale = Vector3(0.95 if not feminino else 0.88, 0.95, 0.9)
	for lado in [-1.0, 1.0]:
		_esfera(cabeca, Vector3(lado * 0.158, -0.01, -0.005), 0.028, pele)             # orelhas
		_olho(lado, Color(str(d["olhos"])), feminino)
		var sobrancelha := _caixa(cabeca, Vector3(lado * 0.068, 0.058, 0.156), Vector3(0.048, 0.006, 0.006), cabelo.darkened(0.45), false)
		sobrancelha.rotation = Vector3(0, lado * 0.42, -lado * 0.12)
		_sobrancelhas.append(sobrancelha)
		var bochecha := _esfera(cabeca, Vector3(lado * 0.092, -0.052, 0.138), 0.024, Color("#ff9aa0"), false)
		bochecha.scale = Vector3(1.3, 0.6, 0.3)
		bochecha.visible = not _sem_rubor
		_bochechas.append(bochecha)
	_esfera(cabeca, Vector3(0, -0.04, 0.162), 0.01, pele.darkened(0.12), false)        # nariz
	var boca := _caixa(cabeca, Vector3(0, -0.098, 0.138), Vector3(0.034, 0.008, 0.01), Color("#a8404a"), false)
	boca.rotation.x = -0.4
	_boca = boca
	if bool(d.get("barba", false)):
		var bigode := _caixa(cabeca, Vector3(0, -0.075, 0.15), Vector3(0.08, 0.018, 0.02), cabelo)
		bigode.rotation.x = -0.3

	if bool(d.get("remendos", false)):
		_remendos(roupa, calca, vestido)
	if d.has("avental"):
		var cor_avental := Color(str(d["avental"]))
		if vestido:
			var av := _caixa(_saia[0], Vector3(0, -0.24, 0.31), Vector3(0.3, 0.46, 0.015), cor_avental)
			av.rotation.x = -0.2
		else:
			_caixa(_torso, Vector3(0, 0.88, 0.165), Vector3(0.28, 0.42, 0.015), cor_avental)
	if d.has("lenco_cabeca"):
		_lenco_cabeca(Color(str(d["lenco_cabeca"])))

	_cor_veu = Color(str(d.get("veu", roupa.darkened(0.15).to_html())))
	_cor_veu_borda = Color(str(d.get("veu_borda", detalhe.to_html())))
	_cabelo(str(d.get("cabelo_estilo", "curto")), cabelo, str(d.get("chapeu", "")))
	_chapeu(str(d.get("chapeu", "")), roupa, detalhe, metal, cabelo)

	if d.has("capa"):
		var pivo_capa := Node3D.new()
		pivo_capa.position = Vector3(0, 1.4, -0.12)
		_torso.add_child(pivo_capa)
		var capa := _cilindro(pivo_capa, Vector3(0, -0.68, -0.06), 0.42, 0.2, 1.36, Color(str(d["capa"])))
		capa.scale.z = 0.45
		_cilindro(pivo_capa, Vector3(0, -0.02, 0.02), 0.22, 0.2, 0.08, Color("#f4f0e8"))   # gola de arminho
		_balanco.append({"no": pivo_capa, "x": 0.0, "vx": 0.0, "z": 0.0, "vz": 0.0, "forca": 0.45})

	if bool(d.get("lanca", false)):
		_tem_lanca = true
		var mao_lanca := _bracos[1]
		_cilindro(mao_lanca, Vector3(0.03, 0.05, 0.04), 0.022, 0.022, 2.2, Color("#6a4a32"))
		_cilindro(mao_lanca, Vector3(0.03, 1.24, 0.04), 0.05, 0.0, 0.22, metal)
		_caixa(mao_lanca, Vector3(0.03, 1.08, 0.04), Vector3(0.14, 0.09, 0.02), detalhe)


func _olho(lado: float, cor_iris: Color, feminino: bool) -> void:
	if _shader_olho == null:
		_shader_olho = load("res://shaders/olho_anime.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _shader_olho
	m.set_shader_parameter("cor_iris", cor_iris)
	m.set_shader_parameter("lado", lado)
	m.set_shader_parameter("feminino", 1.0 if feminino else 0.0)
	_mat_olhos.append(m)
	var q := QuadMesh.new()
	q.size = Vector2(0.088, 0.1)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(lado * 0.066, -0.012, 0.156)
	mi.rotation.y = lado * 0.42
	cabeca.add_child(mi)


## Uma mecha de cabelo: um cone que sai de "base" na direção "dir".
func _mecha(base: Vector3, dir: Vector3, comprimento: float, raio: float, c: Color, pai: Node3D = null) -> MeshInstance3D:
	var n := dir.normalized()
	var mi := _cilindro(pai if pai else cabeca, base + n * comprimento * 0.5, raio, 0.0, comprimento, c, true, true)
	var eixo_x := n.cross(Vector3.FORWARD if absf(n.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.basis = Basis(eixo_x, n, eixo_x.cross(n)).orthonormalized()
	return mi


func _cabelo(estilo: String, c: Color, chapeu: String) -> void:
	var com_chapeu := chapeu == "elmo" or chapeu == "boina" or chapeu == "palha" or chapeu == "capuz"
	# Calota que cobre o alto e a nuca
	var calota := _esfera(cabeca, Vector3(0, 0.035, -0.03), 0.178, c, true, true)
	calota.scale = Vector3(1.04, 1.0, 1.0)
	# Franja: mechas caindo sobre a testa (o elmo já cobre a testa)
	for i in (0 if chapeu == "elmo" else 5):
		var x := -0.1 + i * 0.05
		_mecha(Vector3(x * 0.9, 0.13, 0.11), Vector3(x * 0.7, -1.0, 0.32 + absf(x)), 0.12 - absf(x) * 0.15, 0.042, c)
	# Mechas dos lados do rosto
	if chapeu == "capuz":
		# com o véu, duas mechas escapam pela frente e caem sobre o peito
		for lado in [-1.0, 1.0]:
			var comp := 0.3 if estilo == "longo" else 0.16
			_mecha(Vector3(lado * 0.118, 0.03, 0.112), Vector3(lado * 0.16, -1.0, 0.3), comp, 0.034, c)
			_mecha(Vector3(lado * 0.105, 0.06, 0.122), Vector3(lado * 0.05, -1.0, 0.18), comp * 0.55, 0.028, c)
		return       # o resto do cabelo fica escondido debaixo do véu
	for lado in [-1.0, 1.0]:
		var comp := 0.36 if estilo == "longo" else 0.17
		_mecha(Vector3(lado * 0.145, 0.04, 0.06), Vector3(lado * 0.12, -1.0, 0.12), comp, 0.042, c)
	match estilo:
		"espetado":
			if com_chapeu:
				return
			# mechas penteadas para trás e para cima, como protagonista de anime
			var dirs := [Vector3(0, 0.75, -0.65), Vector3(0.42, 0.6, -0.68), Vector3(-0.42, 0.6, -0.68),
					Vector3(0.18, 0.97, -0.15), Vector3(-0.22, 0.93, -0.28), Vector3(0.72, 0.3, -0.62),
					Vector3(-0.72, 0.3, -0.62), Vector3(0, 0.2, -1.0), Vector3(0.38, -0.15, -0.92),
					Vector3(-0.38, -0.15, -0.92)]
			for dv in dirs:
				var n: Vector3 = (dv as Vector3).normalized()
				_mecha(Vector3(0, 0.04, -0.03) + n * 0.12, n, 0.15 + maxf(n.y, 0.0) * 0.05, 0.07, c)
			# topete caindo para a frente
			_mecha(Vector3(0.02, 0.16, 0.06), Vector3(0.25, 0.35, 1.0), 0.12, 0.05, c)
		"curto":
			if com_chapeu:
				return
			for dv in [Vector3(0.3, 0.5, -0.8), Vector3(-0.3, 0.5, -0.8), Vector3(0, 0.9, -0.3), Vector3(0, 0.1, -1)]:
				var n: Vector3 = (dv as Vector3).normalized()
				_mecha(Vector3(0, 0.03, -0.02) + n * 0.14, n, 0.08, 0.05, c)
		"longo":
			# cabelo comprido caindo nas costas até a cintura
			# fica num pivô na nuca para balançar quando o personagem anda ou vira
			var pivo := Node3D.new()
			pivo.position = Vector3(0, 0.06, -0.1)
			cabeca.add_child(pivo)
			var cap := CapsuleMesh.new()
			cap.radius = 0.15
			cap.height = 0.62
			var costas := _instancia(pivo, cap, Vector3(0, -0.28, 0), _mat(c, true, 1.0))
			costas.scale = Vector3(1.12, 1.0, 0.55)
			for i in 5:
				var x := -0.12 + i * 0.06
				_mecha(Vector3(x, -0.48, -0.02), Vector3(x * 0.4, -1.0, -0.15), 0.16, 0.05, c, pivo)
			_balanco.append({"no": pivo, "x": 0.0, "vx": 0.0, "z": 0.0, "vz": 0.0, "forca": 1.0})
		"coque":
			var coque := _esfera(cabeca, Vector3(0, 0.13, -0.15), 0.08, c, true, true)
			coque.scale = Vector3(1.0, 0.9, 0.9)


## Roupa de quem não tem muito: retalhos de pano de outras cores costurados por cima.
func _remendos(roupa: Color, calca: Color, vestido: bool) -> void:
	var tons := [roupa.darkened(0.3), roupa.lightened(0.25), Color("#8a7a5a"), Color("#6a7a8a")]
	var r1 := _caixa(_torso, Vector3(0.06, 1.18, 0.112), Vector3(0.07, 0.07, 0.008), tons[0], false)
	r1.rotation.z = 0.3
	var r2 := _caixa(_torso, Vector3(-0.07, 1.27, -0.105), Vector3(0.08, 0.06, 0.008), tons[1], false)
	r2.rotation.z = -0.2
	if vestido:
		var r3 := _caixa(_saia[0], Vector3(-0.1, -0.34, 0.335), Vector3(0.1, 0.09, 0.01), tons[2], false)
		r3.rotation = Vector3(-0.2, -0.3, 0.2)
		var r4 := _caixa(_saia[0], Vector3(0.18, -0.2, -0.28), Vector3(0.09, 0.08, 0.01), tons[3], false)
		r4.rotation = Vector3(0.2, 0.5, -0.1)
	else:
		var r3 := _caixa(_pernas[0], Vector3(0, -0.42, 0.058), Vector3(0.06, 0.07, 0.008), calca.lightened(0.3), false)
		r3.rotation.z = 0.25
		var r4 := _caixa(_torso, Vector3(-0.1, 0.9, 0.15), Vector3(0.08, 0.07, 0.008), tons[2], false)
		r4.rotation.z = -0.35


## Lenço amarrado na cabeça (camponesas): uma touca de pano com o nó atrás.
func _lenco_cabeca(c: Color) -> void:
	var m := SphereMesh.new()
	m.radius = 0.188
	m.height = 0.188
	m.is_hemisphere = true
	m.radial_segments = 20
	m.rings = 6
	var touca := _instancia(cabeca, m, Vector3(0, 0.0, -0.025), _mat(c))
	touca.rotation.x = -0.42                  # inclinada para trás: a testa e os olhos ficam livres
	touca.scale = Vector3(1.0, 1.05, 1.04)
	var no := _esfera(cabeca, Vector3(0, -0.04, -0.19), 0.045, c.darkened(0.1))
	no.scale = Vector3(1.3, 0.8, 0.8)
	for lado in [-1.0, 1.0]:
		var ponta := _caixa(cabeca, Vector3(lado * 0.03, -0.11, -0.2), Vector3(0.04, 0.12, 0.012), c.darkened(0.1))
		ponta.rotation = Vector3(0.2, 0, lado * 0.25)


func _chapeu(chapeu: String, roupa: Color, detalhe: Color, metal: Color, cabelo: Color) -> void:
	match chapeu:
		"elmo":
			var m := SphereMesh.new()
			m.radius = 0.2
			m.height = 0.2
			m.is_hemisphere = true
			m.radial_segments = 24
			m.rings = 8
			_instancia(cabeca, m, Vector3(0, 0.035, -0.01), _mat(metal))
			_cilindro(cabeca, Vector3(0, 0.035, -0.01), 0.215, 0.215, 0.03, metal.darkened(0.2))
			_cilindro(cabeca, Vector3(0, 0.24, -0.01), 0.02, 0.03, 0.06, detalhe)
			var pluma := _esfera(cabeca, Vector3(0, 0.3, -0.06), 0.06, Color("#d83040"))
			pluma.scale = Vector3(0.6, 1.0, 1.8)
			pluma.rotation.x = 0.5
		"capuz":
			_veu(_cor_veu, _cor_veu_borda)
		"coroa":
			var aro := _cilindro(cabeca, Vector3(0, 0.15, 0.03), 0.1, 0.11, 0.035, Color("#f6c840"))
			aro.rotation.x = -0.35
			for i in 5:
				var a := PI * 0.15 + PI * 0.7 * i / 4.0
				var ponta := _cilindro(cabeca, Vector3(cos(a) * 0.1, 0.19, 0.03 + sin(a) * 0.06), 0.018, 0.0, 0.07, Color("#f6c840"))
				ponta.rotation.x = -0.35
			_esfera(cabeca, Vector3(0, 0.18, 0.13), 0.018, Color("#e0304a"), false)
		"boina":
			var b := _esfera(cabeca, Vector3(0.03, 0.14, -0.02), 0.19, detalhe.darkened(0.35))
			b.scale = Vector3(1.0, 0.4, 1.0)
			b.rotation.z = -0.25
		"palha":
			_cilindro(cabeca, Vector3(0, 0.14, 0), 0.34, 0.34, 0.02, Color("#ecc870"))
			_cilindro(cabeca, Vector3(0, 0.21, 0), 0.15, 0.13, 0.13, Color("#ecc870"))
			_cilindro(cabeca, Vector3(0, 0.17, 0), 0.152, 0.152, 0.035, Color("#c8443a"))


# =========================================================================
#  Véu (estilo hijab)
# =========================================================================
# A parte da cabeça é uma casca em volta do crânio com uma abertura oval
# para o rosto. A abertura é descrita por dois ângulos: "inclinação" (para
# cima/baixo) e "giro" (para os lados), medidos a partir do centro da casca.

const VEU_CENTRO := Vector3(0, 0.025, -0.02)
const VEU_RAIO := Vector3(0.205, 0.218, 0.212)    # x, y (em cima), z
const VEU_RAIO_BAIXO := 0.27                       # mais fundo embaixo: passa por baixo do queixo
const VEU_TOPO := 0.72                             # até onde a abertura sobe (testa)
const VEU_BASE := -1.05                            # até onde ela desce (queixo)
const VEU_LARGURA := 0.84                          # metade da largura da abertura (radianos)


func _veu(cor: Color, borda: Color) -> void:
	var segmentos := 40
	var aneis := 18
	var meio := (VEU_TOPO + VEU_BASE) * 0.5
	var meia_altura := (VEU_TOPO - VEU_BASE) * 0.5
	var nuca := Vector3(0, -0.2, -1).normalized()      # o ponto mais "fechado" da casca

	# Contorno da abertura do rosto (direções a partir do centro)
	var contorno: Array[Vector3] = []
	for i in segmentos:
		var t := TAU * i / segmentos
		var inclinacao := meio + meia_altura * sin(t)
		var giro := VEU_LARGURA * cos(t)
		contorno.append(Vector3(sin(giro) * cos(inclinacao), sin(inclinacao), cos(giro) * cos(inclinacao)))

	# Casca: anéis que saem do contorno do rosto e vão fechando até a nuca
	var pontos := PackedVector3Array()
	var normais := PackedVector3Array()
	for k in aneis + 1:
		var s := float(k) / aneis
		for i in segmentos:
			var dir: Vector3 = contorno[i].slerp(nuca, s) if k < aneis else nuca
			pontos.append(_ponto_veu(dir, 0.0))
			normais.append(_normal_veu(dir))
	var indices := PackedInt32Array()
	for k in aneis:
		for i in segmentos:
			var a := k * segmentos + i
			var b := k * segmentos + (i + 1) % segmentos
			var c := a + segmentos
			var d := b + segmentos
			_triangulo(indices, pontos, normais, a, c, b)
			_triangulo(indices, pontos, normais, b, c, d)
	var casca := _instancia(cabeca, _malha(pontos, normais, indices), Vector3.ZERO, _mat(cor))
	casca.name = "Veu"

	# Debrum: um tubinho dourado contornando o rosto
	var tubo_pontos := PackedVector3Array()
	var tubo_normais := PackedVector3Array()
	var lados := 8
	var raio_tubo := 0.014
	for i in segmentos:
		var centro_tubo := _ponto_veu(contorno[i], 0.002)
		var tangente := (_ponto_veu(contorno[(i + 1) % segmentos], 0.002) - _ponto_veu(contorno[(i - 1 + segmentos) % segmentos], 0.002)).normalized()
		var n := _normal_veu(contorno[i])
		var bi := tangente.cross(n).normalized()
		for j in lados:
			var a := TAU * j / lados
			var off := (n * cos(a) + bi * sin(a)) * raio_tubo
			tubo_pontos.append(centro_tubo + off)
			tubo_normais.append(off.normalized())
	var tubo_indices := PackedInt32Array()
	for i in segmentos:
		for j in lados:
			var a := i * lados + j
			var b := i * lados + (j + 1) % lados
			var c := ((i + 1) % segmentos) * lados + j
			var d := ((i + 1) % segmentos) * lados + (j + 1) % lados
			_triangulo(tubo_indices, tubo_pontos, tubo_normais, a, c, b)
			_triangulo(tubo_indices, tubo_pontos, tubo_normais, b, c, d)
	_instancia(cabeca, _malha(tubo_pontos, tubo_normais, tubo_indices), Vector3.ZERO, _mat(borda, false))

	# Parte que cobre o pescoço e cai sobre os ombros, como uma pequena capa
	var ombros := _cilindro(_torso, Vector3(0, 1.29, -0.01), 0.29, 0.12, 0.26, cor)
	ombros.scale.z = 0.82
	var barra := _cilindro(_torso, Vector3(0, 1.165, -0.01), 0.292, 0.292, 0.018, borda, false)
	barra.scale.z = 0.82

	# Ponta das costas: balança com o movimento
	var pivo_costas := Node3D.new()
	pivo_costas.position = Vector3(0, -0.12, -0.15)
	cabeca.add_child(pivo_costas)
	var costas := _cilindro(pivo_costas, Vector3(0, -0.24, -0.02), 0.17, 0.11, 0.46, cor)
	costas.scale.z = 0.32
	_balanco.append({"no": pivo_costas, "x": 0.0, "vx": 0.0, "z": 0.0, "vz": 0.0, "forca": 0.8})

	# Uma ponta jogada por cima do ombro, caindo na frente
	var pivo_ponta := Node3D.new()
	pivo_ponta.position = Vector3(-0.15, 1.4, 0.07)
	_torso.add_child(pivo_ponta)
	var ponta := _cilindro(pivo_ponta, Vector3(0, -0.19, 0.03), 0.055, 0.04, 0.38, cor)
	ponta.scale.z = 0.35
	ponta.rotation.z = 0.12
	var barra_ponta := _cilindro(pivo_ponta, Vector3(0.023, -0.38, 0.03), 0.057, 0.057, 0.014, borda, false)
	barra_ponta.scale.z = 0.35
	_balanco.append({"no": pivo_ponta, "x": 0.0, "vx": 0.0, "z": 0.0, "vz": 0.0, "forca": 0.45})


func _ponto_veu(dir: Vector3, folga: float) -> Vector3:
	var ry := VEU_RAIO.y if dir.y > 0.0 else VEU_RAIO_BAIXO
	return VEU_CENTRO + Vector3(dir.x * (VEU_RAIO.x + folga), dir.y * (ry + folga), dir.z * (VEU_RAIO.z + folga))


func _normal_veu(dir: Vector3) -> Vector3:
	var ry := VEU_RAIO.y if dir.y > 0.0 else VEU_RAIO_BAIXO
	return Vector3(dir.x / VEU_RAIO.x, dir.y / ry, dir.z / VEU_RAIO.z).normalized()


## Acrescenta um triângulo virado para fora (a Godot desenha só a frente).
func _triangulo(indices: PackedInt32Array, p: PackedVector3Array, n: PackedVector3Array, a: int, b: int, c: int) -> void:
	var face := (p[b] - p[a]).cross(p[c] - p[a])
	if face.dot(n[a] + n[b] + n[c]) > 0.0:
		indices.append_array([a, c, b])
	else:
		indices.append_array([a, b, c])


func _malha(pontos: PackedVector3Array, normais: PackedVector3Array, indices: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pontos
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## Chame todo frame com a velocidade horizontal (metros por segundo).
func animar(delta: float, velocidade: float, agachado: bool) -> void:
	if _modelo:
		_modelo.animar(delta, velocidade, agachado)
		return
	if corpo == null:
		return
	_agachado_ultimo = agachado
	# Velocidade suavizada: começa e para de andar sem trancos.
	_vel_suave = lerpf(_vel_suave, velocidade, 1.0 - exp(-delta * 10.0))
	var v := _vel_suave
	var andando := clampf(v / 3.5, 0.0, 1.0)
	var correndo := clampf((v - 4.5) / 2.0, 0.0, 1.0)
	_agachar = lerpf(_agachar, 1.0 if agachado else 0.0, 1.0 - exp(-delta * 12.0))

	# O ciclo avança pela distância andada (pés não deslizam no chão).
	_fase = fmod(_fase + delta * v / (PASSO * scale.x * (1.0 + correndo * 0.35)) * PI, TAU)
	var s := sin(_fase)
	var amp := (0.5 + correndo * 0.3) * andando * (1.0 - _agachar * 0.4)

	# Pernas: uma vai para frente enquanto a outra vai para trás.
	var desce := 0.28 * _agachar
	var quadril := ALTURA_QUADRIL - desce
	for i in _pernas.size():
		var lado_fase := s if i == 0 else -s
		var p := _pernas[i]
		p.rotation.x = -lado_fase * amp
		p.position.y = quadril + maxf(0.0, cos(_fase + (0.0 if i == 0 else PI))) * 0.08 * andando
		p.scale.y = quadril / ALTURA_QUADRIL

	# Corpo: sobe e desce duas vezes por ciclo, troca o peso de lado e gira o quadril.
	var sobe := (0.5 - 0.5 * cos(_fase * 2.0)) * (0.045 + correndo * 0.04) * andando
	_respirar += delta
	var respiracao := sin(_respirar * 2.2) * 0.008 * (1.0 - andando)
	corpo.position.y = quadril + sobe
	corpo.rotation.x = 0.06 * andando + correndo * 0.14 + _agachar * 0.32
	corpo.rotation.z = s * 0.04 * andando
	corpo.rotation.y = s * 0.1 * andando
	_torso.scale.y = 1.0 + respiracao

	# Braços balançam ao contrário das pernas.
	for i in _bracos.size():
		var lado := -1.0 if i == 0 else 1.0
		var lado_fase := s if i == 0 else -s
		var a := amp * 1.05
		if i == 1 and _tem_lanca:
			a *= 0.25
		_bracos[i].rotation.x = lado_fase * a - correndo * 0.35 * andando
		_bracos[i].rotation.z = lado * (0.05 + _agachar * 0.25 + andando * 0.04)

	# Cabeça compensa o balanço e fica olhando para frente.
	if cabeca:
		cabeca.rotation.z = -corpo.rotation.z * 0.8 + sin(_respirar * 0.7) * 0.03 * (1.0 - andando)
		cabeca.rotation.y = -corpo.rotation.y * 0.8
		cabeca.rotation.x = -corpo.rotation.x * 0.5

	# Um leve balanço de peso quando está parado (ninguém fica 100% imóvel).
	_tempo += delta
	corpo.rotation.z += sin(_tempo * 0.9) * 0.014 * (1.0 - andando)
	for i in _bracos.size():
		_bracos[i].rotation.x += sin(_tempo * 1.1 + i) * 0.03 * (1.0 - andando)

	_animar_pulo(delta)
	_animar_expressoes(delta, andando)
	_animar_balanco(delta, v, andando)

	# Piscar de olhos (fecha e abre rapidinho). Olhos felizes ficam fechados em "^ ^".
	_piscar -= delta
	if _piscar < 0.0:
		_piscar = randf_range(2.0, 5.0)
	var fechado := clampf(1.0 - absf(_piscar - 0.07) / 0.07, 0.0, 1.0) if _piscar < 0.14 else 0.0
	_feliz_atual = lerpf(_feliz_atual, 1.0 if olhos_felizes else 0.0, 1.0 - exp(-delta * 9.0))
	fechado = maxf(fechado, _feliz_atual)
	for m in _mat_olhos:
		m.set_shader_parameter("piscar", fechado)
		m.set_shader_parameter("estreitar", _estreito_atual)


## Chamado no instante em que o personagem sai do chão.
func pular() -> void:
	_estica_vel += 2.2           # dá um "puxão" para cima: o corpo alonga


## Chamado ao tocar o chão. forca: 0 (pulinho) a 1 (queda alta).
func pousar(forca: float) -> void:
	_estica_vel -= 3.0 * forca   # amassa e volta como uma mola
	_agacha_pouso = 0.6 * forca


## Pose no ar e o efeito de mola do corpo.
func _animar_pulo(delta: float) -> void:
	_ar = lerpf(_ar, 1.0 if no_ar else 0.0, 1.0 - exp(-delta * 14.0))
	if _ar > 0.01:
		# Subindo: uma perna dobrada para frente, braços abrindo.
		# Descendo: as duas pernas se preparam para o chão e os braços sobem para equilibrar.
		var subindo := clampf(vel_vertical / 4.0, 0.0, 1.0)
		var descendo := clampf(-vel_vertical / 6.0, 0.0, 1.0)
		var perna_frente := lerpf(-0.35, -0.75, subindo)
		var perna_tras := lerpf(-0.2, 0.35, subindo)
		_pernas[0].rotation.x = lerpf(_pernas[0].rotation.x, perna_frente, _ar)
		_pernas[1].rotation.x = lerpf(_pernas[1].rotation.x, perna_tras, _ar)
		for i in _bracos.size():
			var lado := -1.0 if i == 0 else 1.0
			var balanca := sin(_tempo * 9.0 + i * 2.0) * 0.15 * descendo
			var pose := Vector3(-0.35 - 0.3 * subindo, 0.0, lado * (0.7 + 0.55 * descendo) + balanca)
			_bracos[i].rotation = _bracos[i].rotation.lerp(pose, _ar)
		corpo.rotation.x += (-0.08 * subindo + 0.12 * descendo) * _ar
		cabeca.rotation.x += (-0.1 * subindo + 0.08 * descendo) * _ar

	# Mola do "estica e achata" (sempre volta para 1).
	_estica_vel += (1.0 - _estica) * 160.0 * delta
	_estica_vel *= exp(-delta * 12.0)
	_estica += _estica_vel * delta
	_estica = clampf(_estica, 0.7, 1.3)
	var largura := 1.0 / sqrt(_estica)   # amassou? fica mais largo (o volume se mantém)
	scale = _escala_base * Vector3(largura, _estica, largura)

	# Joelhos dobram um instante depois do pouso.
	_agacha_pouso = lerpf(_agacha_pouso, 0.0, 1.0 - exp(-delta * 7.0))
	if _agacha_pouso > 0.01:
		corpo.position.y -= 0.18 * _agacha_pouso
		corpo.rotation.x += 0.25 * _agacha_pouso
		for p in _pernas:
			p.scale.y *= 1.0 - 0.2 * _agacha_pouso
			p.position.y -= 0.18 * _agacha_pouso


## Gestos, olhar, rubor e boca. Tudo é misturado por peso, então trocar de
## gesto nunca dá um "pulo": um sai devagar enquanto o outro entra.
func _animar_expressoes(delta: float, andando: float) -> void:
	_animar_sentar(delta)
	# gesto de momento acabou? volta para a pose anterior
	_tempo_gesto += delta
	if DURACAO_GESTO.has(gesto) and _tempo_gesto > float(DURACAO_GESTO[gesto]):
		gesto = _gesto_base
	var suave := 1.0 - exp(-delta * 6.0)
	if gesto != "" and not _peso_gesto.has(gesto):
		_peso_gesto[gesto] = 0.0
	for nome in _peso_gesto.keys():
		var alvo := 1.0 if nome == gesto else 0.0
		_peso_gesto[nome] = lerpf(_peso_gesto[nome], alvo, suave)
		var w: float = _peso_gesto[nome]
		if w < 0.002 and nome != gesto:
			_peso_gesto.erase(nome)
			continue
		var pose: Dictionary = _animar_pose(nome, GESTOS.get(nome, {}))
		w *= 1.0 - andando * 0.6          # andando, o gesto fica mais contido
		if pose.has("braco_e"):
			_bracos[0].rotation = _bracos[0].rotation.lerp((pose["braco_e"] as Vector3) + _vida_do_braco(0), w)
		if pose.has("braco_d"):
			var p: Vector3 = pose["braco_d"]
			if nome == "acenar":
				p.z += sin(_tempo * 11.0) * 0.32
			p += _vida_do_braco(1)
			_bracos[1].rotation = _bracos[1].rotation.lerp(p, w)
		if pose.has("cabeca"):
			cabeca.rotation += (pose["cabeca"] as Vector3) * w
		if pose.has("corpo"):
			corpo.rotation += (pose["corpo"] as Vector3) * w
		if nome == "ajoelhado":
			# cai de joelhos: o quadril desce e as pernas vão para trás
			corpo.position.y -= 0.5 * w
			for p in _pernas:
				p.position.y -= 0.5 * w
				p.rotation.x = lerpf(p.rotation.x, 1.2, w)
		if nome == "rir":
			# os ombros pulam um pouquinho, como numa risada de anime
			corpo.position.y += absf(sin(_tempo * 15.0)) * 0.018 * w
		elif nome == "maos_atras":
			corpo.rotation.y += sin(_tempo * 1.6) * 0.09 * w

	# A cabeça (e um pouco o tronco) vira para quem ela está olhando.
	var desejado := Vector2.ZERO
	if olhar_alvo is Vector3:
		var dir_local: Vector3 = global_basis.inverse() * ((olhar_alvo as Vector3) - cabeca.global_position)
		var horizontal := Vector2(dir_local.x, dir_local.z).length()
		desejado.x = clampf(atan2(dir_local.x, dir_local.z), -1.1, 1.1)
		desejado.y = clampf(atan2(-dir_local.y, horizontal), -0.45, 0.5)
		if absf(atan2(dir_local.x, dir_local.z)) > 2.2:
			desejado = Vector2.ZERO        # alvo atrás das costas: não torce o pescoço
	_olhar = _olhar.lerp(desejado, 1.0 - exp(-delta * 5.0))
	cabeca.rotation.y += _olhar.x * 0.72
	cabeca.rotation.x += _olhar.y * 0.8
	corpo.rotation.y += _olhar.x * 0.22

	# Falando: a boca abre e fecha num ritmo irregular e a cabeça acompanha.
	if _boca:
		var abre := 0.0
		if falando:
			abre = (0.5 + 0.5 * sin(_tempo * 17.0)) * (0.55 + 0.45 * sin(_tempo * 5.3))
			cabeca.rotation.x += sin(_tempo * 6.0) * 0.025
		_boca.scale.y = lerpf(_boca.scale.y, 1.0 + abre * 3.2, 1.0 - exp(-delta * 25.0))
		_boca.scale.x = lerpf(_boca.scale.x, (1.25 if olhos_felizes else 1.0) - abre * 0.2, 1.0 - exp(-delta * 12.0))

	# Olhar + gesto + balanço somados nunca passam do limite do pescoço.
	cabeca.rotation = cabeca.rotation.clamp(-LIMITE_CABECA, LIMITE_CABECA)

	# Sobrancelhas: tristeza levanta o lado de dentro, raiva abaixa.
	var alvo_expr := 0.0
	var alvo_estreito := 0.0
	match expressao:
		"triste": alvo_expr = 1.0
		"bravo":
			alvo_expr = -1.0
			alvo_estreito = 0.3
		"malvado":
			alvo_expr = -1.35
			alvo_estreito = 0.5
	_expressao_atual = lerpf(_expressao_atual, alvo_expr, 1.0 - exp(-delta * 8.0))
	_estreito_atual = lerpf(_estreito_atual, alvo_estreito, 1.0 - exp(-delta * 8.0))
	# Malvado: um sorrisinho torto de canto de boca.
	var torto := clampf(-_expressao_atual - 1.0, 0.0, 0.35) / 0.35
	if _boca:
		_boca.rotation.z = 0.32 * torto
		_boca.position.x = 0.012 * torto
	for i in _sobrancelhas.size():
		var lado := -1.0 if i == 0 else 1.0
		_sobrancelhas[i].rotation.z = -lado * 0.12 - lado * 0.55 * _expressao_atual
		_sobrancelhas[i].position.y = 0.058 + 0.012 * _expressao_atual
		_sobrancelhas[i].scale.y = 1.0 + 0.6 * absf(_expressao_atual)

	# Rubor: as bochechas crescem e ficam mais vivas.
	_corar_atual = lerpf(_corar_atual, clampf(corar, 0.0, 1.0), 1.0 - exp(-delta * 3.0))
	for b in _bochechas:
		b.scale = Vector3(1.3 + _corar_atual * 1.3, 0.6 + _corar_atual * 0.45, 0.3)


## Gestos de trabalho se repetem em ciclo (a enxada sobe e desce, a vassoura vai
## e volta...). Recebe a pose parada da tabela GESTOS e devolve a pose deste instante.
## Para criar um trabalho novo: ponha a pose em GESTOS e o movimento aqui.
func _animar_pose(nome: String, pose: Dictionary) -> Dictionary:
	var t := _tempo + _semente_tempo
	match nome:
		"capinar":
			# sobe devagar (0 a 0,6 do ciclo), desce rápido e bate no chão
			var c := fmod(t * 0.75, 1.0)
			var cima := smoothstep(0.0, 0.6, c) - smoothstep(0.6, 0.72, c)
			var p := pose.duplicate()
			p["braco_e"] = Vector3(lerpf(-0.35, -2.0, cima), 0, 0.15)
			p["braco_d"] = Vector3(lerpf(-0.35, -2.0, cima), 0, -0.15)
			p["corpo"] = Vector3(lerpf(0.45, 0.1, cima), 0, 0)
			return p
		"colher":
			# abaixa, pega alguma coisa no chão e volta a ficar de pé
			var c := fmod(t * 0.4, 1.0)
			var baixo := smoothstep(0.0, 0.3, c) - smoothstep(0.6, 0.9, c)
			var p := pose.duplicate()
			p["corpo"] = Vector3(0.95 * baixo, 0, 0)
			p["braco_d"] = Vector3(lerpf(-0.3, -0.8, baixo), 0, 0)
			p["cabeca"] = Vector3(0.1 - 0.3 * baixo, 0, 0)
			return p
		"martelar":
			var p := pose.duplicate()
			var h := 0.5 + 0.5 * sin(t * 7.0)
			p["braco_d"] = Vector3(lerpf(-0.9, -2.1, h * h), 0, 0)
			return p
		"varrer":
			var s := sin(t * 2.6)
			var p := pose.duplicate()
			p["braco_e"] = Vector3(-0.55, 0, 0.3 + 0.3 * s)
			p["braco_d"] = Vector3(-0.75, 0, -0.2 + 0.3 * s)
			p["corpo"] = Vector3(0.2, 0.25 * s, 0)
			return p
		"mexer_panela":
			var p := pose.duplicate()
			p["braco_d"] = Vector3(-0.95 + 0.12 * cos(t * 2.2), 0, -0.15 + 0.22 * sin(t * 2.2))
			return p
		"pescar":
			var p := pose.duplicate()
			var puxao := smoothstep(0.92, 0.97, fmod(t * 0.12, 1.0))   # de vez em quando, um puxão
			p["braco_e"] = Vector3(-0.95 - 0.06 * sin(t * 0.9) - 0.5 * puxao, 0, 0.18)
			p["braco_d"] = Vector3(-0.9 - 0.06 * sin(t * 0.9) - 0.5 * puxao, 0, -0.12)
			return p
		"ninar":
			var p := pose.duplicate()
			var s := sin(t * 1.6)
			p["braco_e"] = Vector3(-0.95, 0, 0.5 + 0.08 * s)
			p["braco_d"] = Vector3(-0.9, 0, -0.35 + 0.08 * s)
			p["corpo"] = Vector3(0.05, 0, 0.06 * s)
			return p
		"jogar_milho":
			var c := fmod(t * 0.7, 1.0)
			var joga := smoothstep(0.45, 0.6, c) - smoothstep(0.65, 0.95, c)
			var p := pose.duplicate()
			p["braco_d"] = Vector3(lerpf(-0.6, -1.5, joga), 0, -0.3 * joga)
			return p
		"lavar":
			var p := pose.duplicate()
			var s := sin(t * 5.0)
			p["braco_e"] = Vector3(-0.9 + 0.22 * s, 0, 0.2)
			p["braco_d"] = Vector3(-0.9 - 0.22 * s, 0, -0.2)
			return p
		"pedir":
			var p := pose.duplicate()
			p["braco_d"] = Vector3(-0.8 + 0.03 * sin(t * 9.0), 0, -0.1)   # a mão treme um pouquinho
			return p
		"comemorar":
			var p := pose.duplicate()
			var s := absf(sin(t * 9.0))
			p["braco_e"] = Vector3(-0.2, 0, -2.3 - 0.3 * s)
			p["braco_d"] = Vector3(-0.2, 0, 2.3 + 0.3 * s)
			return p
	return pose


## Já começa sentado (sem animar a descida). Use ao criar alguém sentado no mapa.
func sentar_ja() -> void:
	sentado = true
	_progresso_sentar = 1.0


## Um braço em pose nunca fica 100% parado: oscila um tiquinho, como gente viva.
func _vida_do_braco(i: int) -> Vector3:
	return Vector3(sin(_tempo * 1.3 + i * 1.7) * 0.035, 0.0, sin(_tempo * 0.9 + i) * 0.025)


## true enquanto o personagem ainda está no meio do movimento de sentar/levantar.
func sentando_ou_levantando() -> bool:
	return _progresso_sentar > 0.0 and _progresso_sentar < 1.0


## Sentar numa beirada (borda do poço, muro...). O progresso anda em linha reta
## e a curva "suave-suave" (smootherstep) faz o começo e o fim sem trancos.
## No meio do caminho (dobra = 1) o tronco inclina para frente, os joelhos
## dobram e as mãos vão para trás procurar a beirada; no fim elas descansam no colo.
func _animar_sentar(delta: float) -> void:
	var dur := DURACAO_SENTAR if sentado else DURACAO_LEVANTAR
	_progresso_sentar = move_toward(_progresso_sentar, 1.0 if sentado else 0.0, delta / dur)
	var t := _progresso_sentar
	var ws := t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
	_peso_sentado = ws
	var dobra := sin(PI * t)          # 0 nas pontas, 1 no meio do movimento
	# assento baixo (chão, degrau): o quadril desce mais e as pernas esticam para frente
	var baixo := clampf((0.9 - altura_assento) / 0.7, 0.0, 1.0)
	var desce := (0.9 - altura_assento) * ws
	var recuo := lerpf(0.42, 0.22, baixo)
	corpo.position.z = -recuo * ws          # (z não é reposto pela caminhada: sempre atribuir)
	for perna in _pernas:
		perna.position.z = -recuo * ws
	if ws <= 0.0 and dobra <= 0.0:
		return
	# quadril: desce um pouco no meio (joelhos dobrando) e assenta na beirada
	corpo.position.y += 0.06 * ws - 0.13 * dobra - desce
	corpo.rotation.x += 0.38 * dobra - 0.06 * ws     # inclina para frente para equilibrar
	cabeca.rotation.x -= 0.26 * dobra                 # e a cabeça continua olhando para frente
	for i in _pernas.size():
		var perna := _pernas[i]
		perna.position.y += 0.06 * ws - 0.13 * dobra - desce
		# as pernas sobem aos poucos (só balançam quando já está sentado)
		var balanca := sin(_tempo * 1.4 + i * 2.1) * 0.12 * ws * ws
		# de vestido as pernas sobem menos (ficam cobertas pela saia, mais delicado)
		var levantar := lerpf(-0.6 if not _saia.is_empty() else -1.1, -1.45, baixo)
		# as pernas só sobem quando o quadril já assentou (ws ao quadrado = atraso);
		# antes disso elas ficam firmes no chão, como joelhos dobrando
		perna.rotation.x = lerpf(perna.rotation.x, levantar + balanca * 0.7, ws * ws)
	for i in _bracos.size():
		var lado := -1.0 if i == 0 else 1.0
		var no_colo := Vector3(-0.55 + sin(_tempo * 0.8 + i) * 0.03, 0.0, lado * 0.16)
		var na_beirada := Vector3(0.55, 0.0, lado * 0.32)
		_bracos[i].rotation = _bracos[i].rotation.lerp(no_colo, ws).lerp(na_beirada, dobra * 0.85)


## Cabelo comprido, capa e saia: molas simples que atrasam o movimento do corpo.
func _animar_balanco(delta: float, velocidade: float, andando: float) -> void:
	var yaw := global_rotation.y
	if not _balanco_iniciado:
		_balanco_iniciado = true      # o primeiro quadro não conta como "girar"
		_yaw_anterior = yaw
	# limitado: um teleporte (ser pego pelo guarda) não vira um giro gigante
	var giro := clampf(angle_difference(_yaw_anterior, yaw) / maxf(delta, 0.001), -8.0, 8.0)
	_yaw_anterior = yaw
	var passo := sin(_fase * 2.0) * 0.05 * andando
	for b in _balanco:
		var f: float = b["forca"]
		var alvo_x := (clampf(velocidade * 0.055, 0.0, 0.42) + passo) * f
		var alvo_z := clampf(-giro * 0.07, -0.35, 0.35) * f
		b["vx"] += ((alvo_x - b["x"]) * 70.0 - b["vx"] * 8.0) * delta
		b["vz"] += ((alvo_z - b["z"]) * 70.0 - b["vz"] * 8.0) * delta
		b["x"] += b["vx"] * delta
		b["z"] += b["vz"] * delta
		var no: Node3D = b["no"]
		no.rotation = Vector3(b["x"], 0.0, b["z"]) - Vector3(cabeca.rotation.x * 0.6 if no.get_parent() == cabeca else 0.0, 0, 0)
	_saia_x = lerpf(_saia_x, clampf(velocidade * 0.025, 0.0, 0.15), 1.0 - exp(-delta * 6.0))
	for s in _saia:
		s.rotation.z = sin(_fase) * 0.05 * andando + clampf(-giro * 0.02, -0.12, 0.12)
		# sentada: a saia vem um pouco para a frente (cobre o colo) e encolhe, caindo
		# por cima dos joelhos em vez de virar um "tubo" apontado para a frente
		s.rotation.x = _saia_x - 0.32 * _peso_sentado
		s.scale = Vector3(1.0 + 0.06 * _peso_sentado, 1.0 - 0.12 * _peso_sentado, 1.0 + 0.18 * _peso_sentado)


## Coloca um objeto na mão (0 = esquerda, 1 = direita). Ele passa a acompanhar o braço.
func segurar(obj: Node3D, mao: int = 1) -> void:
	soltar(mao)
	if _bracos.size() <= mao:
		return
	if obj.get_parent():
		obj.get_parent().remove_child(obj)
	var lado := -1.0 if mao == 0 else 1.0
	_bracos[mao].add_child(obj)
	obj.position = Vector3(lado * 0.03, -0.6, 0.06)
	_maos_ocupadas[mao] = obj


## Tira o objeto da mão e devolve-o (ou null se a mão estava vazia).
func soltar(mao: int = 1) -> Node3D:
	var obj: Node3D = _maos_ocupadas.get(mao)
	_maos_ocupadas.erase(mao)
	if is_instance_valid(obj) and obj.get_parent():
		obj.get_parent().remove_child(obj)
		return obj
	return null


func objeto_na_mao(mao: int = 1) -> Node3D:
	var obj: Node3D = _maos_ocupadas.get(mao)
	return obj if is_instance_valid(obj) else null


## Arquivo .vrm do tipo, se existir (lido de dados/modelos.json).
static func caminho_do_modelo(tipo: String) -> String:
	if not _modelos_lidos:
		_modelos_lidos = true
		if FileAccess.file_exists("res://dados/modelos.json"):
			_modelos = Jogo.ler_json("res://dados/modelos.json")
	var arquivo := str(_modelos.get(tipo, ""))
	if arquivo == "":
		return ""
	var caminho := "res://personagens/" + arquivo
	if not ResourceLoader.exists(caminho):
		return ""
	return caminho


# =========================================================================
#  Peças e materiais
# =========================================================================

static func _mat(c: Color, contorno: bool = true, brilho: float = 0.0) -> ShaderMaterial:
	var chave := "%s_%s_%.2f" % [c.to_html(), contorno, brilho]
	if _materiais.has(chave):
		return _materiais[chave]
	if _shader_anime == null:
		_shader_anime = load("res://shaders/anime.gdshader")
		_shader_contorno = load("res://shaders/contorno.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _shader_anime
	m.set_shader_parameter("cor", c)
	m.set_shader_parameter("brilho_cabelo", brilho)
	if contorno:
		var linha := ShaderMaterial.new()
		linha.shader = _shader_contorno
		linha.set_shader_parameter("cor_linha", c.darkened(0.72))
		m.next_pass = linha
	_materiais[chave] = m
	return m


func _cilindro(pai: Node3D, pos: Vector3, r_baixo: float, r_cima: float, alt: float, c: Color,
		contorno: bool = true, cabelo: bool = false) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = r_baixo
	m.top_radius = r_cima
	m.height = alt
	m.radial_segments = 16
	m.rings = 2
	return _instancia(pai, m, pos, _mat(c, contorno, 1.0 if cabelo else 0.0))


func _esfera(pai: Node3D, pos: Vector3, r: float, c: Color, contorno: bool = true, cabelo: bool = false) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 24
	m.rings = 12
	return _instancia(pai, m, pos, _mat(c, contorno, 1.0 if cabelo else 0.0))


func _caixa(pai: Node3D, pos: Vector3, tam: Vector3, c: Color, contorno: bool = true) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = tam
	return _instancia(pai, m, pos, _mat(c, contorno))


func _instancia(pai: Node3D, m: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi
