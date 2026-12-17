// Montanhas e nuvens de "papelão recortado", como nos presépios.
// À noite, uma luz quente "escondida atrás" faz as bordas brilharem.
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;

uniform vec3 cor_base : source_color = vec3(0.85, 0.62, 0.42);
uniform vec3 cor_brilho : source_color = vec3(1.0, 0.72, 0.4);
uniform float brilho = 0.0;
uniform float textura_papel : hint_range(0.0, 1.0) = 0.5;

float ruido(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	// UV.y: 0 = base, 1 = ponto mais alto do recorte.
	float alt = clamp(UV.y, 0.0, 1.0);
	float papel = 1.0 - textura_papel * 0.08 * ruido(floor(UV * vec2(400.0, 120.0)));
	ALBEDO = cor_base * mix(0.62, 1.0, alt) * papel;
	ROUGHNESS = 1.0;
	EMISSION = cor_brilho * brilho * pow(alt, 2.2);
}
