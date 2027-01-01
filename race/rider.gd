class_name Rider
extends SkeletonModifier3D
## Senta o personagem no veículo: mãos no guidão, pés nos pedais e olhos na pista.

var vehicle: Vehicle
var eyes := Vector3(0, 1.6, 0)  # no espaço do personagem
var cheer := 0.0  # 0: dirigindo; 1: braços para cima


## Onde fica o joelho (ou cotovelo) entre `from` e `to`, dobrado para o lado de `pole`.
static func joint(from: Vector3, to: Vector3, upper: float, lower: float, pole: Vector3) -> Vector3:
	var along := clampf(from.distance_to(to), absf(upper - lower) + 0.001, (upper + lower) * 0.999)
	var way := (to - from).normalized()
	var ahead := (upper * upper - lower * lower + along * along) / (2.0 * along)
	var aside := sqrt(maxf(upper * upper - ahead * ahead, 0.0))
	return from + way * ahead + pole.slide(way).normalized() * aside


## Lugar do personagem, no espaço do veículo, para o quadril cair no banco.
func place() -> Transform3D:
	var turn := vehicle.facing()
	var pelvis := get_skeleton().get_bone_global_rest(_bone("Pelvis")).origin
	return Transform3D(turn, vehicle.kind.hips - turn * pelvis)


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	skeleton.reset_bone_poses()
	var bend: float = vehicle.kind.bend
	if bend > 0:  # endireita as costas para comemorar
		bend *= 1.0 - cheer * 0.7
	_turn(skeleton, "Pelvis", Basis(Vector3.RIGHT, bend * 0.4))
	_turn(skeleton, "Spine", Basis(Vector3.RIGHT, bend * 0.4))
	_turn(skeleton, "Spine1", Basis(Vector3.RIGHT, bend * 0.2))
	_turn(skeleton, "Neck", Basis(Vector3.RIGHT, -bend * 0.4))
	var here := place().affine_inverse()
	var ahead := Basis.IDENTITY.slerp(here.basis, 0.6)  # de lado, vira o rosto para a pista
	_turn(skeleton, "Head", ahead * Basis(Vector3.RIGHT, -bend * 0.5))
	eyes = skeleton.get_bone_global_pose(_bone("Head")).origin + Vector3.UP * 0.1
	for side: float in [1.0, -1.0]:
		var name_start := "L " if side > 0 else "R "
		var up := Vector3(side * 0.42, 2.0, minf(bend, 0.0) * 0.9 - 0.02)
		var hand := (here * vehicle.hand(side)).lerp(up, cheer)
		var elbow := vehicle.elbow(side).lerp(Vector3(side, 0, 0.3), cheer)
		_limb(skeleton, name_start, ["UpperArm", "Forearm", "Hand"], hand, elbow)
		var knee := Vector3(side * 0.25, 0.5, 1)
		_limb(skeleton, name_start, ["Thigh", "Calf", "Foot"], here * vehicle.foot(side), knee)
		var foot := _bone(name_start + "Foot")
		var pose := skeleton.get_bone_global_pose(foot)
		var pitch := Basis(Vector3.RIGHT, vehicle.foot_pitch(side))
		pose.basis = pitch * skeleton.get_bone_global_rest(foot).basis
		skeleton.set_bone_global_pose(foot, pose)


func _bone(bone: String) -> int:
	return get_skeleton().find_bone("Bip01 " + bone)


func _turn(skeleton: Skeleton3D, bone: String, turn: Basis) -> void:
	var index := _bone(bone)
	var pose := skeleton.get_bone_global_pose(index)
	pose.basis = turn * pose.basis
	skeleton.set_bone_global_pose(index, pose)


func _limb(
	skeleton: Skeleton3D, side: String, bones: Array[String], target: Vector3, pole: Vector3
) -> void:
	var rest: Array[Vector3] = []
	for bone in bones:
		rest.append(skeleton.get_bone_global_rest(_bone(side + bone)).origin)
	var from := skeleton.get_bone_global_pose(_bone(side + bones[0])).origin
	var upper := rest[0].distance_to(rest[1])
	var lower := rest[1].distance_to(rest[2])
	var end := from + (target - from).limit_length((upper + lower) * 0.998)
	var points: Array[Vector3] = [from, joint(from, end, upper, lower, pole), end]
	for i in 2:
		var index := _bone(side + bones[i])
		var base := skeleton.get_bone_global_rest(index).basis
		var turn := Basis(
			Quaternion(
				(rest[i + 1] - rest[i]).normalized(), (points[i + 1] - points[i]).normalized()
			)
		)
		skeleton.set_bone_global_pose(index, Transform3D(turn * base, points[i]))
