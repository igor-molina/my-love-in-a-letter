// Sombreado de anime (cel shading) para os personagens:
// - luz em duas cores bem definidas (claro e sombra), sem degradê;
// - a sombra puxa para um tom quente/arroxeado, como em desenho animado;
// - um brilho fino na borda quando a luz vem de trás (rim light);
// - "brilho" opcional para cabelos (a faixa de brilho típica dos animes).
shader_type spatial;
render_mode cull_back;

uniform vec3 cor : source_color = vec3(1.0);
uniform vec3 tom_sombra : source_color = vec3(0.9, 0.74, 0.8);
uniform float limite_sombra : hint_range(-1.0, 1.0) = 0.05;
uniform float borda_luz : hint_range(0.0, 1.0) = 0.5;
uniform float brilho_cabelo : hint_range(0.0, 1.0) = 0.0;

varying vec3 normal_mundo;

void vertex() {
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	ALBEDO = cor;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	// um pouquinho de luz própria: o lado da sombra nunca fica cinza e sem vida
	EMISSION = cor * tom_sombra * 0.1;
	// Faixa de brilho no cabelo: aparece no alto da cabeça, virada para a câmera.
	if (brilho_cabelo > 0.0) {
		vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		float faixa = smoothstep(0.55, 0.6, normal_mundo.y) * smoothstep(0.85, 0.8, normal_mundo.y);
		faixa *= smoothstep(0.1, 0.35, dot(normal_mundo, v));
		EMISSION += cor * faixa * brilho_cabelo * 0.6;
	}
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float claro = smoothstep(limite_sombra - 0.015, limite_sombra + 0.015, ndl);
	float atenuacao = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		// sombras projetadas também viram um corte seco
		atenuacao = smoothstep(0.35, 0.55, ATTENUATION);
	}
	vec3 tom = mix(tom_sombra, vec3(1.0), claro * atenuacao);
	DIFFUSE_LIGHT += LIGHT_COLOR * tom * atenuacao * (0.35 + 0.65 * claro) / PI * 1.15;
	// Contraluz na borda
	float fresnel = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float atras = clamp(dot(-VIEW, LIGHT), 0.0, 1.0);
	float rim = smoothstep(0.62, 0.68, fresnel) * (0.35 + 0.65 * atras);
	SPECULAR_LIGHT += LIGHT_COLOR * rim * borda_luz * 0.25 * atenuacao;
}
