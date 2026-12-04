extends SceneTree
## Monta a cena usada para "assar" a luz do apartamento (LightmapGI): scenes/cena01_luz.tscn.
## Ela tem o apartamento, as mesmas luzes da iluminação noir (copiadas do Ambiente) e o nó
## LightmapGI. O cálculo em si só existe no editor do Godot:
##   1. godot_console --path . -s tools/montar_luz_assada.gd
##   2. abrir scenes/cena01_luz.tscn no editor, selecionar o nó LightmapGI e clicar em "Bake Lightmaps"
##      (precisa de placa com Vulkan: fazer no Vagon; no notebook, a HD 4000 não calcula).
## O resultado (cena01_luz.lmbake) é só lido no jogo, e isso roda leve até no notebook.
## As luzes ficam em modo "Dinâmico": o cálculo guarda só a luz rebatida (a que bate na parede e
## clareia o resto); a luz direta e as sombras continuam ao vivo, como antes (F9 e o neon seguem iguais).


func _initialize() -> void:
	var raiz := Node3D.new()
	raiz.name = "Cena01Luz"

	var apt: Node3D = load("res://assets/models/apartamento.glb").instantiate()
	apt.name = "Apartamento"
	raiz.add_child(apt)

	var lm := LightmapGI.new()
	lm.name = "LightmapGI"
	lm.quality = LightmapGI.BAKE_QUALITY_HIGH
	lm.bounces = 3
	lm.interior = true
	lm.use_denoiser = true
	lm.environment_mode = LightmapGI.ENVIRONMENT_MODE_CUSTOM_COLOR
	lm.environment_custom_color = Color(0.25, 0.3, 0.45)
	lm.environment_custom_energy = 0.15
	raiz.add_child(lm)

	# as luzes do Ambiente, na versão noir, copiadas como nós simples (sem o script do Ambiente)
	var amb := Ambiente.new()
	root.add_child(amb)
	amb.montar()
	amb.set_look(true)
	var luzes := Node3D.new()
	luzes.name = "Luzes"
	raiz.add_child(luzes)
	for n in amb.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if not l.visible or l.light_energy <= 0.0:
			continue
		var c: Light3D = l.duplicate()
		c.light_bake_mode = Light3D.BAKE_DYNAMIC
		luzes.add_child(c)
		c.global_transform = l.global_transform
	# o neon pisca no jogo; aqui entra com a força média
	amb.queue_free()

	# dono = raiz só para os nós desta cena; o apartamento fica como referência ao .glb
	# (não copia o modelo inteiro para dentro do .tscn)
	apt.owner = raiz
	lm.owner = raiz
	luzes.owner = raiz
	for l in luzes.get_children():
		l.owner = raiz
	var cena := PackedScene.new()
	var erro := cena.pack(raiz)
	if erro == OK:
		erro = ResourceSaver.save(cena, "res://scenes/cena01_luz.tscn")
	print("cena01_luz.tscn: ", "salva" if erro == OK else "erro %d" % erro, " (", luzes.get_child_count(), " luzes)")
	quit()
