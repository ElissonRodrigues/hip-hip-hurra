# Passa o corpo de cada personagem para o remesh.py e grava o macacão que ele devolve.
# godot --headless --path . -s tools/costume/mesh.gd
extends SceneTree

const PYTHON := "PYTHON"  # variável de ambiente com o Python que tem numpy, scipy e scikit-image


func _init() -> void:
	for gender in Catalog.GENDERS:
		_generate(gender)
	quit()


func _generate(gender: String) -> void:
	var scene: Node = load("res://character/%s/body.fbx" % gender).instantiate()
	var body: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var mesh: ArrayMesh = body.mesh
	var surface := 0
	while not mesh.surface_get_material(surface).resource_name.ends_with("_body"):
		surface += 1
	var arrays := mesh.surface_get_arrays(surface)
	var hand_bones: Array[int] = []
	for i in body.skin.get_bind_count():
		var bone := body.skin.get_bind_name(i)
		if "Hand" in bone or "Finger" in bone:
			hand_bones.append(i)
	var vertices: Array = []
	for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		vertices.append([v.x, v.y, v.z])
	var file := OS.get_temp_dir().path_join("costume_%s.json" % gender)
	_write(
		file,
		{
			vertices = vertices,
			indices = Array(arrays[Mesh.ARRAY_INDEX]),
			bones = Array(arrays[Mesh.ARRAY_BONES]),
			weights = Array(arrays[Mesh.ARRAY_WEIGHTS]),
			hand_bones = hand_bones,
		}
	)
	var python := OS.get_environment(PYTHON) if OS.has_environment(PYTHON) else "python3"
	var output := []
	var script := ProjectSettings.globalize_path("res://tools/costume/remesh.py")
	if OS.execute(python, [script, file], output, true) != 0:
		printerr("".join(output))
		return
	var result: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	DirAccess.remove_absolute(file)

	var costume := ArrayMesh.new()
	_add(costume, "costume_body", _surface(result, result.body))
	_add(costume, "costume_mittens", _surface(result, result.mittens))
	# As mãos de verdade, para a fantasia que não tem luva.
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(result.hands)
	_add(costume, "costume_hands", arrays)
	ResourceSaver.save(
		costume, "res://character/%s/costume.res" % gender, ResourceSaver.FLAG_COMPRESS
	)
	scene.free()


func _surface(result: Dictionary, indices: Array) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var places := PackedVector2Array()
	for i in result.vertices.size():
		var v: Array = result.vertices[i]
		var n: Array = result.normals[i]
		vertices.append(Vector3(v[0], v[1], v[2]))
		normals.append(Vector3(n[0], n[1], n[2]))
		uvs.append(Vector2(atan2(v[0], v[1]) / TAU, v[2]))  # desenho do pelo
		places.append(Vector2(v[0], v[1]))  # listras e manchas
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = places
	arrays[Mesh.ARRAY_BONES] = PackedInt32Array(result.bones)
	arrays[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(result.weights)
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(indices)
	return arrays


func _add(mesh: ArrayMesh, label: String, arrays: Array) -> void:
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.resource_name = label
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)


func _write(file: String, data: Dictionary) -> void:
	var out := FileAccess.open(file, FileAccess.WRITE)
	out.store_string(JSON.stringify(data))
	out.close()
