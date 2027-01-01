# godot --headless --path . -s tests/test_wardrobe.gd
# Passa por todas as opções dos dois personagens, sem mexer nas preferências salvas.
extends SceneTree


func _init() -> void:
	_run_tests.call_deferred()


func _run_tests() -> void:
	var missing: Array[String] = []
	for gender in Catalog.GENDERS:
		for type: String in ["outfits", "hairstyles"]:
			var options: Dictionary = (Catalog.OUTFITS if type == "outfits" else Catalog.HAIRSTYLES)[gender]
			for option: String in options:
				if option not in [Catalog.DEFAULT, "original"]:
					missing.append(
						(
							"res://character/%s/%s/%s/%s.fbx"
							% [gender, type, option, "body" if type == "outfits" else "head"]
						)
					)
				if type == "hairstyles":
					for image: String in ["head", "normal", "strands"]:
						if image != "strands" or option != "shaved":
							missing.append(
								"res://character/%s/hairstyles/%s/%s.png" % [gender, option, image]
							)
	for makeup: String in Catalog.MAKEUPS:
		if makeup != "none":
			missing.append("res://adornments/makeup_%s.png" % makeup)
	missing = missing.filter(func(file: String) -> bool: return not ResourceLoader.exists(file))

	var game: Node = load("res://main.tscn").instantiate()
	game.preferences_path = "user://test_wardrobe.cfg"
	root.add_child(game)
	await process_frame
	var wardrobe: Wardrobe = game._wardrobe
	var changes := 0
	for gender in Catalog.GENDERS:
		game._select_gender(gender)
		for row: String in Wardrobe.ROWS:
			for i in wardrobe.options(row).size():
				game._change_style(row, 1)
				changes += 1
				await process_frame
	# O capuz não pode apagar o penteado escolhido.
	wardrobe._save("hairstyle_female", "coily")
	wardrobe._save("costume_female", "bear")
	game._change_style("hairstyle", 1)
	wardrobe._save("costume_female", "none")
	var hairstyle: String = wardrobe.selected("hairstyle")
	# A fantasia substitui a roupa, que volta quando ela sai.
	wardrobe._save("outfit_female", "suit")
	var suit_shown := _shows_outfit(game)
	var costumes_cover := true
	for costume: String in Catalog.COSTUMES:
		wardrobe._save("costume_female", costume)
		costumes_cover = costumes_cover and _shows_outfit(game) == (costume == "none")
	wardrobe._save("costume_female", "none")
	costumes_cover = costumes_cover and suit_shown and _shows_outfit(game)
	# Cada peça solta é um desenho a mais por quadro no celular: a fada já teve mais de 100.
	wardrobe._save("costume_female", "fairy")
	game._character.dress(wardrobe.look())
	await process_frame  # as peças antigas saem no fim do quadro
	var pieces: Array[Node] = game._character.find_children("*", "MeshInstance3D", true, false)
	var is_light: bool = pieces.size() < 35
	wardrobe._save("costume_female", "none")
	# Mexer no rosto de costas traz o personagem de frente.
	game._character.rotation.y = PI
	game._change_style("makeup", 1)
	var facing_front: bool = game._character.rotation.y == 0.0
	# O hurra pedido durante a queda acontece quando o personagem se levanta.
	game._character.fall()
	game._cheer()
	game._character._anim.advance(10.0)
	var cheered: bool = game._character._anim.current_animation == "mocap/cheer"
	DirAccess.remove_absolute("user://test_wardrobe.cfg")
	var migrated := _keeps_old_preferences()
	if (
		missing.is_empty()
		and changes > 80
		and hairstyle == "coily"
		and facing_front
		and costumes_cover
		and is_light
		and cheered
		and migrated
	):
		print("wardrobe ok")
		quit()
	else:
		printerr(
			"FAILED ",
			{
				missing = missing,
				changes = changes,
				hairstyle = hairstyle,
				facing_front = facing_front,
				costumes_cover = costumes_cover,
				pieces = pieces.size(),
				cheered = cheered,
				migrated = migrated
			}
		)
		quit(1)


## A roupa escolhida (terno) está no corpo?
func _shows_outfit(game: Node) -> bool:
	game._character.dress(game._wardrobe.look())
	for part: MeshInstance3D in game._character._appearance._parts:
		if "f020_body" in part.mesh.surface_get_material(0).resource_name:
			return part.material_override == null
	return false


## Quem atualiza da versão 1.7 continua com o estilo que tinha.
func _keeps_old_preferences() -> bool:
	const OLD := "user://test_old.cfg"
	const NEW := "user://test_new.cfg"
	var old := ConfigFile.new()
	for pair: Array in [
		["genero", "mulher"],
		["cabelo_mulher", "cacheado"],
		["cor_mulher", "preto"],
		["cabelo_homem", "black"],
		["fundo", "sala"]
	]:
		old.set_value("personagem", pair[0], pair[1])
	old.save(OLD)
	LegacyPreferences.migrate(OLD, NEW)
	var wardrobe := Wardrobe.new(NEW)
	var kept := (
		wardrobe.gender == "female"
		and wardrobe.selected("hairstyle") == "curly"
		and wardrobe.selected("hair_color") == "black"
		and wardrobe.selected("background") == "living_room"
	)
	wardrobe.select_gender("male")
	kept = kept and wardrobe.selected("hairstyle") == "afro" and not FileAccess.file_exists(OLD)
	DirAccess.remove_absolute(NEW)
	return kept
