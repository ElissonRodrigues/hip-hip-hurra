class_name Adornments
extends RefCounted
## Constrói joias, acessórios e fantasias e os prende aos ossos do personagem.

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


func costume(type: String, gender: String) -> void:
	match type:
		"fairy":
			_fairy()
		"unicorn":
			_unicorn()
		"bear":
			_bear()
		"bee":
			_bee()
		"cow":
			_cow()
			if gender == "female":
				_udder()
		"dinosaur":
			_dinosaur()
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


# --- fantasias ---


func _fairy() -> void:
	_flowers()
	_wings(Vector2(0.62, 0.72), 0.35)
	_skirt()
	_wand()


## `beat` é quanto dura cada batida, em segundos.
func _wings(size: Vector2, beat: float) -> void:
	var back := _attach_to_bone("Bip01 Spine2")
	var material := _factory.wing()
	var wing_root := _bone_point("Bip01 Spine2") + Vector3(0, 0.02, -0.13)
	for side: float in [1.0, -1.0]:
		var hinge := Node3D.new()
		hinge.position = wing_root + Vector3(side * 0.02, 0, 0)
		hinge.scale.x = side
		back.add_child(hinge)
		var wing := QuadMesh.new()
		wing.size = size
		wing.center_offset = Vector3(size.x / 2, 0.06, 0)
		var mesh := MeshInstance3D.new()
		mesh.mesh = wing
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hinge.add_child(mesh)
		mesh.rotation.y = 0.25
		var flap := mesh.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		flap.tween_property(mesh, "rotation:y", 0.75, beat)
		flap.tween_property(mesh, "rotation:y", 0.15, beat)


## Saia de tule franzida: forro e véus, um por cima do outro, com laço de cetim.
func _skirt() -> void:
	var hips := _attach_to_bone("Bip01 Pelvis")
	var waist := _bone_point("Bip01 Pelvis") + Vector3(0, 0.1, 0.01)
	const VEILS: Array[Color] = [
		Color(0.62, 0.3, 0.62), Color(0.9, 0.57, 0.86), Color(1, 0.74, 0.86)
	]
	var skirt := Skirt.new(_skeleton, hips, waist)
	hips.add_child(skirt)
	for layer in VEILS.size():
		var veil := _factory.tulle(VEILS[layer], 1.0 if layer == 0 else 0.6)
		var spread := 0.175 + 0.03 * layer
		var part := _add_part(
			skirt, _veil(spread, 0.34 - 0.04 * layer, layer * 2.0), veil, Vector3.ZERO, Vector3.ZERO
		)
		part.extra_cull_margin = 0.4  # o shader levanta o véu
		(part.material_override as ShaderMaterial).render_priority = layer
	var satin := _factory.satin(Catalog.FAIRY_COLOR)
	var knot := waist + Vector3(0, 0.005, -0.15)
	_ball(hips, 0.022, satin, knot)
	for side: float in [-1.0, 1.0]:
		var loop := _ball(hips, 0.05, satin, knot + Vector3(side * 0.058, 0.012, 0))
		loop.scale = Vector3(1.0, 0.75, 0.3)
		loop.rotation.z = side * 0.35
		var tail := _ball(hips, 0.05, satin, knot + Vector3(side * 0.035, -0.085, -0.03))
		tail.scale = Vector3(0.4, 1.7, 0.12)
		tail.rotation = Vector3(0.45, 0, side * 0.25)


func _veil(spread: float, drop: float, turn: float) -> ArrayMesh:
	const SEGMENTS := 180
	const RINGS := 8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in RINGS + 1:
		var t := f / float(RINGS)
		for v in SEGMENTS + 1:
			var a := TAU * v / SEGMENTS
			var fold := sin(a * 17 + turn) + 0.45 * sin(a * 29 + turn * 3)
			var radius := 0.15 + spread * pow(t, 0.75) + 0.02 * t * fold
			st.set_uv(Vector2(v / float(SEGMENTS), t))
			st.add_vertex(
				Vector3(
					sin(a) * radius, -drop * pow(t, 1.25) - 0.006 * t * fold, cos(a) * radius * 0.9
				)
			)
	for f in RINGS:
		for v in SEGMENTS:
			var i := f * (SEGMENTS + 1) + v
			for k: int in [i, i + 1, i + SEGMENTS + 1, i + 1, i + SEGMENTS + 2, i + SEGMENTS + 1]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


func _wand() -> void:
	var hand := _attach_to_bone("Bip01 R Hand")
	var wrist := _bone_point("Bip01 R Hand")
	var finger := _bone_point("Bip01 R Finger1")
	var along := (finger - wrist).normalized()
	var palm := wrist + along * 0.085
	# Perpendicular aos dedos, como quem segura um cabo.
	var direction := along.cross(Vector3.RIGHT).normalized()
	if direction.z < 0:
		direction = -direction
	var wand := Wand.new(_skeleton, hand, palm, direction)
	hand.add_child(wand)
	_rod(wand, 0.005, _factory.matte(Color(1, 0.95, 1)), Vector3.DOWN * 0.06, Vector3.UP * 0.26)
	var star := Vector3.UP * 0.285
	var glowing := (
		_factory
		. variant(
			_factory.matte(Color(1, 0.86, 0.3)),
			{
				emission = Color(1, 0.75, 0.2),
				emission_energy_multiplier = 0.8,
			}
		)
	)
	_add_part(wand, PartFactory.star(0.05, 0.022, 0.014), glowing, star, Vector3.ZERO)
	var dust := CPUParticles3D.new()
	var grain := SphereMesh.new()
	grain.radius = 0.006
	grain.height = 0.012
	grain.radial_segments = 6
	grain.rings = 3
	grain.material = glowing
	dust.mesh = grain
	dust.amount = 24
	dust.lifetime = 1.0
	dust.spread = 180.0
	dust.gravity = Vector3(0, -0.35, 0)
	dust.initial_velocity_min = 0.05
	dust.initial_velocity_max = 0.22
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.position = star
	wand.add_child(dust)


func _bear() -> void:
	var brown: Color = Catalog.PLUSH_COLORS.bear
	var light := Color(0.82, 0.62, 0.42)
	var bone := _attach_to_bone("Bip01 Head")
	var center := _hood(bone, brown)
	for side: float in [1.0, -1.0]:
		var ear := center + Vector3(side * 0.095, 0.125, 0.0)
		_ball(bone, 0.045, _factory.plush(brown), ear).scale.z = 0.55
		_ball(bone, 0.028, _factory.plush(light), ear + Vector3(0, -0.002, 0.018)).scale.z = 0.4
	_ball(bone, 0.034, _factory.plush(light), center + Vector3(0, 0.135, 0.085)).scale = Vector3(
		1.15, 0.8, 0.8
	)
	_ball(bone, 0.012, _factory.metal(BLACK), center + Vector3(0, 0.145, 0.112))
	_hood_eyes(bone, center)
	var belly := _attach_to_bone("Bip01 Spine")
	var tummy := _ball(
		belly, 0.15, _factory.plush(light), _bone_point("Bip01 Spine") + Vector3(0, 0.09, 0.1)
	)
	tummy.scale = Vector3(0.82, 1.15, 0.52)
	var hips := _attach_to_bone("Bip01 Pelvis")
	_ball(hips, 0.055, _factory.plush(brown), _bone_point("Bip01 Pelvis") + Vector3(0, 0.03, -0.16))


func _hood_eyes(bone: Node3D, center: Vector3) -> void:
	for side: float in [1.0, -1.0]:
		_ball(bone, 0.009, _factory.metal(BLACK), center + Vector3(side * 0.042, 0.162, 0.07))


func _bee() -> void:
	var bone := _attach_to_bone("Bip01 Head")
	var center := _hood(bone, Catalog.PLUSH_COLORS.bee)
	_hood_eyes(bone, center)
	for side: float in [1.0, -1.0]:
		var root := center + Vector3(side * 0.04, 0.15, 0.02)
		var tip := root + Vector3(side * 0.045, 0.115, 0.03)
		_rod(bone, 0.005, _factory.matte(BLACK), root, tip)
		_ball(bone, 0.018, _factory.plush(BLACK), tip)
	_wings(Vector2(0.4, 0.46), 0.06)
	# Bumbum listrado e empinado, com o ferrão na ponta.
	var hips := _attach_to_bone("Bip01 Pelvis")
	var rump := Node3D.new()
	rump.position = _bone_point("Bip01 Pelvis") + Vector3(0, 0.0, -0.2)
	rump.rotation_degrees.x = -110  # +Y passa a apontar para trás e um pouco para baixo
	hips.add_child(rump)
	var stripes: Dictionary = Catalog.PLUSH_PATTERNS.bee.merged({stripe_width = 0.17}, true)
	var fluff := _factory.plush(Catalog.PLUSH_COLORS.bee, stripes)
	_ball(rump, 0.17, fluff, Vector3.ZERO).scale = Vector3(1.0, 1.3, 0.95)
	var sting := CylinderMesh.new()
	sting.top_radius = 0.0
	sting.bottom_radius = 0.03
	sting.height = 0.1
	_add_part(rump, sting, _factory.plush(BLACK), Vector3(0, 0.255, 0), Vector3.ZERO)


func _cow() -> void:
	var white: Color = Catalog.PLUSH_COLORS.cow
	var pink := Color(0.95, 0.6, 0.62)
	var bone := _attach_to_bone("Bip01 Head")
	var center := _hood(bone, white)
	_hood_eyes(bone, center)
	for side: float in [1.0, -1.0]:
		var ear := _ball(
			bone, 0.045, _factory.plush(BLACK), center + Vector3(side * 0.145, 0.085, 0.0)
		)
		ear.scale = Vector3(1.0, 0.55, 0.4)
		ear.rotation_degrees.z = -side * 18
		var horn := CylinderMesh.new()
		horn.top_radius = 0.003
		horn.bottom_radius = 0.018
		horn.height = 0.07
		_add_part(
			bone,
			horn,
			_factory.matte(Color(0.9, 0.8, 0.6)),
			center + Vector3(side * 0.075, 0.175, 0.01),
			Vector3(0, 0, -side * 22)
		)
		# Mancha em volta de um olho só.
		if side > 0:
			var patch := center + Vector3(0.05, 0.15, 0.045)
			_ball(bone, 0.034, _factory.plush(BLACK), patch).scale = Vector3(1.0, 0.9, 0.7)
	var muzzle := center + Vector3(0, 0.135, 0.085)
	_ball(bone, 0.034, _factory.plush(pink), muzzle).scale = Vector3(1.4, 0.75, 0.8)
	for side: float in [1.0, -1.0]:
		_ball(bone, 0.006, _factory.metal(BLACK), muzzle + Vector3(side * 0.02, 0.004, 0.026))
	# Sininho no pescoço.
	var neck := _attach_to_bone("Bip01 Spine2")
	var bell := center + Vector3(0, -0.225, 0.115)
	_ball(neck, 0.028, _factory.metal(GOLD), bell)
	_ball(neck, 0.008, _factory.metal(BLACK), bell + Vector3(0, -0.026, 0.008))
	# Rabo fino com um tufo na ponta.
	var hips := _attach_to_bone("Bip01 Pelvis")
	var tail := _bone_point("Bip01 Pelvis") + Vector3(0, 0.05, -0.14)
	var tuft := tail + Vector3(0.03, -0.38, -0.08)
	_rod(hips, 0.01, _factory.plush(white), tail, tuft)
	_ball(hips, 0.032, _factory.plush(BLACK), tuft).scale = Vector3(0.8, 1.5, 0.8)


## Úbere cor-de-rosa na barriga, com quatro tetas.
func _udder() -> void:
	var belly := _attach_to_bone("Bip01 Spine")
	var pink := _factory.plush(Color(0.98, 0.68, 0.7))
	var tip := _factory.plush(Color(0.92, 0.5, 0.55))
	var center := _bone_point("Bip01 Spine") + Vector3(0, 0.03, 0.1)
	_ball(belly, 0.095, pink, center).scale = Vector3(1.15, 0.85, 0.75)
	for side: float in [-1.0, 1.0]:
		for row: float in [0.0, 1.0]:
			var root := center + Vector3(side * 0.045, -0.015 - 0.035 * row, 0.062 - 0.02 * row)
			var end := root + Vector3(side * 0.012, -0.03, 0.032)
			_rod(belly, 0.013, pink, root, end)
			_ball(belly, 0.0145, tip, end)


func _dinosaur() -> void:
	var green: Color = Catalog.PLUSH_COLORS.dinosaur
	var skin := _factory.plush(green)
	var light := _factory.plush(Color(0.78, 0.85, 0.45))
	var ivory := _factory.matte(Color(0.97, 0.95, 0.86))
	var bone := _attach_to_bone("Bip01 Head")
	var center := _hood(bone, green)
	# Focinho por cima da testa, com os dentes em volta do rosto.
	_ball(bone, 0.085, skin, center + Vector3(0, 0.15, 0.1)).scale = Vector3(1.1, 0.62, 1.15)
	for side: float in [1.0, -1.0]:
		var eye := center + Vector3(side * 0.062, 0.2, 0.045)
		_ball(bone, 0.034, skin, eye + Vector3(0, 0, -0.012))
		_ball(bone, 0.027, ivory, eye)
		_ball(bone, 0.014, _factory.metal(BLACK), eye + Vector3(side * 0.004, 0.003, 0.019))
		_ball(bone, 0.007, _factory.matte(BLACK), center + Vector3(side * 0.03, 0.178, 0.182))
	for i in 9:
		var a := PI / 2 + (i - 4) * 0.27
		var place := center + _hood_point(deg_to_rad(132.0), a)
		_spike(bone, ivory, place + Vector3(0, 0, 0.012), Vector3(0, -0.032, 0), 0.011)
	for i in 5:
		var a := lerpf(0.0, -1.9, i / 4.0)
		var way := Vector3(0, cos(a), sin(a))
		_plate(bone, center + way * Vector3(0, 0.16, 0.148), way, 0.06)
	for spot: Array in [["Bip01 Spine2", 0.06], ["Bip01 Spine1", 0.05], ["Bip01 Spine", 0.05]]:
		var place := _bone_point(spot[0]) + Vector3(0, spot[1], -0.12)
		_plate(_attach_to_bone(spot[0]), place, Vector3(0, 0.25, -1).normalized(), 0.1)
	var belly := _bone_point("Bip01 Spine") + Vector3(0, 0.09, 0.115)
	_ball(_attach_to_bone("Bip01 Spine"), 0.15, light, belly).scale = Vector3(0.82, 1.2, 0.58)
	_dinosaur_tail(skin)
	for side: String in ["L", "R"]:
		var foot := _attach_to_bone("Bip01 %s Toe0" % side)
		var toe := _bone_point("Bip01 %s Toe0" % side)
		var ahead := (toe - _bone_point("Bip01 %s Foot" % side)) * Vector3(1, 0, 1)
		ahead = ahead.normalized()
		for i: int in [-1, 0, 1]:
			var place := (
				toe + ahead * (0.075 - 0.012 * absi(i)) + ahead.cross(Vector3.UP) * 0.024 * i
			)
			place.y = 0.024
			_spike(foot, ivory, place, ahead * 0.045 + Vector3(0, -0.012, 0), 0.013)


## Rabo grosso que desce e empina na ponta, com placas em cima.
func _dinosaur_tail(skin: Material) -> void:
	const RINGS := 14
	const SIDES := 16
	var hips := _attach_to_bone("Bip01 Pelvis")
	var root := _bone_point("Bip01 Pelvis") + Vector3(0, 0.02, -0.03)
	var curve := Curve3D.new()
	curve.add_point(root, Vector3.ZERO, Vector3(0, -0.05, -0.22))
	curve.add_point(root + Vector3(0, -0.24, -0.72), Vector3(0, -0.06, 0.26))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in RINGS + 1:
		var t := ring / float(RINGS)
		var along := t * curve.get_baked_length()
		var frame := curve.sample_baked_with_rotation(along)
		var radius := 0.145 * pow(1.0 - t, 0.8) + 0.002
		for side in SIDES + 1:
			var a := TAU * side / SIDES
			st.set_uv(Vector2(side / float(SIDES), t))
			st.add_vertex(frame * (Vector3(sin(a), cos(a), 0) * radius))
		if ring in [4, 6, 8, 10, 12]:
			var up := frame.basis.y
			_plate(hips, frame.origin + up * radius * 0.85, up, 0.1 * (1.0 - 0.6 * t))
	for ring in RINGS:
		for side in SIDES:
			var i := ring * (SIDES + 1) + side
			for k: int in [i, i + 1, i + SIDES + 1, i + 1, i + SIDES + 2, i + SIDES + 1]:
				st.add_index(k)
	st.generate_normals()
	_add_part(hips, st.commit(), skin, Vector3.ZERO, Vector3.ZERO)


## Placa triangular das costas, no meio do corpo, apontada para `way`.
func _plate(parent: Node3D, place: Vector3, way: Vector3, size: float) -> void:
	var plate := PrismMesh.new()
	plate.size = Vector3(size * 1.1, size, 0.022)
	var node := _add_part(parent, plate, _factory.plush(Color(1, 0.55, 0.12)), place, Vector3.ZERO)
	node.position += way * size * 0.3
	node.basis = Basis(way.cross(Vector3.RIGHT), way, Vector3.RIGHT)


func _spike(parent: Node3D, material: Material, base: Vector3, way: Vector3, radius: float) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = radius
	cone.height = way.length()
	cone.radial_segments = 8
	cone.rings = 0
	var node := _add_part(parent, cone, material, base + way / 2, Vector3.ZERO)
	node.quaternion = Quaternion(Vector3.UP, way.normalized())


func _unicorn() -> void:
	var white: Color = Catalog.PLUSH_COLORS.unicorn
	var pink := Color(1, 0.7, 0.82)
	var bone := _attach_to_bone("Bip01 Head")
	var center := _hood(bone, white)
	for side: float in [1.0, -1.0]:
		var tip := CylinderMesh.new()
		tip.top_radius = 0.0
		tip.bottom_radius = 0.032
		tip.height = 0.085
		var place := center + Vector3(side * 0.085, 0.155, 0.01)
		_add_part(bone, tip, _factory.plush(white), place, Vector3(0, 0, -side * 18)).scale.z = 0.5
		var inner_place := place + Vector3(0, -0.006, 0.011)
		var inner := _add_part(
			bone, tip, _factory.plush(pink), inner_place, Vector3(0, 0, -side * 18)
		)
		inner.scale = Vector3(0.6, 0.75, 0.3)
	# Chifre: anéis dourados cada vez menores.
	var start := center + Vector3(0, 0.15, 0.085)
	var direction := Vector3(0, 0.88, 0.47)
	for i in 12:
		var t := i / 12.0
		_ball(bone, 0.022 * (1.0 - t * 0.85), _factory.metal(GOLD), start + direction * 0.17 * t)
	# Crina arco-íris do topo até a nuca.
	for i in 15:
		var a := lerpf(0.25, -2.3, i / 14.0)
		for side: float in [-1.0, 0.0, 1.0]:
			var tuft := center + Vector3(side * 0.022, cos(a) * 0.172, sin(a) * 0.168)
			_ball(bone, 0.027, _factory.plush(RAINBOW[(i + int(side) + 6) % 6]), tuft)
	var hips := _attach_to_bone("Bip01 Pelvis")
	for i in 9:
		var t := i / 8.0
		for side: float in [-1.0, 1.0]:
			_ball(
				hips,
				0.038 - 0.012 * t,
				_factory.plush(RAINBOW[(i + (1 if side > 0 else 0)) % 6]),
				(
					_bone_point("Bip01 Pelvis")
					+ Vector3(side * 0.02, 0.03 - 0.38 * t * t, -0.13 - 0.13 * sin(t * 2.2))
				)
			)


## Capuz felpudo com abertura para o rosto. Devolve o centro da cabeça.
func _hood(bone: Node3D, color: Color) -> Vector3:
	var eyes := (_bone_point("Bip01 REye") + _bone_point("Bip01 LEye")) / 2
	var center := eyes + Vector3(0, 0.01, -0.085)
	const OPENING := 132.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 40
	const BANDS := 20
	# Polo atrás da cabeça; as faixas avançam até a borda da abertura.
	for f in BANDS + 1:
		var a := deg_to_rad(OPENING) * f / BANDS
		for v in SEGMENTS + 1:
			var b := TAU * v / SEGMENTS
			st.set_uv(Vector2(b / TAU, a))
			st.add_vertex(center + _hood_point(a, b))
	for f in BANDS:
		for v in SEGMENTS:
			var i := f * (SEGMENTS + 1) + v
			for k: int in [i, i + SEGMENTS + 1, i + 1, i + 1, i + SEGMENTS + 1, i + SEGMENTS + 2]:
				st.add_index(k)
	st.generate_normals()
	var material := _factory.plush(color)
	_add_part(bone, st.commit(), material, Vector3.ZERO, Vector3.ZERO)
	# Barra do capuz, que também esconde a borda aberta da malha.
	for v in 44:
		_ball(
			bone,
			0.0135,
			_factory.plush(color.lightened(0.12)),
			center + _hood_point(deg_to_rad(OPENING), TAU * v / 44)
		)
	return center


## Ponto da superfície do capuz; `a` vai da nuca para a frente e `b` dá a volta.
static func _hood_point(a: float, b: float) -> Vector3:
	var n := Vector3(sin(a) * cos(b), sin(a) * sin(b), -cos(a))
	var p := n * Vector3(0.123, 0.165, 0.152)
	if n.y < -0.35:  # desce até os ombros
		p.y -= 0.05 * smoothstep(-0.35, -0.9, n.y)
	return p


# --- peças ---


## Junta as peças de mesmo osso e material numa malha só: cada peça solta é um desenho a mais
## por quadro, e o celular não dá conta de centenas. As achatadas ficam de fora porque a junção
## entortaria a luz delas.
func _merge_parts() -> void:
	for hook in _roots:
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
