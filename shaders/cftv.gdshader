shader_type canvas_item;
// Imagem de câmera de segurança antiga: preto e branco esverdeado, chiado, linhas de TV,
// cantos escuros e um tremor leve de vez em quando.

uniform float chiado = 0.18;
uniform float linhas = 0.12;

float ruido(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float t = floor(TIME * 15.0);
	// tremor horizontal raro, numa faixa
	float faixa = step(0.985, ruido(vec2(t, 1.0))) * step(abs(uv.y - ruido(vec2(t, 2.0))), 0.04);
	uv.x += faixa * 0.03;
	vec3 c = texture(TEXTURE, uv).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	l = pow(l, 0.8) * 1.25;
	l += (ruido(uv * vec2(320.0, 180.0) + t) - 0.5) * chiado;
	l *= 1.0 - linhas * step(0.5, fract(uv.y * 90.0));
	float v = distance(uv, vec2(0.5));
	l *= 1.0 - smoothstep(0.35, 0.8, v);
	COLOR = vec4(vec3(l * 0.85, l, l * 0.88), 1.0);
}
