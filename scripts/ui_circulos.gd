extends Control
## Sequência de ação com dois círculos (como os dois "botões direcionais" dos jogos de cinema
## interativo): o círculo da esquerda é o WASD, o da direita são as setas. Um pedaço acende
## e é preciso apertar a direção certa, do lado certo, antes do anel de tempo fechar.

const INK := Color(0.93, 0.89, 0.86)
const ACCENT := Color(0.80, 0.16, 0.24)
const VERDE := Color(0.45, 0.8, 0.55)
const R := 62.0

var seq: Array = []      # [[lado 0/1, direção 0..3]]  direção: 0 cima, 1 direita, 2 baixo, 3 esquerda
var i := 0
var frac := 1.0          # tempo restante do passo atual (1 -> 0)
var _flash := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(420, 170)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func acertou() -> void:
	_flash = 1.0


func _process(dt: float) -> void:
	_flash = maxf(0.0, _flash - dt * 4.0)
	queue_redraw()


func _draw() -> void:
	var centros := [Vector2(size.x * 0.27, size.y / 2.0), Vector2(size.x * 0.73, size.y / 2.0)]
	var alvo: Array = seq[i] if i < seq.size() else [-1, -1]
	var fonte := ThemeDB.fallback_font
	for lado in 2:
		var c: Vector2 = centros[lado]
		draw_arc(c, R, 0, TAU, 64, Color(INK, 0.15), 1.0, true)
		for d in 4:
			var a := -PI / 2.0 + d * PI / 2.0
			var on: bool = alvo[0] == lado and alvo[1] == d
			var cor := ACCENT if on else Color(INK, 0.22)
			draw_arc(c, R - 10, a - 0.55, a + 0.55, 16, cor, 9.0 if on else 4.0, true)
		if alvo[0] == lado:
			draw_arc(c, R + 10, -PI / 2.0, -PI / 2.0 + TAU * frac, 64, Color(ACCENT, 0.7), 2.0, true)
		var nome := "WASD" if lado == 0 else "← ↑ → ↓"
		var w := fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(fonte, c + Vector2(-w / 2.0, 5), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(INK, 0.4))
	# progresso: um ponto por passo
	var n := seq.size()
	for k in n:
		var p := Vector2(size.x / 2.0 + (k - (n - 1) / 2.0) * 16.0, size.y - 8)
		draw_circle(p, 4.0, VERDE if k < i else Color(INK, 0.25))
	if _flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(VERDE, 0.08 * _flash))
