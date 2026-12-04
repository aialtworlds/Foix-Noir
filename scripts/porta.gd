class_name Porta
extends RefCounted
## Uma porta que abre e fecha com E. A folha vem do Blender e fica presa num corpo que gira
## em volta da dobradiça (montado em cena01.gd, função _portas).

var corpo: AnimatableBody3D
var aberta := false
var angulo := 90.0       # graus ao abrir (+90 ou -90, para o lado certo)
var trancada := false


func alternar(rapido := false) -> void:
	aberta = not aberta
	var alvo: float = angulo if aberta else 0.0
	if rapido:
		corpo.rotation_degrees.y = alvo
		return
	corpo.create_tween().tween_property(corpo, "rotation_degrees:y", alvo, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Texto do marcador quando a Clara está perto (chave de textos.csv).
func rotulo() -> String:
	if trancada:
		return "DOOR_LOCKED"
	return "DOOR_CLOSE" if aberta else "DOOR_OPEN"
