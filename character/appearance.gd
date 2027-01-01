class_name Appearance
extends RefCounted
## Monta roupa, cabeça, cabelo e enfeites sobre o esqueleto de um personagem.

# Sempre na memória: shader esquecido é compilado de novo, e isso trava a tela.
const HEAD_SHADER := preload("res://character/head.gdshader")
const STRANDS_SHADER := preload("res://character/strands.gdshader")
const PLUSH_SHADER := preload("res://adornments/plush.gdshader")
const FAIRY_SHADER := preload("res://adornments/fairy.gdshader")
const TULLE_SHADER := preload("res://adornments/tulle.gdshader")

var _gender: String
var _skeleton: Skeleton3D
var _default_model: Dictionary  # malha e pele que já vêm no body.fbx
var _parts: Array[MeshInstance3D] = []
var _adornments: Costumes
var _loaded := {}  # caminho -> recurso; ler do disco trava a tela
var _in_use := {}
var _surfaces := {}  # [malha, sufixo] -> parte separada; copiar os vértices trava a tela


func _init(gender: String, body: Node3D) -> void:
	_gender = gender
	_skeleton = body.get_node("Skeleton3D")
	var mesh := _mesh(body)
	_default_model = {mesh = mesh.mesh, skin = mesh.skin}
	mesh.mesh = null  # as partes entram em dress()
	for file in _costume_files():  # em segundo plano, para a primeira fantasia não travar
		ResourceLoader.load_threaded_request(file)
	PartFactory.prepare()
	Costumes.prepare()


## Chaves de `look`: outfit, hairstyle, hair_color, makeup, jewelry, accessory, costume.
func dress(look: Dictionary) -> void:
	# O look antigo só sai no fim: assim o que não mudou continua na memória, sem nova leitura.
	var old_parts := _parts
	_parts = []
	_in_use.clear()
	var is_plush: bool = look.costume in Catalog.PLUSH_COLORS
	var hairstyle: String = look.hairstyle
	if is_plush:  # o capuz só comporta cabelo rente à cabeça
		hairstyle = _hood_hairstyle()

	_add_body(look.outfit, look.costume)
	var model := (
		_default_model
		if hairstyle == "original"
		else _load_model("hairstyles/%s/head.fbx" % hairstyle)
	)
	var head := _add_head(model, hairstyle, look.makeup, is_plush)
	if hairstyle != "original":
		_add_neck_lining(hairstyle)
	var strands := _add_loose_strands(model, hairstyle) if not is_plush else null
	if look.hair_color != "natural" and Catalog.HAIR_BRIGHTNESS[_gender][hairstyle] > 0:
		for part: MeshInstance3D in [head, strands]:
			if part:
				_tint(part.material_override, look.hair_color, hairstyle)

	for part in old_parts:
		part.free()
	if _adornments:
		_adornments.remove()
	_adornments = Costumes.new(_skeleton, head.mesh, model.skin)
	_adornments.jewelry(look.jewelry)
	_adornments.accessory(look.accessory)
	_adornments.costume(look.costume, _gender)
	if look.costume == "none":
		_forget_unused()


## O que toda fantasia usa. Fica na memória enquanto o personagem estiver em cena.
func _costume_files() -> Array[String]:
	var files: Array[String] = [_path("costume.res"), _path("fairy.png")]
	for hairstyle: String in [_hood_hairstyle(), "original"]:
		for kind: String in ["head", "normal"]:
			files.append(_path("hairstyles/%s/%s.png" % [hairstyle, kind]))
	return files


func _hood_hairstyle() -> String:
	return "short" if _gender == "male" else "original"


## Com fantasia nada é esquecido: a roupa e o cabelo de antes voltam quando ela sai.
func _forget_unused() -> void:
	var needed := _costume_files()
	for file: String in _loaded.keys():
		if file not in _in_use and file not in needed:
			_loaded.erase(file)
	var shown := _parts.map(func(part: MeshInstance3D) -> Mesh: return part.mesh)
	var kept := [_default_model.mesh, _loaded.get(_path("costume.res"))]
	for key: Array in _surfaces.keys():
		if key[0] not in kept and _surfaces[key] not in shown:
			_surfaces.erase(key)


func _path(file: String) -> String:
	return "res://character/%s/%s" % [_gender, file]


func _load(file: String) -> Resource:
	if file not in _loaded:
		var status := ResourceLoader.load_threaded_get_status(file)
		_loaded[file] = (
			load(file)
			if status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
			else ResourceLoader.load_threaded_get(file)
		)
	_in_use[file] = true
	return _loaded[file]


func _add_body(outfit: String, costume: String) -> void:
	if costume == "none":
		var model := (
			_default_model
			if outfit == Catalog.DEFAULT
			else _load_model("outfits/%s/body.fbx" % outfit)
		)
		_add_surface(model, "_body")
		return
	# Macacão liso feito por tools/costume: nada da roupa aparece por baixo.
	var model := {mesh = _load(_path("costume.res")), skin = _default_model.skin}
	var body := _add_surface(model, "_body")
	if costume in Catalog.PLUSH_COLORS:
		body.material_override = _material(
			PLUSH_SHADER,
			Catalog.PLUSH_PATTERNS.get(costume, {}).merged({color = Catalog.PLUSH_COLORS[costume]})
		)
		_add_surface(model, "_mittens").material_override = body.material_override
	else:
		_add_surface(model, "_hands").material_override = _body_skin()
		body.material_override = _material(
			FAIRY_SHADER,
			{
				cloth = _load(_path("fairy.png")),
				shoulder = _place("Bip01 L UpperArm"),
				wrist = _place("Bip01 L Hand"),
			}
		)


## Onde o osso fica no corpo em repouso: lado e altura.
func _place(bone: String) -> Vector2:
	var origin := _skeleton.get_bone_global_rest(_skeleton.find_bone(bone)).origin
	return Vector2(origin.x, origin.y)


## Material do corpo original, que tem a pele das mãos.
func _body_skin() -> Material:
	var mesh: ArrayMesh = _default_model.mesh
	for i in mesh.get_surface_count():
		if mesh.surface_get_material(i).resource_name.ends_with("_body"):
			return mesh.surface_get_material(i)
	return null


func _add_head(
	model: Dictionary, hairstyle: String, makeup: String, hooded: bool
) -> MeshInstance3D:
	var head := _add_surface(model, "_head")
	var paint := _material(
		HEAD_SHADER,
		{
			photo = _image(hairstyle, "head"),
			normal_texture = _image(hairstyle, "normal"),
			hide_ponytail = hooded and hairstyle == "original",
		}
	)
	if makeup != "none":
		paint.set_shader_parameter("makeup", load("res://adornments/makeup_%s.png" % makeup))
	head.material_override = paint
	return head


## As cabeças emprestadas têm o pescoço mais curto: a original aparece por baixo e fecha a gola.
func _add_neck_lining(hairstyle: String) -> void:
	var lining := _material(
		HEAD_SHADER,
		{
			photo = _image("original", "head"),
			normal_texture = _image("original", "normal"),
			neck_only = true,
			hide_ponytail = _gender == "female",
		}
	)
	if hairstyle == "shaved":  # o pescoço mais curto de todos
		lining.set_shader_parameter("nape", 0.46)
	_add_surface(_default_model, "_head").material_override = lining


## Devolve null quando o penteado não tem mechas soltas.
func _add_loose_strands(model: Dictionary, hairstyle: String) -> MeshInstance3D:
	var strands := _add_surface(model, "_opacity")
	if strands:
		strands.material_override = _material(
			STRANDS_SHADER, {photo = _image(hairstyle, "strands")}
		)
	return strands


func _tint(material: ShaderMaterial, color: String, hairstyle: String) -> void:
	material.set_shader_parameter("tint", 1.0)
	material.set_shader_parameter("hair_color", Catalog.HAIR_TINTS[color])
	material.set_shader_parameter("average_brightness", Catalog.HAIR_BRIGHTNESS[_gender][hairstyle])


func _image(hairstyle: String, kind: String) -> Texture2D:
	return _load(_path("hairstyles/%s/%s.png" % [hairstyle, kind]))


func _load_model(file: String) -> Dictionary:
	var scene: Node = _load(_path(file)).instantiate()
	var mesh := _mesh(scene)
	var model := {mesh = mesh.mesh, skin = mesh.skin}
	scene.free()
	return model


## Prende ao esqueleto a superfície de um modelo cujo material termina em `suffix`.
func _add_surface(model: Dictionary, suffix: String) -> MeshInstance3D:
	var key := [model.mesh, suffix]
	if key not in _surfaces:
		_surfaces[key] = _split(model.mesh, suffix)
	var mesh: ArrayMesh = _surfaces[key]
	if mesh.get_surface_count() == 0:
		return null
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.skin = model.skin
	_skeleton.add_child(part)
	part.skeleton = NodePath("..")
	_parts.append(part)
	return part


static func _split(source_mesh: ArrayMesh, suffix: String) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for i in source_mesh.get_surface_count():
		var material := source_mesh.surface_get_material(i)
		if material.resource_name.ends_with(suffix):
			mesh.add_surface_from_arrays(
				Mesh.PRIMITIVE_TRIANGLES,
				source_mesh.surface_get_arrays(i),
				[],
				{},
				source_mesh.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
			)
			mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	return mesh


static func _mesh(scene: Node) -> MeshInstance3D:
	return scene.find_children("*", "MeshInstance3D", true, false)[0]


static func _material(shader: Shader, values: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	for parameter: String in values:
		material.set_shader_parameter(parameter, values[parameter])
	return material
