class_name Acao
extends RefCounted
## Uma opção do leque de gestos de um objeto (ex.: "Examinar o corpo").
## rotulo é uma chave de data/i18n/textos.csv: a tradução é feita na hora de mostrar, porque o
## idioma só é escolhido depois que a cena já foi montada.

var rotulo: String
var custo: int            # segundos que a ação gasta (nunca aparece para a jogadora)
var fn: Callable          # o que acontece
var cond: Callable        # opcional: só aparece se devolver true
var uma_vez := true       # some do leque depois de usada
var feita := false


static func nova(rotulo_: String, custo_: int, fn_: Callable, cond_ := Callable(), uma_vez_ := true) -> Acao:
	var a := Acao.new()
	a.rotulo = rotulo_
	a.custo = custo_
	a.fn = fn_
	a.cond = cond_
	a.uma_vez = uma_vez_
	return a


func disponivel() -> bool:
	return not feita and (not cond.is_valid() or cond.call())
