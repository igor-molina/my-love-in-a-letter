class_name Materiais
## Fábrica de materiais "pintados à mão" (shaders/estilizado.gdshader).
## Objetos com a mesma cor e o mesmo padrão dividem o mesmo material.
##
## Padrões disponíveis (desenhados por código, sem texturas):
##   LISO, PEDRA, MADEIRA, TELHA, REBOCO, GRAMA, TERRA, TIJOLO, TECIDO
##
## Exemplo: Materiais.cor(Color("#e8c9a0"), Materiais.REBOCO, 0.1)
##   → reboco cor de areia, levemente torto.

enum { LISO, PEDRA, MADEIRA, TELHA, REBOCO, GRAMA, TERRA, TIJOLO, TECIDO }

static var _cache := {}
static var _shader_estilizado: Shader
static var _shader_folhagem: Shader


static func _estilizado() -> Shader:
	if _shader_estilizado == null:
		_shader_estilizado = load("res://shaders/estilizado.gdshader")
	return _shader_estilizado


## Material pintado. "deformar" (em metros) entorta o objeto de leve.
static func cor(c: Color, padrao: int = LISO, deformar: float = 0.0, escala: float = 1.0) -> ShaderMaterial:
	var chave := "%s_%d_%.3f_%.2f" % [c.to_html(), padrao, deformar, escala]
	if _cache.has(chave):
		return _cache[chave]
	var m := ShaderMaterial.new()
	m.shader = _estilizado()
	m.set_shader_parameter("cor", c)
	m.set_shader_parameter("padrao", padrao)
	m.set_shader_parameter("deformar", deformar)
	m.set_shader_parameter("escala_padrao", escala)
	_cache[chave] = m
	return m


## Material que brilha à noite (janelas, lâmpadas). Não é compartilhado:
## o DiaNoite controla a intensidade ("emissao").
static func brilhante(base: Color, luz: Color, deformar: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _estilizado()
	m.set_shader_parameter("cor", base)
	m.set_shader_parameter("deformar", deformar)
	m.set_shader_parameter("emissao_cor", luz)
	m.set_shader_parameter("emissao", 0.0)
	m.set_shader_parameter("pinceladas", 0.2)
	return m


## Copa de árvore ou arbusto.
static func folhagem(base: Color, topo: Color, caroco: float = 0.45) -> ShaderMaterial:
	var chave := "folha_%s_%s_%.2f" % [base.to_html(), topo.to_html(), caroco]
	if _cache.has(chave):
		return _cache[chave]
	if _shader_folhagem == null:
		_shader_folhagem = load("res://shaders/folhagem.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _shader_folhagem
	m.set_shader_parameter("cor_base", base)
	m.set_shader_parameter("cor_topo", topo)
	m.set_shader_parameter("caroco", caroco)
	_cache[chave] = m
	return m


## Material semitransparente simples.
static func transparente(c: Color, sem_luz: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if sem_luz:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
