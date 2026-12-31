class_name Gaze
extends SkeletonModifier3D
## Vira tronco, cabeça e olhos para um ponto e balança o corpo a cada toque,
## por cima da animação que estiver tocando.

const MAX_YAW := deg_to_rad(60.0)
const MAX_PITCH := deg_to_rad(35.0)
const MAX_EYE_TURN := deg_to_rad(18.0)
const SPEED := 9.0
# Quanto do giro cabe a cada osso; cada um leva junto os que vêm depois.
const TURN_SHARES := {"Bip01 Spine1": 0.3, "Bip01 Neck": 0.2, "Bip01 Head": 0.4}
const SWAY_BONES: Array[String] = ["Bip01 Spine", "Bip01 Spine1", "Bip01 Spine2"]
const SWAY := deg_to_rad(18.0)  # em cada osso, antes de amortecer
const SWAY_SECONDS := 1.6
const EYES: Array[String] = ["Bip01 REye", "Bip01 LEye"]

var following := false
var target := Vector3.ZERO  # posição no mundo

var _turn := Vector2.ZERO  # x: altura, y: lado
var _sway_axis := Vector3.ZERO
var _sway_time := SWAY_SECONDS


## Empurra o tronco em volta de `axis` (no espaço do esqueleto); ele vai, volta e para.
func sway(axis: Vector3) -> void:
	_sway_axis = axis
	_sway_time = 0.0


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if _sway_axis and _sway_time < SWAY_SECONDS:
		_sway_time += delta
		var angle := SWAY * _sway_axis.length() * exp(-3.0 * _sway_time) * sin(7.0 * _sway_time)
		for bone in SWAY_BONES:
			_rotate_around(skeleton, bone, Basis(_sway_axis.normalized(), angle))
	var desired := Vector2.ZERO
	if following:
		var head := skeleton.get_bone_global_pose(skeleton.find_bone("Bip01 Head")).origin
		var direction := skeleton.global_transform.affine_inverse() * target - head
		desired.x = clampf(
			-atan2(direction.y, Vector2(direction.x, direction.z).length()), -MAX_PITCH, MAX_PITCH
		)
		desired.y = clampf(atan2(direction.x, direction.z), -MAX_YAW, MAX_YAW)
	_turn = _turn.lerp(desired, 1.0 - exp(-SPEED * delta))
	if _turn.length() < 0.001:
		return
	for bone: String in TURN_SHARES:
		_rotate_bone(skeleton, bone, _turn * TURN_SHARES[bone])
	for bone in EYES:
		_rotate_bone(skeleton, bone, (_turn * 0.4).limit_length(MAX_EYE_TURN))


func _rotate_bone(skeleton: Skeleton3D, bone: String, turn: Vector2) -> void:
	_rotate_around(skeleton, bone, Basis(Vector3.UP, turn.y) * Basis(Vector3.RIGHT, turn.x))


func _rotate_around(skeleton: Skeleton3D, bone: String, rotation_basis: Basis) -> void:
	var index := skeleton.find_bone(bone)
	var pose := skeleton.get_bone_global_pose(index)
	pose.basis = rotation_basis * pose.basis
	skeleton.set_bone_global_pose(index, pose)
