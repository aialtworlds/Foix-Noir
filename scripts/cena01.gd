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
var view_cam: PhantomCamera3D   # posição de câmera para closes e cenas (ver _view)
var _vista := 0                 # conta as idas ao close, para esconder a Clara só no fim da viagem
var andar_lbl: Label3D          # mostrador de andar sobre o elevador (sobe com a polícia)
var cftv_vp: SubViewport        # câmera de segurança do corredor, mostrada no canto da tela
# Atributos, marcas e desfecho moram no Estado (scripts/estado.gd, autoload), que vale para o
# jogo todo. Estes nomes são só atalhos, para o código da cena continuar igual.
var hum: int:
	get: return Estado.hum
	set(v): Estado.hum = v
var mente: float:
	get: return Estado.mente
	set(v): Estado.mente = v
var fome: float:
	get: return Estado.fome
	set(v): Estado.fome = v
var flags: Dictionary:
	get: return Estado.marcas
	set(v): Estado.marcas = v
var lineage: String:
	get: return Estado.linhagem
	set(v): Estado.linhagem = v
var witness: bool:
	get: return Estado.testemunha
	set(v): Estado.testemunha = v
var exit_route: String:
	get: return Estado.rota
	set(v): Estado.rota = v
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
# Iluminação: "noir" (sombras duras, persiana, neon) ou a luz antiga. F9 alterna na versão de teste.
var noir := true
var env: Environment
var moon: DirectionalLight3D
var lamps: Array = []  # [luz, energia antiga, sombra antiga, energia noir, sombra noir]
var noir_props: Node3D
var neon: OmniLight3D
var film: CanvasLayer  # filtro de cinema (shaders/filme.gdshader). F10 liga e desliga na versão de teste.
var doors := {}  # id -> {"body": AnimatableBody3D, "open": bool, "angle": graus ao abrir}
# Falas e narração ficam em data/dialogos/cena01.dialogue (Dialogue Manager 3); o texto
# traduzido vem de data/i18n/textos.csv pelas chaves [ID:...] de cada fala.
var dialogo: Resource = load("res://data/dialogos/cena01.dialogue")


func _ready() -> void:
	randomize()
	Estado.novo_jogo()   # a Cena 1 é o começo do jogo: zera o que a jogadora fez
	_inputs()
	_environment()
	_level()
	_props()
	_skyline()
	_rain()
	_noir_props()
	_film()
	_mostrador_elevador()
	player = PlayerScript.new()
	add_child(player)
	set_look(noir)
	player.position = Vector3(11.5, 0.05, 3.2)
	# Câmera do jogo (uma só) com o "diretor" do Phantom Camera: ela vai, deslizando, até a
	# posição de câmera de maior prioridade (atrás da Clara = 10; close de cena = 20).
	var tela := Camera3D.new()
	tela.current = true
	add_child(tela)
	tela.add_child(PhantomCameraHost.new())
	view_cam = PhantomCamera3D.new()
	view_cam.camera_3d_resource = Camera3DResource.new()
	view_cam.camera_3d_resource.fov = 55
	view_cam.tween_on_load = false   # prioridade começa em 0 (só sobe no close)
	view_cam.tween_resource = PhantomCameraTween.new()
	view_cam.tween_resource.duration = 0.9
	view_cam.tween_resource.transition = PhantomCameraTween.TransitionType.SINE
	view_cam.tween_resource.ease = PhantomCameraTween.EaseType.EASE_IN_OUT
	add_child(view_cam)
	ui = UIScript.new()
	add_child(ui)
	_stats()
	_view(Vector3(10.85, 0.95, 0.5), Vector3(9.95, 0.76, 0.85))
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
	falar("abertura", _start)


func _start() -> void:
	_player_cam()
	locked = false
	falar("inicio", func() -> void:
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
	if noir:
		# neon com defeito: zumbido leve e falhas curtas de vez em quando
		var falha := fmod(_t, 7.3) < 0.12 or fmod(_t + 2.1, 11.0) < 0.07
		neon.light_energy = 0.0 if falha else 2.2 + 0.25 * sin(_t * 31.0)
	current = null
	var perto: Array = []   # o que a Clara vê a até 5 m: ganha um marcador discreto
	if free:
		var best := 99.0
		for it in inters:
			var d := Vector2(player.global_position.x - it.pos.x, player.global_position.z - it.pos.z).length()
			if d > 5.0 or not (it.has("door") or _has_actions(it)) or not _can_see(it):
				continue
			perto.append(it)
			if d < it.radius and d < best:
				best = d
				current = it
		_zones()
	var cam := get_viewport().get_camera_3d()
	var lista: Array = []
	for it in perto:
		if cam == null or cam.is_position_behind(it.pos):
			continue
		var txt := ""
		if it == current:
			if it.has("door"):
				txt = tr("DOOR_LOCKED") if it.door.locked else (tr("DOOR_CLOSE") if it.door.open else tr("DOOR_OPEN"))
			else:
				txt = tr(it.title)
		lista.append({"p": cam.unproject_position(it.pos), "ativo": it == current, "txt": txt})
	ui.marcas.mostrar(lista)
	ui.prompt("")
	if andar_lbl != null:
		# o elevador sobe com a polícia: do térreo (1) à cobertura (14) durante as sirenes
		var andar := 1 if not police_on else clampi(1 + int((120.0 - time_left) / 120.0 * 13.0), 1, 14)
		andar_lbl.text = str(andar)
	if free and timer_on:
		if time_left <= 120.0 and not siren_said:
			siren_said = true
			police_on = true
			_cftv()
			falar("sirenes")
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
	elif OS.is_debug_build() and e is InputEventKey and e.pressed and e.keycode == KEY_F9:
		set_look(not noir)
	elif OS.is_debug_build() and e is InputEventKey and e.pressed and e.keycode == KEY_F10:
		film.visible = not film.visible
	elif e.is_action_pressed("interact") and current != null and not locked and not ui.is_busy():
		if current.has("door"):
			if current.door.locked:
				falar("porta_trancada")
			else:
				toggle_door(current.door)
		else:
			_open(current)


func _debug(n: int) -> void:
	# Atalhos só na versão de teste (debug): teletransporte e finais.
	# suíte, sala, escritório, hall, sacada, corredor do prédio
	var spots := [Vector3(11.5, 0.05, 3.2), Vector3(7.6, 0.05, 12.6), Vector3(2.75, 0.05, 4.0), Vector3(7.25, 0.05, 16.0), Vector3(14.6, 0.05, 9.8), Vector3(8.0, 0.05, 19.5)]
	if n < spots.size():
		player.position = spots[n]
	elif n == 6:
		time_left = 2.0
	elif n == 7:
		flags["quadro"] = true
		_exit("escada")


# ---------- interações ----------

func _can_see(it: Dictionary) -> bool:
	# Uma linha reta do peito da Clara até o objeto não pode cruzar parede, vidro ou porta fechada.
	# A própria porta não conta como obstáculo para a interação dela.
	var from: Vector3 = player.global_position + Vector3(0, 1.2, 0)
	var to: Vector3 = Vector3(it.pos.x, clampf(it.pos.y, 0.3, 2.0), it.pos.z)
	var q := PhysicsRayQueryParameters3D.create(from, to, WALL_LAYER)
	if it.has("door"):
		q.exclude = [it.door.body.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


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
		labels.append(tr(a.label))   # sem mostrar quanto tempo custa: o risco fica escondido
	labels.append(tr("BACK"))
	player.face(it.pos)
	if it.has("view"):
		_view(it.view[0], it.view[1])
	ui.gesto(tr(it.title), labels, func(i: int) -> void:
		if i < 0 or i >= acts.size():
			_close()
			return
		var a: Dictionary = acts[i]
		if a.get("once", true):
			a["done"] = true
		if a.cost > 0:
			time_left -= a.cost
			ui.busy("· · ·", 0.9, a.fn)   # o tempo passa, mas sem número
		else:
			a.fn.call()
	)


func _close() -> void:
	_player_cam()
	locked = false


func _say(titulo: String) -> void:
	falar(titulo, _close)


func falar(titulo: String, depois := Callable()) -> void:
	# Pega as falas de um trecho do arquivo de diálogo (já traduzidas, com as condições
	# resolvidas) e mostra na caixa de texto do jogo, como antes.
	var linhas: Array = []
	var linha = await DialogueManager.get_next_dialogue_line(dialogo, titulo, [self])
	while linha != null:
		linhas.append(linha.text)
		linha = await DialogueManager.get_next_dialogue_line(dialogo, linha.next_id, [self])
	ui.say(linhas, depois)


## Usadas pelas condições do arquivo de diálogo.
func tem(flag: String) -> bool:
	return flags.has(flag)


func pistas() -> int:
	return _police_knows().size()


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
	if p.z > 18.0:
		z = "corredor"
	elif p.x > 13.0:
		z = "sacada"
	elif p.x < 5.5 and p.z < 6.5:
		z = "escritorio"
	elif p.x > 6.0 and p.x < 8.5 and p.z > 14.0:
		z = "hall"
	elif p.x > 6.0 and p.z > 6.5:
		z = "sala"
	if z == "" or zones_seen.has(z):
		return
	zones_seen[z] = true
	falar("zona_" + z)


# --- Suíte ---

func _a_examinar() -> void:
	flags["examinou"] = true
	mod(0, -5, 0)
	_say("examinar")


func _a_beber() -> void:
	flags["bebeu"] = true
	mod(-1, -10, -70)
	_say("beber")


func _a_esconder() -> void:
	flags["escondeu"] = true
	julian.position = Vector3(6.75, 0.36, 0.55)
	julian.rotation_degrees = Vector3(0, 90, 0)
	julian_it.pos = Vector3(6.75, 0.6, 1.1)
	mod(0, -5, 0)
	_say("esconder")


func _a_lencol() -> void:
	flags["lencol"] = true
	sheet_blood.visible = false
	_say("lencol")


func _a_bolsa() -> void:
	flags["bolsa"] = true
	bag.visible = false
	_say("bolsa")


func _a_espelho() -> void:
	flags["espelho"] = true
	mod(0, -5, 0)
	_say("espelho")


func _a_pulso() -> void:
	flags["pulso"] = true
	_say("pulso")


# --- Sala ---

func _a_taca() -> void:
	flags["taca"] = true
	lip_glass.visible = false
	_say("taca")


func _a_convite() -> void:
	flags["convite"] = true
	_say("convite")


func _a_quadro() -> void:
	flags["quadro"] = true
	_say("quadro")


func _a_colecao() -> void:
	_say("colecao")


func _a_musica() -> void:
	flags["musica"] = true
	_say("musica")


# --- Escritório ---

func _a_gravacao() -> void:
	flags["viu"] = true
	mod(0, -5, 0)
	_say("gravacao")


func _a_apagar() -> void:
	flags["apagou"] = true
	_say("apagar")


func _a_caderno() -> void:
	flags["caderno"] = true
	_say("caderno")


# ---------- saídas e crise ----------

func _x_elevador() -> void:
	_exit("elevador")


func _x_escada() -> void:
	_exit("escada")


func _x_sacada() -> void:
	_exit("sacada")


func _exit(route: String) -> void:
	_fim_cftv()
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
	_fim_cftv()
	timer_on = false
	locked = true
	police_on = true
	exit_route = "capturada"
	if doors.has("Entrada") and not doors["Entrada"].open:
		toggle_door(doors["Entrada"])  # a polícia entra pela porta da frente
	_view(Vector3(7.4, 1.65, 14.5), Vector3(7.4, 1.3, 18.0))
	_crisis("porta")


func _crisis(who: String) -> void:
	if who != "porta":
		create_tween().tween_property(ui.fade, "color:a", 0.88, 0.6)
	falar("crise_" + who, func() -> void: _crisis_choice(who))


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
	ui.gesto(tr("DECIDE"), opts, func(i: int) -> void: _crisis_result(who, i), 10.0)


func _crisis_result(who: String, i: int) -> void:
	if i == 5:
		_jump()
		return
	if i < 0:
		witness = true
		mod(0, -10, 0)
		falar("congelou", _ending)
		return
	lineage = ["Andros", "Saparava", "Arcani", "Etemmu", "Janos"][i]
	match i:
		0:
			witness = true
			mod(-1 if who == "porteiro" else 0, -5, 0)
		1:
			mod(0, -5, 0)
		3:
			mod(0, -10, 0)
		4:
			witness = true
	falar("r_" + lineage.to_lower(), _ending)


func _jump() -> void:
	exit_route = "sacada"
	_view(Vector3(15.0, 1.75, 9.8), Vector3(22.0, -5.0, 9.0))
	falar("pulo", func() -> void: ui.qte(tr("QTE_JUMP"), 5, 0.8 + mente / 200.0, _jump_result))


func _jump_result(ok: bool) -> void:
	if ok:
		falar("pulo_ok", _ending)
	else:
		mod(0, -15, 0)
		flags["caiu"] = true
		falar("pulo_caiu", _ending)


func _ending() -> void:
	_fim_cftv()
	timer_on = false
	locked = true
	police_on = true
	_view(Vector3(15.6, 1.6, 10.5), Vector3(60.0, -8.0, 30.0))
	create_tween().tween_property(ui.fade, "color:a", 0.0, 1.2)
	falar("final", _summary)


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

func _view(pos: Vector3, at: Vector3, suave := true) -> void:
	# Close de cena: a câmera desliza até aqui. Com suave = false (fotos de teste), corta seco.
	view_cam.global_position = pos
	view_cam.look_at(at, Vector3.UP)
	view_cam.tween_resource.duration = 0.9 if suave else 0.01
	if view_cam.priority != 20:
		view_cam.priority = 20
	# a Clara some só quando a câmera chega (o close pode ficar dentro dela)
	_vista += 1
	var esta := _vista
	get_tree().create_timer(view_cam.tween_resource.duration).timeout.connect(func() -> void:
		if _vista == esta and view_cam.priority == 20:
			player.model.visible = false
	)


func _player_cam() -> void:
	_vista += 1
	if view_cam.priority != 0:
		view_cam.priority = 0
	player.model.visible = true


# ---------- construção do mundo ----------

func _inputs() -> void:
	var map := {
		"move_fwd": [KEY_W], "move_back": [KEY_S], "move_left": [KEY_A], "move_right": [KEY_D],
		"cam_left": [KEY_LEFT, KEY_Q], "cam_right": [KEY_RIGHT], "cam_up": [KEY_UP], "cam_down": [KEY_DOWN],
		"interact": [KEY_E], "run": [KEY_SHIFT],
	}
	for action in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


func _environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	moon = DirectionalLight3D.new()
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-32, 80, 0)  # vem do leste, pelo vidro da sacada
	moon.directional_shadow_max_distance = 30.0
	add_child(moon)


func set_look(on: bool) -> void:
	# Duas iluminações para comparar. A noir: pouca luz ambiente, luar frio cortado pela
	# persiana, abajures quentes com sombra, cor dessaturada. A antiga: tudo mais aceso.
	noir = on
	env.background_color = Color(0.008, 0.01, 0.022) if on else Color(0.02, 0.025, 0.05)
	env.ambient_light_color = Color(0.25, 0.3, 0.45) if on else Color(0.32, 0.35, 0.5)
	env.ambient_light_energy = 0.28 if on else 0.7
	env.tonemap_exposure = 1.0 if on else 1.1
	env.fog_light_color = Color(0.035, 0.045, 0.08) if on else Color(0.07, 0.08, 0.13)
	env.fog_density = 0.02 if on else 0.012
	env.glow_intensity = 0.9 if on else 0.7
	env.adjustment_enabled = on
	env.adjustment_saturation = 0.7
	env.adjustment_contrast = 1.1
	moon.light_color = Color(0.62, 0.72, 1.0) if on else Color(0.55, 0.65, 0.95)
	moon.light_energy = 1.5 if on else 0.4
	for lp in lamps:
		var l: OmniLight3D = lp[0]
		l.light_energy = lp[3] if on else lp[1]
		l.shadow_enabled = lp[4] if on else lp[2]
		l.visible = l.light_energy > 0.0
	noir_props.visible = on
	neon.visible = on
	if player != null:
		player.fill.light_energy = 0.07 if on else 0.25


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


func _mostrador_elevador() -> void:
	# números âmbar sobre a porta do elevador (o modelo só tem a placa acesa, sem números)
	andar_lbl = Label3D.new()
	andar_lbl.text = "1"
	andar_lbl.font_size = 48
	andar_lbl.pixel_size = 0.0022
	andar_lbl.modulate = Color(1.0, 0.62, 0.2)
	andar_lbl.outline_size = 0
	andar_lbl.position = Vector3(10.0, 2.4, 20.815)
	andar_lbl.rotation_degrees.y = 180.0   # de frente para o corredor
	add_child(andar_lbl)


func _cftv() -> void:
	# Quando as sirenes tocam: uma câmera de segurança do corredor aparece no canto da tela,
	# mostrando o elevador subindo e a porta do apartamento. Imagem pequena (320x180) para não
	# pesar; o filtro de TV antiga fica em shaders/cftv.gdshader.
	if cftv_vp != null:
		return
	cftv_vp = SubViewport.new()
	cftv_vp.size = Vector2i(320, 180)
	cftv_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(cftv_vp)
	var c := Camera3D.new()
	c.fov = 78
	cftv_vp.add_child(c)
	c.position = Vector3(3.6, 2.75, 18.35)
	c.look_at(Vector3(10.0, 1.1, 20.6), Vector3.UP)
	c.current = true
	ui.mostrar_pip(cftv_vp.get_texture(), "CAM 03 · 2F CORR")


func _fim_cftv() -> void:
	ui.esconder_pip()
	if cftv_vp != null:
		cftv_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _film() -> void:
	# fica abaixo da interface (camada 10): o texto continua nítido, só a imagem do jogo ganha o filtro
	film = CanvasLayer.new()
	film.layer = 5
	add_child(film)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/filme.gdshader")
	r.material = mat
	film.add_child(r)


func _doors(apt: Node3D, list: Array) -> void:
	# Cada folha vem do Blender fechada (Porta_<id>). Aqui ela ganha uma dobradiça que gira,
	# colisão e um ponto de interação: E abre e fecha.
	for d in list:
		var leaf: MeshInstance3D = apt.find_child("Porta_" + d["id"], true, false)
		if leaf == null:
			push_warning("porta não encontrada no modelo: " + d["id"])
			continue
		var hinge := Vector3(d["hinge"][0], 0.0, d["hinge"][1])
		var to := Vector3(d["to"][0], 0.0, d["to"][1])
		var body := AnimatableBody3D.new()
		body.collision_layer = 1 | WALL_LAYER
		body.position = hinge
		add_child(body)
		var box_g: AABB = leaf.global_transform * leaf.get_aabb()
		leaf.reparent(body)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = box_g.size
		cs.shape = sh
		cs.position = box_g.get_center() - hinge
		body.add_child(cs)
		# gira +90 ou -90 graus, o que levar a folha para o lado de "swing"
		var swing := Vector3(d["swing"][0], 0.0, d["swing"][1])
		var along := (to - hinge).normalized()
		var angle := 90.0 if along.rotated(Vector3.UP, PI / 2).dot(swing) > 0.0 else -90.0
		var door := {"body": body, "open": false, "angle": angle, "locked": d.get("locked", false)}
		doors[d["id"]] = door
		var it := add_it("", (hinge + to) / 2.0 + Vector3(0, 1.0, 0), [], [], 1.25)
		it["door"] = door


func toggle_door(door: Dictionary, fast := false) -> void:
	door.open = not door.open
	var target: float = door.angle if door.open else 0.0
	var body: AnimatableBody3D = door.body
	if fast:
		body.rotation_degrees.y = target
		return
	create_tween().tween_property(body, "rotation_degrees:y", target, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _glass_no_shadow(n: Node) -> void:
	# vidro transparente não deve bloquear o luar (senão a luz só entra pela porta da sacada)
	if n is MeshInstance3D and n.mesh != null:
		for s in n.mesh.get_surface_count():
			var mat: Material = n.get_active_material(s)
			if mat is BaseMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_glass_no_shadow(c)


func lamp(pos: Vector3, c: Color, energy: float, rng: float, shadow: bool, noir_energy: float, noir_shadow: bool) -> void:
	lamps.append([light(pos, c, energy, rng, shadow), energy, shadow, noir_energy, noir_shadow])


func _noir_props() -> void:
	noir_props = Node3D.new()
	add_child(noir_props)
	# persiana no vidro da sacada (parede leste da sala): o luar entra em faixas pelo chão
	var slat := m(Color(0.32, 0.29, 0.25), 0.6)
	for span in [[7.0, 9.2], [10.4, 12.5]]:
		var w: float = span[1] - span[0]
		var y := 0.45
		while y < 3.12:
			box(Vector3(0.07, 0.03, w), Vector3(12.86, y, (span[0] + span[1]) / 2.0), slat, false, noir_props)
			y += 0.11
	# persiana da janela da suíte, com um feixe de luar frio cortado em faixas sobre a cama
	var y2 := 0.75
	while y2 < 3.12:
		box(Vector3(0.07, 0.03, 1.8), Vector3(12.88, y2, 3.5), slat, false, noir_props)
		y2 += 0.11
	var feixe := SpotLight3D.new()
	feixe.position = Vector3(15.2, 3.6, 3.5)
	feixe.light_color = Color(0.6, 0.7, 1.0)
	feixe.light_energy = 10.0
	feixe.spot_range = 12.0
	feixe.spot_angle = 22.0
	feixe.shadow_enabled = true
	noir_props.add_child(feixe)
	feixe.look_at_from_position(feixe.position, Vector3(10.3, 0.6, 2.2), Vector3.UP)
	# letreiro de neon no telhado do prédio vizinho, a leste da sacada
	box(Vector3(0.12, 0.7, 3.6), Vector3(19.1, -2.3, 9.75), glow(Color(1.0, 0.18, 0.4), 3.0), false, noir_props)
	for zz in [8.35, 11.15]:
		box(Vector3(0.06, 0.8, 0.06), Vector3(19.15, -2.75, zz), m(Color(0.05, 0.05, 0.05), 0.4, 0.7), false, noir_props)
	neon = light(Vector3(18.4, -2.1, 9.75), Color(1.0, 0.15, 0.35), 2.2, 14.0)


const WALL_LAYER := 2  # camada 2 (valor de bit) = paredes, vidros e portas: bloqueiam a "visão" das interações


func col(size: Vector3, pos: Vector3, wall := false) -> void:
	var sb := StaticBody3D.new()
	if wall:
		sb.collision_layer = 1 | WALL_LAYER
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
	_glass_no_shadow(apt)
	_doors(apt, lay["doors"])
	sheet_blood = apt.find_child("Mancha", true, false)
	bag = apt.find_child("Bolsa", true, false)
	lip_glass = apt.find_child("TacaBatom", true, false)
	# luzes: lamp(posição, cor, energia, alcance, sombra, energia noir, sombra noir)
	lamp(Vector3(9.1, 0.98, 0.45), Color(1.0, 0.68, 0.42), 1.3, 5.5, true, 1.5, true)  # abajur da suíte
	lamp(Vector3(11.9, 0.98, 0.45), Color(1.0, 0.68, 0.42), 0.6, 4.0, false, 0.0, false)
	lamp(Vector3(6.75, 2.7, 3.0), Color(0.75, 0.85, 1.0), 0.8, 4.5, false, 0.3, false)  # banheiro
	lamp(Vector3(7.7, 1.65, 11.9), Color(1.0, 0.7, 0.45), 1.4, 7.5, true, 1.6, true)  # luminária da sala
	lamp(Vector3(12.4, 1.65, 13.6), Color(1.0, 0.65, 0.4), 1.0, 6.0, false, 0.45, false)
	lamp(Vector3(6.4, 2.4, 10.5), Color(0.9, 0.2, 0.5), 0.8, 4.0, false, 0.6, false)  # bar
	lamp(Vector3(9.5, 2.65, 10.0), Color(1.0, 0.72, 0.45), 0.9, 7.0, false, 0.25, false)  # teto da sala
	lamp(Vector3(6.5, 2.45, 13.2), Color(1.0, 0.8, 0.6), 0.9, 2.6, false, 1.2, false)  # quadro da Élodie
	lamp(Vector3(2.05, 1.05, 0.75), Color(0.95, 0.85, 0.5), 1.0, 4.0, false, 1.5, true)  # luminária da mesa
	lamp(Vector3(2.75, 1.1, 1.1), Color(0.45, 0.6, 1.0), 0.6, 2.5, false, 0.8, false)  # monitor
	lamp(Vector3(3.0, 2.9, 7.5), Color(0.8, 0.85, 1.0), 0.6, 4.5, false, 0.12, false)  # circulação
	lamp(Vector3(7.25, 2.9, 16.0), Color(0.8, 0.9, 1.0), 1.1, 6.0, false, 0.25, false)  # teto do hall
	lamp(Vector3(10.9, 2.0, 15.9), Color(1.0, 0.75, 0.5), 0.6, 3.5, false, 0.8, true)  # pendentes da cozinha
	lamp(Vector3(5.5, 2.9, 19.5), Color(0.8, 0.95, 0.85), 0.9, 5.5, false, 0.28, true)  # corredor do prédio
	lamp(Vector3(10.5, 2.9, 19.5), Color(0.8, 0.95, 0.85), 0.9, 5.5, false, 0.2, false)
	for p in [Vector3(20, -2, 6), Vector3(21, -2, 13)]:
		var pl := light(p, Color(1, 0.1, 0.15) if police.size() == 0 else Color(0.15, 0.3, 1.0), 0.0, 16.0)
		police.append(pl)


func _wall_col(axis: String, at: float, a: float, b: float, y0: float, y1: float, t: float) -> void:
	if axis == "x":
		col(Vector3(b - a, y1 - y0, t), Vector3((a + b) / 2.0, (y0 + y1) / 2.0, at), true)
	else:
		col(Vector3(t, y1 - y0, b - a), Vector3(at, (y0 + y1) / 2.0, (a + b) / 2.0), true)


func _props() -> void:
	# Julian: boneco provisório até o personagem definitivo
	var black := m(Color(0.02, 0.02, 0.02), 0.3)
	julian = Node3D.new()
	julian.position = Vector3(9.95, 0.69, 1.3)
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
	julian_it = add_it("Julian", Vector3(9.95, 0.8, 1.6), [
		act("A_EXAM", 10, _a_examinar),
		act("A_DRINK", 15, _a_beber),
		act("A_HIDE", 40, _a_esconder),
	], [Vector3(11.4, 1.35, 2.3), Vector3(9.95, 0.7, 0.9)])
	add_it("T_SHEET", Vector3(10.9, 0.6, 2.4), [
		act("A_SHEET", 20, _a_lencol),
	])
	add_it("T_BAG", Vector3(11.85, 0.1, 2.25), [act("A_BAG", 5, _a_bolsa)], [], 1.3)
	add_it("T_MIRROR", Vector3(7.6, 1.6, 2.5), [
		act("A_MIRROR", 10, _a_espelho),
		act("A_PULSE", 5, _a_pulso),
	], [Vector3(7.1, 1.62, 2.65), Vector3(7.95, 1.62, 2.5)])
	add_it("T_GLASS", Vector3(9.4, 0.5, 9.75), [act("A_GLASS", 10, _a_taca)], [], 1.4)
	add_it("T_INV", Vector3(7.6, 0.6, 7.0), [act("A_INV", 5, _a_convite)], [Vector3(7.6, 1.3, 7.6), Vector3(7.6, 0.6, 7.0)], 1.4)
	add_it("T_PAINT", Vector3(6.6, 1.6, 13.2), [act("A_PAINT", 10, _a_quadro)], [Vector3(8.0, 1.7, 13.2), Vector3(6.1, 1.72, 13.2)], 2.0)
	add_it("T_COLL", Vector3(11.45, 1.6, 7.0), [act("A_COLL", 5, _a_colecao)], [], 1.6)
	add_it("T_SPEAKER", Vector3(12.4, 0.8, 7.7), [act("A_SPEAKER", 3, _a_musica)], [], 1.4)
	add_it("T_PC", Vector3(2.75, 1.0, 1.5), [
		act("A_REC", 15, _a_gravacao, {"cond": func() -> bool: return not flags.has("apagou")}),
		act("A_ERASE", 30, _a_apagar),
	], [Vector3(2.75, 1.3, 1.75), Vector3(2.75, 1.03, 0.75)], 1.4)
	add_it("T_NOTE", Vector3(3.35, 0.8, 1.5), [act("A_NOTE", 10, _a_caderno)], [Vector3(3.35, 1.4, 1.6), Vector3(3.35, 0.8, 1.15)], 1.1)
	add_it("T_ELEV", Vector3(10.0, 1.0, 20.4), [act("A_ELEV", 0, _x_elevador)], [], 1.5)
	add_it("T_STAIRS", Vector3(12.4, 1.0, 19.5), [act("A_STAIRS", 0, _x_escada)], [], 1.5)
	add_it("T_RAIL", Vector3(15.4, 1.0, 9.8), [act("A_RAIL", 0, _x_sacada)], [], 1.6)


## label e title são chaves de textos.csv: a tradução é feita na hora de mostrar, porque o
## idioma só é escolhido depois que a cena já foi montada.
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
		# metade ao sul, metade a leste (o lado da sacada)
		var x := randf_range(-70.0, 90.0)
		var z := randf_range(28.0, 140.0)
		if i % 2 == 0:
			x = randf_range(36.0, 150.0)
			z = randf_range(-70.0, 90.0)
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
	box(Vector3(12, 70, 10), Vector3(25, -38, 9.75), m(Color(0.1, 0.08, 0.08)), false)
	var iron := m(Color(0.05, 0.05, 0.05), 0.4, 0.7)
	for k in 4:
		box(Vector3(1.2, 0.05, 3.0), Vector3(18.4, -2.2 - k * 3.0, 10.25), iron, false)
	box(Vector3(60, 0.1, 60), Vector3(30, -62, 30), m(Color(0.03, 0.03, 0.04)), false)


func _rain() -> void:
	var p := CPUParticles3D.new()
	p.amount = 2200
	p.lifetime = 1.4
	p.preprocess = 1.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9, 0.5, 18)
	p.position = Vector3(25, 7, 10)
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
	p2.position = Vector3(14.5, 7, 9.75)
	p2.emission_box_extents = Vector3(1.5, 0.5, 2.75)
	p2.amount = 500
	add_child(p2)
