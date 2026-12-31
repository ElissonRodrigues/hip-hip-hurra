class_name Appearance
extends RefCounted
## Monta roupa, cabeça, cabelo e enfeites sobre o esqueleto de um personagem.

var _gender: String
var _skeleton: Skeleton3D
var _default_model: Dictionary  # malha e pele que já vêm no body.fbx
var _parts: Array[MeshInstance3D] = []
var _adornments: Adornments


func _init(gender: String, body: Node3D) -> void:
	_gender = gender
	_skeleton = body.get_node("Skeleton3D")
	var mesh := _mesh(body)
	_default_model = {mesh = mesh.mesh, skin = mesh.skin}
	mesh.mesh = null  # as partes entram em dress()


## Chaves de `look`: outfit, hairstyle, hair_color, makeup, jewelry, accessory, costume.
func dress(look: Dictionary) -> void:
	# O look antigo só sai no fim: assim o que não mudou continua na memória, sem nova leitura.
	var old_parts := _parts
	_parts = []
	var is_plush: bool = look.costume in Catalog.PLUSH_COLORS
	var hairstyle: String = look.hairstyle
	if is_plush:  # o capuz só comporta cabelo rente à cabeça
		hairstyle = "short" if _gender == "male" else "original"

	_add_body(look.outfit, look.costume)
	var model := (
		_default_model if hairstyle == "original" else _load_model("hairstyles", hairstyle, "head")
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
	_adornments = Adornments.new(_skeleton, head.mesh, model.skin)
	_adornments.jewelry(look.jewelry)
	_adornments.accessory(look.accessory)
	_adornments.costume(look.costume)


func _add_body(outfit: String, costume: String) -> void:
	var body := _add_surface(
		_default_model if outfit == Catalog.DEFAULT else _load_model("outfits", outfit, "body"),
		"_body"
	)
	if costume in Catalog.PLUSH_COLORS:
		body.material_override = _material(
			"res://adornments/plush.gdshader", {color = Catalog.PLUSH_COLORS[costume]}
		)


func _add_head(
	model: Dictionary, hairstyle: String, makeup: String, hooded: bool
) -> MeshInstance3D:
	var head := _add_surface(model, "_head")
	var paint := _material(
		"res://character/head.gdshader",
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
		"res://character/head.gdshader",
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
			"res://character/strands.gdshader", {photo = _image(hairstyle, "strands")}
		)
	return strands


func _tint(material: ShaderMaterial, color: String, hairstyle: String) -> void:
	material.set_shader_parameter("tint", 1.0)
	material.set_shader_parameter("hair_color", Catalog.HAIR_TINTS[color])
	material.set_shader_parameter("average_brightness", Catalog.HAIR_BRIGHTNESS[_gender][hairstyle])


func _image(hairstyle: String, kind: String) -> Texture2D:
	return load("res://character/%s/hairstyles/%s/%s.png" % [_gender, hairstyle, kind])


func _load_model(type: String, option: String, file: String) -> Dictionary:
	var scene: Node = (
		load("res://character/%s/%s/%s/%s.fbx" % [_gender, type, option, file]).instantiate()
	)
	var mesh := _mesh(scene)
	var model := {mesh = mesh.mesh, skin = mesh.skin}
	scene.free()
	return model


## Prende ao esqueleto a superfície de um modelo cujo material termina em `suffix`.
func _add_surface(model: Dictionary, suffix: String) -> MeshInstance3D:
	var source_mesh: ArrayMesh = model.mesh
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
	if mesh.get_surface_count() == 0:
		return null
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.skin = model.skin
	_skeleton.add_child(part)
	part.skeleton = NodePath("..")
	_parts.append(part)
	return part


static func _mesh(scene: Node) -> MeshInstance3D:
	return scene.find_children("*", "MeshInstance3D", true, false)[0]


static func _material(shader: String, values: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(shader)
	for parameter: String in values:
		material.set_shader_parameter(parameter, values[parameter])
	return material
