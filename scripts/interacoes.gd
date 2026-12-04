class_name Interacoes
extends Node3D
## Sistema de interação (Interaction System, ver docs/arquitetura.md).
## Guarda os Interagivel da cena, descobre qual a Clara pode usar, desenha os marcadores,
## abre o leque de gestos e gasta o tempo de cada ação. Vale para qualquer cena.
##
## A cena que usa precisa ter: player, ui, locked, time_left, falar(), _view() e _close().

const ALCANCE_MARCA := 5.0   # a até quantos metros o objeto ganha um marcador discreto

var cena: Node                # a cena dona (ex.: cena01.gd)
var atual: Interagivel = null # o que a Clara usa se apertar E agora


func adicionar(it: Interagivel) -> Interagivel:
	add_child(it)
	return it


## Chamado a cada quadro pela cena. livre = a jogadora está controlando a Clara.
func atualizar(livre: bool) -> void:
	atual = null
	var perto: Array = []
	var clara: Vector3 = cena.player.global_position
	if livre:
		var melhor := 99.0
		for it: Interagivel in get_children():
			var p := it.global_position
			var d := Vector2(clara.x - p.x, clara.z - p.z).length()
			if d > ALCANCE_MARCA or not it.usavel() or not pode_ver(it):
				continue
			perto.append(it)
			if d < it.raio and d < melhor:
				melhor = d
				atual = it
	var cam := get_viewport().get_camera_3d()
	var lista: Array = []
	for it: Interagivel in perto:
		var p := it.global_position
		if cam == null or cam.is_position_behind(p):
			continue
		var txt := ""
		if it == atual:
			txt = tr(it.porta.rotulo()) if it.porta != null else tr(it.titulo)
		lista.append({"p": cam.unproject_position(p), "ativo": it == atual, "txt": txt})
	cena.ui.marcas.mostrar(lista)
	cena.ui.prompt("")


## Uma linha reta do peito da Clara até o objeto não pode cruzar parede, vidro ou porta
## fechada. A própria porta não conta como obstáculo para a interação dela.
func pode_ver(it: Interagivel) -> bool:
	var from: Vector3 = cena.player.global_position + Vector3(0, 1.2, 0)
	var p := it.global_position
	var to := Vector3(p.x, clampf(p.y, 0.3, 2.0), p.z)
	var q := PhysicsRayQueryParameters3D.create(from, to, Formas.CAMADA_PAREDE)
	if it.porta != null:
		q.exclude = [it.porta.corpo.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## E apertado: abre ou fecha a porta, ou abre o leque do objeto.
func usar_atual() -> void:
	if atual == null:
		return
	if atual.porta != null:
		if atual.porta.trancada:
			cena.falar("porta_trancada")
		else:
			atual.porta.alternar()
			cena.player.face(atual.global_position)
			# só o começo de "abrir porta" (o empurrão); o resto da animação atravessa a porta
			cena.player.acao("abrir_porta", 1.6, 0.0, 2.4)
	else:
		abrir(atual)


func abrir(it: Interagivel) -> void:
	cena.locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var acts := it.disponiveis()
	var labels: Array = []
	for a: Acao in acts:
		labels.append(tr(a.rotulo))   # sem mostrar quanto tempo custa: o risco fica escondido
	labels.append(tr("BACK"))
	cena.player.face(it.global_position)
	if it.vista.size() == 2:
		cena._view(it.vista[0], it.vista[1])
	cena.ui.gesto(tr(it.titulo), labels, func(i: int) -> void:
		if i < 0 or i >= acts.size():
			cena._close()
			return
		var a: Acao = acts[i]
		if a.uma_vez:
			a.feita = true
		if a.custo > 0:
			cena.time_left -= a.custo
			cena.ui.busy("· · ·", 0.9, a.fn)   # o tempo passa, mas sem número
		else:
			a.fn.call()
	)
