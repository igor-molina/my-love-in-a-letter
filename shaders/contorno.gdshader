// Contorno de desenho: uma cópia da peça um pouco "inchada", pintada de
// escuro e virada do avesso. Só o pedacinho que sobra para fora aparece,
// formando a linha em volta do personagem.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform vec3 cor_linha : source_color = vec3(0.12, 0.08, 0.1);
uniform float espessura = 0.008;

void vertex() {
	// A linha engrossa um pouco quando o personagem está longe, para não sumir.
	vec3 mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float dist = length(mundo - CAMERA_POSITION_WORLD);
	float escala = length(MODEL_MATRIX[0].xyz);
	VERTEX += NORMAL * espessura * clamp(dist / 8.0, 0.7, 2.2) / max(escala, 0.001);
}

void fragment() {
	ALBEDO = cor_linha;
}
