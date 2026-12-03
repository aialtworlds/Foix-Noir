extends Control
## Escolha por GESTO, no espírito dos jogos de cinema interativo: cada opção é uma seta curva
## saindo do centro numa direção. O ponteiro some; mover o mouse desenha um rastro a partir do
## centro, a seta daquela direção vai se preenchendo, e ao completar o movimento a ação acontece.
## Também valem: um toque em WASD/setas (gesto curto na direção) e os números 1-9.
## Com tempo: um anel fino se fecha no centro; se acabar, a escolha é "nenhuma" (-1).

signal escolhido(i: int)

const INK := Color(0.93, 0.89, 0.86)
const DIM := Color(0.62, 0.57, 0.58)
const ACCENT := Color(0.80, 0.16, 0.24)
const OURO := Color(0.85, 0.7, 0.45)
const RAIO := 128.0       # onde terminam as setas
const LIMIAR := 120.0     # quanto o mouse precisa andar para completar o gesto
const SENS := 0.9         # sensibilidade do mouse no gesto

var _opcoes: Array = []
var _ang: Array = []
var _curva: Array = []    # para que lado cada seta se curva (+1 / -1)
var _labels: Array = []
var _titulo: Label
var _dica: Label
var _foco := -1
var _tempo := 0.0
var _tempo_max := 0.0
var _t := 0.0
var _ativo := false
var _rastro := Vector2.ZERO          # deslocamento acumulado do gesto
var _pontos: Array = []              # rastro desenhado (últimas posições)
var _parado := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_titulo = _novo_label(26, OURO)
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_titulo)
	_dica = _novo_label(14, DIM)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_dica)
	visible = false


func abrir(titulo: String, opcoes: Array, tempo := 0.0, dica := "") -> void:
	for l in _labels:
		l.queue_free()
	_labels.clear()
	_opcoes = opcoes.duplicate()
	_ang.clear()
	_curva.clear()
	var n := _opcoes.size()
	for i in n:
		# começa em cima e segue no sentido do relógio; as curvas alternam de lado
		_ang.append(-PI / 2.0 + TAU * i / n)
		_curva.append(1.0 if i % 2 == 0 else -1.0)
		var l := _novo_label(18, INK)
		l.text = _opcoes[i]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(l)
		_labels.append(l)
	_titulo.text = titulo
	_dica.text = dica
	_tempo = tempo
	_tempo_max = tempo
	_foco = -1
	_rastro = Vector2.ZERO
	_pontos.clear()
	_ativo = true
	position = Vector2.ZERO
	size = _tela()
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED   # o ponteiro some: o mouse vira o gesto
	await get_tree().process_frame
	_posicionar()


func _posicionar() -> void:
	var c := _tela() / 2.0
	_titulo.size = Vector2(_tela().x * 0.7, 40)
	_titulo.position = Vector2(c.x - _titulo.size.x / 2.0, c.y - RAIO - 160)
	_dica.size = Vector2(_tela().x * 0.8, 24)
	_dica.position = Vector2(c.x - _dica.size.x / 2.0, c.y + RAIO + 140)
	for i in _labels.size():
		var l: Label = _labels[i]
		var d := Vector2.from_angle(_ang[i])
		var p := c + d * (RAIO + 30)
		l.size = Vector2(240, 0)
		var h := l.get_minimum_size().y
		if d.x > 0.35:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.position = Vector2(p.x, p.y - h / 2.0)
		elif d.x < -0.35:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			l.position = Vector2(p.x - 240, p.y - h / 2.0)
		else:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.position = Vector2(p.x - 120, p.y - (h if d.y < 0 else 0.0))


func _process(dt: float) -> void:
	if not _ativo:
		return
	_t += dt
	if _tempo_max > 0.0:
		_tempo -= dt
		if _tempo <= 0.0:
			_escolher(-1)
			return
	# mouse parado: o rastro volta devagar para o centro (tremidas não somam)
	_parado += dt
	if _parado > 0.35:
		_rastro = _rastro.move_toward(Vector2.ZERO, dt * 260.0)
	_foco = _mais_perto(_rastro.angle()) if _rastro.length() > 24.0 else -1
	for i in _labels.size():
		_labels[i].add_theme_color_override("font_color", Color.WHITE if i == _foco else INK)
		_labels[i].modulate.a = 1.0 if (i == _foco or _foco < 0) else 0.45
	queue_redraw()


func _input(e: InputEvent) -> void:
	if not _ativo:
		return
	if e is InputEventMouseMotion:
		_rastro += e.relative * SENS
		if _rastro.length() > LIMIAR * 1.15:
			_rastro = _rastro.limit_length(LIMIAR * 1.15)
		_parado = 0.0
		_pontos.append(_rastro)
		if _pontos.size() > 24:
			_pontos.pop_front()
		if _rastro.length() >= LIMIAR:
			_escolher(_mais_perto(_rastro.angle()))
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo:
		var dir := Vector2.ZERO
		match e.keycode:
			KEY_W, KEY_UP:
				dir = Vector2.UP
			KEY_S, KEY_DOWN:
				dir = Vector2.DOWN
			KEY_A, KEY_LEFT:
				dir = Vector2.LEFT
			KEY_D, KEY_RIGHT:
				dir = Vector2.RIGHT
		if dir != Vector2.ZERO:
			_escolher(_mais_perto(dir.angle()))
			get_viewport().set_input_as_handled()
			return
		var n: int = e.keycode - KEY_1
		if n >= 0 and n < _opcoes.size():
			_escolher(n)
			get_viewport().set_input_as_handled()


func _tela() -> Vector2:
	# o tamanho da tela (o próprio Control pode ainda não ter sido medido quando abre)
	return get_viewport_rect().size


func _mais_perto(a: float) -> int:
	var melhor := 0
	var dmin := 99.0
	for i in _ang.size():
		var d: float = absf(angle_difference(a, _ang[i]))
		if d < dmin:
			dmin = d
			melhor = i
	return melhor


func _escolher(i: int) -> void:
	if not _ativo:
		return
	_ativo = false
	visible = false
	escolhido.emit(i)


## Pontos da seta curva da opção i (curva de Bézier do centro até a ponta).
func _seta(c: Vector2, i: int) -> PackedVector2Array:
	var d := Vector2.from_angle(_ang[i])
	var a := c + d * 46.0
	var b := c + d * RAIO
	var curva: float = _curva[i]
	var ctrl: Vector2 = (a + b) / 2.0 + d.orthogonal() * 34.0 * curva
	var pts := PackedVector2Array()
	for k in 21:
		var t := k / 20.0
		pts.append(a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t))
	return pts


func _draw() -> void:
	var c := _tela() / 2.0
	var n := _ang.size()
	if n == 0:
		return
	var pulso := 0.5 + 0.5 * sin(_t * 3.0)
	draw_circle(c, 3.0, Color(INK, 0.5))
	for i in n:
		var pts := _seta(c, i)
		var f := i == _foco
		# fantasma da seta inteira
		draw_polyline(pts, Color(INK, 0.16 + 0.08 * pulso), 6.0, true)
		# preenchimento conforme o gesto avança naquela direção
		var prog := 0.0
		if f:
			prog = clampf(_rastro.length() / LIMIAR, 0.0, 1.0)
		var m := int(round(prog * (pts.size() - 1)))
		if m >= 1:
			draw_polyline(pts.slice(0, m + 1), ACCENT, 6.0, true)
		# ponta da seta
		var fim: Vector2 = pts[pts.size() - 1]
		var dir: Vector2 = (fim - pts[pts.size() - 3]).normalized()
		var lado := dir.orthogonal() * 9.0
		var cor_p := ACCENT if f else Color(INK, 0.35)
		draw_colored_polygon(PackedVector2Array([fim + dir * 12.0, fim + lado, fim - lado]), cor_p)
	# o rastro do mouse, saindo do centro
	for k in _pontos.size():
		var p: Vector2 = _pontos[k]
		draw_circle(c + p, 1.5 + 2.5 * k / 24.0, Color(OURO, 0.15 + 0.6 * k / 24.0))
	draw_circle(c + _rastro, 5.0, Color(OURO, 0.9))
	if _tempo_max > 0.0:
		var frac := clampf(_tempo / _tempo_max, 0.0, 1.0)
		var cor_t := Color.from_hsv(lerpf(0.6, 1.0, 1.0 - frac), 0.8, 0.9, 0.6 + 0.4 * pulso * (1.0 - frac))
		draw_arc(c, 30, -PI / 2.0, -PI / 2.0 + TAU * frac, 64, cor_t, 3.0, true)


func _novo_label(sz: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
