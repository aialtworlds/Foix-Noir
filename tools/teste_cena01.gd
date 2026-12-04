extends SceneTree
## Teste automático da Cena 1: monta a cena sem ninguém jogando e confere que objetos, portas,
## marcadores e ações funcionam. Útil depois de mexer no código.
## Uso (na pasta do projeto):
##   godot_console --path . -s tools/teste_cena01.gd
## Termina com "TESTE OK" ou com a lista do que falhou (e código de saída 1).

var falhas: Array = []


func _initialize() -> void:
	_run.call_deferred()


func confere(ok: bool, o_que: String) -> void:
	print(("  ok   " if ok else "  FALHOU ") + o_que)
	if not ok:
		falhas.append(o_que)


func _quadros(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame


func _run() -> void:
	Engine.set_meta("idioma", "pt_BR")
	TranslationServer.set_locale("pt_BR")
	var cena: Node3D = load("res://scenes/cena01.tscn").instantiate()
	root.add_child(cena)
	await _quadros(5)
	var c: Interacoes = cena.interacoes
	var todos := c.get_children()
	var portas := todos.filter(func(it: Interagivel) -> bool: return it.porta != null)
	confere(todos.size() == 26, "26 pontos de interação (19 objetos + 7 portas): %d" % todos.size())
	confere(portas.size() == 7, "7 portas: %d" % portas.size())
	confere(cena.doors.size() == 7, "7 portas guardadas na cena")
	confere(portas.filter(func(it: Interagivel) -> bool: return it.porta.trancada).size() == 2, "2 portas trancadas")

	# a Clara ao lado da taça, na sala: a taça é o objeto da vez
	cena.player.global_position = Vector3(9.4, 0.05, 10.6)
	await _quadros(3)
	c.atualizar(true)
	confere(c.atual != null and c.atual.titulo == "T_GLASS", "perto da taça, a taça fica ativa: %s" % (c.atual.titulo if c.atual else "nada"))

	# no escritório, a taça da sala não pode ser vista (há paredes no meio)
	var taca: Interagivel = todos.filter(func(it: Interagivel) -> bool: return it.titulo == "T_GLASS")[0]
	cena.player.global_position = Vector3(2.75, 0.05, 4.0)
	await _quadros(3)
	confere(not c.pode_ver(taca), "do escritório, a taça não aparece através da parede")
	c.atualizar(true)
	confere(c.atual == null or c.atual.titulo != "T_GLASS", "do escritório, a taça não fica ativa")

	var estado: Node = root.get_node("Estado")
	var acha := func(t: String) -> Interagivel:
		return todos.filter(func(it: Interagivel) -> bool: return it.titulo == t)[0]

	# o corpo não tem mais a opção "beber"
	var corpo: Interagivel = acha.call("Julian")
	confere(corpo.acoes.all(func(a: Acao) -> bool: return a.rotulo != "A_DRINK"), "o corpo não tem a opção beber")

	# computador: ver / apagar / formatar
	var pc: Interagivel = acha.call("T_PC")
	confere(pc.disponiveis().size() == 3, "computador com 3 ações no começo: %d" % pc.disponiveis().size())
	cena.flags["apagou"] = true
	confere(pc.disponiveis().size() == 2, "depois de apagar, sobram 2 (apagar de novo e formatar)")
	confere(cena._provas().clara.get("rosto") == "POL_FACE_RECOVERED", "só apagar: a polícia recupera o rosto")
	cena.flags["formatou"] = true
	confere(not cena._provas().clara.has("rosto"), "formatar: a polícia não acha o rosto")
	cena.flags.erase("apagou")
	cena.flags.erase("formatou")

	# taça: levar fica no inventário; a pia só aparece com a taça na mão; lavar tira do inventário
	var pia: Interagivel = acha.call("T_SINK")
	confere(not pia.usavel(), "sem a taça, a pia não tem nada a fazer")
	cena._a_taca()
	confere(estado.carrega("taca"), "pegar a taça põe no inventário")
	confere(cena._provas().falta.has("taca"), "levando a taça: falta uma taça na cena")
	confere(pia.usavel(), "com a taça, a pia oferece lavar")
	cena._a_lavar_taca()
	confere(not estado.carrega("taca") and not cena._provas().falta.has("taca") and not cena._provas().clara.has("taca"), "lavar: sai do inventário e não vira prova")

	# quadro: tirar da moldura só com o abridor de cartas
	var quadro: Interagivel = acha.call("T_PAINT")
	confere(quadro.disponiveis().size() == 1, "sem o abridor, o quadro só pode ser examinado")
	cena._a_abridor()
	confere(quadro.disponiveis().size() == 2, "com o abridor, aparece tirar da moldura")
	cena._a_quadro_levar()
	confere(estado.carrega("pintura") and cena.moldura_vazia.visible and cena._provas().falta.has("quadro"), "levar o quadro: inventário, moldura vazia e algo faltando")

	# digitais: só com o material do carrinho
	var dig: Interagivel = acha.call("T_PRINTS")
	confere(not dig.usavel(), "sem material de limpeza, as digitais não aparecem")
	cena._a_carrinho()
	confere(dig.usavel(), "com o material do carrinho, dá para limpar as digitais")
	cena._a_digitais()
	confere(not cena._provas().clara.has("digitais"), "digitais limpas não viram prova")

	# bolsa de sangue: deixar = prova contra o Julian; levar = inventário
	var gel: Interagivel = acha.call("T_FRIDGE")
	confere(gel.disponiveis().size() == 1, "geladeira: primeiro só abrir")
	confere(cena._provas().julian.has("sangue"), "sangue deixado: prova contra o Julian")
	cena._a_geladeira()
	confere(gel.disponiveis().any(func(a: Acao) -> bool: return a.rotulo == "A_BLOOD"), "depois de abrir, aparece levar a bolsa de sangue")
	cena._a_sangue()
	confere(estado.carrega("sangue") and not cena._provas().julian.has("sangue"), "levou o sangue: some da prova contra o Julian")

	# inventário na tela, traduzido
	confere(cena.ui.inv_lbl.visible and cena.ui.inv_lbl.text.contains("Abridor de cartas"), "inventário na tela: %s" % cena.ui.inv_lbl.text)

	# toda fala nova existe no diálogo e vem traduzida (pt_BR)
	var dm: Node = root.get_node("DialogueManager")
	for trecho in ["examinar", "lavar_taca", "digitais", "convite_levar", "quadro_levar", "formatar", "abridor", "geladeira", "sangue", "carrinho"]:
		var linha = await dm.get_next_dialogue_line(cena.dialogo, trecho, [cena])
		confere(linha != null and linha.text != "" and not linha.text.begins_with("The "), "fala '%s' em português: %s" % [trecho, (linha.text.left(50) if linha else "(nada)")])
	# a chave de cada objeto novo tem tradução
	for k in ["T_FRIDGE", "A_BLOOD", "T_SINK", "A_WASH", "A_FORMAT", "T_OPENER", "T_CART", "T_PRINTS", "POL_JULIAN_BLOOD", "SUM_CARRY", "UI_CARRY", "F_BLOODLESS"]:
		confere(tr(k) != k, "tradução de %s: %s" % [k, tr(k)])

	# esconder o corpo leva o ponto de interação junto
	cena.ui.say([], Callable())
	cena._a_esconder()
	confere(cena.julian_it.global_position.is_equal_approx(Vector3(6.75, 0.6, 1.1)), "o ponto do Julian vai junto com o corpo")
	confere(root.get_node("Estado").tem("escondeu"), "a marca 'escondeu' fica no Estado")

	# porta: abre e fecha
	var p: Porta = cena.doors.values().filter(func(x: Porta) -> bool: return not x.trancada)[0]
	p.alternar(true)
	await _quadros(3)   # a física leva um instante para girar o corpo da porta
	confere(p.aberta and absf(p.corpo.rotation_degrees.y) > 89.0, "a porta abre (%.1f graus)" % p.corpo.rotation_degrees.y)
	p.alternar(true)
	await _quadros(3)
	confere(not p.aberta and absf(p.corpo.rotation_degrees.y) < 1.0, "a porta fecha")

	# luz: alterna entre noir e antiga
	cena.set_look(false)
	confere(not cena.ambiente.noir and not cena.ambiente.neon.visible, "luz antiga: neon apagado")
	cena.set_look(true)
	confere(cena.ambiente.noir and cena.ambiente.neon.visible, "luz noir: neon aceso")

	print("")
	if falhas.is_empty():
		print("TESTE OK")
		quit(0)
	else:
		print("FALHOU: %d" % falhas.size())
		quit(1)
