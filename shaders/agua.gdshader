// Mar estilizado: ondas, cor turquesa no raso e azul profundo no fundo,
// espuma pulsando na beira das pedras, reflexo da cor do céu e, à noite,
// o caminho de luz da lua tremendo sobre as ondas.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tela_profundidade : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;

uniform vec3 cor_raso : source_color = vec3(0.22, 0.82, 0.76);
uniform vec3 cor_fundo : source_color = vec3(0.03, 0.2, 0.42);
uniform vec3 cor_espuma : source_color = vec3(0.95, 0.98, 1.0);
uniform vec3 cor_ceu : source_color = vec3(0.6, 0.75, 0.95);
uniform float profundidade_maxima = 4.0;
uniform float altura_ondas = 0.12;
uniform vec3 dir_lua = vec3(-0.35, 0.3, 1.0);       // de onde vem a luz da lua (mundo)
uniform vec3 cor_lua : source_color = vec3(0.85, 0.9, 1.0);
uniform float brilho_lua = 0.0;                     // 0 de dia, 1 de noite
uniform float reflexo_lua = 1.0;                    // força do caminho de luz (dados/ceu.json)

varying vec3 pos_mundo;

float hash2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float ruido2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), u.x),
			mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}

float onda(vec2 p, vec2 dir, float freq, float vel, float amp, inout vec2 grad) {
	vec2 d = normalize(dir);
	float f = dot(p, d) * freq + TIME * vel;
	grad += d * freq * amp * cos(f);
	return sin(f) * amp;
}

float ondas(vec2 p, out vec2 grad) {
	grad = vec2(0.0);
	float h = 0.0;
	h += onda(p, vec2(1.0, 0.35), 0.45, 1.1, 1.0, grad);
	h += onda(p, vec2(-0.5, 1.0), 0.8, 1.6, 0.5, grad);
	h += onda(p, vec2(0.9, -0.6), 1.4, 2.2, 0.25, grad);
	h += onda(p, vec2(-1.0, -0.2), 2.3, 3.0, 0.12, grad);
	return h;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 g;
	float h = ondas(w.xz, g);
	VERTEX.y += h * altura_ondas;
	pos_mundo = w;
}

void fragment() {
	// Normal das ondas calculada por pixel (a malha é grossa demais para as ondas pequenas)
	vec2 g;
	ondas(pos_mundo.xz, g);
	// Marolinhas finas
	float r1 = ruido2(pos_mundo.xz * 1.4 + vec2(TIME * 0.5, TIME * 0.2));
	float r2 = ruido2(pos_mundo.xz * 2.2 - vec2(TIME * 0.3, TIME * 0.45));
	vec3 n_det = normalize(vec3((r1 - 0.5) * 0.35 - g.x * altura_ondas, 1.0, (r2 - 0.5) * 0.35 - g.y * altura_ondas));
	// longe da câmera as ondas ficam mais calmas (evita cintilar)
	float longe = smoothstep(30.0, 120.0, -VERTEX.z);
	n_det = normalize(mix(n_det, vec3(0.0, 1.0, 0.0), longe * 0.7));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_det, 0.0)).xyz);

	// Quanto de água existe entre a superfície e o que está embaixo.
	float prof = texture(tela_profundidade, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, prof, 1.0);
	v.xyz /= v.w;
	float espessura = max(-v.z + VERTEX.z, 0.0);
	float t = clamp(espessura / profundidade_maxima, 0.0, 1.0);

	vec3 c = mix(cor_raso, cor_fundo, sqrt(t));
	vec2 distorcao = (n_det.xz) * 0.03 * clamp(espessura, 0.0, 1.0);
	vec3 fundo = texture(tela, SCREEN_UV + distorcao).rgb;
	c = mix(fundo * mix(vec3(1.0), cor_raso, 0.6), c, smoothstep(0.0, 1.5, espessura));

	// Espuma na beira: uma linha que vai e volta.
	float n = ruido2(pos_mundo.xz * 1.8 + vec2(TIME * 0.25, 0.0));
	float linha = 0.45 + 0.3 * sin(TIME * 1.3 + n * 4.0);
	float espuma = 1.0 - smoothstep(linha - 0.06, linha + 0.06, espessura + n * 0.25);
	espuma *= 0.85;
	espuma = max(espuma, 1.0 - smoothstep(0.0, 0.15 + n * 0.1, espessura));
	// Espuma nas cristas das ondas
	float crista = smoothstep(0.72, 0.95, ruido2(pos_mundo.xz * 0.5 + TIME * 0.12)) * smoothstep(0.55, 0.9, ruido2(pos_mundo.xz * 3.0 - TIME * 0.4));
	espuma = max(espuma, crista * 0.55);

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(c, cor_espuma, espuma);
	EMISSION = cor_ceu * (0.08 + fresnel * 0.9) * (1.0 - espuma);

	// O caminho da lua: cada marola que aponta o reflexo para a lua acende.
	// Ondas mais "nervosas" aqui deixam o caminho comprido e cheio de faíscas.
	if (brilho_lua > 0.001) {
		vec3 olho = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);   // da água para a câmera
		vec2 g2;
		ondas(pos_mundo.xz * 1.7, g2);
		float f1 = ruido2(pos_mundo.xz * 3.1 + vec2(TIME * 0.9, -TIME * 0.6));
		float f2 = ruido2(pos_mundo.xz * 5.3 - vec2(TIME * 0.7, TIME * 1.1));
		vec3 n_brilho = normalize(vec3(-g2.x * 0.12 + (f1 - 0.5) * 0.55, 1.0, -g2.y * 0.12 + (f2 - 0.5) * 0.55));
		vec3 refletido = reflect(-olho, n_brilho);
		float alinhado = max(dot(refletido, normalize(dir_lua)), 0.0);
		float faisca = pow(alinhado, 90.0) * 2.2 + pow(alinhado, 14.0) * 0.18;
		// pisca: algumas faíscas apagam e acendem
		faisca *= 0.55 + 0.45 * sin(TIME * 3.0 + f1 * 20.0);
		EMISSION += cor_lua * faisca * brilho_lua * reflexo_lua * (1.0 - espuma * 0.7);
	}
	ROUGHNESS = mix(0.04, 0.7, espuma);
	SPECULAR = 0.7;
	ALPHA = mix(0.82, 1.0, max(t, espuma));
}
