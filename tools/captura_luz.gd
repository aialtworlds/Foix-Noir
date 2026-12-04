extends SceneTree
## Tira fotos da Cena 1 com a luz antiga e com a noir, nos mesmos ângulos, para comparar.
## Uso (na pasta do projeto):
##   Godot_v4.x.exe --path . -s tools/captura_luz.gd -- <pasta de saída>
## Gera antigo_<vista>.png, noir_<vista>.png e filme_<vista>.png (noir + filtro de cinema).

const VISTAS := {
	"sala": [Vector3(7.0, 1.7, 7.3), Vector3(11.0, 0.5, 11.8)],
	"suite": [Vector3(8.6, 1.8, 5.8), Vector3(10.8, 0.6, 1.3)],
	"quadro": [Vector3(8.8, 1.6, 12.4), Vector3(6.0, 1.6, 13.2)],
	"escritorio": [Vector3(4.9, 1.7, 5.9), Vector3(2.4, 0.8, 1.0)],
	"sacada": [Vector3(10.5, 1.6, 9.8), Vector3(20.0, -1.5, 9.8)],
	"cozinha": [Vector3(9.0, 1.7, 13.0), Vector3(12.0, 0.9, 16.2)],
	"entrada": [Vector3(7.25, 1.6, 14.3), Vector3(7.4, 1.1, 18.0)],
	"corredor": [Vector3(3.6, 1.6, 19.5), Vector3(12.0, 1.0, 20.2)],
	"banheiro": [Vector3(7.6, 1.7, 5.9), Vector3(6.5, 0.6, 0.6)],
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("idioma", "pt_BR")
	TranslationServer.set_locale("pt_BR")
	var cena: Node3D = load("res://scenes/cena01.tscn").instantiate()
	root.add_child(cena)
	cena.ui.visible = false
	for i in 10:
		await process_frame
	# estilo: [nome do arquivo, luz noir?, filtro de cinema?]
	for estilo in [["antigo", false, false], ["noir", true, false], ["filme", true, true]]:
		cena.set_look(estilo[1])
		cena.ambiente.film.visible = estilo[2]
		for nome in VISTAS:
			var v: Array = VISTAS[nome]
			cena._view(v[0], v[1], false)
			for i in 6:
				await process_frame
			var img := root.get_viewport().get_texture().get_image()
			var arq := "%s/%s_%s.png" % [out, estilo[0], nome]
			img.save_png(arq)
			print("salvo: ", arq)
	# todas as portas abertas, vistas da sala (confere se giram para o lado certo)
	for id in cena.doors:
		cena.doors[id].alternar(true)
	for nome in ["entrada", "suite_porta"]:
		var v: Array = VISTAS[nome] if VISTAS.has(nome) else [Vector3(9.2, 1.7, 9.0), Vector3(9.2, 1.0, 5.5)]
		cena._view(v[0], v[1], false)
		for i in 6:
			await process_frame
		var arq := "%s/abertas_%s.png" % [out, nome]
		root.get_viewport().get_texture().get_image().save_png(arq)
		print("salvo: ", arq)
	quit()
