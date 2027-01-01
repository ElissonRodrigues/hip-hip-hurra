class_name Wardrobe
extends RefCounted
## Regras do estilo: o que cada linha oferece, o que está escolhido e o que fica salvo.
## Não conhece a tela nem o 3D.

const ROWS := {
	"outfit": "Roupa",
	"costume": "Fantasia",
	"hairstyle": "Cabelo",
	"hair_color": "Cor do cabelo",
	"makeup": "Maquiagem",
	"jewelry": "Joias",
	"accessory": "Acessório",
	"background": "Fundo",
}
const SECTION := "character"

var gender: String:
	get:
		return _recall("gender", Catalog.GENDERS)

var _file: String
var _saved := ConfigFile.new()


func _init(file: String) -> void:
	_file = file
	_saved.load(file)


## Devolve false se já era esse.
func select_gender(new_gender: String) -> bool:
	if new_gender == gender:
		return false
	_save("gender", new_gender)
	return true


## Opções de cada linha; a primeira vale quando nada foi escolhido.
func options(row: String) -> Dictionary:
	match row:
		"outfit":
			if selected("costume") != "none":
				return {Catalog.DEFAULT: "Da fantasia"}  # ela substitui a roupa
			return Catalog.OUTFITS[gender]
		"costume":
			return Catalog.COSTUMES
		"hairstyle":
			if _is_plush():
				return {"hood": "Capuz"}  # cobre qualquer penteado
			return Catalog.HAIRSTYLES[gender]
		"hair_color":
			if selected("hairstyle") == "shaved":
				return {"natural": "Sem cabelo"}
			return Catalog.HAIR_COLORS
		"makeup":
			return Catalog.MAKEUPS
		"jewelry":
			return Catalog.JEWELRY
		"accessory":
			if selected("costume") != "none":  # ela já ocupa o lugar da coroa e das flores
				return {"none": "Nenhum", "glasses": "Óculos"}
			return Catalog.ACCESSORIES
		"background":
			return Scenery.NAMES
	return {}


func selected(row: String) -> String:
	return _recall(_key(row), options(row).keys())


## Passa para a opção seguinte (1) ou anterior (-1). Devolve false quando não há outra.
func step(row: String, direction: int) -> bool:
	var keys := options(row).keys()
	if keys.size() < 2:
		return false  # não guarda "capuz" ou "da fantasia" por cima do que foi escolhido
	_save(_key(row), keys[posmod(keys.find(selected(row)) + direction, keys.size())])
	return true


## A opção escolhida em cada linha.
func look() -> Dictionary:
	var choices := {}
	for row: String in ROWS:
		choices[row] = selected(row)
	return choices


## O nome da opção escolhida em cada linha, para mostrar na tela.
func names() -> Dictionary:
	var choices := look()
	for row: String in choices:
		choices[row] = options(row)[choices[row]]
	return choices


func _is_plush() -> bool:
	return selected("costume") in Catalog.PLUSH_COLORS


# Cada personagem guarda o próprio estilo; o fundo é o mesmo para os dois.
func _key(row: String) -> String:
	return row if row == "background" else row + "_" + gender


## Escolha salva, ou a primeira opção se não houver uma válida.
func _recall(key: String, valid: Array) -> String:
	var value: Variant = _saved.get_value(SECTION, key, valid[0])
	return value if value in valid else valid[0]


func _save(key: String, value: String) -> void:
	_saved.set_value(SECTION, key, value)
	_saved.save(_file)
