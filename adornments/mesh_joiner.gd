class_name MeshJoiner
extends RefCounted
## Junta várias formas numa malha só, para custar um desenho por quadro. Trabalha com os vértices
## guardados na memória: buscar de volta na placa de vídeo custa 1 ms por forma no celular.

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _uvs := PackedVector2Array()
var _uv2s := PackedVector2Array()
var _indices := PackedInt32Array()


## Vértices de uma malha, lidos da placa de vídeo uma vez só e guardados junto dela.
static func arrays_of(mesh: Mesh) -> Array:
	if not mesh.has_meta(&"arrays"):
		mesh.set_meta(&"arrays", mesh.surface_get_arrays(0))
	return mesh.get_meta(&"arrays")


## Termina a malha de `st`, já com os vértices guardados.
static func finish(st: SurfaceTool) -> ArrayMesh:
	var arrays := st.commit_to_arrays()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.set_meta(&"arrays", arrays)
	return mesh


func append(arrays: Array, place: Transform3D) -> void:
	var first := _vertices.size()
	_vertices.append_array(place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	# A inversa transposta mantém a luz certa nas formas achatadas.
	var turn := Transform3D(place.basis.inverse().transposed(), Vector3.ZERO)
	_normals.append_array(turn * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	if arrays[Mesh.ARRAY_TEX_UV] != null:
		_uvs.append_array(arrays[Mesh.ARRAY_TEX_UV])
	if arrays[Mesh.ARRAY_TEX_UV2] != null:
		_uv2s.resize(first)
		_uv2s.append_array(arrays[Mesh.ARRAY_TEX_UV2])
	_uvs.resize(_vertices.size())
	if arrays[Mesh.ARRAY_INDEX] == null:
		for i in range(first, _vertices.size()):
			_indices.append(i)
	else:
		for i: int in arrays[Mesh.ARRAY_INDEX]:
			_indices.append(first + i)


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	if not _uv2s.is_empty():
		_uv2s.resize(_vertices.size())
		arrays[Mesh.ARRAY_TEX_UV2] = _uv2s
	arrays[Mesh.ARRAY_INDEX] = _indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	result.set_meta(&"arrays", arrays)
	return result
