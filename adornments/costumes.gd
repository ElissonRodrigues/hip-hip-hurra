class_name Costumes
extends Adornments
## Constrói as fantasias: capuz, orelhas, rabos, asas e saia. O macacão por baixo é de Appearance.

const BUTTERFLY_WING := preload("res://adornments/butterfly_wing.png")
const HOOD_OPENING := deg_to_rad(132.0)
const VEILS: Array[Color] = [Color(0.62, 0.3, 0.62), Color(0.9, 0.57, 0.86), Color(1, 0.74, 0.86)]
const DROP_BONES: Array[String] = ["Spine", "Spine1", "Spine2", "Head"]


## Calcula na abertura do jogo as malhas mais demoradas, para vestir sem travar.
static func prepare() -> void:
	var factory := PartFactory.new()
	for is_plain: bool in [true, false]:
		factory.mesh(["hood", is_plain], _hood_shell.bind(is_plain))
	factory.mesh(["rim"], _hood_rim.bind(factory.sphere(0.0135)))
	for layer in VEILS.size():
		_shared_veil(factory, layer)


static func _shared_veil(factory: PartFactory, layer: int) -> ArrayMesh:
	var build := _veil.bind(0.175 + 0.03 * layer, 0.34 - 0.04 * layer, layer * 2.0)
	return factory.mesh(["veil", layer], build)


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
		"shark":
			_shark()
		"panda":
			_panda()
		"rabbit":
			_rabbit()
		"donkey":
			_donkey()
		"butterfly":
			_butterfly()
		"coxinha":
			_coxinha()
	_merge_parts()


func _fairy() -> void:
	_flowers()
	_wings(Vector2(0.62, 0.72), 0.35, _factory.wing())
	_skirt()
	_wand()


## `beat` é quanto dura cada batida, em segundos.
func _wings(size: Vector2, beat: float, material: Material) -> void:
	var back := _attach_to_bone("Bip01 Spine2")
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
	var skirt := Skirt.new(_skeleton, hips, waist)
	hips.add_child(skirt)
	for layer in VEILS.size():
		var veil := _factory.tulle(VEILS[layer], 1.0 if layer == 0 else 0.6)
		var mesh := _shared_veil(_factory, layer)
		var part := _add_part(skirt, mesh, veil, Vector3.ZERO, Vector3.ZERO)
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


static func _veil(spread: float, drop: float, turn: float) -> ArrayMesh:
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
	return MeshJoiner.finish(st)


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
	_wings(Vector2(0.4, 0.46), 0.06, _factory.wing())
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
		var place := center + _hood_point(HOOD_OPENING, a)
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
	var hips := _attach_to_bone("Bip01 Pelvis")
	var curve := _tail(hips, skin, 0.145, Vector3(0, -0.24, -0.72))
	for i: int in [4, 6, 8, 10, 12]:
		var t := i / 14.0
		var frame := curve.sample_baked_with_rotation(t * curve.get_baked_length())
		var up := frame.basis.y
		_plate(hips, frame.origin + up * _tail_radius(0.145, t) * 0.85, up, 0.1 * (1.0 - 0.6 * t))


## Rabo que afina, do quadril até `reach`. Devolve a curva do meio dele.
func _tail(hips: Node3D, skin: Material, thickness: float, reach: Vector3) -> Curve3D:
	const RINGS := 14
	const SIDES := 16
	var root := _bone_point("Bip01 Pelvis") + Vector3(0, 0.02, -0.03)
	var curve := Curve3D.new()
	curve.add_point(root, Vector3.ZERO, Vector3(0, -0.05, reach.z * 0.3))
	curve.add_point(root + reach, Vector3(0, -0.06, -reach.z * 0.36))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in RINGS + 1:
		var t := ring / float(RINGS)
		var frame := curve.sample_baked_with_rotation(t * curve.get_baked_length())
		for side in SIDES + 1:
			var a := TAU * side / SIDES
			st.set_uv(Vector2(side / float(SIDES), t))
			st.add_vertex(frame * (Vector3(sin(a), cos(a), 0) * _tail_radius(thickness, t)))
	for ring in RINGS:
		for side in SIDES:
			var i := ring * (SIDES + 1) + side
			for k: int in [i, i + 1, i + SIDES + 1, i + 1, i + SIDES + 2, i + SIDES + 1]:
				st.add_index(k)
	st.generate_normals()
	_add_part(hips, MeshJoiner.finish(st), skin, Vector3.ZERO, Vector3.ZERO)
	return curve


static func _tail_radius(thickness: float, t: float) -> float:
	return thickness * pow(1.0 - t, 0.8) + 0.002


## Placa triangular das costas, no meio do corpo, apontada para `way`.
func _plate(parent: Node3D, place: Vector3, way: Vector3, size: float) -> void:
	var orange := _factory.plush(Color(1, 0.55, 0.12))
	_fin(parent, orange, place + way * size * 0.3, way, way.cross(Vector3.RIGHT), size)


## Triângulo grosso com a ponta para `way` e a base ao longo de `along`.
## `lean` leva a ponta para um lado da base: 0,5 no meio, 0 ou 1 nas pontas.
func _fin(
	parent: Node3D,
	material: Material,
	place: Vector3,
	way: Vector3,
	along: Vector3,
	size: float,
	lean := 0.5
) -> void:
	var fin := PrismMesh.new()
	fin.size = Vector3(size * 1.1, size, minf(0.022 + size * 0.04, 0.035))
	fin.left_to_right = lean
	var node := _add_part(parent, fin, material, place, Vector3.ZERO)
	node.basis = Basis(along, way, along.cross(way))


func _shark() -> void:
	var skin := _factory.plush(Catalog.PLUSH_COLORS.shark)
	var ivory := _factory.matte(Color(0.98, 0.97, 0.93))
	var bone := _attach_to_bone("Bip01 Head")
	var center := _hood(bone, Catalog.PLUSH_COLORS.shark)
	# Focinho pontudo por cima e a boca aberta, cheia de dentes, em volta do rosto.
	_ball(bone, 0.1, skin, center + Vector3(0, 0.14, 0.085)).scale = Vector3(1.0, 0.6, 1.35)
	for side: float in [1.0, -1.0]:
		var eye := center + Vector3(side * 0.092, 0.15, 0.075)
		_ball(bone, 0.017, ivory, eye)
		_ball(bone, 0.012, _factory.metal(BLACK), eye + Vector3(side * 0.008, 0.001, 0.005))
		for i in 3:  # guelras
			var top := center + Vector3(side * 0.123, 0.02, -0.02 - 0.024 * i)
			_rod(bone, 0.004, _factory.matte(BLACK), top, top + Vector3(-side * 0.012, -0.075, 0))
	for i in 20:
		var a := TAU * i / 20
		var rim := _hood_point(HOOD_OPENING, a)
		var inward := Vector3(-rim.x, -rim.y, 0).normalized()
		_spike(bone, ivory, center + rim + Vector3(0, 0, 0.012), inward * 0.03, 0.011)
	var back := _attach_to_bone("Bip01 Spine1")
	var middle := _bone_point("Bip01 Spine1")
	_fin(back, skin, middle + Vector3(0, 0.06, -0.24), Vector3.FORWARD, Vector3.UP, 0.26, 0.1)
	for side: String in ["L", "R"]:
		var forearm := _attach_to_bone("Bip01 %s Forearm" % side)
		var elbow := _bone_point("Bip01 %s Forearm" % side)
		var along := (_bone_point("Bip01 %s Hand" % side) - elbow).normalized()
		var out := Vector3.FORWARD.slide(along).normalized()
		_fin(forearm, skin, elbow + along * 0.1 + out * 0.09, out, along, 0.15, 0.9)
	var hips := _attach_to_bone("Bip01 Pelvis")
	var curve := _tail(hips, skin, 0.13, Vector3(0, -0.12, -0.62))
	var end := curve.sample_baked(curve.get_baked_length() * 0.93)
	_fin(hips, skin, end + Vector3(0, 0.1, -0.05), Vector3.UP, Vector3.FORWARD, 0.24, 1.0)
	_fin(hips, skin, end + Vector3(0, -0.07, -0.04), Vector3.DOWN, Vector3.FORWARD, 0.17, 1.0)


func _panda() -> void:
	var white: Color = Catalog.PLUSH_COLORS.panda
	var black := _factory.plush(BLACK)
	var bone := _attach_to_bone("Bip01 Head")
	var center := _hood(bone, white)
	for side: float in [1.0, -1.0]:
		_ball(bone, 0.047, black, center + Vector3(side * 0.095, 0.13, 0)).scale.z = 0.55
		# Mancha caída em volta do olho.
		var patch := _ball(bone, 0.03, black, center + Vector3(side * 0.05, 0.155, 0.055))
		patch.scale = Vector3(0.8, 1.15, 0.7)
		patch.rotation.z = side * 0.5
		var eye := center + Vector3(side * 0.048, 0.163, 0.074)
		_ball(bone, 0.009, _factory.matte(Color.WHITE), eye)
		_ball(bone, 0.006, _factory.metal(BLACK), eye + Vector3(0, 0, 0.006))
	var muzzle := center + Vector3(0, 0.133, 0.088)
	_ball(bone, 0.032, _factory.plush(white), muzzle).scale = Vector3(1.15, 0.75, 0.8)
	_ball(bone, 0.011, _factory.metal(BLACK), muzzle + Vector3(0, 0.01, 0.025))
	var hips := _attach_to_bone("Bip01 Pelvis")
	_ball(hips, 0.055, _factory.plush(white), _bone_point("Bip01 Pelvis") + Vector3(0, 0.03, -0.16))


func _rabbit() -> void:
	var fur := _factory.plush(Catalog.PLUSH_COLORS.rabbit)
	var white := _factory.plush(Color(0.95, 0.93, 0.92))
	var pink := _factory.plush(Color(1, 0.62, 0.7))
	var bone := _attach_to_bone("Bip01 Head")
	var center := _hood(bone, Catalog.PLUSH_COLORS.rabbit)
	_hood_eyes(bone, center)
	for side: float in [1.0, -1.0]:
		var root := center + Vector3(side * 0.055, 0.27, -0.01)
		_long_ear(bone, fur, pink, root, side * 0.16, 0.135)
		_ball(bone, 0.022, white, center + Vector3(side * 0.017, 0.132, 0.094))
		var tooth := BoxMesh.new()
		tooth.size = Vector3(0.012, 0.024, 0.006)
		var place := center + Vector3(side * 0.0068, 0.104, 0.108)
		_add_part(bone, tooth, _factory.matte(Color(1, 0.99, 0.95)), place, Vector3.ZERO)
	_ball(bone, 0.011, pink, center + Vector3(0, 0.147, 0.112)).scale = Vector3(1.2, 0.8, 0.8)
	var belly := _bone_point("Bip01 Spine") + Vector3(0, 0.09, 0.105)
	_ball(_attach_to_bone("Bip01 Spine"), 0.15, white, belly).scale = Vector3(0.82, 1.15, 0.55)
	_ball(
		_attach_to_bone("Bip01 Pelvis"),
		0.085,
		white,
		_bone_point("Bip01 Pelvis") + Vector3(0, 0.03, -0.17)
	)


func _donkey() -> void:
	var gray := _factory.plush(Catalog.PLUSH_COLORS.donkey)
	var light := _factory.plush(Color(0.85, 0.82, 0.77))
	var dark := _factory.plush(Color(0.1, 0.08, 0.08))
	var bone := _attach_to_bone("Bip01 Head")
	var center := _hood(bone, Catalog.PLUSH_COLORS.donkey)
	for side: float in [1.0, -1.0]:
		var root := center + Vector3(side * 0.12, 0.22, -0.01)
		_long_ear(bone, gray, light, root, side * 0.55, 0.12)
		_ball(bone, 0.02, light, center + Vector3(side * 0.05, 0.168, 0.062))
		_ball(bone, 0.011, _factory.metal(BLACK), center + Vector3(side * 0.052, 0.17, 0.076))
		_ball(bone, 0.007, _factory.matte(BLACK), center + Vector3(side * 0.02, 0.135, 0.158))
	_ball(bone, 0.052, light, center + Vector3(0, 0.125, 0.115)).scale = Vector3(1.1, 0.75, 0.9)
	for i in 14:  # crina espetada, do topete à nuca
		var a := lerpf(0.35, -2.2, i / 13.0)
		var tuft := center + Vector3(0, cos(a) * 0.178, sin(a) * 0.168)
		_ball(bone, 0.026, dark, tuft)
	var belly := _bone_point("Bip01 Spine") + Vector3(0, 0.09, 0.105)
	_ball(_attach_to_bone("Bip01 Spine"), 0.15, light, belly).scale = Vector3(0.82, 1.15, 0.55)
	var hips := _attach_to_bone("Bip01 Pelvis")
	var tail := _bone_point("Bip01 Pelvis") + Vector3(0, 0.05, -0.14)
	var end := tail + Vector3(0.03, -0.38, -0.1)
	_rod(hips, 0.012, gray, tail, end)
	_ball(hips, 0.038, dark, end).scale = Vector3(0.8, 1.8, 0.8)


## Orelha comprida; `lean` inclina para fora, em radianos, e `half` é metade do comprimento.
func _long_ear(
	bone: Node3D, outside: Material, inside: Material, place: Vector3, lean: float, half: float
) -> void:
	for layer in 2:
		var ear := _ball(
			bone, 0.05, outside if layer == 0 else inside, place + Vector3(0, 0, 0.012 * layer)
		)
		ear.scale = Vector3(0.75, half / 0.05, 0.32) * (1.0 - 0.28 * layer)
		ear.rotation.z = -lean


func _butterfly() -> void:
	var bone := _attach_to_bone("Bip01 Head")
	var center := _hood(bone, Catalog.PLUSH_COLORS.butterfly)
	for side: float in [1.0, -1.0]:
		# Olhos grandes e antenas curvas com a ponta em bolinha.
		var eye := center + Vector3(side * 0.06, 0.15, 0.06)
		_ball(bone, 0.028, _factory.metal(Color(0.95, 0.45, 0.1)), eye)
		_ball(bone, 0.013, _factory.metal(BLACK), eye + Vector3(side * 0.004, 0.004, 0.019))
		var place := center + Vector3(side * 0.03, 0.155, 0.02)
		for i in 6:
			var way := Vector3(side * (0.1 + 0.18 * i), 1.0 - 0.13 * i, 0.25).normalized()
			_rod(bone, 0.0045, _factory.matte(BLACK), place, place + way * 0.032)
			place += way * 0.032
		_ball(bone, 0.015, _factory.plush(Color(1, 0.55, 0.12)), place)
	var paint := (
		_factory
		. variant(
			_factory.wing(),
			{
				albedo_texture = BUTTERFLY_WING,
				emission = Color(0.3, 0.14, 0.03),
			}
		)
	)
	_wings(Vector2(0.78, 0.92), 0.45, paint)


## Uma gota empanada só, dos quadris à ponta, com um buraco para o rosto.
func _coxinha() -> void:
	var crust := {has_crumbs = true, second_color = Color(0.5, 0.22, 0.04)}
	var color := Color(0.78, 0.42, 0.1)
	var fried := _factory.plush(color, crust)
	# O capuz fecha o vão entre o rosto e a casca.
	var face := _hood(_attach_to_bone("Bip01 Head"), color, crust)
	var drop := MeshInstance3D.new()
	drop.mesh = _factory.mesh(["drop", face], _drop.bind(_bone_point("Bip01 Pelvis"), face))
	drop.skin = _spine_skin()
	drop.material_override = fried
	drop.skeleton = ^".."
	_skeleton.add_child(drop)
	_roots.append(drop)
	var arms := ArmSpread.new()
	_skeleton.add_child(arms)
	_roots.append(arms)


func _spine_skin() -> Skin:
	var skin := Skin.new()
	for bone in DROP_BONES:
		var pose := _rest_pose("Bip01 " + bone).affine_inverse()
		skin.add_named_bind("Bip01 " + bone, pose * Transform3D(Z_UP_TO_Y_UP))
	return skin


## `face` é o meio da cabeça. A gota dobra com a coluna; em volta do rosto só segue a cabeça.
static func _drop(hips: Vector3, face: Vector3) -> ArrayMesh:
	# Raio e altura; a altura vai de 0, nos quadris, a 1, no rosto.
	const PROFILE: Array[Vector2] = [
		Vector2(0.0, -0.16),
		Vector2(0.17, -0.145),
		Vector2(0.27, -0.08),
		Vector2(0.325, 0.05),
		Vector2(0.33, 0.2),
		Vector2(0.305, 0.4),
		Vector2(0.265, 0.6),
		Vector2(0.225, 0.8),
		Vector2(0.19, 1.0),
		Vector2(0.15, 1.17),
		Vector2(0.1, 1.33),
		Vector2(0.055, 1.46),
		Vector2(0.022, 1.56),
		Vector2(0.0, 1.6),
	]
	const HOLE := Vector2(0.083, 0.112)
	const SEGMENTS := 72
	const STEPS := 5  # entre dois pontos do perfil
	var last := PROFILE.size() - 1
	var rows := last * STEPS
	var in_hole: Array[bool] = []
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in rows + 1:
		var i := mini(floori(f / float(STEPS)), last - 1)
		var ring := PROFILE[i].cubic_interpolate(
			PROFILE[i + 1],
			PROFILE[maxi(i - 1, 0)],
			PROFILE[mini(i + 2, last)],
			f / float(STEPS) - i
		)
		var y := lerpf(hips.y, face.y, ring.y)
		var middle := lerpf(-0.03, face.z - 0.08, smoothstep(0.3, 1.0, ring.y))
		for v in SEGMENTS + 1:
			var a := TAU * v / SEGMENTS + PI  # a emenda fica nas costas
			var place := Vector3(sin(a) * ring.x, y, middle + cos(a) * ring.x)
			var from_face := Vector2(place.x, y - face.y + 0.012)
			var reach := (from_face / HOLE).length()
			var is_inside := reach < 1.0 and cos(a) > 0.0
			in_hole.append(is_inside)
			if is_inside:  # encosta na borda, para o buraco sair redondo
				var edge := from_face / maxf(reach, 0.01)
				place.x = edge.x
				place.y = face.y - 0.012 + edge.y
				place.z = middle + sqrt(maxf(ring.x * ring.x - edge.x * edge.x, 0.0))
			_weigh(st, place.y, hips.y, face.y)
			st.set_uv(Vector2(v / float(SEGMENTS), place.y))
			st.set_uv2(Vector2(place.x, place.z))
			st.add_vertex(place)
	for f in rows:
		for v in SEGMENTS:
			var i := f * (SEGMENTS + 1) + v
			var above := i + SEGMENTS + 1
			for triangle: Array in [[i, above, i + 1], [i + 1, above, above + 1]]:
				if triangle.all(func(k: int) -> bool: return in_hole[k]):
					continue
				for k: int in triangle:
					st.add_index(k)
	st.generate_normals()
	return MeshJoiner.finish(st)


## Reparte o ponto de altura `y` entre os dois ossos vizinhos de DROP_BONES.
static func _weigh(st: SurfaceTool, y: float, hips: float, face: float) -> void:
	const HEIGHTS: Array[float] = [0.25, 0.45, 0.6, 0.84]
	var tall := inverse_lerp(hips, face, y)
	var lower := 0
	while lower < 2 and tall > HEIGHTS[lower + 1]:
		lower += 1
	var share := smoothstep(HEIGHTS[lower], HEIGHTS[lower + 1], tall)
	st.set_bones(PackedInt32Array([lower, lower + 1, 0, 0]))
	st.set_weights(PackedFloat32Array([1.0 - share, share, 0, 0]))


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
func _hood(bone: Node3D, color: Color, pattern := {}) -> Vector3:
	var eyes := (_bone_point("Bip01 REye") + _bone_point("Bip01 LEye")) / 2
	var center := eyes + Vector3(0, 0.01, -0.085)
	var is_plain := pattern.is_empty()
	var shell := _factory.mesh(["hood", is_plain], _hood_shell.bind(is_plain))
	_add_part(bone, shell, _factory.plush(color, pattern), center, Vector3.ZERO)
	# Barra do capuz, que também esconde a borda aberta da malha.
	var rim := _factory.mesh(["rim"], _hood_rim.bind(_factory.sphere(0.0135)))
	_add_part(bone, rim, _factory.plush(color.lightened(0.12)), center, Vector3.ZERO)
	return center


## Casca do capuz em volta da origem. A lisa guarda a volta em UV.y; as outras, a altura.
static func _hood_shell(is_plain: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 40
	const BANDS := 20
	# Polo atrás da cabeça; as faixas avançam até a borda da abertura.
	for f in BANDS + 1:
		var a := HOOD_OPENING * f / BANDS
		for v in SEGMENTS + 1:
			var b := TAU * v / SEGMENTS
			var place := _hood_point(a, b)
			st.set_uv(Vector2(b / TAU, a if is_plain else place.y))
			st.set_uv2(Vector2(place.x, place.z))
			st.add_vertex(place)
	for f in BANDS:
		for v in SEGMENTS:
			var i := f * (SEGMENTS + 1) + v
			for k: int in [i, i + SEGMENTS + 1, i + 1, i + 1, i + SEGMENTS + 1, i + SEGMENTS + 2]:
				st.add_index(k)
	st.generate_normals()
	return MeshJoiner.finish(st)


static func _hood_rim(bead: Mesh) -> ArrayMesh:
	var joiner := MeshJoiner.new()
	for v in 44:
		var place := _hood_point(HOOD_OPENING, TAU * v / 44)
		joiner.append(MeshJoiner.arrays_of(bead), Transform3D(Basis(), place))
	return joiner.mesh()


## Ponto da superfície do capuz; `a` vai da nuca para a frente e `b` dá a volta.
static func _hood_point(a: float, b: float) -> Vector3:
	var n := Vector3(sin(a) * cos(b), sin(a) * sin(b), -cos(a))
	var p := n * Vector3(0.123, 0.165, 0.152)
	if n.y < -0.35:  # desce até os ombros
		p.y -= 0.05 * smoothstep(-0.35, -0.9, n.y)
	return p
