@tool
extends EditorPlugin
## Temporário: aperta "Bake Lightmaps" sozinho (o Godot não oferece o cálculo por código).


func _enter_tree() -> void:
	_rodar.call_deferred()


func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _rodar() -> void:
	await _espera(4.0)
	EditorInterface.open_scene_from_path("res://scenes/cena01_luz.tscn")
	await _espera(4.0)
	var raiz := EditorInterface.get_edited_scene_root()
	var lm: LightmapGI = raiz.get_node("LightmapGI")
	EditorInterface.get_selection().clear()
	EditorInterface.get_selection().add_node(lm)
	EditorInterface.edit_node(lm)
	await _espera(2.0)
	var botao: Button = null
	for b in EditorInterface.get_base_control().find_children("*", "Button", true, false):
		if (b as Button).text.to_lower().contains("lightmap") and b.is_visible_in_tree():
			botao = b
	print("ASSAR botao: ", botao.text if botao else "NAO ACHOU")
	if botao == null:
		get_tree().quit(1)
		return
	var t0 := Time.get_ticks_msec()
	botao.pressed.emit()
	for i in 900:
		if lm.light_data != null:
			break
		await _espera(1.0)
	print("ASSAR resultado: ", lm.light_data, " em ", (Time.get_ticks_msec() - t0) / 1000.0, " s")
	EditorInterface.save_scene()
	await _espera(3.0)
	get_tree().quit(0 if lm.light_data != null else 1)
