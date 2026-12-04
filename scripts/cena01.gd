extends Node3D
## Cena 1, "Despertar": a cobertura de Julian Thibodeaux, Baton Rouge, 03:12.
## Este arquivo cuida da história da cena: o que cada objeto faz, o tempo, a crise e o final.
## O resto mora em módulos (ver docs/arquitetura.md):
##   Estado (estado.gd)            o que a jogadora fez, para o jogo todo
##   Interacoes (interacoes.gd)    objetos e portas, marcadores, leque de gestos
##   Ambiente (ambiente.gd)        luz, chuva, cidade, neon, sirenes, filtro de cinema
##   Formas (formas.gd)            caixas, materiais e colisões feitas por código

const PlayerScript := preload("res://scripts/player.gd")
const UIScript := preload("res://scripts/ui.gd")

var player
var ui
var ambiente: Ambiente
var interacoes: Interacoes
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
# as sirenes: piscam as luzes da rua (Ambiente) e fazem o elevador subir
var police_on: bool:
	get: return ambiente.policia
	set(v): ambiente.policia = v
var time_left := 360.0
var timer_on := false
var locked := true
var siren_said := false
var zones_seen := {}
var julian: Node3D
var julian_it: Interagivel
var sheet_blood: Node3D
var bag: Node3D
var lip_glass: Node3D
var abridor: Node3D             # abridor de cartas sobre a mesa do escritório
var moldura_vazia: Node3D       # tampa a tela do quadro da Élodie quando a Clara o leva
var doors := {}  # id -> Porta
var luz_assada: LightmapGI      # luz rebatida calculada de antemão. F11 liga e desliga na versão de teste.
# Falas e narração ficam em data/dialogos/cena01.dialogue (Dialogue Manager 3); o texto
# traduzido vem de data/i18n/textos.csv pelas chaves [ID:...] de cada fala.
var dialogo: Resource = load("res://data/dialogos/cena01.dialogue")


func _ready() -> void:
	randomize()
	Estado.novo_jogo()   # a Cena 1 é o começo do jogo: zera o que a jogadora fez
	_inputs()
	ambiente = Ambiente.new()
	ambiente.name = "Ambiente"
	add_child(ambiente)
	ambiente.montar()
	interacoes = Interacoes.new()
	interacoes.name = "Interacoes"
	interacoes.cena = self
	add_child(interacoes)
	_level()
	_julian()
	_aderecos()
	_objetos()
	_mostrador_elevador()
	player = PlayerScript.new()
	add_child(player)
	ambiente.luz_clara = player.fill
	set_look(true)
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
	# ela acorda deitada ao lado do Julian, se senta e sai da cama pelo lado direito,
	# olhando para ele (animação "levantar" do Mixamo, só até sentar)
	player.position = Vector3(11.65, 0.05, 1.7)
	_player_cam()
	player.acordar(Vector3(10.75, 0.66, 1.5), PI / 2, func() -> void:
		locked = false
		falar("inicio", func() -> void:
			timer_on = true
			ui.hint(tr("HINT"))
		)
	)


func _process(dt: float) -> void:
	var free: bool = not locked and not ui.is_busy()
	player.enabled = free
	if free and timer_on:
		time_left -= dt
	ui.set_timer(time_left, timer_on)
	interacoes.atualizar(free)
	if free:
		_zones()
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
		set_look(not ambiente.noir)
	elif OS.is_debug_build() and e is InputEventKey and e.pressed and e.keycode == KEY_F10:
		ambiente.film.visible = not ambiente.film.visible
	elif OS.is_debug_build() and e is InputEventKey and e.pressed and e.keycode == KEY_F11:
		luz_assada.visible = not luz_assada.visible
	elif e.is_action_pressed("interact") and not locked and not ui.is_busy():
		interacoes.usar_atual()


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


## Luz noir (true) ou a antiga (false). Usado pelo F9 e por tools/captura_luz.gd.
func set_look(on: bool) -> void:
	ambiente.set_look(on)


# ---------- falas e medidores ----------

func _close() -> void:
	_player_cam()
	player.parar_acao()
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


# ---------- objetos da cena ----------
# Cada objeto: Interagivel.novo(título, posição, [ações], [câmera, alvo] do close, raio).
# Cada ação: Acao.nova(rótulo, segundos gastos, função, condição opcional).

func _objetos() -> void:
	var c := interacoes
	# --- Suíte ---
	# o corpo não tem sangue (decisão de 03/12/2026): a opção "beber" saiu
	julian_it = c.adicionar(Interagivel.novo("Julian", Vector3(9.95, 0.8, 1.6), [
		Acao.nova("A_EXAM", 10, _a_examinar),
		Acao.nova("A_HIDE", 40, _a_esconder),
	], [Vector3(11.4, 1.35, 2.3), Vector3(9.95, 0.7, 0.9)]))
	c.adicionar(Interagivel.novo("T_SHEET", Vector3(10.9, 0.6, 2.4), [
		Acao.nova("A_SHEET", 20, _a_lencol),
	]))
	c.adicionar(Interagivel.novo("T_BAG", Vector3(11.85, 0.1, 2.25), [Acao.nova("A_BAG", 5, _a_bolsa)], [], 1.3))
	c.adicionar(Interagivel.novo("T_MIRROR", Vector3(7.6, 1.6, 2.5), [
		Acao.nova("A_MIRROR", 10, _a_espelho),
		Acao.nova("A_PULSE", 5, _a_pulso),
	], [Vector3(7.1, 1.62, 2.65), Vector3(7.95, 1.62, 2.5)]))
	# --- Sala ---
	# taça: levar (fica no inventário) ou levar até a pia da cozinha e lavar
	c.adicionar(Interagivel.novo("T_GLASS", Vector3(9.4, 0.5, 9.75), [Acao.nova("A_GLASS", 10, _a_taca)], [], 1.4))
	# digitais: só dá para limpar com o material do carrinho do corredor
	c.adicionar(Interagivel.novo("T_PRINTS", Vector3(9.9, 0.5, 10.25), [
		Acao.nova("A_PRINTS", 40, _a_digitais, func() -> bool: return Estado.carrega("limpeza")),
	], [], 1.4))
	c.adicionar(Interagivel.novo("T_INV", Vector3(7.6, 0.6, 7.0), [
		Acao.nova("A_INV", 5, _a_convite),
		Acao.nova("A_INV_TAKE", 3, _a_convite_levar),
	], [Vector3(7.6, 1.3, 7.6), Vector3(7.6, 0.6, 7.0)], 1.4))
	# quadro da Élodie: para tirar da moldura, precisa do abridor de cartas do escritório
	c.adicionar(Interagivel.novo("T_PAINT", Vector3(6.6, 1.6, 13.2), [
		Acao.nova("A_PAINT", 10, _a_quadro),
		Acao.nova("A_PAINT_TAKE", 25, _a_quadro_levar, func() -> bool: return Estado.carrega("abridor")),
	], [Vector3(8.0, 1.7, 13.2), Vector3(6.1, 1.72, 13.2)], 2.0))
	c.adicionar(Interagivel.novo("T_COLL", Vector3(11.45, 1.6, 7.0), [Acao.nova("A_COLL", 5, _a_colecao)], [], 1.6))
	c.adicionar(Interagivel.novo("T_SPEAKER", Vector3(12.4, 0.8, 7.7), [Acao.nova("A_SPEAKER", 3, _a_musica)], [], 1.4))
	# --- Cozinha ---
	c.adicionar(Interagivel.novo("T_FRIDGE", Vector3(12.2, 1.1, 14.5), [
		Acao.nova("A_FRIDGE", 5, _a_geladeira),
		Acao.nova("A_BLOOD", 5, _a_sangue, func() -> bool: return flags.has("viu_sangue")),
	], [Vector3(11.0, 1.55, 14.2), Vector3(12.6, 1.1, 14.5)], 1.4))
	c.adicionar(Interagivel.novo("T_SINK", Vector3(12.3, 0.95, 16.85), [
		Acao.nova("A_WASH", 20, _a_lavar_taca, func() -> bool: return Estado.carrega("taca")),
	], [], 1.3))
	# --- Escritório ---
	c.adicionar(Interagivel.novo("T_PC", Vector3(2.75, 1.0, 1.5), [
		Acao.nova("A_REC", 15, _a_gravacao, func() -> bool: return not flags.has("apagou") and not flags.has("formatou")),
		Acao.nova("A_ERASE", 30, _a_apagar, func() -> bool: return not flags.has("formatou")),
		Acao.nova("A_FORMAT", 45, _a_formatar),
	], [Vector3(2.75, 1.3, 1.75), Vector3(2.75, 1.03, 0.75)], 1.4))
	c.adicionar(Interagivel.novo("T_NOTE", Vector3(3.35, 0.8, 1.5), [Acao.nova("A_NOTE", 10, _a_caderno)], [Vector3(3.35, 1.4, 1.6), Vector3(3.35, 0.8, 1.15)], 1.1))
	c.adicionar(Interagivel.novo("T_OPENER", Vector3(2.3, 0.8, 1.2), [Acao.nova("A_OPENER", 3, _a_abridor)], [], 1.1))
	# --- Corredor do prédio ---
	c.adicionar(Interagivel.novo("T_CART", Vector3(3.9, 0.9, 20.0), [Acao.nova("A_CART", 15, _a_carrinho)], [], 1.4))
	# --- Saídas ---
	c.adicionar(Interagivel.novo("T_ELEV", Vector3(10.0, 1.0, 20.4), [Acao.nova("A_ELEV", 0, _x_elevador)], [], 1.5))
	c.adicionar(Interagivel.novo("T_STAIRS", Vector3(12.4, 1.0, 19.5), [Acao.nova("A_STAIRS", 0, _x_escada)], [], 1.5))
	c.adicionar(Interagivel.novo("T_RAIL", Vector3(15.4, 1.0, 9.8), [Acao.nova("A_RAIL", 0, _x_sacada)], [], 1.6))


# Animações de ação da Clara (Mixamo, ver player.acao). Duram até o fim, até a fala fechar
# (_close) ou até ela voltar a andar. "pegar" alcança à altura de mesa e prateleira.
# No close de um objeto a Clara fica escondida (_view); para o gesto aparecer ela volta,
# a não ser que a câmera do close esteja dentro dela.
func _anima(nome: String, vel := 1.0, de := 0.0, ate := 0.0) -> void:
	player.acao(nome, vel, de, ate)
	if view_cam.priority == 20:
		var c: Vector3 = view_cam.global_position
		var p: Vector3 = player.global_position
		if Vector2(c.x - p.x, c.z - p.z).length() > 0.6:
			_vista += 1   # cancela o "sumir" do close
			player.model.visible = true


# --- Suíte ---

## Plano mais aberto, do pé da cama: a Clara e o Julian juntos, para ver o gesto dela.
## (O close do corpo continua sendo usado enquanto ela escolhe o que fazer.)
func _plano_cama() -> void:
	var j := Vector3(9.95, 0.7, 1.6)
	var c: Vector3 = player.global_position
	var meio := (j + c) / 2.0
	_view(meio + Vector3(0.6, 1.3, 2.4), meio + Vector3(0, 0.3, 0))


func _a_examinar() -> void:
	_plano_cama()
	_anima("examinar")
	flags["examinou"] = true
	mod(0, -5, 0)
	_say("examinar")


const USAR_ARRASTO := true    # true = arrastar com boneco de pano (ragdoll); false = só a animação

## Esconder o corpo: ela o arrasta pelos tornozelos da cama até a banheira (scripts/arrasto.gd),
## pela porta do banheiro da suíte (abre sozinha se estiver fechada). A fala vem no fim.
func _a_esconder() -> void:
	flags["escondeu"] = true
	julian_it.position = Vector3(6.75, 0.6, 1.1)
	mod(0, -5, 0)
	if not USAR_ARRASTO:
		# versão simples, até o boneco de pano (Arrasto) parar de explodir
		_plano_cama()
		_anima("arrastar")
		falar("esconder", func() -> void:
			julian.position = Vector3(6.75, 0.36, 0.55)
			julian.rotation_degrees = Vector3(0, 90, 0)
			_close()
		)
		return
	var banho: Porta = doors.get("SuiteBanho")
	if banho != null and not banho.aberta:
		banho.alternar()
	var a := Arrasto.new()
	a.player = player
	a.corpo = julian
	# ela vai até o pé da cama, contornando a cama se estiver ao lado dela
	var c: Vector3 = player.global_position
	var agarra := Vector3(10.03, 0.0, 3.02)
	if c.z < 2.85:
		a.ida.append(Vector3(c.x, 0.0, 3.02))
	a.ida.append(agarra)
	# de costas: sai da cama, cruza o quarto até a porta do banheiro e desce até a banheira
	# (no banheiro, contorna a folha da porta aberta, que fica em z 4,5 entre x 7 e 8)
	a.volta = [Vector3(10.0, 0.0, 4.9), Vector3(8.4, 0.0, 5.0), Vector3(6.6, 0.0, 5.0), Vector3(6.6, 0.0, 1.6)]
	# câmeras fixas (a de trás dela bate nas paredes da porta): primeiro do quarto, olhando a
	# porta do banheiro; depois do canto do banheiro, quando ela passa da folha da porta.
	# Nos dois closes a Clara fica à vista (_vista += 1 cancela o sumiço do _view).
	a.marcos = [
		[9.7, func() -> void:
			_view(Vector3(11.2, 2.3, 3.4), Vector3(8.4, 0.3, 5.0))
			_vista += 1
			player.model.visible = true],
		[7.1, func() -> void:
			_view(Vector3(5.7, 2.2, 1.0), Vector3(7.2, 0.3, 4.0))
			_vista += 1
			player.model.visible = true],
	]
	a.cama = AABB(Vector3(9.4, 0.0, 0.1), Vector3(2.32, 0.7, 2.4))
	a.final = Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(6.75, 0.36, 0.55))
	add_child(a)
	# chegando: escurece, o corpo vai para dentro da banheira, clareia e vem a fala
	a.chegou.connect(func() -> void:
		var tw := create_tween()
		tw.tween_property(ui.fade, "color:a", 1.0, 0.4)
		tw.tween_callback(a.terminar)
		tw.tween_interval(0.3)
		tw.tween_property(ui.fade, "color:a", 0.0, 0.6)
		tw.tween_callback(func() -> void: _say("esconder"))
	)
	_player_cam()
	a.comecar()


func _a_lencol() -> void:
	flags["lencol"] = true
	sheet_blood.visible = false
	_say("lencol")


func _a_bolsa() -> void:
	_anima("examinar", 1.3, 0.0, 2.5)   # a bolsa está no chão: ela se ajoelha
	flags["bolsa"] = true
	bag.visible = false
	_pegar("bolsa")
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
	_anima("pegar")
	flags["taca"] = true
	lip_glass.visible = false
	_pegar("taca")
	_say("taca")


func _a_lavar_taca() -> void:
	# lavar deixa menos rastro que deixar a taça (que rastro sobra: pendente com o autor)
	flags["taca_lavada"] = true
	_largar("taca")
	_say("lavar_taca")


func _a_digitais() -> void:
	_anima("examinar")
	flags["digitais"] = true
	_say("digitais")


func _a_convite() -> void:
	flags["convite"] = true
	_say("convite")


func _a_convite_levar() -> void:
	# efeito de levar ou deixar o convite: pendente com o autor
	_anima("pegar")
	flags["convite_levado"] = true
	_pegar("convite")
	_say("convite_levar")


func _a_quadro() -> void:
	flags["quadro"] = true
	_say("quadro")


func _a_quadro_levar() -> void:
	flags["quadro"] = true          # ela vê a assinatura ao tirar
	_anima("pegar")
	flags["quadro_levado"] = true
	moldura_vazia.visible = true
	_pegar("pintura")
	_say("quadro_levar")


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
	# só apagar: a polícia recupera o arquivo rápido
	flags["apagou"] = true
	_say("apagar")


func _a_formatar() -> void:
	# formatar: a polícia não recupera neste Ato
	flags["formatou"] = true
	_say("formatar")


func _a_caderno() -> void:
	flags["caderno"] = true
	_say("caderno")


func _a_abridor() -> void:
	_anima("pegar")
	abridor.visible = false
	_pegar("abridor")
	_say("abridor")


# --- Cozinha e corredor ---

func _a_geladeira() -> void:
	flags["viu_sangue"] = true
	_say("geladeira")


func _a_sangue() -> void:
	# levar: vira alimento (consumível). Deixar: a polícia acha, e é prova contra o Julian.
	_anima("pegar")
	flags["levou_sangue"] = true
	_pegar("sangue")
	_say("sangue")


func _a_carrinho() -> void:
	_anima("pegar")
	_pegar("limpeza")
	_say("carrinho")


# --- Inventário ---

const ITENS := {
	"bolsa": "ITEM_PURSE", "taca": "ITEM_GLASS", "convite": "ITEM_INVITE", "abridor": "ITEM_OPENER",
	"pintura": "ITEM_PAINTING", "sangue": "ITEM_BLOOD", "limpeza": "ITEM_CLEANING",
}


func _pegar(item: String) -> void:
	Estado.pegar(item)
	_mostrar_inventario()


func _largar(item: String) -> void:
	Estado.largar(item)
	_mostrar_inventario()


func _mostrar_inventario() -> void:
	var nomes: Array = []
	for item in Estado.inventario:
		nomes.append(tr(ITENS.get(item, item)))
	ui.set_inventario(nomes)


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
	if doors.has("Entrada") and not doors["Entrada"].aberta:
		doors["Entrada"].alternar()  # a polícia entra pela porta da frente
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


## O que a polícia vai achar, separado por tipo (docs/cena-01-escolhas.md, "Tipos de prova"):
## "clara" = aponta para ela; "falta" = algo sumiu da cena; "julian" = aponta para ele.
## Cada prova é id -> chave do texto. Fica guardado no Estado para os próximos capítulos.
func _provas() -> Dictionary:
	var p := {"clara": {}, "falta": {}, "julian": {}}
	if flags.has("formatou"):
		pass                                   # a gravação some de vez neste Ato
	elif flags.has("apagou"):
		p.clara["rosto"] = "POL_FACE_RECOVERED"  # apagou, mas a polícia recupera rápido
	else:
		p.clara["rosto"] = "POL_FACE"
	if not flags.has("bolsa"):
		p.clara["bolsa"] = "POL_BAG"
	if not flags.has("taca"):
		p.clara["taca"] = "POL_GLASS"
	elif Estado.carrega("taca"):
		p.falta["taca"] = "POL_MISSING_GLASS"     # levou: não deixa rastro, mas falta uma taça
	if not flags.has("digitais"):
		p.clara["digitais"] = "POL_PRINTS"
	if not flags.has("escondeu"):
		p.clara["corpo"] = "POL_BODY"
	if not flags.has("lencol"):
		p.clara["lencol"] = "POL_SHEET"
	if witness:
		p.clara["testemunha"] = "POL_WITNESS"
	if flags.has("quadro_levado"):
		p.falta["quadro"] = "POL_MISSING_PAINT"
	if not flags.has("levou_sangue"):
		p.julian["sangue"] = "POL_JULIAN_BLOOD"
	return p


## As pistas que a polícia tem sobre a Clara (o que aponta para ela e o que falta), já traduzidas.
func _police_knows() -> Array:
	var p := _provas()
	var k := []
	for tipo in ["clara", "falta"]:
		for id in p[tipo]:
			k.append(tr(p[tipo][id]))
	return k


func _summary() -> void:
	var bb := "[font_size=34][color=#cc2a3d]%s[/color][/font_size]\n\n" % tr("SUM_TITLE")
	bb += "[b]%s[/b]\n" % tr("SUM_POLICE")
	var known := _police_knows()
	if known.is_empty():
		bb += tr("SUM_NOTHING") + "\n"
	for k in known:
		bb += "  •  " + k + "\n"
	var provas := _provas()
	if not provas.julian.is_empty():
		bb += "\n[b]%s[/b]\n" % tr("SUM_JULIAN")
		for id in provas.julian:
			bb += "  •  " + tr(provas.julian[id]) + "\n"
	# guarda para os próximos capítulos: id -> "clara" | "falta" | "julian"
	Estado.provas = {}
	for tipo in provas:
		for id in provas[tipo]:
			Estado.provas[id] = tipo
	if not Estado.inventario.is_empty():
		var nomes: Array = []
		for item in Estado.inventario:
			nomes.append(tr(ITENS.get(item, item)))
		bb += "\n[b]%s[/b] %s\n" % [tr("SUM_CARRY"), ", ".join(PackedStringArray(nomes))]
	bb += "\n[b]%s[/b]\n" % tr("SUM_FOUND")
	# [marca, texto]: o que ela descobriu (uma marca pode render mais de uma pista)
	var found := [
		["examinou", "F_EXAM"],
		["examinou", "F_BLOODLESS"],
		["espelho", "F_FANGS"],
		["pulso", "F_PULSE"],
		["convite", "F_INV"],
		["quadro", "F_PAINT"],
		["viu", "F_REC"],
		["caderno", "F_NOTE"],
		["viu_sangue", "F_BLOOD"],
	]
	var any := false
	for f in found:
		if flags.has(f[0]):
			bb += "  •  " + tr(f[1]) + "\n"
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


func _level() -> void:
	# Colisões a partir da mesma planta que o Blender usa (data/cena01_layout.json).
	var lay: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cena01_layout.json"))
	var h: float = lay["H"]
	var t: float = lay["T"]
	for fl in lay["floors"]:
		var r: Array = fl["rect"]
		Formas.colisao(self, Vector3(r[2] - r[0], 0.1, r[3] - r[1]), Vector3((r[0] + r[2]) / 2.0, -0.05, (r[1] + r[3]) / 2.0))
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
		Formas.colisao(self, Vector3(c["s"][0], c["s"][1], c["s"][2]), Vector3(c["c"][0], c["c"][1], c["c"][2]))
	# visual: apartamento modelado no Blender (art/blender/apartamento.py), já com a luz assada
	# (scenes/cena01_luz.tscn: o apartamento + LightmapGI; ver tools/montar_luz_assada.gd).
	# Das luzes de lá só fica o cálculo: as luzes de verdade continuam vindo do Ambiente.
	var luz: Node3D = load("res://scenes/cena01_luz.tscn").instantiate()
	luz.get_node("Luzes").free()
	add_child(luz)
	luz_assada = luz.get_node("LightmapGI")
	var apt: Node3D = luz.get_node("Apartamento")
	_glass_no_shadow(apt)
	_portas(apt, lay["doors"])
	sheet_blood = apt.find_child("Mancha", true, false)
	bag = apt.find_child("Bolsa", true, false)
	lip_glass = apt.find_child("TacaBatom", true, false)
	_pecas_meshy(apt)


# Peças do apartamento cobertas por modelos da Meshy (CC0, emagrecidos por art/blender/emagrecer.py).
# As antigas do Blender estão fundidas na malha do apartamento (não dá para esconder): a nova
# fica por cima, um pouco maior. Caixas tiradas de art/blender/apartamento.py.
func _pecas_meshy(_apt: Node3D) -> void:
	# convite: envelope lacrado sobre o cartão, na mesa lateral (cartão de 0,2 x 0,14 m, topo a 0,602 m)
	_trocar(AABB(Vector3(7.48, 0.602, 6.91), Vector3(0.24, 0.03, 0.18)), "Sealed_Letter", Basis(), true)
	# moldura do quadro da Élodie (parede oeste da sala): a da Meshy é deitada (paisagem); fica em
	# pé, de frente para a sala, cobrindo a moldura de latão e a borda da tela
	var giro := Basis(Vector3.UP, deg_to_rad(90.0)) * Basis(Vector3.BACK, deg_to_rad(90.0))
	_trocar(AABB(Vector3(6.07, 0.98, 12.57), Vector3(0.1, 1.54, 1.26)), "Weathered_Gilded_Frame", giro, false)


## Põe o modelo `nome`, girado por `giro`, dentro da caixa `alvo` (no mundo).
## uniforme = true mantém a proporção do modelo (ajusta pela largura e apoia na base da caixa);
## false estica cada eixo para ocupar a caixa inteira.
func _trocar(alvo: AABB, nome: String, giro: Basis, uniforme: bool) -> Node3D:
	var novo: Node3D = load("res://assets/props/objetos/%s.glb" % nome).instantiate()
	add_child(novo)
	novo.global_transform = Transform3D(giro, Vector3.ZERO)
	var tem := _caixa(novo)
	var esc := alvo.size / tem.size
	if uniforme:
		var k := maxf(alvo.size.x, alvo.size.z) / maxf(tem.size.x, tem.size.z)
		esc = Vector3(k, k, k)
	novo.global_transform = Transform3D(Basis.from_scale(esc) * giro, Vector3.ZERO)
	tem = _caixa(novo)
	var centro := alvo.get_center()
	var deslocar := Vector3(centro.x - tem.get_center().x, 0.0, centro.z - tem.get_center().z)
	deslocar.y = (alvo.position.y - tem.position.y) if uniforme else (centro.y - tem.get_center().y)
	novo.global_position += deslocar
	return novo


## Caixa (no mundo) que envolve todas as malhas de um nó.
func _caixa(n: Node3D) -> AABB:
	var malhas: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		malhas.append(n)
	var total := AABB()
	var primeiro := true
	for m in malhas:
		var c: AABB = m.global_transform * m.get_aabb()
		total = c if primeiro else total.merge(c)
		primeiro = false
	return total


func _wall_col(axis: String, at: float, a: float, b: float, y0: float, y1: float, t: float) -> void:
	if axis == "x":
		Formas.colisao(self, Vector3(b - a, y1 - y0, t), Vector3((a + b) / 2.0, (y0 + y1) / 2.0, at), true)
	else:
		Formas.colisao(self, Vector3(t, y1 - y0, b - a), Vector3(at, (y0 + y1) / 2.0, (a + b) / 2.0), true)


func _glass_no_shadow(n: Node) -> void:
	# vidro transparente não deve bloquear o luar (senão a luz só entra pela porta da sacada)
	if n is MeshInstance3D and n.mesh != null:
		for s in n.mesh.get_surface_count():
			var mat: Material = n.get_active_material(s)
			if mat is BaseMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_glass_no_shadow(c)


func _portas(apt: Node3D, list: Array) -> void:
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
		body.collision_layer = 1 | Formas.CAMADA_PAREDE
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
		var porta := Porta.new()
		porta.corpo = body
		porta.angulo = 90.0 if along.rotated(Vector3.UP, PI / 2).dot(swing) > 0.0 else -90.0
		porta.trancada = d.get("locked", false)
		doors[d["id"]] = porta
		var it := Interagivel.novo("", (hinge + to) / 2.0 + Vector3(0, 1.0, 0), [], [], 1.25)
		it.porta = porta
		interacoes.adicionar(it)


func _julian() -> void:
	# Julian provisório: modelo da Meshy "Man in White Suit" (CC0), um homem rico de terno branco.
	# Vem em pé; aqui fica deitado de costas na cama, cabeça para o norte (-Z), pés em z = 1,27.
	julian = Node3D.new()
	julian.position = Vector3(9.95, 0.69, 1.3)
	add_child(julian)
	# Riggado no Mixamo (esqueleto de 41 ossos com nomes mixamorig): dá para dobrar e arrastar.
	var corpo: Node3D = load("res://assets/personagens/julian_provisorio_rig.glb").instantiate()
	julian.add_child(corpo)
	# deitado: em pé no arquivo (pés em y 0), girado para as costas ficarem no colchão.
	# (com esqueleto, a caixa calculada pela malha não acompanha o giro: números fixos)
	corpo.rotation_degrees.x = -90.0
	corpo.position = Vector3(0.0, 0.18, 1.27)
	# as duas marcas de mordida no pescoço (pista)
	# (pescoço medido no modelo: entre z -0,30 e -0,25, topo a 0,21 m)
	for dx in [0.04, 0.075]:
		var wound := SphereMesh.new()
		wound.radius = 0.007
		wound.height = 0.004
		Formas.malha(julian, wound, Vector3(dx, 0.205, -0.275), Formas.mat(Color(0.25, 0.0, 0.02), 0.2))


func _aderecos() -> void:
	# Objetos novos da Cena 1 (03/12/2026), em formas simples provisórias, como o Julian.
	# A bolsa de sangue fica dentro da geladeira fechada: não precisa aparecer.
	# abridor de cartas de prata, sobre a mesa do escritório
	abridor = Node3D.new()
	abridor.position = Vector3(2.3, 0.787, 1.2)
	abridor.rotation_degrees.y = 25.0
	add_child(abridor)
	# modelo da Meshy (adaga fina, CC0): vem em pé na diagonal; aqui fica deitado na mesa,
	# com o meio no ponto do abridor e a base no tampo
	var lamina: Node3D = load("res://assets/props/objetos/Letter_Opener.glb").instantiate()
	abridor.add_child(lamina)
	lamina.rotation_degrees.x = -90.0
	var c := _caixa(lamina)
	lamina.global_position += Vector3(abridor.global_position.x - c.get_center().x, abridor.global_position.y - c.position.y,
			abridor.global_position.z - c.get_center().z)
	# moldura vazia: um fundo escuro que cobre a tela quando a pintura é levada
	moldura_vazia = Formas.caixa(self, Vector3(0.01, 1.32, 1.02), Vector3(6.15, 1.75, 13.2), Formas.mat(Color(0.05, 0.045, 0.04), 0.9), false)
	moldura_vazia.visible = false
	# carrinho de limpeza do hotel/prédio, no fim oeste do corredor (perto da porta do vizinho)
	# (modelo da Meshy emagrecido: 1,5 x 0,57 x 1,32 m, 15 mil triângulos)
	var carrinho: Node3D = load("res://assets/props/objetos/Grand_Oak_Hotel_Housekeeping_Cart.glb").instantiate()
	carrinho.position = Vector3(3.85, 0.0, 20.45)
	add_child(carrinho)
	Formas.colisao(self, Vector3(1.5, 1.3, 0.57), Vector3(3.85, 0.65, 20.45))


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
