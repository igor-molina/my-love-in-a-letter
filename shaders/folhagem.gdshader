// Copas de árvores e arbustos: esferas "amassadas" por ruído, que balançam
// com o vento e deixam a luz passar quando o sol está atrás (contraluz).
shader_type spatial;
render_mode cull_back;

uniform vec3 cor_base : source_color = vec3(0.16, 0.36, 0.2);
uniform vec3 cor_topo : source_color = vec3(0.55, 0.78, 0.3);
uniform vec3 cor_translucida : source_color = vec3(1.0, 0.9, 0.4);
uniform float caroco = 0.45;
uniform float vento = 1.0;

varying vec3 pos_mundo;
varying float altura_normal;

float hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float ruido3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), u.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), u.x), u.y);
	float b = mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), u.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), u.x), u.y);
	return mix(a, b, u.z);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// Caroços: tufos de folhas.
	float n = ruido3(w * 1.7) * 0.7 + ruido3(w * 4.0) * 0.3;
	vec3 desloc = n_mundo * (n - 0.45) * caroco;
	// Vento: mais forte no alto da copa.
	float t = TIME * 1.2;
	float forca = vento * (0.6 + 0.4 * sin(t * 0.37 + w.x * 0.05));
	desloc += vec3(sin(t + w.x * 0.4 + w.z * 0.3), 0.0, cos(t * 0.8 + w.z * 0.5)) * 0.05 * forca * max(n_mundo.y + 0.5, 0.0);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(desloc, 0.0)).xyz;
	pos_mundo = w + desloc;
	altura_normal = n_mundo.y;
}

void fragment() {
	float g = smoothstep(-0.7, 0.9, altura_normal);
	vec3 c = mix(cor_base, cor_topo, g);
	float folhas = ruido3(pos_mundo * 7.0);
	c *= 0.82 + 0.36 * folhas;
	c = mix(c, c * vec3(1.15, 1.1, 0.7), smoothstep(0.7, 0.9, ruido3(pos_mundo * 1.3)) * 0.6);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float w = clamp((ndl + 0.6) / 1.6, 0.0, 1.0);
	float faixa = smoothstep(0.35, 0.65, w);
	DIFFUSE_LIGHT += LIGHT_COLOR * mix(w, faixa, 0.6) * ATTENUATION / PI;
	float atras = pow(clamp(dot(-VIEW, LIGHT), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * cor_translucida * atras * 0.5 * ATTENUATION / PI;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	SPECULAR_LIGHT += LIGHT_COLOR * fresnel * atras * 0.06 * ATTENUATION;
}
