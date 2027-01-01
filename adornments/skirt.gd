class_name Skirt
extends Node3D
## Abre os véus para o lado em que a coxa sobe, para a perna nunca atravessar o tule.
## Fica na cintura, preso ao quadril; os filhos são os véus.

const WAIST := 0.15  # raio, igual ao de tulle.gdshader
const HANG := 0.45  # inclinação do véu parado
const LEG_ROOM := 0.32  # grossura da coxa, em ângulo
const MAX_LIFT := 1.9

var _skeleton: Skeleton3D
var _hips: int
var _knees: Array[int] = []
var _to_hips: Transform3D  # daqui para o osso do quadril


func _init(skeleton: Skeleton3D, hook: Node3D, waist: Vector3) -> void:
	_skeleton = skeleton
	position = waist
	_hips = skeleton.find_bone("Bip01 Pelvis")
	for bone: String in ["Bip01 L Calf", "Bip01 R Calf"]:
		_knees.append(skeleton.find_bone(bone))
	_to_hips = hook.transform * transform


func _process(_delta: float) -> void:
	var to_here := (_skeleton.get_bone_global_pose(_hips) * _to_hips).affine_inverse()
	var legs: Array[Vector3] = []
	for bone in _knees:
		var knee := to_here * _skeleton.get_bone_global_pose(bone).origin
		var side := Vector2(knee.x, knee.z)
		var tilt := atan2(side.length() - WAIST, -knee.y) + LEG_ROOM
		side = side.normalized()
		legs.append(Vector3(side.x, side.y, clampf(tilt - HANG, 0.0, MAX_LIFT)))
	for veil: MeshInstance3D in get_children():
		veil.material_override.set_shader_parameter("left_leg", legs[0])
		veil.material_override.set_shader_parameter("right_leg", legs[1])
