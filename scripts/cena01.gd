extends Node3D
## Cena 1, "Despertar": a cobertura de Julian Thibodeaux, Baton Rouge, 03:12.
## Tudo é construído por código com formas simples (versão de bloqueio, "graybox").
## Os modelos definitivos entram depois, sem mudar a lógica.

const PlayerScript := preload("res://scripts/player.gd")
const UIScript := preload("res://scripts/ui.gd")
const H := 3.2
const WALL_T := 0.15

var player
var ui
var view_cam: Camera3D
var hum := 7
var mente := 70.0
var fome := 80.0
var flags := {}
var lineage := ""
var witness := false
var exit_route := ""
var time_left := 360.0
var timer_on := false
var locked := true
var inters: Array = []
var current = null
var police: Array = []
var police_on := false
var siren_said := false
var zones_seen := {}
var julian: Node3D
var julian_it: Dictionary
var sheet_blood: Node3D
var bag: Node3D
var lip_glass: Node3D
var _mats := {}
var _t := 0.0


func _ready() -> void:
	randomize()
	_inputs()
	_environment()
	_level()
	_props()
	_skyline()
	_rain()
	player = PlayerScript.new()
	add_child(player)
	player.position = Vector3(5.0, 0.05, 3.0)
	view_cam = Camera3D.new()
	view_cam.fov = 55
	add_child(view_cam)
	ui = UIScript.new()
	add_child(ui)
	_stats()
	_view(Vector3(4.35, 0.95, 0.5), Vector3(3.45, 0.76, 0.85))
	if Engine.has_meta("idioma"):
		_intro()
	else:
		_choose_language()


func _choose_language() -> void:
	# Primeira tela: idioma. A escolha vale até fechar o jogo (sobrevive ao "Jogar de novo").
	var codes := ["en", "pt_BR", "es", "fr"]
	var names := ["English", "Português (Brasil)", "Español", "Français"]
	ui.choose("Language  ·  Idioma  ·  Langue", names, func(i: int) -> void:
		var code: String = codes[maxi(i, 0)]
		TranslationServer.set_locale(code)
		Engine.set_meta("idioma", code)
		_stats()
		_intro()
	)


func _intro() -> void:
	var tw := create_tween()
	tw.tween_property(ui.fade, "color:a", 0.0, 5.0)
	ui.say([
		tr("INTRO_1"),
		tr("INTRO_2"),
		tr("INTRO_3"),
		tr("INTRO_4"),
		tr("INTRO_5"),
	], _start)


func _start() -> void:
	_player_cam()
	locked = false
	ui.say([
		tr("START_1"),
		tr("START_2"),
	], func() -> void:
		timer_on = true
		ui.hint(tr("HINT"))
	)


func _process(dt: float) -> void:
	_t += dt
	var free: bool = not locked and not ui.is_busy()
	player.enabled = free
	if free and timer_on:
		time_left -= dt
	ui.set_timer(time_left, timer_on)
	for i in police.size():
		var l: OmniLight3D = police[i]
		l.light_energy = (4.0 * maxf(0.0, sin(_t * 7.0 + i * PI))) if police_on else 0.0
	current = null
	if free:
		var best := 99.0
		for it in inters:
			var d := Vector2(player.global_position.x - it.pos.x, player.global_position.z - it.pos.z).length()
			if d < it.radius and d < best and _has_actions(it):
				best = d
				current = it
		_zones()
	ui.prompt(("[E]  " + current.title) if current != null else "")
	if free and timer_on:
		if time_left <= 120.0 and not siren_said:
			siren_said = true
			police_on = true
			ui.say([tr("SIRENS")])
		elif time_left <= 0.0:
			_caught()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and not locked and not ui.is_busy():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and player.enabled:
		player.look(e.relative.x * 0.004, e.relative.y * 0.003)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif OS.is_debug_build() and e is InputEventKey and e.pressed and e.keycode >= KEY_F1 and e.keycode <= KEY_F8:
		_debug(e.keycode - KEY_F1)
	elif e.is_action_pressed("interact") and current != null and not locked and not ui.is_busy():
		_open(current)


func _debug(n: int) -> void:
	# Atalhos só na versão de teste (debug): teletransporte e finais.
	var spots := [Vector3(5, 0.05, 3), Vector3(1.6, 0.05, 13.4), Vector3(16, 0.05, 9.5), Vector3(17, 0.05, 14.5), Vector3(3, 0.05, 18.6), Vector3(9.4, 0.05, 2.0)]
	if n < spots.size():
		player.position = spots[n]
	elif n == 6:
		time_left = 2.0
	elif n == 7:
		flags["quadro"] = true
		_exit("escada")


# ---------- interações ----------

func _has_actions(it: Dictionary) -> bool:
	for a in it.actions:
		if not a.get("done", false) and (not a.has("cond") or a.cond.call()):
			return true
	return false


func _open(it: Dictionary) -> void:
	locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var acts := []
	var labels := []
	for a in it.actions:
		if a.get("done", false) or (a.has("cond") and not a.cond.call()):
			continue
		acts.append(a)
		labels.append(a.label + (("   (%d s)" % a.cost) if a.cost > 0 else ""))
	labels.append(tr("BACK"))
	player.face(it.pos)
	if it.has("view"):
		_view(it.view[0], it.view[1])
	ui.choose(it.title, labels, func(i: int) -> void:
		if i < 0 or i >= acts.size():
			_close()
			return
		var a: Dictionary = acts[i]
		if a.get("once", true):
			a["done"] = true
		if a.cost > 0:
			time_left -= a.cost
			ui.busy(tr("BUSY") % a.cost, 0.9, a.fn)
		else:
			a.fn.call()
	)


func _close() -> void:
	_player_cam()
	locked = false


func _say(lines: Array) -> void:
	ui.say(lines, _close)


func mod(dh: int, dm: float, df: float) -> void:
	hum = clampi(hum + dh, 0, 10)
	mente = clampf(mente + dm, 0.0, 100.0)
	fome = clampf(fome + df, 0.0, 100.0)
	_stats()


func _stats() -> void:
	ui.set_stat("STAT_HUM", hum, 10, Color(0.85, 0.82, 0.75))
	ui.set_stat("STAT_MIND", mente, 100, Color(0.45, 0.6, 0.95))
	ui.set_stat("STAT_HUNGER", fome, 100, Color(0.6, 0.06, 0.12))


func _zones() -> void:
	var p: Vector3 = player.position
	var z := ""
	if p.z > 17.0:
		z = "sacada"
	elif p.x > 14.0 and p.z < 12.0:
		z = "escritorio"
	elif p.x > 14.0:
		z = "hall"
	elif p.z > 7.0:
		z = "sala"
	if z == "" or zones_seen.has(z):
		return
	zones_seen[z] = true
	var lines := {
		"sala": [tr("ZONE_SALA")],
		"escritorio": [tr("ZONE_ESCRITORIO")],
		"hall": [tr("ZONE_HALL")],
		"sacada": [tr("ZONE_SACADA_1"), tr("ZONE_SACADA_2")],
	}
	ui.say(lines[z])


# --- Suíte ---

func _a_examinar() -> void:
	flags["examinou"] = true
	mod(0, -5, 0)
	_say([
		tr("EXAM_1"),
		tr("EXAM_2"),
		tr("EXAM_3"),
	])


func _a_beber() -> void:
	flags["bebeu"] = true
	mod(-1, -10, -70)
	_say([
		tr("DRINK_1"),
		tr("DRINK_2"),
		tr("DRINK_3"),
	])


func _a_esconder() -> void:
	flags["escondeu"] = true
	julian.position = Vector3(9.55, 0.36, 3.5)
	julian.rotation_degrees = Vector3(0, 90, 0)
	julian_it.pos = Vector3(9.55, 0.6, 3.0)
	mod(0, -5, 0)
	_say([
		tr("HIDE_1"),
		tr("HIDE_2"),
	])


func _a_lencol() -> void:
	flags["lencol"] = true
	sheet_blood.visible = false
	_say([
		tr("SHEET_1"),
		tr("SHEET_2"),
	])


func _a_bolsa() -> void:
	flags["bolsa"] = true
	bag.visible = false
	_say([
		tr("BAG_1"),
		tr("BAG_2"),
		tr("BAG_3"),
	])


func _a_espelho() -> void:
	flags["espelho"] = true
	mod(0, -5, 0)
	_say([
		tr("MIRROR_1"),
		tr("MIRROR_2"),
		tr("MIRROR_3"),
	])


func _a_pulso() -> void:
	flags["pulso"] = true
	_say([
		tr("PULSE_1"),
		tr("PULSE_2"),
		tr("PULSE_3"),
	])


# --- Sala ---

func _a_taca() -> void:
	flags["taca"] = true
	lip_glass.visible = false
	_say([
		tr("GLASS_1"),
		tr("GLASS_BAG") if flags.has("bolsa") else tr("GLASS_NOBAG"),
	])


func _a_convite() -> void:
	flags["convite"] = true
	_say([
		tr("INV_1"),
		tr("INV_2"),
	])


func _a_quadro() -> void:
	flags["quadro"] = true
	_say([
		tr("PAINT_1"),
		tr("PAINT_2"),
		tr("PAINT_3"),
	])


func _a_colecao() -> void:
	_say([
		tr("COLL_1"),
		tr("COLL_2"),
	])


func _a_musica() -> void:
	flags["musica"] = true
	_say([
		tr("MUSIC_1"),
		tr("MUSIC_2"),
	])


# --- Escritório ---

func _a_gravacao() -> void:
	flags["viu"] = true
	mod(0, -5, 0)
	_say([
		tr("REC_1"),
		tr("REC_2"),
		tr("REC_3"),
	])


func _a_apagar() -> void:
	flags["apagou"] = true
	_say([
		tr("ERASE_1"),
		tr("ERASE_2"),
	])


func _a_caderno() -> void:
	flags["caderno"] = true
	_say([
		tr("NOTE_1"),
		tr("NOTE_2"),
		tr("NOTE_3"),
	])


# ---------- saídas e crise ----------

func _x_elevador() -> void:
	_exit("elevador")


func _x_escada() -> void:
	_exit("escada")


func _x_sacada() -> void:
	_exit("sacada")


func _exit(route: String) -> void:
	timer_on = false
	locked = true
	exit_route = route
	match route:
		"escada":
			ui.busy(tr("BUSY_STAIRS"), 1.6, func() -> void: _crisis("porteiro"))
		"elevador":
			ui.busy(tr("BUSY_ELEV"), 1.6, func() -> void: _crisis("policial"))
		"sacada":
			_jump()


func _caught() -> void:
	timer_on = false
	locked = true
	police_on = true
	exit_route = "capturada"
	_view(Vector3(12.5, 1.65, 14.6), Vector3(19.9, 1.3, 14.5))
	_crisis("porta")


func _crisis(who: String) -> void:
	var intro := {
		"porteiro": [tr("CR_DOOR_1"), tr("CR_DOOR_2")],
		"policial": [tr("CR_COP_1"), tr("CR_COP_2")],
		"porta": [tr("CR_CAUGHT_1"), tr("CR_CAUGHT_2")],
	}
	if who != "porta":
		create_tween().tween_property(ui.fade, "color:a", 0.88, 0.6)
	ui.say(intro[who], func() -> void: _crisis_choice(who))


func _crisis_choice(who: String) -> void:
	var opts := [
		tr("OPT_ANDROS"),
		tr("OPT_SAPARAVA"),
		tr("OPT_ARCANI"),
		tr("OPT_ETEMMU"),
		(tr("OPT_JANOS_BAG") if flags.has("bolsa") else tr("OPT_JANOS")),
	]
	if who == "porta":
		opts.append(tr("OPT_JUMP"))
	ui.choose(tr("DECIDE"), opts, func(i: int) -> void: _crisis_result(who, i), 10.0)


func _crisis_result(who: String, i: int) -> void:
	if i == 5:
		_jump()
		return
	if i < 0:
		witness = true
		mod(0, -10, 0)
		ui.say([
			tr("FREEZE_1"),
			tr("FREEZE_2"),
		], _ending)
		return
	lineage = ["Andros", "Saparava", "Arcani", "Etemmu", "Janos"][i]
	var lines: Array
	match i:
		0:
			witness = true
			mod(-1 if who == "porteiro" else 0, -5, 0)
			lines = [tr("R_ANDROS_1"), tr("R_ANDROS_2")]
		1:
			mod(0, -5, 0)
			lines = [tr("R_SAPARAVA_1"), tr("R_SAPARAVA_2")]
		2:
			lines = [tr("R_ARCANI_1"), tr("R_ARCANI_2")]
		3:
			mod(0, -10, 0)
			lines = [tr("R_ETEMMU_1"), tr("R_ETEMMU_2")]
		4:
			witness = true
			lines = [tr("R_JANOS_BAG") if flags.has("bolsa") else tr("R_JANOS"), tr("R_JANOS_2")]
	ui.say(lines, _ending)


func _jump() -> void:
	exit_route = "sacada"
	_view(Vector3(1.4, 1.75, 18.6), Vector3(-6.0, -5.0, 23.0))
	ui.say([
		tr("JUMP_1"),
		tr("JUMP_2"),
	], func() -> void: ui.qte(tr("QTE_JUMP"), 5, 0.8 + mente / 200.0, _jump_result))


func _jump_result(ok: bool) -> void:
	if ok:
		_ending_after([tr("JUMP_OK")])
	else:
		mod(0, -15, 0)
		flags["caiu"] = true
		_ending_after([tr("JUMP_FAIL_1"), tr("JUMP_FAIL_2")])


func _ending_after(lines: Array) -> void:
	ui.say(lines, _ending)


func _ending() -> void:
	timer_on = false
	locked = true
	police_on = true
	_view(Vector3(7.0, 1.6, 19.6), Vector3(16.0, -8.0, 60.0))
	create_tween().tween_property(ui.fade, "color:a", 0.0, 1.2)
	var known := _police_knows()
	var lines := [tr("END_1")]
	if known.size() <= 1:
		lines.append(tr("END_CLEAN"))
	elif known.size() <= 3:
		lines.append(tr("END_SOME"))
	else:
		lines.append(tr("END_MANY"))
	if flags.has("quadro"):
		lines.append(tr("END_ELODIE"))
	else:
		lines.append(tr("END_NOTHING"))
	ui.say(lines, _summary)


func _police_knows() -> Array:
	var k := []
	if not flags.has("apagou"):
		k.append(tr("POL_FACE"))
	if not flags.has("bolsa"):
		k.append(tr("POL_BAG"))
	if not flags.has("taca"):
		k.append(tr("POL_GLASS"))
	if not flags.has("escondeu"):
		k.append(tr("POL_BODY"))
	if not flags.has("lencol"):
		k.append(tr("POL_SHEET"))
	if witness:
		k.append(tr("POL_WITNESS"))
	return k


func _summary() -> void:
	var bb := "[font_size=34][color=#cc2a3d]%s[/color][/font_size]\n\n" % tr("SUM_TITLE")
	bb += "[b]%s[/b]\n" % tr("SUM_POLICE")
	var known := _police_knows()
	if known.is_empty():
		bb += tr("SUM_NOTHING") + "\n"
	for k in known:
		bb += "  •  " + k + "\n"
	bb += "\n[b]%s[/b]\n" % tr("SUM_FOUND")
	var found := {
		"examinou": tr("F_EXAM"),
		"espelho": tr("F_FANGS"),
		"pulso": tr("F_PULSE"),
		"convite": tr("F_INV"),
		"quadro": tr("F_PAINT"),
		"viu": tr("F_REC"),
		"caderno": tr("F_NOTE"),
	}
	var any := false
	for f in found:
		if flags.has(f):
			bb += "  •  " + found[f] + "\n"
			any = true
	if not any:
		bb += "  " + tr("SUM_LITTLE") + "\n"
	var route := {"escada": tr("ROUTE_STAIRS"), "elevador": tr("ROUTE_ELEV"), "sacada": tr("ROUTE_JUMP"), "capturada": tr("ROUTE_CAUGHT")}
	bb += "\n[b]%s[/b] " % tr("SUM_EXIT") + route.get(exit_route, exit_route) + (("  " + tr("SUM_FELL")) if flags.has("caiu") else "") + "\n"
	bb += "[b]%s[/b] " % tr("SUM_LINEAGE") + (lineage if lineage != "" else tr("SUM_NONE")) + "\n"
	bb += "[b]%s[/b] %d/10    [b]%s[/b] %d    [b]%s[/b] %d\n" % [tr("STAT_HUM"), hum, tr("STAT_MIND"), int(mente), tr("STAT_HUNGER"), int(fome)]
	bb += "[b]%s[/b] %d s\n" % [tr("SUM_TIME"), maxi(0, int(time_left))]
	bb += "\n[i][color=#9a9095]%s[/color][/i]" % tr("SUM_NOTE")
	ui.show_end(bb)


# ---------- câmeras ----------

func _view(pos: Vector3, at: Vector3) -> void:
	view_cam.global_position = pos
	view_cam.look_at(at, Vector3.UP)
	view_cam.current = true
	player.model.visible = false


func _player_cam() -> void:
	player.cam.current = true
	player.model.visible = true


# ---------- construção do mundo ----------

func _inputs() -> void:
	var map := {
		"move_fwd": [KEY_W], "move_back": [KEY_S], "move_left": [KEY_A], "move_right": [KEY_D],
		"cam_left": [KEY_LEFT, KEY_Q], "cam_right": [KEY_RIGHT], "cam_up": [KEY_UP], "cam_down": [KEY_DOWN],
		"interact": [KEY_E],
	}
	for action in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.025, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.35, 0.5)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.1
	env.fog_enabled = true
	env.fog_light_color = Color(0.07, 0.08, 0.13)
	env.fog_density = 0.012
	env.glow_enabled = true
	env.glow_intensity = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.65, 0.95)
	moon.light_energy = 0.4
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-32, 10, 0)
	add_child(moon)


func m(c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [c, rough, metal]
	if _mats.has(key):
		return _mats[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = rough
	mat.metallic = metal
	_mats[key] = mat
	return mat


func glow(c: Color, energy := 2.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = energy
	return mat


func glass() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.65, 0.8, 0.12)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	mat.metallic = 0.3
	return mat


func box(size: Vector3, pos: Vector3, mat: Material, collide := true, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	(parent if parent != null else self).add_child(mi)
	if collide:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func mesh(mh: Mesh, pos: Vector3, mat: Material, parent: Node = null, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	(parent if parent != null else self).add_child(mi)
	return mi


func cyl(r: float, h: float, pos: Vector3, mat: Material, parent: Node = null, r2 := -1.0) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r if r2 < 0.0 else r2
	cm.height = h
	return mesh(cm, pos, mat, parent)


func light(pos: Vector3, c: Color, energy: float, rng: float, shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = c
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = shadow
	add_child(l)
	return l


func col(size: Vector3, pos: Vector3) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	sb.position = pos
	add_child(sb)


func _level() -> void:
	# Colisões a partir da mesma planta que o Blender usa (data/cena01_layout.json).
	var lay: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cena01_layout.json"))
	var h: float = lay["H"]
	var t: float = lay["T"]
	for fl in lay["floors"]:
		var r: Array = fl["rect"]
		col(Vector3(r[2] - r[0], 0.1, r[3] - r[1]), Vector3((r[0] + r[2]) / 2.0, -0.05, (r[1] + r[3]) / 2.0))
	for w in lay["walls"]:
		var cuts := [float(w["from"])]
		for g in w["gaps"]:
			cuts.append(float(g[0]))
			cuts.append(float(g[1]))
		cuts.append(float(w["to"]))
		var pieces := []
		for i in range(0, cuts.size(), 2):
			if cuts[i + 1] - cuts[i] > 0.01:
				pieces.append([cuts[i], cuts[i + 1], 0.0, h])
		for g in w["gaps"]:
			if g[2] == "janela":
				pieces.append([g[0], g[1], 0.0, 0.7])
				pieces.append([g[0], g[1], 2.6, h])
			else:
				pieces.append([g[0], g[1], 2.3, h])
		for pc in pieces:
			_wall_col(w["axis"], float(w["at"]), pc[0], pc[1], pc[2], pc[3], t)
	for g in lay["glass"]:
		_wall_col(g["axis"], float(g["at"]), g["from"], g["to"], 0.0, g["h"], 0.05)
	for c in lay["colliders"]:
		col(Vector3(c["s"][0], c["s"][1], c["s"][2]), Vector3(c["c"][0], c["c"][1], c["c"][2]))
	# visual: apartamento modelado no Blender (art/blender/apartamento.py)
	var apt: Node3D = load("res://assets/models/apartamento.glb").instantiate()
	add_child(apt)
	sheet_blood = apt.find_child("Mancha", true, false)
	bag = apt.find_child("Bolsa", true, false)
	lip_glass = apt.find_child("TacaBatom", true, false)
	# luzes
	light(Vector3(2.6, 0.98, 0.45), Color(1.0, 0.68, 0.42), 1.3, 5.5, true)
	light(Vector3(5.4, 0.98, 0.45), Color(1.0, 0.68, 0.42), 0.6, 4.0)
	light(Vector3(9.5, 2.7, 2.0), Color(0.75, 0.85, 1.0), 0.8, 4.5)
	light(Vector3(1.0, 1.65, 8.0), Color(1.0, 0.7, 0.45), 1.4, 7.5, true)
	light(Vector3(12.6, 1.65, 15.8), Color(1.0, 0.65, 0.4), 1.0, 6.0)
	light(Vector3(0.4, 2.4, 10.5), Color(0.9, 0.2, 0.5), 0.8, 4.0)
	light(Vector3(6.5, 2.65, 12.0), Color(1.0, 0.72, 0.45), 0.9, 7.0)
	light(Vector3(0.5, 2.45, 13.6), Color(1.0, 0.8, 0.6), 0.9, 2.6)
	light(Vector3(16.3, 1.05, 7.75), Color(0.95, 0.85, 0.5), 1.0, 4.0)
	light(Vector3(17.0, 1.1, 8.1), Color(0.45, 0.6, 1.0), 0.6, 2.5)
	light(Vector3(17.0, 2.9, 14.5), Color(0.8, 0.9, 1.0), 1.1, 6.0)
	for p in [Vector3(4, -2, 23), Vector3(10, -2, 24)]:
		var pl := light(p, Color(1, 0.1, 0.15) if police.size() == 0 else Color(0.15, 0.3, 1.0), 0.0, 16.0)
		police.append(pl)


func _wall_col(axis: String, at: float, a: float, b: float, y0: float, y1: float, t: float) -> void:
	if axis == "x":
		col(Vector3(b - a, y1 - y0, t), Vector3((a + b) / 2.0, (y0 + y1) / 2.0, at))
	else:
		col(Vector3(t, y1 - y0, b - a), Vector3(at, (y0 + y1) / 2.0, (a + b) / 2.0))


func _props() -> void:
	# Julian: boneco provisório até o personagem definitivo
	var black := m(Color(0.02, 0.02, 0.02), 0.3)
	julian = Node3D.new()
	julian.position = Vector3(3.45, 0.69, 1.3)
	add_child(julian)
	var suit := m(Color(0.09, 0.09, 0.11), 0.6)
	var dead_skin := m(Color(0.68, 0.64, 0.62), 0.6)
	var cap := CapsuleMesh.new()
	cap.radius = 0.2
	cap.height = 0.8
	mesh(cap, Vector3(0, 0.12, 0.05), suit, julian, Vector3(90, 0, 0))
	box(Vector3(0.16, 0.02, 0.32), Vector3(0, 0.33, -0.12), m(Color(0.85, 0.85, 0.82)), false, julian)
	var hd := SphereMesh.new()
	hd.radius = 0.11
	hd.height = 0.22
	mesh(hd, Vector3(0, 0.13, -0.5), dead_skin, julian)
	var hr := SphereMesh.new()
	hr.radius = 0.115
	hr.height = 0.2
	mesh(hr, Vector3(0, 0.1, -0.55), m(Color(0.18, 0.12, 0.08)), julian)
	for s in [-1.0, 1.0]:
		var leg := CapsuleMesh.new()
		leg.radius = 0.085
		leg.height = 0.9
		mesh(leg, Vector3(0.1 * s, 0.08, 0.78), suit, julian, Vector3(90, 0, 0))
		box(Vector3(0.1, 0.12, 0.24), Vector3(0.1 * s, 0.1, 1.27), black, false, julian)
		var arm := CapsuleMesh.new()
		arm.radius = 0.055
		arm.height = 0.62
		mesh(arm, Vector3(0.27 * s, 0.08, 0.02), suit, julian, Vector3(90, 0, 0))
	for dx in [0.05, 0.09]:
		var wound := SphereMesh.new()
		wound.radius = 0.012
		wound.height = 0.024
		mesh(wound, Vector3(dx, 0.14, -0.39), m(Color(0.5, 0.0, 0.02), 0.2), julian)

	# --- Pontos de interação ---
	julian_it = add_it("Julian", Vector3(3.45, 0.8, 1.6), [
		act(tr("A_EXAM"), 10, _a_examinar),
		act(tr("A_DRINK"), 15, _a_beber),
		act(tr("A_HIDE"), 40, _a_esconder),
	], [Vector3(4.9, 1.35, 2.3), Vector3(3.45, 0.7, 0.9)])
	add_it(tr("T_SHEET"), Vector3(4.4, 0.6, 2.4), [
		act(tr("A_SHEET"), 20, _a_lencol),
	])
	add_it(tr("T_BAG"), Vector3(5.35, 0.1, 2.25), [act(tr("A_BAG"), 5, _a_bolsa)], [], 1.3)
	add_it(tr("T_MIRROR"), Vector3(10.6, 1.6, 1.8), [
		act(tr("A_MIRROR"), 10, _a_espelho),
		act(tr("A_PULSE"), 5, _a_pulso),
	], [Vector3(10.1, 1.62, 1.95), Vector3(10.95, 1.62, 1.8)])
	add_it(tr("T_GLASS"), Vector3(4.9, 0.5, 11.05), [act(tr("A_GLASS"), 10, _a_taca)], [], 1.4)
	add_it(tr("T_INV"), Vector3(8.6, 0.6, 7.6), [act(tr("A_INV"), 5, _a_convite)], [Vector3(8.6, 1.3, 8.2), Vector3(8.6, 0.6, 7.6)], 1.4)
	add_it(tr("T_PAINT"), Vector3(0.6, 1.6, 13.6), [act(tr("A_PAINT"), 10, _a_quadro)], [Vector3(2.0, 1.7, 13.6), Vector3(0.1, 1.72, 13.6)], 2.0)
	add_it(tr("T_COLL"), Vector3(10.7, 1.6, 7.6), [act(tr("A_COLL"), 5, _a_colecao)], [], 1.6)
	add_it(tr("T_SPEAKER"), Vector3(13.2, 0.8, 7.9), [act(tr("A_SPEAKER"), 3, _a_musica)], [], 1.4)
	add_it(tr("T_PC"), Vector3(17.0, 1.0, 8.5), [
		act(tr("A_REC"), 15, _a_gravacao, {"cond": func() -> bool: return not flags.has("apagou")}),
		act(tr("A_ERASE"), 30, _a_apagar),
	], [Vector3(17.0, 1.3, 8.75), Vector3(17.0, 1.03, 7.75)], 1.4)
	add_it(tr("T_NOTE"), Vector3(17.6, 0.8, 8.5), [act(tr("A_NOTE"), 10, _a_caderno)], [Vector3(17.6, 1.4, 8.6), Vector3(17.6, 0.8, 8.15)], 1.1)
	add_it(tr("T_ELEV"), Vector3(19.5, 1.0, 14.5), [act(tr("A_ELEV"), 0, _x_elevador)], [], 1.5)
	add_it(tr("T_STAIRS"), Vector3(16.3, 1.0, 16.5), [act(tr("A_STAIRS"), 0, _x_escada)], [], 1.5)
	add_it(tr("T_RAIL"), Vector3(0.6, 1.0, 18.6), [act(tr("A_RAIL"), 0, _x_sacada)], [], 1.6)


func act(label: String, cost: int, fn: Callable, extra := {}) -> Dictionary:
	var d := {"label": label, "cost": cost, "fn": fn}
	d.merge(extra)
	return d


func add_it(title: String, pos: Vector3, actions: Array, view := [], radius := 1.7) -> Dictionary:
	var it := {"title": title, "pos": pos, "actions": actions, "radius": radius}
	if view.size() == 2:
		it["view"] = view
	inters.append(it)
	return it


func _skyline() -> void:
	var img := Image.create(32, 64, false, Image.FORMAT_RGB8)
	img.fill(Color(0.02, 0.02, 0.03))
	for y in range(1, 64, 3):
		for x in range(1, 32, 3):
			var r := randf()
			if r < 0.22:
				img.set_pixel(x, y, Color(1.0, 0.75, 0.4))
			elif r < 0.3:
				img.set_pixel(x, y, Color(0.6, 0.75, 1.0))
	var tex := ImageTexture.create_from_image(img)
	for i in 70:
		var x := randf_range(-70.0, 90.0)
		var z := randf_range(28.0, 140.0)
		if x > -8.0 and x < 22.0 and z < 40.0:
			z += 25.0
		var w := randf_range(6.0, 16.0)
		var hgt := randf_range(25.0, 75.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = tex
		mat.emission_enabled = true
		mat.emission_texture = tex
		mat.emission_energy_multiplier = 1.4
		mat.uv1_scale = Vector3(w / 8.0, hgt / 16.0, 1)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		box(Vector3(w, hgt, w), Vector3(x, -60.0 + hgt / 2.0, z), mat, false)
	# prédio vizinho com escada de incêndio
	box(Vector3(12, 70, 10), Vector3(-9, -38, 23), m(Color(0.1, 0.08, 0.08)), false)
	var iron := m(Color(0.05, 0.05, 0.05), 0.4, 0.7)
	for k in 4:
		box(Vector3(1.2, 0.05, 3.0), Vector3(-2.4, -2.2 - k * 3.0, 22.5), iron, false)
	box(Vector3(30, 0.1, 30), Vector3(7, -62, 60), m(Color(0.03, 0.03, 0.04)), false)


func _rain() -> void:
	var p := CPUParticles3D.new()
	p.amount = 2200
	p.lifetime = 1.4
	p.preprocess = 1.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(22, 0.5, 9)
	p.position = Vector3(7, 7, 26)
	p.direction = Vector3(0.05, -1, 0)
	p.spread = 2.0
	p.initial_velocity_min = 13.0
	p.initial_velocity_max = 16.0
	p.gravity = Vector3(0, -6, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.015, 0.45)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.65, 0.72, 0.9, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = mat
	p.mesh = q
	add_child(p)
	var p2 := p.duplicate() as CPUParticles3D
	p2.position = Vector3(7, 7, 18.5)
	p2.emission_box_extents = Vector3(7.5, 0.5, 1.5)
	p2.amount = 500
	add_child(p2)
