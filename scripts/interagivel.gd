class_name Interagivel
extends Node3D
## Um ponto com que a Clara pode interagir: um objeto (taça, quadro, computador...) com o seu
## leque de ações, ou uma porta. Fica dentro do nó Interacoes da cena.
##
## Para criar um objeto novo, na cena:
##   interacoes.adicionar(Interagivel.novo("T_GLASS", Vector3(9.4, 0.5, 9.75), [
##       Acao.nova("A_GLASS", 10, _a_taca),
##   ], [], 1.4))
## O título e os rótulos são chaves de data/i18n/textos.csv.

@export var titulo := ""      # nome do objeto (chave de textos.csv)
@export var raio := 1.7       # a que distância (m) a Clara consegue usar
var acoes: Array = []         # lista de Acao
var vista: Array = []         # [posição da câmera, ponto para onde olha]; vazio = sem close
var porta: Porta = null       # só nas portas


static func novo(titulo_: String, pos: Vector3, acoes_: Array, vista_ := [], raio_ := 1.7) -> Interagivel:
	var it := Interagivel.new()
	it.titulo = titulo_
	it.position = pos
	it.acoes = acoes_
	it.raio = raio_
	if vista_.size() == 2:
		it.vista = vista_
	return it


## As ações que aparecem agora no leque (as já feitas e as que dependem de algo somem).
func disponiveis() -> Array:
	return acoes.filter(func(a: Acao) -> bool: return a.disponivel())


func tem_acoes() -> bool:
	return acoes.any(func(a: Acao) -> bool: return a.disponivel())


## Vale um marcador na tela: uma porta, ou um objeto que ainda tem o que fazer.
func usavel() -> bool:
	return porta != null or tem_acoes()
