class_name Blocks
extends RefCounted
## Junta formas simples e coloridas numa malha só, para cada veículo custar um desenho por quadro.

static var _material: StandardMaterial3D

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func add(shape: PrimitiveMesh, color: Color, place: Vector3, basis := Basis()) -> Blocks:
	var arrays := shape.get_mesh_arrays()
	var first := _vertices.size()
	var normal_basis := basis.inverse().transposed()
	for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		_vertices.append(basis * v + place)
		_colors.append(color)
	for n: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
		_normals.append((normal_basis * n).normalized())
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		_indices.append(first + i)
	return self


func ball(color: Color, place: Vector3, size: Vector3) -> Blocks:
	var shape := SphereMesh.new()
	shape.radial_segments = 20
	shape.rings = 10
	return add(shape, color, place, Basis.from_scale(size * 2))


func box(color: Color, place: Vector3, size: Vector3) -> Blocks:
	var shape := BoxMesh.new()
	shape.size = size
	return add(shape, color, place)


## Tubo de pontas redondas entre dois pontos.
func tube(color: Color, from: Vector3, to: Vector3, radius: float) -> Blocks:
	var shape := CapsuleMesh.new()
	shape.radius = radius
	shape.height = from.distance_to(to) + radius * 2
	shape.radial_segments = 10
	shape.rings = 3
	var turn := Basis(Quaternion(Vector3.UP, (to - from).normalized()))
	return add(shape, color, (from + to) / 2, turn)


## Aro com o eixo deitado em X.
func ring(color: Color, place: Vector3, inner: float, outer: float) -> Blocks:
	var shape := TorusMesh.new()
	shape.inner_radius = inner
	shape.outer_radius = outer
	shape.rings = 28
	shape.ring_segments = 10
	return add(shape, color, place, Basis(Vector3.BACK, PI / 2))


## Disco ou cone. `axis` aponta para a ponta de raio `top`.
func cone(
	color: Color, place: Vector3, axis: Vector3, bottom: float, top: float, height: float
) -> Blocks:
	var shape := CylinderMesh.new()
	shape.bottom_radius = bottom
	shape.top_radius = top
	shape.height = height
	shape.radial_segments = 20
	shape.rings = 0
	return add(shape, color, place, Basis(Quaternion(Vector3.UP, axis)))


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if not _material:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.45
	result.surface_set_material(0, _material)
	return result


func instance() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh()
	return node
