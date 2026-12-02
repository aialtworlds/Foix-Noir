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
	var tw := create_tween()
	tw.tween_property(ui.fade, "color:a", 0.0, 5.0)
	ui.say([
		"Dizem que a gente vê a vida passar diante dos olhos quando morre.",
		"Eu não vi nada. Acordei com a chuva... e com o gosto de alguém na boca.",
		"Ele está deitado ao meu lado. Olhos abertos, olhando um teto que não vê mais.",
		"Do outro lado da parede, um vizinho grita ao telefone: \"Uma briga, sim, na cobertura. Mandem alguém.\"",
		"Seis minutos. Talvez menos.",
	], _start)


func _start() -> void:
	_player_cam()
	locked = false
	ui.say([
		"Primeira regra de quem acorda ao lado de um morto: não grite.",
		"Segunda: descubra quem você é antes que outra pessoa decida isso por você.",
	], func() -> void:
		timer_on = true
		ui.hint("WASD: andar   ·   Setas ou mouse: câmera (clique para capturar)   ·   E: interagir   ·   Cada ação custa segundos")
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
			ui.say(["Luzes vermelhas e azuis pintam o teto. As sirenes pararam lá embaixo."])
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
	labels.append("Voltar")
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
			ui.busy("— %d segundos —" % a.cost, 0.9, a.fn)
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
	ui.set_stat("Humanidade", hum, 10, Color(0.85, 0.82, 0.75))
	ui.set_stat("Mente", mente, 100, Color(0.45, 0.6, 0.95))
	ui.set_stat("Fome", fome, 100, Color(0.6, 0.06, 0.12))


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
		"sala": ["A festa morreu antes de mim. Taças pela metade, cadeiras fora do lugar, um jazz que ninguém mais escuta."],
		"escritorio": ["O escritório de um homem que guardava segredos em papel. Os mais perigosos."],
		"hall": ["A saída. Um elevador, uma escada de serviço. Nenhum dos dois parece seguro."],
		"sacada": ["Chuva fria no rosto. Eu deveria sentir frio. Não sinto.", "Lá embaixo, Baton Rouge brilha como uma ferida que não fecha."],
	}
	ui.say(lines[z])


# --- Suíte ---

func _a_examinar() -> void:
	flags["examinou"] = true
	mod(0, -5, 0)
	_say([
		"A carteira diz Julian Thibodeaux. O cartão de visitas diz \"colecionador\". Quarenta e poucos anos, gravata afrouxada de quem esperava uma noite longa.",
		"Duas marcas no pescoço. Pequenas, limpas, precisas. Ninguém morre assim por acidente.",
		"O pior é que eu sei exatamente o que elas são.",
	])


func _a_beber() -> void:
	flags["bebeu"] = true
	mod(-1, -10, -70)
	_say([
		"Digo a mim mesma que é só para entender. Mentira.",
		"O sangue dele está frio e espesso, e mesmo assim é a melhor coisa que já provei. Pelo menos que eu lembre.",
		"Quando paro, minhas mãos estão firmes pela primeira vez esta noite. Odeio isso.",
	])


func _a_esconder() -> void:
	flags["escondeu"] = true
	julian.position = Vector3(9.55, 0.36, 3.5)
	julian.rotation_degrees = Vector3(0, 90, 0)
	julian_it.pos = Vector3(9.55, 0.6, 3.0)
	mod(0, -5, 0)
	_say([
		"Ele pesa mais morto do que deveria pesar vivo. Ou eu é que estou mais forte.",
		"A cortina do box fecha como uma pálpebra.",
	])


func _a_lencol() -> void:
	flags["lencol"] = true
	sheet_blood.visible = false
	_say([
		"Enrolo o lençol como quem dobra uma bandeira depois do enterro.",
		"Sangue demais para uma pessoa só. Ou ele sangrou muito, ou não era só dele.",
	])


func _a_bolsa() -> void:
	flags["bolsa"] = true
	bag.visible = false
	_say([
		"Uma bolsa pequena, preta, cara. Dentro: batom vermelho, dinheiro trocado, nenhum documento.",
		"E um celular. Morto. Como eu.",
		"Se alguém aqui tem respostas, está sem bateria.",
	])


func _a_espelho() -> void:
	flags["espelho"] = true
	mod(0, -5, 0)
	_say([
		"Uma mulher pálida me encara de volta. Cabelo escuro, vestido vinho, um borrão de batom no canto da boca.",
		"Abro a boca. Os caninos estão mais longos do que deveriam. Afiados como uma promessa.",
		"Eu teria gostado dela. Teria tido medo dela também.",
	])


func _a_pulso() -> void:
	flags["pulso"] = true
	_say([
		"Dois dedos no pescoço. Espero.",
		"Nada. A pele está fria como o mármore da pia.",
		"Morta, então. Mas morta não deveria ter fome.",
	])


# --- Sala ---

func _a_taca() -> void:
	flags["taca"] = true
	lip_glass.visible = false
	_say([
		"Uma taça com a marca exata da minha boca. Quem bebeu aqui ainda tinha um nome.",
		"Guardo na bolsa." if flags.has("bolsa") else "Escondo no decote. Elegância é para quem tem tempo.",
	])


func _a_convite() -> void:
	flags["convite"] = true
	_say([
		"Papel grosso, letras douradas: \"Uma noite em honra ao Barão. Traje escuro. Discrição absoluta.\"",
		"Barão. De quê? A palavra tem cheiro de coisa antiga.",
	])


func _a_quadro() -> void:
	flags["quadro"] = true
	_say([
		"Uma mulher de costas, na chuva, num vestido vinho. O meu vestido.",
		"Alguém me pintou indo embora. Talvez seja isso que eu fiz a vida inteira.",
		"No canto, em tinta escura: \"Élodie. New Orleans.\"",
	])


func _a_colecao() -> void:
	_say([
		"Dezenas de quadros. Julian colecionava coisas bonitas e caras.",
		"Eu provavelmente era uma delas.",
	])


func _a_musica() -> void:
	flags["musica"] = true
	_say([
		"O jazz morre no meio de um solo de trompete.",
		"O silêncio é pior. Agora dá para ouvir a cidade, e a cidade está vindo.",
	])


# --- Escritório ---

func _a_gravacao() -> void:
	flags["viu"] = true
	mod(0, -5, 0)
	_say([
		"Câmera do hall, 22:40. Uma mulher entra de braço com Julian. Rindo. Vestido vinho.",
		"Sou eu. Viva, corada, rindo de alguma piada que nunca vou lembrar.",
		"Ela ria. Eu não lembro de ter rido nunca.",
	])


func _a_apagar() -> void:
	flags["apagou"] = true
	_say([
		"Selecionar tudo. Excluir. Confirmar.",
		"É estranho apagar a única prova de que um dia eu fui feliz.",
	])


func _a_caderno() -> void:
	flags["caderno"] = true
	_say([
		"A letra de Julian é elegante e apressada.",
		"\"Comprar o retrato de É. a qualquer preço. A moça do quadro esteve aqui. Ela não lembra de mim.\"",
		"Não lembra de mim. Ele escreveu isso antes ou depois de eu esquecer?",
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
			ui.busy("Seis andares de escada de serviço", 1.6, func() -> void: _crisis("porteiro"))
		"elevador":
			ui.busy("O elevador desce devagar demais", 1.6, func() -> void: _crisis("policial"))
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
		"porteiro": ["No saguão de serviço, o porteiro noturno ergue os olhos do celular. Um senhor de cabelo branco.", "\"Moça? A senhora não tinha subido com o seu Thibodeaux?\" Ele me reconhece. Ele vai lembrar."],
		"policial": ["As portas do elevador se abrem no térreo. Um policial jovem, encharcado, mão no coldre.", "\"Senhora, parada aí. Desceu da cobertura?\""],
		"porta": ["Tarde demais. As portas do elevador se abrem no hall. Botas no mármore.", "\"Polícia de Baton Rouge! Ninguém se mexe!\""],
	}
	if who != "porta":
		create_tween().tween_property(ui.fade, "color:a", 0.88, 0.6)
	ui.say(intro[who], func() -> void: _crisis_choice(who))


func _crisis_choice(who: String) -> void:
	var opts := [
		"Avançar e tirá-lo do caminho   [Andros]",
		"Encará-lo até ele duvidar do que vê   [Saparava]",
		"Ordenar \"esqueça\" com uma voz que não é minha   [Arcani]",
		"Ouvir o morto lá em cima sussurrar o caminho livre   [Etemmu]",
		("Sorrir e oferecer o dinheiro da bolsa   [Janos]" if flags.has("bolsa") else "Sorrir e oferecer um acordo   [Janos]"),
	]
	if who == "porta":
		opts.append("Correr para a sacada e saltar")
	ui.choose("Decida. Agora.", opts, func(i: int) -> void: _crisis_result(who, i), 10.0)


func _crisis_result(who: String, i: int) -> void:
	if i == 5:
		_jump()
		return
	if i < 0:
		witness = true
		mod(0, -10, 0)
		ui.say([
			"Eu congelo. Ele me olha, eu olho de volta, e por um segundo eterno nenhum de nós é nada.",
			"Depois eu corro. Ele vai lembrar do meu rosto pelo resto da vida.",
		], _ending)
		return
	lineage = ["Andros", "Saparava", "Arcani", "Etemmu", "Janos"][i]
	var lines: Array
	match i:
		0:
			witness = true
			mod(-1 if who == "porteiro" else 0, -5, 0)
			lines = ["Não lembro de decidir. Num instante ele está na minha frente; no outro, está no chão, gemendo, e eu já estou na rua.", "Minhas mãos não tremem. Deveriam."]
		1:
			mod(0, -5, 0)
			lines = ["Eu sorrio, e o sorriso não é meu. Os olhos dele vacilam, procurando algo que não está ali.", "Quando ele pisca, eu já fui embora. Ele vai jurar que viu um fantasma."]
		2:
			lines = ["\"Esqueça.\" A palavra sai com gosto de ferro.", "Ele obedece como quem cai no sono em pé. Saio pela porta da frente."]
		3:
			mod(0, -10, 0)
			lines = ["Uma voz fria, vinda de cima, sussurra no meu ouvido: \"À esquerda. Pela garagem.\"", "Julian. Eu obedeço a um morto, e o morto tem razão."]
		4:
			witness = true
			lines = ["\"O senhor nunca me viu.\" Notas amassadas trocam de mão." if flags.has("bolsa") else "\"Ninguém precisa saber de nada. Todo mundo ganha.\" Ele hesita, e hesitar já é aceitar.", "Tudo tem preço. Sei disso melhor do que deveria."]
	ui.say(lines, _ending)


func _jump() -> void:
	exit_route = "sacada"
	_view(Vector3(1.4, 1.75, 18.6), Vector3(-6.0, -5.0, 23.0))
	ui.say([
		"Seis metros até a escada de incêndio do prédio vizinho. A chuva deixa tudo escorregadio.",
		"Uma pessoa viva não tentaria isso.",
	], func() -> void: ui.qte("SALTE", 5, 0.8 + mente / 200.0, _jump_result))


func _jump_result(ok: bool) -> void:
	if ok:
		_ending_after(["Aterrisso no ferro molhado com um estalo que deveria ter quebrado algo em mim. Não quebrou."])
	else:
		mod(0, -15, 0)
		flags["caiu"] = true
		_ending_after(["Meus dedos escorregam. O mundo gira.", "Bato no asfalto do beco. Algo estala. Levanto mesmo assim, e isso é o que mais me assusta."])


func _ending_after(lines: Array) -> void:
	ui.say(lines, _ending)


func _ending() -> void:
	timer_on = false
	locked = true
	police_on = true
	_view(Vector3(7.0, 1.6, 19.6), Vector3(16.0, -8.0, 60.0))
	create_tween().tween_property(ui.fade, "color:a", 0.0, 1.2)
	var known := _police_knows()
	var lines := ["A chuva de Baton Rouge não lava nada. Só espalha."]
	if known.size() <= 1:
		lines.append("Saí limpa. Ou quase. Limpa é uma palavra que não sei se ainda me serve.")
	elif known.size() <= 3:
		lines.append("Deixei pedaços de mim lá em cima. Alguém vai juntá-los.")
	else:
		lines.append("Deixei para trás uma trilha que até um cego seguiria.")
	if flags.has("quadro"):
		lines.append("Élodie. New Orleans. É tudo o que eu tenho. É mais do que eu tinha quando acordei.")
	else:
		lines.append("Não tenho nome, nem rumo. Só fome.")
	ui.say(lines, _summary)


func _police_knows() -> Array:
	var k := []
	if not flags.has("apagou"):
		k.append("Seu rosto, nas câmeras do prédio.")
	if not flags.has("bolsa"):
		k.append("Sua bolsa e seu celular, esquecidos perto da cama.")
	if not flags.has("taca"):
		k.append("Uma taça com o seu batom e o seu DNA.")
	if not flags.has("escondeu"):
		k.append("O corpo exposto, com marcas que vão virar manchete.")
	if not flags.has("lencol"):
		k.append("Um lençol encharcado de sangue.")
	if witness:
		k.append("Uma testemunha que viu você sair.")
	return k


func _summary() -> void:
	var bb := "[font_size=34][color=#cc2a3d]Fim da Cena 1: Despertar[/color][/font_size]\n\n"
	bb += "[b]O que a polícia sabe[/b]\n"
	var known := _police_knows()
	if known.is_empty():
		bb += "Nada. Por enquanto.\n"
	for k in known:
		bb += "  •  " + k + "\n"
	bb += "\n[b]O que Clara descobriu[/b]\n"
	var found := {
		"examinou": "O morto se chama Julian Thibodeaux, colecionador.",
		"espelho": "Ela tem presas.",
		"pulso": "Ela não tem pulso.",
		"convite": "A festa era \"em honra ao Barão\".",
		"quadro": "Um quadro de Élodie, de New Orleans, mostra Clara de costas.",
		"viu": "Ela chegou viva à festa, às 22:40, de braço com Julian.",
		"caderno": "Julian já a conhecia, e sabia que ela não lembrava dele.",
	}
	var any := false
	for f in found:
		if flags.has(f):
			bb += "  •  " + found[f] + "\n"
			any = true
	if not any:
		bb += "  Quase nada.\n"
	var route := {"escada": "escada de serviço", "elevador": "elevador", "sacada": "salto da sacada", "capturada": "cercada pela polícia"}
	bb += "\n[b]Saída:[/b] " + route.get(exit_route, exit_route) + ("  (caiu no beco)" if flags.has("caiu") else "") + "\n"
	bb += "[b]Linhagem que despertou (provisório):[/b] " + (lineage if lineage != "" else "nenhuma, ainda") + "\n"
	bb += "[b]Humanidade[/b] %d/10    [b]Mente[/b] %d    [b]Fome[/b] %d\n" % [hum, int(mente), int(fome)]
	bb += "[b]Tempo restante[/b] %d s\n" % maxi(0, int(time_left))
	bb += "\n[i][color=#9a9095]Versão de bloqueio: formas simples no lugar dos modelos definitivos.[/color][/i]"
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


func wall_x(z: float, x0: float, x1: float, gaps: Array, mat: Material) -> void:
	var cuts := [x0]
	for g in gaps:
		cuts.append(g[0])
		cuts.append(g[1])
	cuts.append(x1)
	for i in range(0, cuts.size(), 2):
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		if b - a > 0.01:
			box(Vector3(b - a, H, WALL_T), Vector3((a + b) / 2.0, H / 2.0, z), mat)
	for g in gaps:
		box(Vector3(g[1] - g[0], H - 2.3, WALL_T), Vector3((g[0] + g[1]) / 2.0, 2.3 + (H - 2.3) / 2.0, z), mat)


func wall_z(x: float, z0: float, z1: float, gaps: Array, mat: Material) -> void:
	var cuts := [z0]
	for g in gaps:
		cuts.append(g[0])
		cuts.append(g[1])
	cuts.append(z1)
	for i in range(0, cuts.size(), 2):
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		if b - a > 0.01:
			box(Vector3(WALL_T, H, b - a), Vector3(x, H / 2.0, (a + b) / 2.0), mat)
	for g in gaps:
		box(Vector3(WALL_T, H - 2.3, g[1] - g[0]), Vector3(x, 2.3 + (H - 2.3) / 2.0, (g[0] + g[1]) / 2.0), mat)


func _level() -> void:
	var wood := m(Color(0.16, 0.09, 0.06), 0.55)
	var tile := m(Color(0.55, 0.56, 0.6), 0.3)
	var marble := m(Color(0.42, 0.40, 0.38), 0.25)
	var stone := m(Color(0.16, 0.17, 0.19), 0.15)
	var suite_w := m(Color(0.20, 0.10, 0.12))
	var sala_w := m(Color(0.13, 0.16, 0.16))
	var office_w := m(Color(0.17, 0.12, 0.08))
	var hall_w := m(Color(0.30, 0.29, 0.27))
	var bath_w := m(Color(0.45, 0.47, 0.5), 0.4)
	# pisos
	box(Vector3(8, 0.1, 7), Vector3(4, -0.05, 3.5), wood)
	box(Vector3(3, 0.1, 4), Vector3(9.5, -0.05, 2), tile)
	box(Vector3(14, 0.1, 10), Vector3(7, -0.05, 12), wood)
	box(Vector3(6, 0.1, 5), Vector3(17, -0.05, 9.5), wood)
	box(Vector3(6, 0.1, 5), Vector3(17, -0.05, 14.5), marble)
	box(Vector3(14, 0.1, 3), Vector3(7, -0.05, 18.5), stone)
	# teto
	box(Vector3(20.3, 0.1, 17.3), Vector3(10, H + 0.05, 8.5), m(Color(0.08, 0.08, 0.09)), false)
	# suíte e banheiro
	wall_x(0.0, 0.0, 11.0, [], suite_w)
	wall_z(0.0, 0.0, 7.0, [], suite_w)
	wall_z(8.0, 0.0, 7.0, [[1.2, 2.3]], suite_w)
	wall_z(11.0, 0.0, 4.0, [], bath_w)
	wall_x(4.0, 8.0, 11.0, [], bath_w)
	wall_x(7.0, 0.0, 14.0, [[3.0, 4.3]], sala_w)
	# sala
	wall_z(0.0, 7.0, 17.0, [], sala_w)
	wall_z(14.0, 7.0, 17.0, [[8.6, 9.8], [14.0, 15.2]], sala_w)
	# vidraça da sala para a sacada (porta de correr aberta)
	var g := glass()
	box(Vector3(6.0, H, 0.05), Vector3(3.0, H / 2.0, 17.0), g)
	box(Vector3(6.4, H, 0.05), Vector3(10.8, H / 2.0, 17.0), g)
	for x in [0.0, 6.0, 7.6, 14.0]:
		box(Vector3(0.08, H, 0.08), Vector3(x, H / 2.0, 17.0), m(Color(0.05, 0.05, 0.05), 0.3, 0.8))
	# escritório e hall
	wall_x(7.0, 14.0, 20.0, [], office_w)
	wall_z(20.0, 7.0, 17.0, [], hall_w)
	wall_x(12.0, 14.0, 20.0, [], office_w)
	wall_x(17.0, 14.0, 20.0, [], hall_w)
	# sacada: parapeito de vidro
	var rail := m(Color(0.05, 0.05, 0.05), 0.3, 0.8)
	box(Vector3(14, 1.05, 0.05), Vector3(7, 0.525, 20.0), g)
	box(Vector3(0.05, 1.05, 3), Vector3(0.0, 0.525, 18.5), g)
	box(Vector3(0.05, 1.05, 3), Vector3(14.0, 0.525, 18.5), g)
	box(Vector3(14, 0.05, 0.08), Vector3(7, 1.07, 20.0), rail, false)
	box(Vector3(0.08, 0.05, 3), Vector3(0.0, 1.07, 18.5), rail, false)
	# luzes
	light(Vector3(2.6, 0.95, 0.45), Color(1.0, 0.68, 0.42), 1.3, 5.5, true)
	light(Vector3(5.5, 0.95, 0.45), Color(1.0, 0.68, 0.42), 0.6, 4.0)
	light(Vector3(9.5, 2.7, 2.0), Color(0.75, 0.85, 1.0), 0.8, 4.5)
	light(Vector3(1.0, 1.7, 8.0), Color(1.0, 0.7, 0.45), 1.4, 7.5, true)
	light(Vector3(12.6, 1.5, 15.8), Color(1.0, 0.65, 0.4), 1.0, 6.0)
	light(Vector3(0.7, 2.4, 10.5), Color(0.9, 0.2, 0.5), 0.7, 4.0)
	light(Vector3(16.2, 1.2, 7.6), Color(0.95, 0.85, 0.5), 1.0, 4.0)
	light(Vector3(17.0, 1.15, 8.1), Color(0.45, 0.6, 1.0), 0.6, 2.5)
	light(Vector3(17.0, 3.0, 14.5), Color(0.8, 0.9, 1.0), 1.1, 6.0)
	for p in [Vector3(4, -2, 23), Vector3(10, -2, 24)]:
		var pl := light(p, Color(1, 0.1, 0.15) if police.size() == 0 else Color(0.15, 0.3, 1.0), 0.0, 16.0)
		police.append(pl)


func _props() -> void:
	var dark_wood := m(Color(0.08, 0.05, 0.035), 0.5)
	var linen := m(Color(0.78, 0.76, 0.74), 0.9)
	var blood := m(Color(0.25, 0.01, 0.03), 0.3)
	var leather := m(Color(0.07, 0.04, 0.035), 0.45)
	var brass := m(Color(0.75, 0.55, 0.25), 0.3, 0.9)
	var black := m(Color(0.02, 0.02, 0.02), 0.3)
	var shade := glow(Color(1.0, 0.75, 0.5), 1.2)

	# --- Suíte ---
	box(Vector3(2.2, 0.45, 2.3), Vector3(4.0, 0.225, 1.25), dark_wood)
	box(Vector3(2.1, 0.2, 2.2), Vector3(4.0, 0.55, 1.25), linen, false)
	box(Vector3(2.4, 1.3, 0.12), Vector3(4.0, 0.65, 0.08), m(Color(0.18, 0.05, 0.07), 0.7))
	for x in [3.45, 4.55]:
		box(Vector3(0.7, 0.14, 0.4), Vector3(x, 0.72, 0.4), linen, false)
	sheet_blood = cyl(0.5, 0.01, Vector3(3.75, 0.656, 1.15), blood)
	for x in [2.6, 5.4]:
		box(Vector3(0.5, 0.5, 0.45), Vector3(x, 0.25, 0.35), dark_wood)
		cyl(0.06, 0.3, Vector3(x, 0.65, 0.35), brass)
		cyl(0.12, 0.2, Vector3(x, 0.88, 0.35), shade, null, 0.17)
	box(Vector3(1.6, 0.9, 0.5), Vector3(1.2, 0.45, 6.6), dark_wood)
	box(Vector3(0.9, 0.8, 0.9), Vector3(6.8, 0.4, 5.6), m(Color(0.25, 0.08, 0.1), 0.8))
	box(Vector3(2.6, 0.02, 1.8), Vector3(4.0, 0.01, 3.3), m(Color(0.15, 0.13, 0.14)), false)
	# Julian
	julian = Node3D.new()
	julian.position = Vector3(3.45, 0.66, 1.3)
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
	bag = box(Vector3(0.3, 0.18, 0.12), Vector3(5.35, 0.09, 2.25), black, false)
	# banheiro
	box(Vector3(1.8, 0.6, 0.85), Vector3(9.55, 0.3, 3.5), m(Color(0.88, 0.88, 0.86), 0.2))
	box(Vector3(1.6, 0.05, 0.65), Vector3(9.55, 0.61, 3.5), m(Color(0.6, 0.65, 0.7), 0.1), false)
	box(Vector3(0.45, 0.85, 0.6), Vector3(10.75, 0.425, 1.8), m(Color(0.85, 0.85, 0.85), 0.2))
	box(Vector3(0.02, 0.9, 0.75), Vector3(10.91, 1.65, 1.8), m(Color(0.7, 0.75, 0.8), 0.02, 1.0), false)

	# --- Sala ---
	var velvet := m(Color(0.12, 0.05, 0.07), 0.9)
	box(Vector3(2.6, 0.45, 0.9), Vector3(5.0, 0.225, 12.6), velvet)
	box(Vector3(2.6, 0.5, 0.2), Vector3(5.0, 0.7, 13.0), velvet, false)
	box(Vector3(1.4, 0.4, 0.75), Vector3(5.0, 0.2, 11.3), m(Color(0.04, 0.04, 0.05), 0.1, 0.4))
	box(Vector3(4.0, 0.02, 3.0), Vector3(5.0, 0.01, 11.8), m(Color(0.22, 0.08, 0.06), 0.95), false)
	var wine_glass := m(Color(0.75, 0.8, 0.85), 0.1, 0.2)
	for p in [Vector3(4.6, 0.48, 11.2), Vector3(5.3, 0.48, 11.45), Vector3(5.6, 0.48, 11.1)]:
		cyl(0.035, 0.16, p, wine_glass)
	lip_glass = cyl(0.035, 0.16, Vector3(4.9, 0.48, 11.05), wine_glass)
	cyl(0.037, 0.015, Vector3(0, 0.08, 0), m(Color(0.7, 0.03, 0.08), 0.4), lip_glass)
	box(Vector3(0.6, 0.6, 0.6), Vector3(8.6, 0.3, 7.6), dark_wood)
	box(Vector3(0.22, 0.01, 0.15), Vector3(8.6, 0.605, 7.6), m(Color(0.9, 0.86, 0.75)), false)
	# poltronas viradas, cacos
	var chair := box(Vector3(0.8, 0.8, 0.8), Vector3(7.6, 0.4, 13.8), velvet)
	chair.rotation_degrees = Vector3(0, 35, 80)
	for i in 8:
		box(Vector3(0.05, 0.01, 0.04), Vector3(7.0 + randf() * 0.8, 0.01, 12.6 + randf() * 0.8), wine_glass, false)
	# bar com neon
	box(Vector3(0.7, 1.1, 3.2), Vector3(0.6, 0.55, 10.5), dark_wood)
	box(Vector3(0.05, 0.05, 2.6), Vector3(0.12, 2.4, 10.5), glow(Color(0.95, 0.2, 0.55), 3.0), false)
	for i in 6:
		cyl(0.04, 0.3, Vector3(0.45 + randf() * 0.3, 1.25, 9.2 + i * 0.45), m(Color(0.2 + randf() * 0.4, 0.1, 0.05, 1), 0.1, 0.2))
	# caixa de som
	box(Vector3(0.45, 1.1, 0.4), Vector3(13.5, 0.55, 7.6), black)
	box(Vector3(0.06, 0.06, 0.01), Vector3(13.5, 0.95, 7.81), glow(Color(0.3, 0.9, 0.5), 3.0), false)
	# quadros
	var frame := m(Color(0.45, 0.32, 0.12), 0.4, 0.6)
	box(Vector3(0.06, 1.5, 1.2), Vector3(0.1, 1.75, 13.6), frame, false)
	var el := box(Vector3(0.02, 1.3, 1.0), Vector3(0.14, 1.75, 13.6), _elodie_mat(), false)
	el.name = "QuadroElodie"
	for i in 4:
		var zx := 8.8 + i * 1.3
		box(Vector3(1.0, 0.8, 0.05), Vector3(zx, 1.8, 7.1), frame, false)
		box(Vector3(0.88, 0.68, 0.02), Vector3(zx, 1.8, 7.13), _abstract_mat(i), false)
	box(Vector3(0.05, 1.0, 1.6), Vector3(13.9, 1.8, 11.5), frame, false)
	box(Vector3(0.02, 0.88, 1.48), Vector3(13.87, 1.8, 11.5), _abstract_mat(7), false)
	# luminárias de chão
	cyl(0.02, 1.6, Vector3(1.0, 0.8, 8.0), brass)
	cyl(0.18, 0.3, Vector3(1.0, 1.7, 8.0), shade, null, 0.25)
	cyl(0.02, 1.4, Vector3(12.6, 0.7, 15.8), brass)
	cyl(0.16, 0.28, Vector3(12.6, 1.5, 15.8), shade, null, 0.22)
	# plantas e sacada
	for p in [Vector3(13.4, 0, 16.4), Vector3(0.6, 0, 16.4)]:
		cyl(0.25, 0.5, p + Vector3(0, 0.25, 0), m(Color(0.1, 0.1, 0.1)))
		var leaves := SphereMesh.new()
		leaves.radius = 0.45
		leaves.height = 0.9
		mesh(leaves, p + Vector3(0, 0.95, 0), m(Color(0.05, 0.12, 0.07)))
	for x in [4.0, 10.0]:
		box(Vector3(0.7, 0.35, 1.8), Vector3(x, 0.175, 18.6), m(Color(0.12, 0.12, 0.13), 0.2))

	# --- Escritório ---
	box(Vector3(1.8, 0.78, 0.85), Vector3(17.0, 0.39, 8.0), dark_wood)
	box(Vector3(0.7, 0.45, 0.05), Vector3(17.0, 1.03, 7.75), black, false)
	box(Vector3(0.64, 0.39, 0.01), Vector3(17.0, 1.03, 7.78), glow(Color(0.35, 0.5, 0.75), 1.4), false)
	box(Vector3(0.25, 0.03, 0.33), Vector3(17.6, 0.795, 8.15), m(Color(0.35, 0.1, 0.08)), false)
	box(Vector3(0.55, 0.9, 0.55), Vector3(17.0, 0.45, 8.85), leather)
	cyl(0.015, 0.4, Vector3(16.3, 0.98, 7.7), brass)
	cyl(0.1, 0.12, Vector3(16.3, 1.2, 7.7), glow(Color(0.4, 0.8, 0.5), 1.0), null, 0.14)
	for row in 4:
		box(Vector3(0.35, 0.04, 3.8), Vector3(19.75, 0.5 + row * 0.6, 9.5), dark_wood, false)
		var zc := 7.8
		while zc < 11.2:
			var w := 0.04 + randf() * 0.06
			var hb := 0.3 + randf() * 0.18
			box(Vector3(0.25, hb, w), Vector3(19.72, 0.52 + row * 0.6 + hb / 2.0, zc), m(Color(randf() * 0.35 + 0.1, randf() * 0.15 + 0.05, randf() * 0.1 + 0.05)), false)
			zc += w + 0.01
	box(Vector3(0.4, 2.4, 3.8), Vector3(19.8, 1.2, 9.5), m(Color(0, 0, 0, 0)), true).visible = false

	# --- Hall ---
	var steel := m(Color(0.5, 0.5, 0.52), 0.25, 0.9)
	box(Vector3(0.08, 2.3, 1.3), Vector3(19.92, 1.15, 14.5), steel)
	box(Vector3(0.02, 2.3, 0.02), Vector3(19.87, 1.15, 14.5), black, false)
	box(Vector3(0.03, 0.12, 0.3), Vector3(19.9, 2.55, 14.5), glow(Color(1.0, 0.6, 0.2), 2.0), false)
	box(Vector3(1.0, 2.15, 0.08), Vector3(16.3, 1.075, 16.92), m(Color(0.25, 0.08, 0.06), 0.6))
	box(Vector3(0.5, 0.15, 0.03), Vector3(16.3, 2.4, 16.88), glow(Color(0.2, 1.0, 0.4), 2.0), false)

	# --- Pontos de interação ---
	julian_it = add_it("Julian", Vector3(3.45, 0.8, 1.6), [
		act("Examinar o corpo", 10, _a_examinar),
		act("Beber o que resta", 15, _a_beber),
		act("Esconder o corpo na banheira", 40, _a_esconder),
	], [Vector3(4.9, 1.35, 2.3), Vector3(3.45, 0.7, 0.9)])
	add_it("Lençol ensanguentado", Vector3(4.4, 0.6, 2.4), [
		act("Arrancar o lençol e levar", 20, _a_lencol),
	])
	add_it("Bolsa caída", Vector3(5.35, 0.1, 2.25), [act("Pegar a bolsa", 5, _a_bolsa)], [], 1.3)
	add_it("Espelho do banheiro", Vector3(10.6, 1.6, 1.8), [
		act("Olhar no espelho", 10, _a_espelho),
		act("Procurar o próprio pulso", 5, _a_pulso),
	], [Vector3(10.1, 1.62, 1.95), Vector3(10.95, 1.62, 1.8)])
	add_it("Taça com batom", Vector3(4.9, 0.5, 11.05), [act("Levar a taça com o meu batom", 10, _a_taca)], [], 1.4)
	add_it("Convite", Vector3(8.6, 0.6, 7.6), [act("Ler o convite", 5, _a_convite)], [Vector3(8.6, 1.3, 8.2), Vector3(8.6, 0.6, 7.6)], 1.4)
	add_it("Retrato de mulher na chuva", Vector3(0.6, 1.6, 13.6), [act("Examinar o quadro", 10, _a_quadro)], [Vector3(2.0, 1.7, 13.6), Vector3(0.1, 1.72, 13.6)], 2.0)
	add_it("Coleção de quadros", Vector3(10.7, 1.6, 7.6), [act("Olhar a coleção", 5, _a_colecao)], [], 1.6)
	add_it("Caixa de som", Vector3(13.2, 0.8, 7.9), [act("Desligar a música", 3, _a_musica)], [], 1.4)
	add_it("Computador das câmeras", Vector3(17.0, 1.0, 8.5), [
		act("Ver as gravações", 15, _a_gravacao, {"cond": func() -> bool: return not flags.has("apagou")}),
		act("Apagar as gravações", 30, _a_apagar),
	], [Vector3(17.0, 1.3, 8.75), Vector3(17.0, 1.03, 7.75)], 1.4)
	add_it("Caderno de Julian", Vector3(17.6, 0.8, 8.5), [act("Ler o caderno", 10, _a_caderno)], [Vector3(17.6, 1.4, 8.6), Vector3(17.6, 0.8, 8.15)], 1.1)
	add_it("Elevador", Vector3(19.5, 1.0, 14.5), [act("Descer pelo elevador", 0, _x_elevador)], [], 1.5)
	add_it("Escada de serviço", Vector3(16.3, 1.0, 16.5), [act("Descer pela escada de serviço", 0, _x_escada)], [], 1.5)
	add_it("Parapeito da sacada", Vector3(0.6, 1.0, 18.6), [act("Pular para a escada de incêndio vizinha", 0, _x_sacada)], [], 1.6)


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


func _elodie_mat() -> StandardMaterial3D:
	var img := Image.create(96, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		var t := y / 127.0
		for x in 96:
			var c := Color(0.09, 0.11, 0.2).lerp(Color(0.03, 0.04, 0.07), t)
			var d := Vector2(x - 74, y - 26).length()
			if d < 22.0:
				c = c.lerp(Color(0.85, 0.65, 0.35), (1.0 - d / 22.0) * 0.6)
			img.set_pixel(x, y, c)
	for i in 160:
		var rx := randi() % 96
		var ry := randi() % 120
		for k in 6:
			img.set_pixel(rx, mini(127, ry + k), img.get_pixel(rx, mini(127, ry + k)).lightened(0.18))
	var wine := Color(0.36, 0.04, 0.09)
	for y in range(50, 118):
		var half := 7.0 + (y - 50) * 0.22
		for x in range(int(48 - half), int(48 + half)):
			img.set_pixel(x, y, wine.darkened(randf() * 0.15))
	for y in range(30, 54):
		for x in range(38, 58):
			if Vector2(x - 48, y - 40).length() < 9.5 or (y > 40 and absi(x - 48) < 8):
				img.set_pixel(x, y, Color(0.03, 0.02, 0.02))
	for y in range(118, 128):
		for x in 96:
			img.set_pixel(x, y, Color(0.05, 0.05, 0.08).lerp(Color(0.6, 0.45, 0.3), randf() * 0.15))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.8
	mat.emission_enabled = true
	mat.emission_texture = mat.albedo_texture
	mat.emission_energy_multiplier = 0.25
	return mat


func _abstract_mat(seed_n: int) -> StandardMaterial3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n * 7919 + 13
	var img := Image.create(48, 40, false, Image.FORMAT_RGB8)
	var base := Color(rng.randf() * 0.3, rng.randf() * 0.25, rng.randf() * 0.3)
	img.fill(base)
	for i in 5:
		var c := Color(rng.randf(), rng.randf() * 0.6, rng.randf() * 0.5)
		var cx := rng.randi() % 48
		var cy := rng.randi() % 40
		var r := 4 + rng.randi() % 12
		for y in 40:
			for x in 48:
				if Vector2(x - cx, y - cy).length() < r:
					img.set_pixel(x, y, c.darkened(0.3))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.85
	return mat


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
