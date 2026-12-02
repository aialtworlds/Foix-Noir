extends CanvasLayer
## Interface: cronômetro, indicadores, monólogos, escolhas (com tempo), QTE e tela final.

const INK := Color(0.93, 0.89, 0.86)
const DIM := Color(0.62, 0.57, 0.58)
const ACCENT := Color(0.80, 0.16, 0.24)

var fade: ColorRect
var timer_lbl: Label
var prompt_lbl: Label
var hint_lbl: Label
var busy_lbl: Label
var mono_panel: PanelContainer
var mono_txt: RichTextLabel
var choice_panel: PanelContainer
var choice_title: Label
var choice_bar: ProgressBar
var choice_list: VBoxContainer
var qte_panel: PanelContainer
var qte_title: Label
var qte_keys: HBoxContainer
var qte_bar: ProgressBar
var end_panel: PanelContainer
var end_txt: RichTextLabel
var stat_box: VBoxContainer
var stat_bars := {}
var stat_labels := {}
var again_btn: Button

var _queue: Array = []
var _mono_cb := Callable()
var _typing := false
var _tw: Tween
var _choice_cb := Callable()
var _choice_n := 0
var _ct := 0.0
var _ct_max := 0.0
var _q := {}


func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	stat_box = VBoxContainer.new()
	_anchor(stat_box, 0, 0, 0, 0, 18, 16, 300, 110)
	root.add_child(stat_box)

	timer_lbl = _label(40, INK)
	timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(timer_lbl, 0.5, 0, 0.5, 0, -140, 10, 140, 64)
	timer_lbl.visible = false
	root.add_child(timer_lbl)

	prompt_lbl = _label(22, INK)
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(prompt_lbl, 0.5, 1, 0.5, 1, -320, -210, 320, -175)
	root.add_child(prompt_lbl)

	hint_lbl = _label(15, DIM)
	_anchor(hint_lbl, 0, 1, 1, 1, 18, -32, -18, -8)
	root.add_child(hint_lbl)

	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)

	busy_lbl = _label(26, INK)
	busy_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(busy_lbl, 0.5, 0.5, 0.5, 0.5, -320, -24, 320, 24)
	busy_lbl.visible = false
	root.add_child(busy_lbl)

	mono_panel = _panel()
	_anchor(mono_panel, 0.12, 1, 0.88, 1, 0, -175, 0, -40)
	mono_txt = RichTextLabel.new()
	mono_txt.bbcode_enabled = true
	mono_txt.scroll_active = false
	mono_txt.add_theme_font_size_override("normal_font_size", 23)
	mono_txt.add_theme_font_size_override("italics_font_size", 23)
	mono_txt.add_theme_color_override("default_color", INK)
	mono_panel.add_child(mono_txt)
	mono_panel.visible = false
	root.add_child(mono_panel)

	choice_panel = _panel()
	_anchor(choice_panel, 0.56, 0.2, 0.95, 0.2, 0, 0, 0, 0)
	choice_panel.grow_vertical = Control.GROW_DIRECTION_END
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	choice_panel.add_child(cv)
	choice_title = _label(24, Color(0.85, 0.7, 0.45))
	choice_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(choice_title)
	choice_bar = _bar(ACCENT)
	cv.add_child(choice_bar)
	choice_list = VBoxContainer.new()
	choice_list.add_theme_constant_override("separation", 6)
	cv.add_child(choice_list)
	choice_panel.visible = false
	root.add_child(choice_panel)

	qte_panel = _panel()
	_anchor(qte_panel, 0.5, 0.5, 0.5, 0.5, -280, -110, 280, 110)
	var qv := VBoxContainer.new()
	qv.alignment = BoxContainer.ALIGNMENT_CENTER
	qv.add_theme_constant_override("separation", 14)
	qte_panel.add_child(qv)
	qte_title = _label(30, ACCENT)
	qte_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qv.add_child(qte_title)
	qte_keys = HBoxContainer.new()
	qte_keys.alignment = BoxContainer.ALIGNMENT_CENTER
	qte_keys.add_theme_constant_override("separation", 12)
	qv.add_child(qte_keys)
	qte_bar = _bar(ACCENT)
	qv.add_child(qte_bar)
	qte_panel.visible = false
	root.add_child(qte_panel)

	end_panel = _panel()
	_anchor(end_panel, 0.15, 0.07, 0.85, 0.93, 0, 0, 0, 0)
	var ev := VBoxContainer.new()
	end_panel.add_child(ev)
	end_txt = RichTextLabel.new()
	end_txt.bbcode_enabled = true
	end_txt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	end_txt.add_theme_font_size_override("normal_font_size", 19)
	end_txt.add_theme_font_size_override("bold_font_size", 21)
	end_txt.add_theme_font_size_override("italics_font_size", 19)
	end_txt.add_theme_color_override("default_color", INK)
	ev.add_child(end_txt)
	var again := _button(tr("AGAIN"))
	again_btn = again
	again.pressed.connect(func() -> void: get_tree().reload_current_scene())
	ev.add_child(again)
	end_panel.visible = false
	root.add_child(end_panel)


func _process(dt: float) -> void:
	if choice_panel.visible and _ct_max > 0.0:
		_ct -= dt
		choice_bar.value = _ct / _ct_max * 100.0
		if _ct <= 0.0:
			_ct_max = 0.0
			_pick(-1)
	if not _q.is_empty():
		_q["t"] -= dt
		qte_bar.value = maxf(0.0, _q["t"] / _q["step"] * 100.0)
		if _q["t"] <= 0.0:
			_qend(false)


func _input(e: InputEvent) -> void:
	var key: bool = e is InputEventKey and e.pressed and not e.echo
	if not _q.is_empty():
		if key:
			var k := _qmap(e.keycode)
			if k != "":
				_qkey(k)
			get_viewport().set_input_as_handled()
		return
	if choice_panel.visible and key:
		var n: int = e.keycode - KEY_1
		if n >= 0 and n < _choice_n:
			_pick(n)
			get_viewport().set_input_as_handled()
		return
	if mono_panel.visible:
		var click: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
		if click or (key and e.keycode in [KEY_E, KEY_SPACE, KEY_ENTER]):
			advance()
			get_viewport().set_input_as_handled()


# ---------- API ----------

func is_busy() -> bool:
	return mono_panel.visible or choice_panel.visible or qte_panel.visible or end_panel.visible or busy_lbl.visible


func say(lines: Array, cb: Callable = Callable()) -> void:
	_queue = lines.duplicate()
	_mono_cb = cb
	mono_panel.visible = true
	_next()


func advance() -> void:
	if _typing:
		_tw.kill()
		mono_txt.visible_ratio = 1.0
		_typing = false
	else:
		_next()


func choose(title: String, opts: Array, cb: Callable, timeout := 0.0) -> void:
	for c in choice_list.get_children():
		choice_list.remove_child(c)
		c.queue_free()
	choice_title.text = title
	for i in opts.size():
		var b := _button("%d.  %s" % [i + 1, opts[i]])
		b.pressed.connect(_pick.bind(i))
		choice_list.add_child(b)
	_choice_n = opts.size()
	_choice_cb = cb
	_ct = timeout
	_ct_max = timeout
	choice_bar.visible = timeout > 0.0
	choice_bar.value = 100
	choice_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# sem foco automático: evita escolher sem querer ao apertar Espaço para pular o texto


func busy(text: String, dur: float, cb: Callable) -> void:
	busy_lbl.text = text
	busy_lbl.visible = true
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.6, dur * 0.35)
	tw.tween_interval(dur * 0.3)
	tw.tween_property(fade, "color:a", 0.0, dur * 0.35)
	tw.tween_callback(func() -> void:
		busy_lbl.visible = false
		cb.call()
	)


func qte(title: String, n: int, step: float, cb: Callable) -> void:
	var keys := []
	for i in n:
		keys.append(["W", "A", "S", "D"][randi() % 4])
	_q = {"seq": keys, "i": 0, "t": step, "step": step, "cb": cb}
	qte_title.text = title
	qte_panel.visible = true
	_qdraw()


func show_end(bb: String) -> void:
	end_txt.text = bb
	again_btn.text = tr("AGAIN")
	end_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func set_timer(t: float, on: bool) -> void:
	timer_lbl.visible = on
	var s := maxi(0, ceili(t))
	timer_lbl.text = "%d:%02d" % [s / 60, s % 60]
	timer_lbl.add_theme_color_override("font_color", ACCENT if t < 60.0 else INK)


func set_stat(stat_name: String, v: float, maxv: float, col: Color) -> void:
	if not stat_bars.has(stat_name):
		var row := HBoxContainer.new()
		var l := _label(16, INK)
		stat_labels[stat_name] = l
		l.custom_minimum_size.x = 110
		row.add_child(l)
		var b := _bar(col)
		b.custom_minimum_size = Vector2(160, 10)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		stat_box.add_child(row)
		stat_bars[stat_name] = b
	stat_labels[stat_name].text = tr(stat_name)
	stat_bars[stat_name].value = v / maxv * 100.0


func prompt(text: String) -> void:
	prompt_lbl.text = text


func hint(text: String) -> void:
	hint_lbl.text = text


# ---------- interno ----------

func _next() -> void:
	if _queue.is_empty():
		mono_panel.visible = false
		var cb := _mono_cb
		_mono_cb = Callable()
		if cb.is_valid():
			cb.call()
		return
	var line: String = _queue.pop_front()
	mono_txt.text = "[i]" + line + "[/i]"
	mono_txt.visible_ratio = 0.0
	_typing = true
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(mono_txt, "visible_ratio", 1.0, maxf(0.4, line.length() * 0.022))
	_tw.tween_callback(func() -> void: _typing = false)


func _pick(i: int) -> void:
	if not choice_panel.visible:
		return
	choice_panel.visible = false
	_ct_max = 0.0
	var cb := _choice_cb
	_choice_cb = Callable()
	cb.call(i)


func _qmap(code: int) -> String:
	match code:
		KEY_W, KEY_UP:
			return "W"
		KEY_A, KEY_LEFT:
			return "A"
		KEY_S, KEY_DOWN:
			return "S"
		KEY_D, KEY_RIGHT:
			return "D"
	return ""


func _qkey(k: String) -> void:
	if k == _q["seq"][_q["i"]]:
		_q["i"] += 1
		_q["t"] = _q["step"]
		if _q["i"] >= _q["seq"].size():
			_qend(true)
		else:
			_qdraw()
	else:
		_qend(false)


func _qend(ok: bool) -> void:
	qte_panel.visible = false
	var cb: Callable = _q["cb"]
	_q = {}
	cb.call(ok)


func _qdraw() -> void:
	for c in qte_keys.get_children():
		qte_keys.remove_child(c)
		c.queue_free()
	for i in _q["seq"].size():
		var l := _label(34, DIM)
		l.text = _q["seq"][i]
		l.custom_minimum_size = Vector2(48, 48)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if i < _q["i"]:
			l.add_theme_color_override("font_color", Color(0.45, 0.8, 0.55))
		elif i == _q["i"]:
			l.add_theme_color_override("font_color", Color.WHITE)
			l.add_theme_font_size_override("font_size", 44)
		qte_keys.add_child(l)


func _anchor(c: Control, l: float, t: float, r: float, b: float, ol: float, ot: float, orr: float, ob: float) -> void:
	c.anchor_left = l
	c.anchor_top = t
	c.anchor_right = r
	c.anchor_bottom = b
	c.offset_left = ol
	c.offset_top = ot
	c.offset_right = orr
	c.offset_bottom = ob


func _label(sz: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.03, 0.05, 0.88)
	sb.border_color = Color(0.35, 0.18, 0.22)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(18)
	p.add_theme_stylebox_override("panel", sb)
	return p


func _bar(col: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size.y = 8
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.15, 0.1, 0.12)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	fg.set_corner_radius_all(4)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	for st in ["normal", "hover", "focus", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.12, 0.07, 0.09) if st == "normal" else Color(0.25, 0.09, 0.13)
		sb.border_color = ACCENT if st != "normal" else Color(0.3, 0.17, 0.2)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(10)
		b.add_theme_stylebox_override(st, sb)
	return b
