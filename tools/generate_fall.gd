# Gera character/<gender>/animations/fall.res (cair de costas e se levantar)
# a partir das poses-chave abaixo.
# godot --headless --path . -s tools/generate_fall.gd
extends SceneTree

const FRAMES_PER_SECOND := 30.0
# Alturas mínimas do centro de cada junta, para o corpo não atravessar o chão.
const MIN_HIP_HEIGHT := 0.11
const MIN_HAND_HEIGHT := 0.05
const MIN_ANKLE_HEIGHT := 0.07

# Medidas em metros para um quadril a 0,9 m; ângulos em graus.
# hips: altura e recuo | torso: quanto deita para trás | curl: encolhe o tronco para a frente
# feet: altura e avanço do tornozelo | tip: quanto o pé aponta para cima
# hand: para fora, altura, avanço
const POSES: Array[Dictionary] = [
	{
		t = 0.00,
		hips = Vector2(0.90, 0.00),
		torso = 0,
		curl = 0,
		head = 0,
		feet = Vector2(0.11, 0.00),
		tip = 0,
		hand = Vector3(0.27, 0.88, 0.03),
		turn = 0
	},
	{
		t = 0.14,
		hips = Vector2(0.86, -0.03),
		torso = 6,
		curl = 12,
		head = 8,
		feet = Vector2(0.12, 0.08),
		tip = 8,
		hand = Vector3(0.48, 1.10, 0.25),
		turn = 4
	},
	{
		t = 0.36,
		hips = Vector2(0.62, -0.18),
		torso = 42,
		curl = 18,
		head = 20,
		feet = Vector2(0.42, 0.42),
		tip = 35,
		hand = Vector3(0.62, 1.20, 0.05),
		turn = 22
	},
	{
		t = 0.56,
		hips = Vector2(0.13, -0.32),
		torso = 68,
		curl = 12,
		head = 22,
		feet = Vector2(0.55, 0.32),
		tip = 60,
		hand = Vector3(0.70, 0.40, -0.70),
		turn = 42
	},
	{
		t = 0.70,
		hips = Vector2(0.11, -0.34),
		torso = 90,
		curl = 0,
		head = 0,
		feet = Vector2(0.42, 0.34),
		tip = 70,
		hand = Vector3(0.75, 0.05, -0.85),
		turn = 50
	},
	{
		t = 0.88,
		hips = Vector2(0.17, -0.34),
		torso = 88,
		curl = 6,
		head = 10,
		feet = Vector2(0.16, 0.40),
		tip = 74,
		hand = Vector3(0.74, 0.14, -0.82),
		turn = 52
	},
	{
		t = 1.05,
		hips = Vector2(0.11, -0.34),
		torso = 90,
		curl = 0,
		head = 0,
		feet = Vector2(0.07, 0.42),
		tip = 74,
		hand = Vector3(0.74, 0.05, -0.82),
		turn = 52
	},
	{
		t = 1.60,
		hips = Vector2(0.11, -0.34),
		torso = 90,
		curl = 0,
		head = 0,
		feet = Vector2(0.07, 0.42),
		tip = 74,
		hand = Vector3(0.74, 0.05, -0.82),
		turn = 52
	},
	{
		t = 1.95,
		hips = Vector2(0.11, -0.34),
		torso = 86,
		curl = 14,
		head = 26,
		feet = Vector2(0.08, 0.36),
		tip = 60,
		hand = Vector3(0.62, 0.05, -0.75),
		turn = 52
	},
	{
		t = 2.55,
		hips = Vector2(0.12, -0.32),
		torso = 28,
		curl = 32,
		head = 4,
		feet = Vector2(0.11, 0.12),
		tip = 5,
		hand = Vector3(0.36, 0.07, -0.60),
		turn = 44
	},
	{
		t = 3.05,
		hips = Vector2(0.26, -0.26),
		torso = -14,
		curl = 40,
		head = -14,
		feet = Vector2(0.11, 0.02),
		tip = 0,
		hand = Vector3(0.30, 0.12, 0.22),
		turn = 28
	},
	{
		t = 3.55,
		hips = Vector2(0.55, -0.16),
		torso = -34,
		curl = 26,
		head = -22,
		feet = Vector2(0.11, 0.00),
		tip = 0,
		hand = Vector3(0.20, 0.56, 0.22),
		turn = 10
	},
	{
		t = 4.15,
		hips = Vector2(0.89, 0.00),
		torso = -4,
		curl = 6,
		head = -4,
		feet = Vector2(0.11, 0.00),
		tip = 0,
		hand = Vector3(0.27, 0.88, 0.05),
		turn = 0
	},
	{
		t = 4.35,
		hips = Vector2(0.90, 0.00),
		torso = 0,
		curl = 0,
		head = 0,
		feet = Vector2(0.11, 0.00),
		tip = 0,
		hand = Vector3(0.27, 0.88, 0.03),
		turn = 0
	},
]

var _skeleton: Skeleton3D
var _base: Array[Transform3D] = []  # poses globais em pé
var _local: Array[Transform3D] = []
var _scale_factor := 1.0


func _initialize() -> void:
	for gender in ["male", "female"]:
		await _generate(gender)
	quit()


func _generate(gender: String) -> void:
	var body: Node = load("res://character/%s/body.fbx" % gender).instantiate()
	root.add_child(body)
	_skeleton = body.get_node("Skeleton3D")
	var source_scene: Node = load("res://character/%s/animations/idle.fbx" % gender).instantiate()
	var source: AnimationPlayer = source_scene.get_node("AnimationPlayer")
	var idle := source.get_animation(source.get_animation_list()[0])
	var library := AnimationLibrary.new()
	library.add_animation("idle", idle)
	var player: AnimationPlayer = body.get_node("AnimationPlayer")
	player.add_animation_library("m", library)
	player.play("m/idle")
	player.seek(0, true)
	await process_frame
	player.pause()
	_base.clear()
	_local.clear()
	for i in _skeleton.get_bone_count():
		_base.append(_skeleton.get_bone_global_pose(i))
		_local.append(_skeleton.get_bone_pose(i))
	_scale_factor = _base[_bone("")].origin.y / 0.9

	var fall_animation := Animation.new()
	fall_animation.length = POSES[-1].t
	var tracks: Array[int] = []
	for i in _skeleton.get_bone_count():
		tracks.append(fall_animation.add_track(Animation.TYPE_ROTATION_3D))
		fall_animation.track_set_path(tracks[i], "Skeleton3D:" + _skeleton.get_bone_name(i))
	var root_track := fall_animation.add_track(Animation.TYPE_POSITION_3D)
	fall_animation.track_set_path(root_track, "Skeleton3D:Bip01")
	for i in range(1, _skeleton.get_bone_count()):
		var position_track := fall_animation.add_track(Animation.TYPE_POSITION_3D)
		fall_animation.track_set_path(position_track, "Skeleton3D:" + _skeleton.get_bone_name(i))
		fall_animation.position_track_insert_key(position_track, 0, _local[i].origin)
	for frame in int(fall_animation.length * FRAMES_PER_SECOND) + 1:
		var t := frame / FRAMES_PER_SECOND
		_set_pose_at(t)
		fall_animation.position_track_insert_key(root_track, t, _skeleton.get_bone_pose_position(0))
		for i in _skeleton.get_bone_count():
			fall_animation.rotation_track_insert_key(
				tracks[i], t, _skeleton.get_bone_pose_rotation(i)
			)
	fall_animation.optimize()
	var error := ResourceSaver.save(
		fall_animation,
		"res://character/%s/animations/fall.res" % gender,
		ResourceSaver.FLAG_COMPRESS
	)
	print(gender, ": ", error_string(error))
	source_scene.free()
	body.free()


func _set_pose_at(t: float) -> void:
	for i in _skeleton.get_bone_count():
		_skeleton.set_bone_pose(i, _local[i])
	var hips: Vector2 = _value("hips", t) * _scale_factor
	hips.x = maxf(hips.x, MIN_HIP_HEIGHT)
	var torso: float = -deg_to_rad(_value("torso", t))
	var turn := Transform3D(Basis(Vector3.UP, deg_to_rad(_value("turn", t))), Vector3.ZERO)
	var pivot := Vector3(0, 0, hips.y)
	turn = Transform3D(Basis(), pivot) * turn * Transform3D(Basis(), -pivot)

	var pelvis := (
		turn * Transform3D(Basis(Vector3.RIGHT, torso) * _base[0].basis, Vector3(0, hips.x, hips.y))
	)
	_skeleton.set_bone_global_pose(0, pelvis)
	var axis := turn.basis * Vector3.RIGHT
	for bone_name in ["Spine1", "Spine2"]:
		_rotate_bone(bone_name, axis, deg_to_rad(_value("curl", t)) / 2)
	for bone_name in ["Neck", "Head"]:
		_rotate_bone(bone_name, axis, deg_to_rad(_value("head", t)) / 2)

	var feet: Vector2 = _value("feet", t) * _scale_factor
	var hand: Vector3 = _value("hand", t) * _scale_factor
	for side: Array in [["L", 1.0], ["R", -1.0]]:
		var foot := _bone(side[0] + " Foot")
		var foot_target := Vector3(
			_base[foot].origin.x, maxf(feet.x, MIN_ANKLE_HEIGHT), _base[foot].origin.z + feet.y
		)
		_bend_limb(
			[side[0] + " Thigh", side[0] + " Calf", side[0] + " Foot"],
			turn * foot_target,
			turn.basis * Vector3(0, 0.6, 1)
		)
		var foot_pose := _skeleton.get_bone_global_pose(foot)
		foot_pose.basis = (
			turn.basis * Basis(Vector3.RIGHT, -deg_to_rad(_value("tip", t))) * _base[foot].basis
		)
		_skeleton.set_bone_global_pose(foot, foot_pose)
		var hand_target := Vector3(hand.x * side[1], maxf(hand.y, MIN_HAND_HEIGHT), hand.z)
		_bend_limb(
			[side[0] + " UpperArm", side[0] + " Forearm", side[0] + " Hand"],
			turn * hand_target,
			turn.basis * Vector3(side[1], 0.1, -0.6)
		)


func _bone(bone_name: String) -> int:
	return _skeleton.find_bone(("Bip01 " + bone_name).strip_edges())


func _rotate_bone(bone_name: String, axis: Vector3, angle: float) -> void:
	var i := _bone(bone_name)
	var pose := _skeleton.get_bone_global_pose(i)
	pose.basis = Basis(axis, angle) * pose.basis
	_skeleton.set_bone_global_pose(i, pose)


## Leva a ponta de um membro de dois ossos até o alvo, com a junta do meio virada para `pole`.
func _bend_limb(bone_names: Array, target: Vector3, pole: Vector3) -> void:
	var a := _skeleton.get_bone_global_pose(_bone(bone_names[0])).origin
	var b := _skeleton.get_bone_global_pose(_bone(bone_names[1])).origin
	var c := _skeleton.get_bone_global_pose(_bone(bone_names[2])).origin
	var l1 := a.distance_to(b)
	var l2 := b.distance_to(c)
	var direction := (target - a).normalized()
	var d := clampf(a.distance_to(target), absf(l1 - l2) + 0.02, l1 + l2 - 0.002)
	var along := (l1 * l1 - l2 * l2 + d * d) / (2 * d)
	var outer := (pole - direction * pole.dot(direction)).normalized()
	var middle := a + direction * along + outer * sqrt(maxf(l1 * l1 - along * along, 0))
	_aim_bone(bone_names[0], bone_names[1], middle)
	_aim_bone(bone_names[1], bone_names[2], a + direction * d)


func _aim_bone(bone_name: String, child: String, target: Vector3) -> void:
	var i := _bone(bone_name)
	var pose := _skeleton.get_bone_global_pose(i)
	var before := (_skeleton.get_bone_global_pose(_bone(child)).origin - pose.origin).normalized()
	pose.basis = Basis(Quaternion(before, (target - pose.origin).normalized())) * pose.basis
	_skeleton.set_bone_global_pose(i, pose)


func _value(field: String, t: float) -> Variant:
	var k := 0
	while k < POSES.size() - 2 and t > POSES[k + 1].t:
		k += 1
	var p: Array[Dictionary] = [
		POSES[maxi(k - 1, 0)], POSES[k], POSES[k + 1], POSES[mini(k + 2, POSES.size() - 1)]
	]
	var weight: float = clampf((t - p[1].t) / (p[2].t - p[1].t), 0, 1)
	return _interpolate(p, field, weight)


func _interpolate(p: Array[Dictionary], field: String, weight: float) -> Variant:
	var from: Variant = p[1][field]
	var to: Variant = p[2][field]
	var before: float = p[0].t - p[1].t
	var target: float = p[2].t - p[1].t
	var after: float = p[3].t - p[1].t
	if before == 0:
		before = -target
	if after == target:
		after = target * 2
	if from is Vector2 or from is Vector3:
		return from.cubic_interpolate_in_time(
			to, p[0][field], p[3][field], weight, target, before, after
		)
	return cubic_interpolate_in_time(
		from, to, p[0][field], p[3][field], weight, target, before, after
	)
