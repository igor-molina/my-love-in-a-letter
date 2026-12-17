// Tufos de grama (desenhados aos milhares com MultiMesh).
// Balançam com o vento e se abrem quando o jogador passa.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 cor_raiz : source_color = vec3(0.22, 0.4, 0.16);
uniform vec3 cor_ponta : source_color = vec3(0.7, 0.85, 0.35);
uniform vec3 cor_seca : source_color = vec3(0.85, 0.75, 0.4);
uniform vec3 pos_jogador = vec3(0.0, -100.0, 0.0);
uniform float vento = 1.0;

varying float ponta;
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

void vertex() {
	ponta = UV.y;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float rajada = ruido2(w.xz * 0.05 + vec2(TIME * 0.12, TIME * 0.05));
	float balanco = sin(TIME * 2.0 + w.x * 0.35 + w.z * 0.22) * 0.5 + sin(TIME * 3.1 + w.x * 0.9) * 0.2;
	vec3 d = vec3(0.35, 0.0, 0.15) * (balanco * 0.4 + rajada * 0.9) * vento * ponta * ponta;
	// O jogador empurra a grama.
	vec3 dj = w - pos_jogador;
	dj.y = 0.0;
	float perto = smoothstep(1.1, 0.0, length(dj)) * step(abs(w.y - pos_jogador.y), 1.2);
	d += normalize(dj + vec3(0.001, 0.0, 0.0)) * perto * 0.45 * ponta;
	d.y -= perto * 0.25 * ponta;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(d, 0.0)).xyz;
	NORMAL = (inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	pos_mundo = w;
}

void fragment() {
	float manchas = ruido2(pos_mundo.xz * 0.07);
	float seca = smoothstep(0.62, 0.85, ruido2(pos_mundo.xz * 0.11 + 7.0));
	vec3 ponta_cor = mix(cor_ponta, cor_seca, seca);
	vec3 c = mix(cor_raiz, ponta_cor, ponta);
	c *= 0.85 + 0.3 * manchas;
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float w = clamp((ndl + 0.8) / 1.8, 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * w * ATTENUATION / PI;
	float atras = pow(clamp(dot(-VIEW, LIGHT), 0.0, 1.0), 4.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * vec3(1.0, 0.95, 0.5) * atras * 0.6 * ponta * ATTENUATION / PI;
}
