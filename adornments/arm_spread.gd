class_name ArmSpread
extends SkeletonModifier3D
## Afasta do corpo os braços caídos, para não sumirem dentro de uma fantasia larga.

const LEAST_ANGLE := 0.62  # em relação à vertical


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	for side: String in ["L", "R"]:
		var shoulder := skeleton.find_bone("Bip01 %s UpperArm" % side)
		var elbow := skeleton.find_bone("Bip01 %s Forearm" % side)
		var pose := skeleton.get_bone_global_pose(shoulder)
		var way := (skeleton.get_bone_global_pose(elbow).origin - pose.origin).normalized()
		var out := 1.0 if side == "L" else -1.0
		var missing := maxf(LEAST_ANGLE - atan2(way.x * out, absf(way.y)), 0.0) * maxf(-way.y, 0.0)
		pose.basis = Basis(Vector3.BACK, out * missing) * pose.basis
		skeleton.set_bone_global_pose(shoulder, pose)
