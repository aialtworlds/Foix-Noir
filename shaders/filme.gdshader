shader_type canvas_item;
// Filtro de cinema: granulado de filme, bordas escurecidas (vinheta),
// leve separação de cor nas bordas da lente e pretos um pouco "lavados".
// Barato: 3 leituras da tela por pixel, roda no GL Compatibility.

uniform sampler2D tela : hint_screen_texture, filter_linear;
uniform float granulado : hint_range(0.0, 0.3) = 0.12;
uniform float vinheta : hint_range(0.0, 1.5) = 0.9;
uniform float aberracao : hint_range(0.0, 0.01) = 0.0018;
uniform vec3 tom_sombra : source_color = vec3(0.025, 0.03, 0.055);

float ruido(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	float d = length(c * vec2(1.0, 0.75));

	// lente: vermelho e azul escorregam um pouco para fora, só nas bordas
	vec2 desvio = c * aberracao * d * 4.0;
	vec3 cor;
	cor.r = texture(tela, uv + desvio).r;
	cor.g = texture(tela, uv).g;
	cor.b = texture(tela, uv - desvio).b;

	// pretos de filme: nunca chegam ao preto puro, puxados para o tom das sombras
	cor = mix(tom_sombra, vec3(1.0), cor);

	// vinheta
	cor *= 1.0 - smoothstep(0.22, 0.8, d) * vinheta;

	// granulado: muda a cada quadro (24 por segundo) e aparece mais nas sombras
	float t = floor(TIME * 24.0);
	float g = ruido(floor(FRAGCOORD.xy * 0.75) + t * 17.0) - 0.5;
	float lum = dot(cor, vec3(0.299, 0.587, 0.114));
	cor += g * granulado * (1.0 - lum * 0.6);

	COLOR = vec4(cor, 1.0);
}
