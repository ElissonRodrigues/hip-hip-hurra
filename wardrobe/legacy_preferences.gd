class_name LegacyPreferences
## Até a versão 1.7 as escolhas eram salvas com nomes em português.
## Converte uma vez, para quem atualizar não perder o estilo montado.

const OLD_FILE := "user://preferencias.cfg"
const OLD_SECTION := "personagem"
const NEW_NAMES := {
	"homem": "male",
	"mulher": "female",
	"genero": "gender",
	"roupa": "outfit",
	"fantasia": "costume",
	"cabelo": "hairstyle",
	"cor": "hair_color",
	"maquiagem": "makeup",
	"joias": "jewelry",
	"acessorio": "accessory",
	"fundo": "background",
	"padrao": "default",
	"jogador": "football_kit",
	"terno": "suit",
	"medico": "doctor",
	"agasalho": "tracksuit",
	"social": "dress_shirt",
	"curto": "short",
	"liso": "straight",
	"black": "afro",
	"careca": "shaved",
	"chanel": "bob",
	"longo": "long",
	"ondulado": "wavy",
	"cacheado": "curly",
	"crespo": "coily",
	"preto": "black",
	"castanho": "brown",
	"loiro": "blonde",
	"ruivo": "red",
	"rosa": "pink",
	"azul": "blue",
	"roxo": "purple",
	"nenhuma": "none",
	"nenhum": "none",
	"festa": "party",
	"torcida": "fan",
	"gatinho": "kitten",
	"brincos": "earrings",
	"argolas": "hoops",
	"colar": "necklace",
	"conjunto": "set",
	"oculos": "glasses",
	"coroa": "crown",
	"flores": "flowers",
	"fada": "fairy",
	"unicornio": "unicorn",
	"urso": "bear",
	"campo": "field",
	"sala": "living_room",
	"floresta": "forest",
	"jardim": "garden",
	"praia": "beach",
	"estadio": "stadium",
	"cidade": "city",
}


static func migrate(old_file: String, new_file: String) -> void:
	var old := ConfigFile.new()
	if (
		FileAccess.file_exists(new_file)
		or old.load(old_file) != OK
		or not old.has_section(OLD_SECTION)
	):
		return
	var new := ConfigFile.new()
	for key in old.get_section_keys(OLD_SECTION):
		var words := Array(key.split("_")).map(_translate)
		new.set_value(
			Wardrobe.SECTION, "_".join(words), _translate(old.get_value(OLD_SECTION, key))
		)
	if new.save(new_file) == OK:
		DirAccess.remove_absolute(old_file)


static func _translate(word: String) -> String:
	return NEW_NAMES.get(word, word)
