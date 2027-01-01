class_name Blocks
extends RefCounted
## Junta formas simples e coloridas numa malha só, para cada veículo custar um desenho por quadro.
## As formas saem de poucos moldes guardados na memória: criar e ler cada uma travava o celular.

static var _material: StandardMaterial3D
static var _molds := {}  # vértices de cada molde

var _detail: int  # lados das formas redondas
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


## O cenário aparece longe e muitas vezes: com `detail` menor, pesa menos para desenhar.
func _init(detail := 20) -> void:
	_detail = detail


func add(shape: PrimitiveMesh, color: Color, place: Vector3, basis := Basis()) -> Blocks:
	var arrays := MeshJoiner.arrays_of(shape)
	var first := _vertices.size()
	_append(arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_NORMAL], color, Transform3D(basis, place))
	_add_indices(arrays[Mesh.ARRAY_INDEX], first)
	return self


func ball(color: Color, place: Vector3, size: Vector3) -> Blocks:
	var key := ["ball", _detail]
	if key not in _molds:
		var shape := SphereMesh.new()
		shape.radial_segments = _detail
		shape.rings = int(_detail / 2.0)
		_molds[key] = shape
	return add(_molds[key], color, place, Basis.from_scale(size * 2))


func box(color: Color, place: Vector3, size: Vector3) -> Blocks:
	if "box" not in _molds:
		_molds.box = BoxMesh.new()
	return add(_molds.box, color, place, Basis.from_scale(size))


## Tubo de pontas redondas entre dois pontos.
func tube(color: Color, from: Vector3, to: Vector3, radius: float) -> Blocks:
	if "tube" not in _molds:
		_molds.tube = _tube_mold()
	var mold: Dictionary = _molds.tube
	var turn := Basis(Quaternion(Vector3.UP, (to - from).normalized()))
	turn *= Basis.from_scale(Vector3.ONE * radius)
	var first := _vertices.size()
	_append(mold.top[0], mold.top[1], color, Transform3D(turn, to))
	_append(mold.bottom[0], mold.bottom[1], color, Transform3D(turn, from))
	_add_indices(mold.indices, first)
	return self


## Cápsula de raio 1 cortada ao meio: as metades se afastam conforme o tamanho do tubo.
static func _tube_mold() -> Dictionary:
	var shape := CapsuleMesh.new()
	shape.radius = 1.0
	shape.height = 4.0
	shape.radial_segments = 10
	shape.rings = 3
	var arrays := shape.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var half := 0
	while vertices[half].y > 0.01:
		half += 1
	for i in vertices.size():  # cada metade fica com a origem no centro da sua ponta redonda
		vertices[i].y = (
			maxf(vertices[i].y - 1.0, 0.0) if i < half else minf(vertices[i].y + 1.0, 0.0)
		)
	return {
		top = [vertices.slice(0, half), normals.slice(0, half)],
		bottom = [vertices.slice(half), normals.slice(half)],
		indices = arrays[Mesh.ARRAY_INDEX],
	}


## Aro com o eixo deitado em X.
func ring(color: Color, place: Vector3, inner: float, outer: float) -> Blocks:
	var key := [inner, outer]
	if key not in _molds:
		var shape := TorusMesh.new()
		shape.inner_radius = inner
		shape.outer_radius = outer
		shape.rings = 28
		shape.ring_segments = 10
		_molds[key] = shape
	return add(_molds[key], color, place, Basis(Vector3.BACK, PI / 2))


## Disco ou cone. `axis` aponta para a ponta de raio `top`.
func cone(
	color: Color, place: Vector3, axis: Vector3, bottom: float, top: float, height: float
) -> Blocks:
	var widest := maxf(bottom, top)
	var ends := Vector2(bottom, top) / widest
	var key := [ends, _detail]
	if key not in _molds:
		var shape := CylinderMesh.new()
		shape.bottom_radius = ends.x
		shape.top_radius = ends.y
		shape.height = 1.0
		shape.radial_segments = _detail
		shape.rings = 0
		_molds[key] = shape
	var size := Basis.from_scale(Vector3(widest, height, widest))
	return add(_molds[key], color, place, Basis(Quaternion(Vector3.UP, axis)) * size)


func _append(
	vertices: PackedVector3Array, normals: PackedVector3Array, color: Color, place: Transform3D
) -> void:
	_vertices.append_array(place * vertices)
	_normals.append_array(Transform3D(place.basis.inverse().transposed(), Vector3.ZERO) * normals)
	var paint := PackedColorArray()
	paint.resize(vertices.size())
	paint.fill(color)
	_colors.append_array(paint)


func _add_indices(indices: PackedInt32Array, first: int) -> void:
	for i in indices:
		_indices.append(first + i)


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
