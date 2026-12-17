// Céu pintado e poético: degradê, sol com halo, uma lua grande com halo,
// muitas estrelas, a Via Láctea, estrelas cadentes e, de vez em quando,
// um cometa lento atravessando o céu. As cores vêm de dados/ceu.json
// (aplicadas por scripts/mundo/dia_noite.gd).
shader_type sky;

uniform vec3 cor_topo : source_color = vec3(0.05, 0.08, 0.3);
uniform vec3 cor_horizonte : source_color = vec3(0.15, 0.2, 0.65);
uniform vec3 cor_chao : source_color = vec3(0.05, 0.15, 0.3);
uniform vec3 cor_sol : source_color = vec3(1.0, 0.7, 0.4);
uniform vec3 dir_sol = vec3(0.0, 0.2, -1.0);
uniform vec3 dir_lua = vec3(-0.35, 0.3, 1.0);
uniform float estrelas : hint_range(0.0, 1.0) = 1.0;
uniform float brilho_lua : hint_range(0.0, 1.0) = 1.0;
uniform float tamanho_lua = 1.0;           // 1 = grande; 0.5 = metade
uniform float via_lactea = 1.0;            // força da faixa da Via Láctea
uniform float estrelas_cadentes = 1.0;     // 0 desliga; 2 = o dobro de chance
uniform float intervalo_cadentes = 6.0;    // segundos entre "tentativas" de estrela cadente
uniform float intervalo_cometa = 50.0;     // segundos entre "tentativas" de cometa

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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * ruido2(p);
		p = p * 2.02 + vec2(3.1, 1.7);
		a *= 0.5;
	}
	return v;
}

vec3 camada_estrelas(vec3 d, float escala, float limiar, float tamanho) {
	vec3 p = d * escala;
	vec3 c = floor(p);
	vec3 f = fract(p) - 0.5;
	float r = hash3(c);
	if (r < limiar) {
		return vec3(0.0);
	}
	vec3 desloc = vec3(hash3(c + 1.3), hash3(c + 2.7), hash3(c + 4.1)) - 0.5;
	float dist = length(f - desloc * 0.6);
	float pisca = 0.65 + 0.35 * sin(TIME * (1.5 + r * 3.0) + r * 90.0);
	vec3 tom = mix(vec3(1.0, 0.9, 0.75), vec3(0.8, 0.88, 1.0), hash3(c + 7.7));
	return tom * smoothstep(tamanho, 0.0, dist) * pisca;
}

// O céu "achatado" num disco: o zênite fica no centro e o horizonte na borda.
// É nele que as estrelas cadentes e o cometa riscam linhas retas.
vec2 achatar(vec3 d) {
	return d.xz / (d.y + 1.0);
}

// Distância de p até o segmento a-b (e t = onde, de 0 em a até 1 em b).
float dist_segmento(vec2 p, vec2 a, vec2 b, out float t) {
	vec2 ab = b - a;
	t = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
	return length(p - a - ab * t);
}

// Um risco de luz que nasce, corre e some. Cada "janela" de tempo sorteia se
// aparece, de onde sai e para onde vai.
vec3 risco(vec2 p, float periodo, float semente, float chance, float duracao,
		float velocidade, float comprimento, float largura, vec3 cor, float brilho_cauda) {
	float janela = floor(TIME / periodo + semente);
	float tempo = (fract(TIME / periodo + semente)) * periodo;
	if (hash2(vec2(janela, semente * 17.0)) > chance || tempo > duracao) {
		return vec3(0.0);
	}
	float ang = hash2(vec2(janela, 3.1 + semente)) * 6.2832;
	float raio = mix(0.18, 0.62, hash2(vec2(janela, 7.7 + semente)));
	vec2 inicio = vec2(cos(ang), sin(ang)) * raio;
	float rumo = hash2(vec2(janela, 11.3 + semente)) * 6.2832;
	vec2 v = vec2(cos(rumo), sin(rumo));
	float vida = tempo / duracao;
	vec2 cabeca = inicio + v * velocidade * tempo;
	vec2 cauda = cabeca - v * comprimento * min(vida * 3.0, 1.0);
	float t;
	float dist = dist_segmento(p, cauda, cabeca, t);
	float larg = largura * mix(1.0 + brilho_cauda * 3.0, 1.0, t);   // a cauda do cometa abre
	float linha = smoothstep(larg, 0.0, dist) * pow(t, 1.5);
	float brilho_cabeca = smoothstep(largura * 2.5, 0.0, length(p - cabeca));
	float aparece = smoothstep(0.0, 0.12, vida) * smoothstep(1.0, 0.7, vida);
	float halo = brilho_cauda * smoothstep(larg * 4.0, 0.0, dist) * t * 0.35;
	return cor * (linha + brilho_cabeca * 1.5 + halo) * aparece;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	float t = smoothstep(-0.02, 0.55, h);
	vec3 col = mix(cor_horizonte, cor_topo, pow(t, 0.6));

	vec3 s = normalize(dir_sol);
	float ds = max(dot(d, s), 0.0);
	float sol_baixo = 1.0 - smoothstep(0.0, 0.45, s.y);
	col += cor_sol * pow(ds, 4.0) * (0.2 + 0.55 * sol_baixo) * (1.0 - t * 0.4);
	col += cor_sol * pow(ds, 40.0) * 0.8;
	col = mix(col, vec3(1.0, 0.95, 0.82) * 3.0, smoothstep(0.9993, 0.99965, ds) * step(-0.02, s.y));

	vec3 l = normalize(dir_lua);
	float dl = max(dot(d, l), 0.0);
	// halo largo e suave + halo apertado: a lua "acende" o céu em volta
	col += vec3(0.45, 0.55, 1.0) * pow(dl, 14.0) * 0.32 * brilho_lua;
	col += vec3(0.75, 0.8, 1.0) * pow(dl, 160.0) * 0.55 * brilho_lua;
	float raio_lua = 0.075 * tamanho_lua;                       // em radianos
	float ang_lua = acos(clamp(dl, -1.0, 1.0));
	float disco_lua = smoothstep(raio_lua, raio_lua * 0.93, ang_lua);
	// manchas (os "mares" da lua), presas ao disco
	vec3 eixo_x = normalize(cross(l, vec3(0.0, 1.0, 0.0)));
	vec3 eixo_y = cross(eixo_x, l);
	vec2 uv_lua = vec2(dot(d, eixo_x), dot(d, eixo_y)) / raio_lua;
	float mares = smoothstep(0.45, 0.75, fbm(uv_lua * 2.2 + 4.0)) * 0.28;
	float borda_lua = smoothstep(0.55, 1.0, length(uv_lua)) * 0.12;
	col = mix(col, vec3(1.0, 0.97, 0.88) * (1.7 - mares - borda_lua), disco_lua * brilho_lua);

	if (estrelas > 0.001) {
		float visivel = smoothstep(0.0, 0.2, h) * estrelas * (1.0 - disco_lua);
		// A Via Láctea: uma faixa de poeira de estrelas cruzando o céu.
		vec3 eixo_via = normalize(vec3(0.62, 0.32, -0.72));
		float na_faixa = exp(-pow(dot(d, eixo_via) / 0.2, 2.0));
		vec2 pv = achatar(d) * 5.0;
		float nuvem_via = fbm(pv + 2.0) * 0.8 + fbm(pv * 2.7) * 0.4;
		float fenda = smoothstep(0.55, 0.75, fbm(pv * 1.6 + 9.0)) * exp(-pow(dot(d, eixo_via) / 0.05, 2.0));
		// granulado fino: de perto parece poeira de estrelas, não nuvem
		float grao = ruido2(pv * 18.0) * 0.6 + ruido2(pv * 41.0) * 0.4;
		float poeira = na_faixa * smoothstep(0.4, 1.0, nuvem_via) * (1.0 - fenda * 0.85) * (0.35 + 0.9 * grao * grao);
		vec3 cor_via = mix(vec3(0.3, 0.22, 0.6), vec3(0.7, 0.62, 0.95), smoothstep(0.65, 1.1, nuvem_via));
		col += cor_via * poeira * 0.2 * via_lactea * visivel;
		col += vec3(0.35, 0.3, 0.7) * na_faixa * 0.06 * via_lactea * visivel;   // brilho difuso da faixa
		// Três camadas de estrelas; dentro da faixa aparecem muito mais.
		vec3 e = camada_estrelas(d, 240.0, 0.9 - na_faixa * 0.12 * via_lactea, 0.16) * 1.1;
		e += camada_estrelas(d, 120.0, 0.95 - na_faixa * 0.05 * via_lactea, 0.15) * 1.6;
		e += camada_estrelas(d, 55.0, 0.975, 0.13) * 2.6;
		e += camada_estrelas(d, 22.0, 0.988, 0.1) * 4.0;      // as poucas bem grandes
		col += e * visivel;
		// Estrelas cadentes (rápidas) e um cometa (lento, com cauda longa).
		if (h > 0.0) {
			vec2 p = achatar(d);
			vec3 riscos = risco(p, intervalo_cadentes, 0.0, 0.6 * estrelas_cadentes, 0.9, 0.55, 0.16, 0.0022, vec3(1.0, 0.95, 0.85), 0.0);
			riscos += risco(p, intervalo_cadentes * 1.7, 0.37, 0.45 * estrelas_cadentes, 0.7, 0.7, 0.12, 0.0018, vec3(0.85, 0.92, 1.0), 0.0);
			riscos += risco(p, intervalo_cometa, 0.27, 0.75, intervalo_cometa * 0.45, 0.006, 0.26, 0.004, vec3(0.75, 0.9, 1.0), 1.0);
			col += riscos * 2.2 * estrelas * smoothstep(0.02, 0.15, h);
		}
	}

	// Abaixo do horizonte: a cor do mar distante, sumindo na névoa.
	col = mix(col, cor_chao, smoothstep(0.0, -0.08, h));
	COLOR = col;
}
