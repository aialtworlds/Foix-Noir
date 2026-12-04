extends Node
## Estado: o "cérebro" persistente do jogo (Narrative Manager). Autoload com o nome Estado.
## Guarda tudo o que a jogadora fez e que pode mudar diálogos, cenas, comportamentos e
## desfechos em qualquer capítulo. As cenas leem e escrevem aqui; o Dialogue Manager também
## (use Estado.tem("x") nas condições dos arquivos .dialogue). Veja docs/arquitetura.md.

const ARQUIVO := "user://estado.json"

# atributos da Clara
var hum := 7            # Humanidade 0..10
var mente := 70.0       # Mente 0..100
var fome := 80.0        # Fome 0..100
# o que ela fez (marcas): "bolsa", "taca", "apagou"...
var marcas := {}
# provas que a polícia pode achar: id -> {"contra": "clara"|"julian"|"falta", ...}
var provas := {}
# pistas que a Clara descobriu: id -> true
var pistas := {}
# o que ela carrega
var inventario: Array = []
# confiança de cada personagem nela: id -> número (0 = neutro)
var relacoes := {}
# desfecho da cena atual
var linhagem := ""
var testemunha := false
var rota := ""


func novo_jogo() -> void:
	hum = 7
	mente = 70.0
	fome = 80.0
	marcas = {}
	provas = {}
	pistas = {}
	inventario = []
	relacoes = {}
	linhagem = ""
	testemunha = false
	rota = ""


func tem(marca: String) -> bool:
	return marcas.has(marca)


func marcar(marca: String, valor: Variant = true) -> void:
	marcas[marca] = valor


func pegar(item: String) -> void:
	if not inventario.has(item):
		inventario.append(item)


func largar(item: String) -> void:
	inventario.erase(item)


func carrega(item: String) -> bool:
	return inventario.has(item)


func salvar() -> void:
	var f := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_dados(), "\t"))


func carregar() -> bool:
	if not FileAccess.file_exists(ARQUIVO):
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	if typeof(d) != TYPE_DICTIONARY:
		return false
	for k in d:
		set(k, d[k])
	return true


func _dados() -> Dictionary:
	return {"hum": hum, "mente": mente, "fome": fome, "marcas": marcas, "provas": provas,
		"pistas": pistas, "inventario": inventario, "relacoes": relacoes,
		"linhagem": linhagem, "testemunha": testemunha, "rota": rota}
