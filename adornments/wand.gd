class_name Wand
extends Node3D
## Varinha na palma da mão, com a ponta em +Y. Vira para fora quando atravessaria o corpo ou a saia.

const LENGTH := 0.31
const TURN_SPEED := 5.0

var _skeleton: Skeleton3D
var _hand: int
var _to_hand: Transform3D
var _direction: Vector3  # rumo normal, no corpo em repouso
var _outward := 0.0  # 0 = rumo normal, 1 = para longe do corpo


func _init(skeleton: Skeleton3D, hook: Node3D, palm: Vector3, direction: Vector3) -> void:
	_skeleton = skeleton
	position = palm
	_hand = skeleton.find_bone("Bip01 R Hand")
	_to_hand = hook.transform
	_direction = direction
	quaternion = Quaternion(Vector3.UP, direction)


func _process(delta: float) -> void:
	var hand := _skeleton.get_bone_global_pose(_hand) * _to_hand
	var hips := _skeleton.get_bone_global_pose(_skeleton.find_bone("Bip01 Pelvis")).origin
	var chest := _skeleton.get_bone_global_pose(_skeleton.find_bone("Bip01 Spine2")).origin
	var up := (chest - hips).normalized()
	var palm := hand * position
	var straight := (hand.basis * _direction).normalized()
	var away := (palm - hips).slide(up).normalized()
	var needed := 0.0
	while needed < 1.0:
		var way := straight.lerp(away, needed).normalized()
		if (
			_is_free(palm + way * LENGTH, hips, up)
			and _is_free(palm + way * LENGTH * 0.5, hips, up)
		):
			break
		needed += 0.1
	_outward = move_toward(_outward, minf(needed, 1.0), TURN_SPEED * delta)
	var turned := straight.lerp(away, _outward).normalized()
	quaternion = Quaternion(Vector3.UP, (hand.basis.inverse() * turned).normalized())


func _is_free(point: Vector3, hips: Vector3, up: Vector3) -> bool:
	var height := (point - hips).dot(up)
	# Da cintura para baixo é a saia, que alarga até a barra.
	var room := 0.2 if height > 0.1 else minf(0.2 + 0.9 * (0.1 - height), 0.44)
	return (point - hips).slide(up).length() > room
