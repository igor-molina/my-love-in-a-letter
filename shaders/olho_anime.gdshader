// Olho de anime desenhado por código num quadradinho colado no rosto:
// cílio grosso em cima, íris grande com degradê, pupila, dois pontos de
// brilho e um tracinho de cílio embaixo. "piscar" fecha o olho (0 a 1).
shader_type spatial;
render_mode cull_back, shadows_disabled;

uniform vec3 cor_iris : source_color = vec3(0.3, 0.6, 0.4);
uniform vec3 cor_cilio : source_color = vec3(0.12, 0.07, 0.08);
uniform float piscar : hint_range(0.0, 1.0) = 0.0;
uniform float lado = 1.0;          // 1 = olho direito, -1 = esquerdo (espelha o canto)
uniform float feminino = 0.0;      // cílios mais marcados
uniform float estreitar : hint_range(0.0, 1.0) = 0.0;   // olhar bravo/malvado: pálpebra baixa e inclinada

void fragment() {
	vec2 p = UV * 2.0 - 1.0;       // x: -1..1 (para fora do rosto = +1), y: -1 (cima) .. 1 (baixo)
	p.x *= lado;

	// Pálpebra de cima: uma curva que desce quando pisca.
	float topo = mix(-0.62, 0.55, piscar) + 0.22 * p.x * p.x - 0.08 * p.x;
	// Bravo: a pálpebra desce e fica mais baixa no canto de dentro (p.x negativo).
	topo += estreitar * (0.5 - 0.38 * p.x);
	// Formato do olho: oval achatado embaixo.
	float oval = length(vec2(p.x / 0.86, (p.y - 0.05) / 0.92));
	bool dentro = oval < 1.0 && p.y > topo && p.y < 0.95 - estreitar * 0.45;

	// Cílio de cima: faixa grossa acompanhando a pálpebra, com "asinha" no canto externo.
	float grossura = 0.17 + feminino * 0.06;
	float asinha = smoothstep(0.55, 1.0, p.x) * (0.35 + feminino * 0.25);
	bool cilio = p.y > topo - grossura - asinha * 0.6 && p.y < topo + 0.02
			&& p.x > -0.9 && p.x < 0.92 + asinha * 0.25;
	// Tracinho de baixo no canto externo
	bool cilio_baixo = piscar < 0.6 && oval > 0.86 && oval < 1.0 && p.y > 0.45 && p.x > 0.15;

	if (piscar > 0.85) {
		// olho fechado: só uma linha curva
		float curva = 0.25 + 0.18 * p.x * p.x;
		cilio = abs(p.y - curva) < 0.09 && abs(p.x) < 0.9;
		dentro = false;
		cilio_baixo = false;
	}

	vec3 c = vec3(1.0);
	if (dentro) {
		// Íris grande, um pouco oval, encostada no cílio de cima.
		vec2 q = vec2(p.x + 0.04, p.y - 0.08) / vec2(0.6, 0.74);
		float r = length(q);
		if (r < 1.0) {
			float degrade = smoothstep(-0.9, 0.8, q.y);
			c = mix(cor_iris * 0.35, cor_iris * 1.35 + 0.08, degrade);
			// anel escuro na borda da íris
			c = mix(c, cor_iris * 0.3, smoothstep(0.82, 0.95, r));
			// pupila
			float rp = length(vec2(q.x, q.y + 0.08) / vec2(0.42, 0.5));
			c = mix(c, cor_cilio * 0.6, 1.0 - smoothstep(0.9, 1.0, rp));
		} else {
			c = vec3(0.98, 0.97, 1.0);
			// sombrinha da pálpebra no branco do olho
			c *= mix(0.82, 1.0, smoothstep(topo, topo + 0.35, p.y));
		}
		// Brilhos (sempre do mesmo lado da tela, como nos desenhos)
		vec2 b = vec2(p.x * lado, p.y);
		float brilho1 = 1.0 - smoothstep(0.17, 0.2, length(b - vec2(-0.2, -0.12)));
		float brilho2 = 1.0 - smoothstep(0.07, 0.09, length(b - vec2(0.2, 0.38)));
		c = mix(c, vec3(1.0), max(brilho1, brilho2));
	}
	if (cilio || cilio_baixo) {
		c = cor_cilio;
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = c * 0.25;   // um pouco de brilho próprio para o olhar não apagar na sombra
	ALPHA = (dentro || cilio || cilio_baixo) ? 1.0 : 0.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
