// Material "pintado à mão" usado em todo o cenário e nos personagens.
//
// - Luz suave em faixas, com contraluz quente nas bordas.
// - Pinceladas e manchas procedurais (sem precisar de texturas).
// - Padrões desenhados por código: pedra, madeira, telha, reboco, grama...
// - "deformar" entorta os objetos de leve (paredes tortas, telhados caídos),
//   usando um campo de ruído do mundo: peças vizinhas entortam juntas.
shader_type spatial;
render_mode cull_back;

// 0 liso, 1 pedra, 2 madeira, 3 telha, 4 reboco, 5 grama, 6 terra, 7 tijolo, 8 tecido
uniform vec3 cor : source_color = vec3(0.8);
uniform int padrao = 0;
uniform float escala_padrao = 1.0;
uniform float pinceladas : hint_range(0.0, 1.0) = 0.6;
uniform float deformar = 0.0;
uniform float freq_deformacao = 0.22;
uniform float envoltorio : hint_range(0.0, 1.0) = 0.5;
uniform float brilho_borda : hint_range(0.0, 3.0) = 1.0;
uniform vec3 emissao_cor : source_color = vec3(1.0, 0.7, 0.4);
uniform float emissao = 0.0;

varying vec3 pos_local;
varying vec3 normal_local;
varying vec3 pos_mundo;

float hash2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float ruido2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), u.x),
			mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}

float ruido3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), u.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), u.x), u.y);
	float b = mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), u.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), u.x), u.y);
	return mix(a, b, u.z);
}

float fbm2(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * ruido2(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

vec2 uv_triplanar(vec3 p, vec3 n) {
	vec3 a = abs(n);
	if (a.y >= a.x && a.y >= a.z) {
		return p.xz;
	}
	if (a.x >= a.z) {
		return p.zy;
	}
	return p.xy;
}

vec3 blocos(vec2 uv, vec3 c, float alt, float larg, float junta_larg) {
	vec2 g = uv / vec2(larg, alt);
	float linha = floor(g.y);
	g.x += mod(linha, 2.0) * 0.5 + hash2(vec2(linha, 1.0)) * 0.3;
	vec2 id = floor(g);
	vec2 f = fract(g);
	float v = hash2(id);
	float bx = min(f.x, 1.0 - f.x) * larg;
	float by = min(f.y, 1.0 - f.y) * alt;
	float junta = smoothstep(junta_larg * 0.4, junta_larg, min(bx, by) + (ruido2(uv * 9.0) - 0.5) * junta_larg * 0.8);
	vec3 bloco = c * (0.8 + 0.32 * v);
	bloco *= 0.9 + 0.2 * ruido2(uv * 5.0 + v * 7.0);
	// bordas dos blocos um pouco mais claras (gastas)
	bloco *= 1.0 + 0.12 * (1.0 - smoothstep(0.0, junta_larg * 3.0, min(bx, by)));
	return mix(c * 0.42, bloco, junta);
}

vec3 madeira(vec2 uv, vec3 c) {
	float largura = 0.26;
	float tabua = floor(uv.y / largura);
	float v = hash2(vec2(tabua, 3.1));
	float f = fract(uv.y / largura);
	float fresta = smoothstep(0.0, 0.09, f) * smoothstep(1.0, 0.91, f);
	float veio = ruido2(vec2(uv.x * 1.2 + v * 10.0, uv.y * 38.0));
	float no_madeira = smoothstep(0.86, 0.9, ruido2(uv * vec2(2.5, 6.0) + v * 3.0));
	vec3 r = c * (0.78 + 0.38 * v) * (0.86 + 0.26 * veio);
	r *= 1.0 - no_madeira * 0.35;
	return mix(c * 0.38, r, fresta);
}

vec3 telha(vec2 uv, vec3 c) {
	vec2 g = uv * vec2(2.6, 3.6);
	float linha = floor(g.y);
	g.x += mod(linha, 2.0) * 0.5;
	vec2 f = fract(g);
	vec2 id = floor(g);
	float v = hash2(id);
	float curva = 1.0 - pow(abs(f.x - 0.5) * 2.0, 2.0);
	float sombra = smoothstep(0.0, 0.4, f.y) * mix(0.7, 1.0, curva);
	vec3 r = c * (0.75 + 0.35 * v) * mix(0.5, 1.08, sombra);
	// telhas desbotadas e com musgo aqui e ali
	r = mix(r, r * vec3(0.75, 0.95, 0.6), smoothstep(0.65, 0.8, ruido2(id * 0.35)) * 0.5);
	return r;
}

vec3 reboco(vec2 uv, vec3 c) {
	float m = fbm2(uv * 0.6);
	vec3 r = c * (0.88 + 0.22 * m);
	float mancha = smoothstep(0.55, 0.75, fbm2(uv * 0.25 + 4.0));
	r = mix(r, r * vec3(0.85, 0.82, 0.75), mancha * 0.5);
	// pedaços de reboco caídos mostrando tijolos
	float buraco = smoothstep(0.69, 0.71, fbm2(uv * 0.45 + 11.0));
	vec3 tij = blocos(uv, vec3(0.66, 0.38, 0.28), 0.14, 0.32, 0.025);
	return mix(r, tij, buraco);
}

vec3 grama(vec2 uv, vec3 c) {
	float m = fbm2(uv * 0.08);
	float d = fbm2(uv * 0.7 + 3.0);
	vec3 r = mix(c * vec3(0.78, 0.9, 0.72), c * vec3(1.2, 1.15, 0.82), m);
	return r * (0.9 + 0.2 * d);
}

vec3 terra(vec2 uv, vec3 c) {
	float m = fbm2(uv * 0.4);
	vec3 r = c * (0.82 + 0.32 * m);
	vec2 cel = floor(uv * 3.0);
	float pedrinha = step(0.93, hash2(cel)) * smoothstep(0.45, 0.2, length(fract(uv * 3.0) - 0.5));
	return mix(r, c * 1.35, pedrinha);
}

void vertex() {
	pos_local = VERTEX;
	normal_local = NORMAL;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (deformar > 0.0) {
		vec3 q = w * freq_deformacao;
		vec3 desloc = vec3(ruido3(q) - 0.5,
				(ruido3(q + vec3(5.2, 1.3, 7.7)) - 0.5) * 0.25,
				ruido3(q + vec3(13.1, 3.7, 1.9)) - 0.5) * 2.0 * deformar;
		VERTEX += (inverse(MODEL_MATRIX) * vec4(desloc, 0.0)).xyz;
		w += desloc;
	}
	pos_mundo = w;
}

void fragment() {
	vec3 c = cor;
	vec2 uv_l = uv_triplanar(pos_local, normal_local) / escala_padrao;
	vec2 uv_m = uv_triplanar(pos_mundo, normal_local) / escala_padrao;
	// Quanto do padrão cabe num pixel: longe da câmera os detalhes finos
	// (juntas, veios) ficariam serrilhados e tremendo, então são suavizados.
	vec2 uv_ref = padrao == 5 ? pos_mundo.xz : (padrao == 6 ? uv_m : uv_l);
	float tamanho_pixel = length(fwidth(uv_ref));
	float suavizar = smoothstep(0.006, 0.045, tamanho_pixel) * 0.85;
	if (padrao == 1) {
		c = blocos(uv_l, c, 0.42, 0.75, 0.05);
	} else if (padrao == 2) {
		c = madeira(uv_l, c);
	} else if (padrao == 3) {
		c = telha(uv_l, c);
	} else if (padrao == 4) {
		c = reboco(uv_l, c);
	} else if (padrao == 5) {
		c = grama(pos_mundo.xz, c);
	} else if (padrao == 6) {
		c = terra(uv_m, c);
	} else if (padrao == 7) {
		c = blocos(uv_l, c, 0.17, 0.38, 0.025);
	} else if (padrao == 8) {
		c *= 0.92 + 0.12 * ruido2(uv_l * vec2(40.0, 3.0));
	}
	c = mix(c, cor * 0.93, suavizar);
	// Pinceladas: listras suaves e manchas grandes de cor.
	float pincel = ruido2(vec2(dot(pos_mundo.xz, vec2(0.71, 0.71)) * 3.0 + pos_mundo.y * 0.7, pos_mundo.y * 10.0));
	float mancha = ruido2(pos_mundo.xz * 0.06 + pos_mundo.y * 0.05);
	c *= 1.0 + (pincel - 0.5) * 0.22 * pinceladas * (1.0 - suavizar);
	c *= 1.0 + (mancha - 0.5) * 0.25 * pinceladas;
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
	EMISSION = emissao_cor * emissao;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float w = clamp((ndl + envoltorio) / (1.0 + envoltorio), 0.0, 1.0);
	float faixa = smoothstep(0.3, 0.6, w);
	float luz = mix(w, faixa, 0.55) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * luz / PI;
	// Contraluz: quando a luz vem de trás do objeto, a borda brilha.
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float atras = clamp(dot(-VIEW, LIGHT) * 0.6 + 0.4, 0.0, 1.0);
	SPECULAR_LIGHT += LIGHT_COLOR * fresnel * atras * brilho_borda * 0.08 * ATTENUATION;
}
