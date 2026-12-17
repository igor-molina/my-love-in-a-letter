class_name DiaNoite
extends Node
## Ciclo de dia e noite: move o sol e a lua, pinta o céu, a neblina e a luz
## ambiente seguindo os "momentos" de dados/ceu.json, e acende janelas e
## lampiões quando escurece.

const CAMINHO_CEU := "res://dados/ceu.json"

var hora := 17.0
var minutos_reais_por_dia := 20.0
var parado := false

## 1 = dia claro, 0 = noite fechada. Usado pelos guardas para saber o quanto enxergam.
var luz_do_dia := 1.0
## 0 = dia, 1 = noite (janelas e lampiões acesos).
var noite := 0.0

var sol: DirectionalLight3D
var lua: DirectionalLight3D
var ambiente: Environment
var material_ceu: ShaderMaterial

## Materiais que brilham à noite: [material, intensidade máxima]
var materiais_noturnos: Array = []
## Materiais das montanhas de papelão.
var materiais_recorte: Array[ShaderMaterial] = []
## Lampiões: cada um é um Dictionary {"luz": OmniLight3D, "pos": Vector3}
var lampioes: Array[Dictionary] = []
## Água do mar (recebe a cor do céu para o reflexo).
var material_agua: ShaderMaterial
## Vaga-lumes: só aparecem à noite.
var vagalumes: Array[GPUParticles3D] = []

var _momentos: Array[Dictionary] = []
var _dir_lua := Vector3(-0.35, 0.3, 1.0).normalized()


func _ready() -> void:
	hora = float(Jogo.cfg("tempo", "hora_inicial", 17.0))
	minutos_reais_por_dia = maxf(1.0, float(Jogo.cfg("tempo", "minutos_reais_por_dia", 20.0)))
	_carregar_momentos()
	_criar_ambiente()
	_criar_luzes()
	Jogo.dia_noite = self
	aplicar()


func _process(delta: float) -> void:
	if not parado:
		hora = fmod(hora + delta * 24.0 / (minutos_reais_por_dia * 60.0), 24.0)
	aplicar()


## Quanta luz existe num ponto do mundo (0 a 1): luz do dia ou de um lampião aceso.
func luz_em(pos: Vector3) -> float:
	var luz := luz_do_dia
	if noite > 0.3:
		for l in lampioes:
			var d: float = (l["pos"] as Vector3).distance_to(pos)
			if d < 6.0:
				luz = maxf(luz, (1.0 - d / 6.0) * 1.3 * noite)
	return clampf(luz, 0.0, 1.0)


func registrar_lampiao(luz: OmniLight3D, pos: Vector3) -> void:
	lampioes.append({"luz": luz, "pos": pos})


func registrar_material_noturno(m: Material, intensidade: float) -> void:
	materiais_noturnos.append([m, intensidade])


# -------------------------------------------------------------------------
func aplicar() -> void:
	var q := _amostrar(hora)

	# Posição do sol: nasce atrás do jogador (sudeste) e se põe atrás do castelo (noroeste).
	var t := (hora - 6.0) / 24.0 * TAU
	var nascente := Vector3(0.55, 0.0, 0.83).normalized()
	var dir_sol := (nascente * cos(t) + Vector3.UP * sin(t) * 0.85 + Vector3(0.0, 0.0, -0.35) * sin(t)).normalized()
	# A lua fica parada num lugar bonito: baixa, sobre o mar do sul, para
	# brilhar na água (dados/ceu.json -> "lua" -> "direcao").
	var dir_lua := _dir_lua

	_apontar(sol, dir_sol)
	_apontar(lua, dir_lua)
	var sol_visivel := smoothstep(-0.04, 0.12, dir_sol.y)
	sol.light_color = q["sol"]
	sol.light_energy = float(q["energia_sol"]) * sol_visivel
	sol.visible = sol.light_energy > 0.01
	lua.light_energy = float(q["energia_lua"])
	lua.visible = lua.light_energy > 0.01

	noite = float(q["noite"])
	luz_do_dia = clampf(1.0 - noite, 0.0, 1.0)

	material_ceu.set_shader_parameter("cor_topo", q["topo"])
	material_ceu.set_shader_parameter("cor_horizonte", q["horizonte"])
	material_ceu.set_shader_parameter("cor_sol", q["sol"])
	material_ceu.set_shader_parameter("dir_sol", dir_sol)
	material_ceu.set_shader_parameter("dir_lua", dir_lua)
	material_ceu.set_shader_parameter("estrelas", q["estrelas"])
	var brilho_lua := clampf(noite * 1.2, 0.0, 1.0)
	material_ceu.set_shader_parameter("brilho_lua", brilho_lua)
	var cor_mar: Color = (q["neblina"] as Color).lerp(q["horizonte"], 0.5)
	material_ceu.set_shader_parameter("cor_chao", cor_mar)
	if material_agua:
		material_agua.set_shader_parameter("cor_ceu", (q["horizonte"] as Color).lerp(q["topo"], 0.25))
		material_agua.set_shader_parameter("dir_lua", dir_lua)
		material_agua.set_shader_parameter("reflexo_lua", _reflexo_lua)
		material_agua.set_shader_parameter("brilho_lua", brilho_lua * smoothstep(0.4, 1.0, noite))

	ambiente.ambient_light_color = q["ambiente"]
	ambiente.ambient_light_energy = q["energia_ambiente"]
	ambiente.fog_light_color = q["neblina"]
	ambiente.volumetric_fog_density = float(q.get("nevoa_volumetrica", 0.01))
	ambiente.volumetric_fog_emission = (q["neblina"] as Color) * 0.04
	for v in vagalumes:
		v.emitting = noite > 0.6

	for par in materiais_noturnos:
		if par[0] is ShaderMaterial:
			(par[0] as ShaderMaterial).set_shader_parameter("emissao", float(par[1]) * noite)
		elif par[0] is StandardMaterial3D:
			(par[0] as StandardMaterial3D).emission_energy_multiplier = float(par[1]) * noite
	for m in materiais_recorte:
		m.set_shader_parameter("brilho", q["brilho_montanhas"])
	var acesos := noite > 0.25
	for l in lampioes:
		var luz: OmniLight3D = l["luz"]
		luz.visible = acesos
		luz.light_energy = 2.2 * noite


func _apontar(luz: DirectionalLight3D, dir: Vector3) -> void:
	# A luz direcional brilha na direção do seu -Z; queremos que venha "de" dir.
	var cima := Vector3.UP if absf(dir.y) < 0.95 else Vector3.FORWARD
	luz.basis = Basis.looking_at(-dir, cima)


func _amostrar(h: float) -> Dictionary:
	var n := _momentos.size()
	if n == 0:
		return {}
	if n == 1:
		return _momentos[0]
	# Acha o momento anterior e o próximo (o dia é circular).
	var i_ant := n - 1
	for i in n:
		if float(_momentos[i]["hora"]) <= h:
			i_ant = i
	var i_prox := (i_ant + 1) % n
	var a := _momentos[i_ant]
	var b := _momentos[i_prox]
	var ha := float(a["hora"])
	var hb := float(b["hora"])
	if hb <= ha:
		hb += 24.0
	var hh := h
	if hh < ha:
		hh += 24.0
	var f := clampf((hh - ha) / maxf(hb - ha, 0.001), 0.0, 1.0)
	f = f * f * (3.0 - 2.0 * f)   # suaviza a transição
	var r := {}
	for chave in a.keys():
		var va: Variant = a[chave]
		var vb: Variant = b.get(chave, va)
		if va is Color:
			r[chave] = (va as Color).lerp(vb, f)
		elif va is float:
			r[chave] = lerpf(va, float(vb), f)
		else:
			r[chave] = va
	return r


func _carregar_momentos() -> void:
	var dados := Jogo.ler_json(CAMINHO_CEU)
	_configurar_lua_e_estrelas(dados)
	for m in dados.get("momentos", []):
		var q := {}
		for chave in m.keys():
			var v: Variant = m[chave]
			if v is String and (v as String).begins_with("#"):
				q[chave] = Color.html(v)
			elif v is float or v is int:
				q[chave] = float(v)
		_momentos.append(q)
	_momentos.sort_custom(func(a, b): return float(a["hora"]) < float(b["hora"]))
	if _momentos.is_empty():
		push_error("ceu.json sem momentos: usando céu padrão.")
		_momentos.append({"hora": 0.0, "topo": Color("#3d8be8"), "horizonte": Color("#c4e6ff"),
			"sol": Color.WHITE, "energia_sol": 1.4, "energia_lua": 0.0, "ambiente": Color("#b8cfee"),
			"energia_ambiente": 0.7, "neblina": Color("#c4daf0"), "estrelas": 0.0, "noite": 0.0,
			"brilho_montanhas": 0.0})


## Lê o bloco "lua" e "estrelas" do ceu.json (tamanho da lua, cometas...).
func _configurar_lua_e_estrelas(dados: Dictionary) -> void:
	var cfg_lua: Dictionary = dados.get("lua", {})
	var d: Array = cfg_lua.get("direcao", [])
	if d.size() == 3:
		_dir_lua = Vector3(float(d[0]), float(d[1]), float(d[2])).normalized()
	var cfg_estrelas: Dictionary = dados.get("estrelas", {})
	# o material do céu é criado depois; guardamos para aplicar lá
	_parametros_do_ceu = {
		"tamanho_lua": float(cfg_lua.get("tamanho", 1.0)),
		"via_lactea": float(cfg_estrelas.get("via_lactea", 1.0)),
		"estrelas_cadentes": float(cfg_estrelas.get("estrelas_cadentes", 1.0)),
		"intervalo_cadentes": float(cfg_estrelas.get("intervalo_cadentes", 6.0)),
		"intervalo_cometa": float(cfg_estrelas.get("intervalo_cometa", 50.0)),
	}
	_reflexo_lua = float(cfg_lua.get("reflexo_na_agua", 1.0))


var _parametros_do_ceu := {}
var _reflexo_lua := 1.0


func _criar_ambiente() -> void:
	material_ceu = ShaderMaterial.new()
	material_ceu.shader = load("res://shaders/ceu_maquete.gdshader")
	for chave in _parametros_do_ceu:
		material_ceu.set_shader_parameter(chave, _parametros_do_ceu[chave])
	var ceu := Sky.new()
	ceu.sky_material = material_ceu

	ambiente = Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	ambiente.sky = ceu
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.tonemap_exposure = 1.05
	ambiente.tonemap_white = 5.0

	# Brilho suave (lampiões e janelas "estouram" um pouco, como fotos de presépio à noite).
	ambiente.glow_enabled = true
	ambiente.glow_intensity = 1.0
	ambiente.glow_strength = 1.15
	ambiente.glow_bloom = 0.06
	ambiente.glow_hdr_threshold = 0.85
	ambiente.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

	# Sombras de contato: dão a sensação de objetos pequenos e próximos.
	ambiente.ssao_enabled = true
	ambiente.ssao_radius = 1.0
	ambiente.ssao_intensity = 1.4

	ambiente.fog_enabled = true
	ambiente.fog_density = 0.0028
	ambiente.fog_sky_affect = 0.0
	ambiente.fog_aerial_perspective = 0.0

	# Névoa volumétrica: cria os raios de sol no entardecer e o halo dos lampiões à noite.
	ambiente.volumetric_fog_enabled = true
	ambiente.volumetric_fog_density = 0.01
	ambiente.volumetric_fog_albedo = Color(1, 1, 1)
	ambiente.volumetric_fog_anisotropy = 0.45
	ambiente.volumetric_fog_length = 90.0
	ambiente.volumetric_fog_detail_spread = 2.0
	ambiente.volumetric_fog_ambient_inject = 0.15
	ambiente.volumetric_fog_sky_affect = 0.0

	ambiente.adjustment_enabled = true
	ambiente.adjustment_saturation = 1.22
	ambiente.adjustment_contrast = 1.08

	var we := WorldEnvironment.new()
	we.environment = ambiente
	add_child(we)


func _criar_luzes() -> void:
	sol = DirectionalLight3D.new()
	sol.name = "Sol"
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 55.0
	sol.directional_shadow_blend_splits = true
	sol.shadow_blur = 1.5
	add_child(sol)

	lua = DirectionalLight3D.new()
	lua.name = "Lua"
	lua.light_color = Color("#9fb4ff")
	lua.shadow_enabled = true
	lua.directional_shadow_max_distance = 50.0
	lua.shadow_opacity = 0.7
	lua.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(lua)
