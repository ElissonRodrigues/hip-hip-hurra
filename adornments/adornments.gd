class_name Adornments
extends RefCounted
## Constrói joias e acessórios e os prende aos ossos do personagem. As fantasias estão em Costumes.

const GOLD := Color(1.0, 0.72, 0.22)
const BLACK := Color(0.05, 0.03, 0.03)
const RAINBOW: Array[Color] = [
	Color(1, 0.35, 0.45),
	Color(1, 0.62, 0.25),
	Color(1, 0.88, 0.3),
	Color(0.4, 0.85, 0.5),
	Color(0.35, 0.65, 1),
	Color(0.75, 0.5, 1)
]

# As malhas têm Z para cima; aqui tudo é montado com Y para cima e Z para a frente.
const Z_UP_TO_Y_UP := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)

var _skeleton: Skeleton3D
var _face: Array  # malha do rosto, lida uma vez só porque copiar é lento
var _skin: Skin
var _factory := PartFactory.new()
var _roots: Array[Node3D] = []


func _init(skeleton: Skeleton3D, head: ArrayMesh, skin: Skin) -> void:
	_skeleton = skeleton
	_face = head.surface_get_arrays(0)
	_skin = skin


func remove() -> void:
	for node in _roots:
		node.queue_free()
	_roots.clear()


func jewelry(type: String) -> void:
	if type in ["earrings", "set"]:
		_earrings(false)
	if type == "hoops":
		_earrings(true)
	if type in ["necklace", "set"]:
		_necklace()
	_merge_parts()


func accessory(type: String) -> void:
	match type:
		"glasses":
			_glasses()
		"crown":
			_crown()
		"flowers":
			_flowers()
	_merge_parts()


# --- joias ---


func _earrings(hoop: bool) -> void:
	var bone := _attach_to_bone("Bip01 Head")
	for u: float in [0.262, 0.742]:
		var lobe := _skin_point(Vector2(u, 0.408))
		var outer := signf(lobe.x) * 0.004
		if hoop:
			var ring := TorusMesh.new()
			ring.inner_radius = 0.014
			ring.outer_radius = 0.0175
			_add_part(
				bone,
				ring,
				_factory.metal(GOLD),
				lobe + Vector3(outer, -0.018, 0),
				Vector3(90, 0, 0)
			)
		else:
			_ball(bone, 0.0055, _factory.metal(GOLD), lobe + Vector3(outer, 0, 0.002))
			_ball(bone, 0.0085, _factory.pearl(), lobe + Vector3(outer, -0.014, 0.002))


func _necklace() -> void:
	var bone := _attach_to_bone("Bip01 Neck")
	var points: Array[Vector3] = []
	for i in 72:
		var u := (i + 0.5) / 72.0
		points.append(_skin_point(Vector2(u, 0.545 + 0.055 * pow(sin(PI * u), 2.0))))
	var center := Vector3.ZERO
	for p in points:
		center += p / points.size()
	var previous := Vector3.INF
	for p in points:
		if p.distance_to(previous) < 0.0095:
			continue
		previous = p
		_ball(bone, 0.0052, _factory.pearl(), p + (p - center).normalized() * 0.004)
	var front := points[36] + Vector3(0, -0.013, 0.007)
	_ball(bone, 0.009, _factory.metal(Color(0.85, 0.08, 0.2)), front)


# --- acessórios ---


func _glasses() -> void:
	var bone := _attach_to_bone("Bip01 Head")
	var black := _factory.variant(_factory.metal(Color(0.03, 0.03, 0.04)), {roughness = 0.08})
	var d := _bone_point("Bip01 REye")
	var e := _bone_point("Bip01 LEye")
	var z := maxf(d.z, e.z) + 0.034
	for eye: Vector3 in [d, e]:
		var side := signf(eye.x)
		var lens := SphereMesh.new()
		lens.radius = 0.027
		lens.height = 0.046
		var glass := _add_part(
			bone, lens, black, Vector3(eye.x + side * 0.002, eye.y - 0.003, z), Vector3.ZERO
		)
		glass.scale.z = 0.12
		var ear := _skin_point(Vector2(0.235 if side < 0 else 0.768, 0.32))
		_rod(
			bone,
			0.0022,
			_factory.metal(GOLD),
			Vector3(eye.x + side * 0.026, eye.y + 0.004, z),
			ear + Vector3(side * 0.006, 0.012, 0)
		)
	_rod(
		bone,
		0.0022,
		_factory.metal(GOLD),
		Vector3(d.x + 0.02, d.y + 0.004, z + 0.002),
		Vector3(e.x - 0.02, e.y + 0.004, z + 0.002)
	)


## Aro de ouro com oito pontas altas, bolinhas em cima e pedras na faixa.
func _crown() -> void:
	const POINTS := 8
	const STEPS := 96
	var bone := _attach_to_bone("Bip01 Head")
	var base := _head_top() - Vector3(0, 0.05, 0)
	var gold := _factory.metal(GOLD)
	var size := _head_size(base.y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in STEPS + 1:
		var a := TAU * i / STEPS
		var peak := 1.0 - absf(fposmod(POINTS * a / TAU, 1.0) * 2.0 - 1.0)  # 0 no vale, 1 na ponta
		st.add_vertex(_around_head(base, size, a, 0.0))
		st.add_vertex(_around_head(base, size, a, 0.032 + 0.045 * pow(peak, 1.4)))
	for i in STEPS:
		for k: int in [0, 1, 2, 1, 3, 2]:
			st.add_index(2 * i + k)
	st.generate_normals()
	_add_part(bone, st.commit(), gold, Vector3.ZERO, Vector3.ZERO)
	for height: float in [0.001, 0.027]:
		for i in STEPS:
			_rod(
				bone,
				0.0028,
				gold,
				_around_head(base, size, TAU * i / STEPS, height),
				_around_head(base, size, TAU * (i + 1) / STEPS, height)
			)
	for i in POINTS:
		var tip := TAU * (i + 0.5) / POINTS
		_ball(bone, 0.0065, gold, _around_head(base, size, tip, 0.08))
		_ball(bone, 0.0075, _factory.metal(RAINBOW[i % 6]), _around_head(base, size, tip, 0.014))
		_ball(bone, 0.004, _factory.pearl(), _around_head(base, size, TAU * i / POINTS, 0.014))


## Guirlanda de ramo verde com folhas e flores encostadas, apoiada no cabelo.
func _flowers() -> void:
	const FLOWERS := 18
	const STEPS := 48
	var bone := _attach_to_bone("Bip01 Head")
	var base := _head_top() - Vector3(0, 0.055, 0)
	var size := _head_size(base.y) * 0.97
	var green := _factory.matte(Color(0.2, 0.45, 0.16))
	for i in STEPS:
		_rod(
			bone,
			0.004,
			green,
			_around_head(base, size, TAU * i / STEPS, 0.004 * sin(i * 1.7)),
			_around_head(base, size, TAU * (i + 1) / STEPS, 0.004 * sin((i + 1) * 1.7))
		)
	for i in FLOWERS:
		var a := TAU * i / FLOWERS
		var big := i % 2 == 0
		var place := _around_head(base, size, a, 0.003 if big else -0.004)
		var outward := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.25)
		var paint := _factory.matte(
			[Color(1, 0.55, 0.7), Color(1, 0.93, 0.95), Color(0.75, 0.55, 0.95)][i % 3]
		)
		var radius := 0.025 if big else 0.019
		var petals := _add_part(
			bone, PartFactory.flower(radius), paint, place + outward.z * 0.005, Vector3.ZERO
		)
		petals.basis = outward * Basis(Vector3.BACK, i * 0.9)
		_ball(bone, radius * 0.3, _factory.matte(Color(1, 0.8, 0.2)), place + outward.z * 0.008)
		for side: float in [-1.0, 1.0]:
			var leaf := _add_part(
				bone,
				PartFactory.leaf(0.042),
				green,
				_around_head(base, size, a + side * 0.12, 0.0),
				Vector3.ZERO
			)
			leaf.basis = outward * Basis(Vector3.BACK, -side * (0.8 if big else 2.3))


## Metade da largura e do comprimento da cabeça com cabelo na altura `height`.
func _head_size(height: float) -> Vector2:
	var size := Vector2(0.07, 0.08)
	var middle := _head_middle()
	for v: Vector3 in _face[Mesh.ARRAY_VERTEX]:
		var point := v * Z_UP_TO_Y_UP
		if absf(point.y - height) < 0.008:
			size.x = maxf(size.x, absf(point.x - middle.x))
			size.y = maxf(size.y, absf(point.z - middle.z))
	return size + Vector2(0.004, 0.004)


## Ponto em volta da cabeça: `angle` 0 é a testa; mais alto, um pouco mais aberto.
func _around_head(base: Vector3, size: Vector2, angle: float, height: float) -> Vector3:
	var spread := 1.0 + 1.6 * maxf(height, 0.0)
	return base + Vector3(sin(angle) * size.x * spread, height, cos(angle) * size.y * spread)


# --- peças ---


## Cone de `base` até `base + way`.
func _spike(parent: Node3D, material: Material, base: Vector3, way: Vector3, radius: float) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = radius
	cone.height = way.length()
	cone.radial_segments = 8
	cone.rings = 0
	var node := _add_part(parent, cone, material, base + way / 2, Vector3.ZERO)
	node.quaternion = Quaternion(Vector3.UP, way.normalized())


## Junta as peças de mesmo osso e material numa malha só: cada peça solta é um desenho a mais
## por quadro, e o celular não dá conta de centenas. As achatadas ficam de fora porque a junção
## entortaria a luz delas.
func _merge_parts() -> void:
	for hook in _roots:
		if hook is not BoneAttachment3D:
			continue
		var groups := {}
		for node in hook.get_child(0).get_children():
			var part := node as MeshInstance3D
			if part and part.scale.is_equal_approx(Vector3.ONE):
				groups.get_or_add(part.material_override, []).append(part)
		for material: Material in groups:
			var parts: Array = groups[material]
			if parts.size() == 1:
				continue
			var st := SurfaceTool.new()
			for part: MeshInstance3D in parts:
				st.append_from(part.mesh, 0, part.transform)
				part.free()
			_add_part(hook.get_child(0), st.commit(), material, Vector3.ZERO, Vector3.ZERO)


## Nó que acompanha um osso; os filhos usam as coordenadas do corpo em repouso, em metros.
func _attach_to_bone(bone: String) -> Node3D:
	var hook := BoneAttachment3D.new()
	hook.bone_name = bone
	_skeleton.add_child(hook)
	_roots.append(hook)
	var offset := Node3D.new()
	offset.transform = _rest_pose(bone).affine_inverse() * Transform3D(Z_UP_TO_Y_UP)
	hook.add_child(offset)
	return offset


func _rest_pose(bone: String) -> Transform3D:
	for i in _skin.get_bind_count():
		if _skin.get_bind_name(i) == bone:
			return _skin.get_bind_pose(i).affine_inverse()
	return _skeleton.get_bone_global_rest(_skeleton.find_bone(bone))


func _bone_point(bone: String) -> Vector3:
	return _rest_pose(bone).origin * Z_UP_TO_Y_UP


func _head_middle() -> Vector3:
	var eyes := (_bone_point("Bip01 REye") + _bone_point("Bip01 LEye")) / 2
	return eyes + Vector3(0, 0.12, -0.085)


func _head_top() -> Vector3:
	var top := _head_middle()
	for v: Vector3 in _face[Mesh.ARRAY_VERTEX]:
		top.y = maxf(top.y, v.z)
	return top


## Lugar no rosto ou pescoço correspondente a um ponto da textura (igual em todas as cabeças).
func _skin_point(uv: Vector2) -> Vector3:
	var points: PackedVector3Array = _face[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = _face[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = _face[Mesh.ARRAY_INDEX]
	for t in range(0, indices.size(), 3):
		var a := uvs[indices[t]]
		var b := uvs[indices[t + 1]]
		var c := uvs[indices[t + 2]]
		var area := (b - a).cross(c - a)
		if absf(area) < 1e-9:
			continue
		var pb := (uv - a).cross(c - a) / area
		var pc := (b - a).cross(uv - a) / area
		if pb >= 0 and pc >= 0 and pb + pc <= 1:
			return (
				(
					points[indices[t]] * (1 - pb - pc)
					+ points[indices[t + 1]] * pb
					+ points[indices[t + 2]] * pc
				)
				* Z_UP_TO_Y_UP
			)
	var nearest := 0
	for i in uvs.size():
		if uvs[i].distance_squared_to(uv) < uvs[nearest].distance_squared_to(uv):
			nearest = i
	return points[nearest] * Z_UP_TO_Y_UP


func _add_part(
	parent: Node3D, mesh: Mesh, material: Material, place: Vector3, angles: Vector3
) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = place
	node.rotation_degrees = angles
	parent.add_child(node)
	return node


func _ball(parent: Node3D, radius: float, material: Material, place: Vector3) -> MeshInstance3D:
	return _add_part(parent, _factory.sphere(radius), material, place, Vector3.ZERO)


func _rod(parent: Node3D, radius: float, material: Material, from: Vector3, to: Vector3) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = from.distance_to(to)
	cylinder.radial_segments = 8
	cylinder.rings = 0
	var node := _add_part(parent, cylinder, material, (from + to) / 2, Vector3.ZERO)
	node.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
