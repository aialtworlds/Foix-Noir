extends CanvasLayer
## Interface: cronômetro, indicadores, monólogos, escolhas (com tempo), QTE e tela final.

const INK := Color(0.93, 0.89, 0.86)
const DIM := Color(0.62, 0.57, 0.58)
const ACCENT := Color(0.80, 0.16, 0.24)

var fade: ColorRect
var timer_lbl: Label
const TEMPO_LARG := 420.0
var tempo_fundo: ColorRect
var tempo_barra: ColorRect      # barra de tempo: encolhe para o centro, do azul (seguro) ao vermelho (risco)
var _tempo_vis := 1.0           # fração mostrada (persegue a real devagar: dá para "ver" o tempo gasto)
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
var inv_lbl: Label              # inventário discreto ("Levando: bolsa · taça")
var stat_bars := {}
var stat_labels := {}
var again_btn: Button
var leque        # escolha em leque/gestos (ui_leque.gd)
var marcas       # marcadores sobre os objetos (ui_marcas.gd)
var circulos     # sequência de ação com dois círculos (ui_circulos.gd)
var pip_box: PanelContainer   # janela da câmera de segurança no canto
var pip_img: TextureRect
var pip_lbl: Label
var _leque_cb := Callable()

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

	marcas = preload("res://scripts/ui_marcas.gd").new()
	root.add_child(marcas)

	stat_box = VBoxContainer.new()
	_anchor(stat_box, 0, 0, 0, 0, 18, 16, 300, 110)
	root.add_child(stat_box)

	# o que a Clara carrega: uma linha discreta sob os medidores (some quando ela não leva nada)
	inv_lbl = _label(14, DIM)
	inv_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_anchor(inv_lbl, 0, 0, 0, 0, 18, 104, 420, 150)
	inv_lbl.visible = false
	root.add_child(inv_lbl)

	timer_lbl = _label(40, INK)   # (não aparece mais: o tempo é a barra abaixo)
	timer_lbl.visible = false
	tempo_fundo = ColorRect.new()
	tempo_fundo.color = Color(1, 1, 1, 0.06)
	_anchor(tempo_fundo, 0.5, 0, 0.5, 0, -TEMPO_LARG / 2.0, 22, TEMPO_LARG / 2.0, 26)
	tempo_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tempo_fundo.visible = false
	root.add_child(tempo_fundo)
	tempo_barra = ColorRect.new()
	_anchor(tempo_barra, 0.5, 0, 0.5, 0, -TEMPO_LARG / 2.0, 22, TEMPO_LARG / 2.0, 26)
	tempo_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tempo_barra.visible = false
	root.add_child(tempo_barra)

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
	_anchor(qte_panel, 0.5, 0.5, 0.5, 0.5, -260, -130, 260, 130)
	var qv := VBoxContainer.new()
	qv.alignment = BoxContainer.ALIGNMENT_CENTER
	qv.add_theme_constant_override("separation", 14)
	qte_panel.add_child(qv)
	qte_title = _label(30, ACCENT)
	qte_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qv.add_child(qte_title)
	qte_keys = HBoxContainer.new()   # (não usado; ficou para compatibilidade)
	circulos = preload("res://scripts/ui_circulos.gd").new()
	qv.add_child(circulos)
	qte_bar = _bar(ACCENT)          # o tempo agora é o anel em volta do círculo ativo
	qte_panel.visible = false
	root.add_child(qte_panel)

	# janela da câmera de segurança (canto superior direito), aparece com as sirenes
	pip_box = _panel()
	_anchor(pip_box, 1, 0, 1, 0, -372, 16, -16, 236)
	var pv := VBoxContainer.new()
	pip_box.add_child(pv)
	pip_lbl = _label(13, Color(0.85, 0.25, 0.25))
	pv.add_child(pip_lbl)
	pip_img = TextureRect.new()
	pip_img.custom_minimum_size = Vector2(320, 180)
	pip_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pip_img.stretch_mode = TextureRect.STRETCH_SCALE
	var sh := ShaderMaterial.new()
	sh.shader = load("res://shaders/cftv.gdshader")
	pip_img.material = sh
	pv.add_child(pip_img)
	pip_box.visible = false
	root.add_child(pip_box)

	leque = preload("res://scripts/ui_leque.gd").new()
	root.add_child(leque)
	leque.escolhido.connect(func(i: int) -> void:
		var cb := _leque_cb
		_leque_cb = Callable()
		if cb.is_valid():
			cb.call(i)
	)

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
		circulos.frac = maxf(0.0, _q["t"] / _q["step"])
		if _q["t"] <= 0.0:
			_qend(false)
	if pip_box.visible:
		pip_lbl.text = ("●  " if fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.5 else "    ") + pip_lbl.get_meta("nome", "")


func _input(e: InputEvent) -> void:
	var key: bool = e is InputEventKey and e.pressed and not e.echo
	if not _q.is_empty():
		if key:
			var k := _qmap(e.keycode)
			if k.size() == 2:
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
	return mono_panel.visible or choice_panel.visible or qte_panel.visible or end_panel.visible or busy_lbl.visible or leque.visible


## Escolha em leque (gestos). cb recebe o índice, ou -1 se o tempo acabar.
func gesto(title: String, opts: Array, cb: Callable, timeout := 0.0) -> void:
	_leque_cb = cb
	marcas.mostrar([])
	leque.abrir(title, opts, timeout, tr("GESTURE_HINT"))


func mostrar_pip(tex: Texture2D, nome: String) -> void:
	pip_img.texture = tex
	pip_lbl.set_meta("nome", nome)
	pip_box.visible = true
	pip_box.modulate.a = 0.0
	create_tween().tween_property(pip_box, "modulate:a", 1.0, 0.6)


func esconder_pip() -> void:
	pip_box.visible = false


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
	# cada passo: [lado, direção]; lado 0 = WASD (círculo da esquerda), 1 = setas (direita)
	var passos := []
	for i in n:
		passos.append([randi() % 2, randi() % 4])
	_q = {"seq": passos, "i": 0, "t": step, "step": step, "cb": cb}
	qte_title.text = title
	circulos.seq = passos
	circulos.i = 0
	circulos.frac = 1.0
	qte_panel.visible = true


func show_end(bb: String) -> void:
	end_txt.text = bb
	again_btn.text = tr("AGAIN")
	end_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func set_timer(t: float, on: bool, total := 360.0) -> void:
	# Sem números: uma barra fina no alto que encolhe para o centro e muda do azul ao vermelho.
	# Quando uma ação gasta tempo, a barra desce devagar (a pessoa sente, mas não conta).
	tempo_fundo.visible = on
	tempo_barra.visible = on
	if not on:
		return
	var alvo := clampf(t / total, 0.0, 1.0)
	_tempo_vis = move_toward(_tempo_vis, alvo, get_process_delta_time() * 0.08) if _tempo_vis > alvo else alvo
	var f := _tempo_vis
	var meia := TEMPO_LARG / 2.0 * f
	tempo_barra.offset_left = -meia
	tempo_barra.offset_right = meia
	var cor := Color.from_hsv(lerpf(0.6, 1.0, 1.0 - f), lerpf(0.55, 0.85, 1.0 - f), lerpf(0.85, 0.9, 1.0 - f))
	if f < 0.25:
		cor.a = 0.65 + 0.35 * sin(Time.get_ticks_msec() / 1000.0 * lerpf(10.0, 3.0, f / 0.25))
	tempo_barra.color = cor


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


## Mostra o que a Clara carrega. nomes = textos já traduzidos; vazio esconde a linha.
func set_inventario(nomes: Array) -> void:
	inv_lbl.visible = not nomes.is_empty()
	inv_lbl.text = tr("UI_CARRY") + "  " + "  ·  ".join(PackedStringArray(nomes))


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


func _qmap(code: int) -> Array:
	# [lado, direção]: direção 0 cima, 1 direita, 2 baixo, 3 esquerda
	match code:
		KEY_W:
			return [0, 0]
		KEY_D:
			return [0, 1]
		KEY_S:
			return [0, 2]
		KEY_A:
			return [0, 3]
		KEY_UP:
			return [1, 0]
		KEY_RIGHT:
			return [1, 1]
		KEY_DOWN:
			return [1, 2]
		KEY_LEFT:
			return [1, 3]
	return []


func _qkey(k: Array) -> void:
	if k == _q["seq"][_q["i"]]:
		_q["i"] += 1
		_q["t"] = _q["step"]
		circulos.i = _q["i"]
		circulos.acertou()
		if _q["i"] >= _q["seq"].size():
			_qend(true)
	else:
		_qend(false)


func _qend(ok: bool) -> void:
	qte_panel.visible = false
	var cb: Callable = _q["cb"]
	_q = {}
	cb.call(ok)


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
