extends Control
## Marcadores discretos sobre os objetos com que a Clara pode interagir: um losango fino que
## respira devagar. O mais perto (o que o E vai usar) fica maior, com o nome embaixo.

const INK := Color(0.93, 0.89, 0.86)
const OURO := Color(0.85, 0.7, 0.45)

var _marcas: Array = []   # [{p: Vector2, ativo: bool, txt: String}]
var _t := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func mostrar(marcas: Array) -> void:
	_marcas = marcas
	queue_redraw()


func _process(dt: float) -> void:
	_t += dt
	if not _marcas.is_empty():
		queue_redraw()


func _draw() -> void:
	var fonte := ThemeDB.fallback_font
	for m in _marcas:
		var p: Vector2 = m.p
		var resp := 0.5 + 0.5 * sin(_t * 2.2 + p.x * 0.01)
		if m.ativo:
			var r := 11.0 + 2.0 * resp
			_losango(p, r, Color(OURO, 0.9), 1.6)
			_losango(p, r + 6.0, Color(OURO, 0.25 + 0.2 * resp), 1.0)
			draw_circle(p, 2.0, Color(OURO, 0.9))
			var txt: String = m.txt
			var w := fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			draw_string(fonte, p + Vector2(-w / 2.0 + 1, 41), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0, 0, 0, 0.8))
			draw_string(fonte, p + Vector2(-w / 2.0, 40), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
			draw_string(fonte, p + Vector2(-5, -22), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(OURO, 0.8))
		else:
			_losango(p, 5.0, Color(INK, 0.15 + 0.2 * resp), 1.0)


func _losango(c: Vector2, r: float, cor: Color, w: float) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0), c + Vector2(0, -r)])
	draw_polyline(pts, cor, w, true)
