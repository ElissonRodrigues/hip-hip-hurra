class_name Character
extends Node3D
## O corpo em cena: gestos, queda, olhar e toque. A aparência fica em Appearance.

signal gesture_finished

enum State { STANDING, FALLEN, FALLEN_CHEER_PENDING }  # no último, pediram hurra durante a queda

const IDLE := &"mocap/idle"
const TOUCH_REACH := 0.09  # fração da altura da tela

# Trecho útil de cada gravação: início, fim (s) e velocidade.
const CLIPS := {
	"male":
	{
		"cheer": [0.3, 4.6, 1.6],
		"head": [0.4, 4.6, 1.4],
		"belly": [0.3, 5.0, 1.2],
		"right_hand": [0.2, 2.8, 1.2],
		"left_hand": [0.0, 3.7, 1.2],
		"leg": [0.6, 4.2, 1.2],
		"dust_off": [1.0, 4.6, 1.2],
		"stretch": [0.3, 5.5, 1.3],
		"angry": [0.3, 4.5, 1.2],
		"dance_cool": [0.3, 28.6, 1.0],
		"dance_silly": [0.4, 25.0, 1.0],
		"dance_aggressive": [0.3, 25.0, 1.0],
	},
	"female":
	{
		"cheer": [0.3, 4.6, 1.6],
		"head": [0.3, 3.8, 1.2],
		"belly": [0.3, 5.0, 1.2],
		"right_hand": [0.6, 3.0, 1.2],
		"left_hand": [0.4, 4.4, 1.3],
		"leg": [0.4, 4.6, 1.4],
		"dust_off": [1.0, 4.2, 1.2],
		"stretch": [0.3, 5.5, 1.3],
		"angry": [0.3, 4.5, 1.2],
		"dance_cool": [0.4, 22.8, 1.0],
		"dance_silly": [0.4, 33.8, 1.0],
		"dance_aggressive": [0.4, 23.5, 1.0],
	},
}
# O que ele faz logo depois de se levantar de uma queda, sorteado sem repetir o último.
const RECOVERY_GESTURES: Array[String] = ["dust_off", "stretch", "angry", "head"]
const DANCES: Array[String] = ["dance_cool", "dance_silly", "dance_aggressive"]
const FALL := &"mocap/fall"
const FINGER_DISTANCE := 4.0  # metros à frente da câmera; fica entre ela e o rosto
const BONES := {
	"Bip01 Head": "head",
	"Bip01 Neck": "head",
	"Bip01 Spine": "belly",
	"Bip01 Spine1": "belly",
	"Bip01 Spine2": "belly",
	"Bip01 Pelvis": "belly",
	"Bip01 R Hand": "right_hand",
	"Bip01 R Forearm": "right_hand",
	"Bip01 L Hand": "left_hand",
	"Bip01 L Forearm": "left_hand",
	"Bip01 R Thigh": "leg",
	"Bip01 R Calf": "leg",
	"Bip01 R Foot": "leg",
	"Bip01 L Thigh": "leg",
	"Bip01 L Calf": "leg",
	"Bip01 L Foot": "leg",
}

var _gender := ""
var _body: Node3D
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _gaze: Gaze
var _appearance: Appearance
var _state := State.STANDING
var _last_recovery := ""
var _next_dance := 0


func switch_to(gender: String) -> void:
	if gender == _gender:
		return
	_gender = gender
	_state = State.STANDING
	if _body:
		_body.free()
	_body = load("res://character/%s/body.fbx" % gender).instantiate()
	add_child(_body)
	_anim = _body.get_node("AnimationPlayer")
	_skeleton = _body.get_node("Skeleton3D")
	_appearance = Appearance.new(gender, _body)
	_gaze = Gaze.new()
	_skeleton.add_child(_gaze)
	var mocap := AnimationLibrary.new()
	mocap.add_animation("idle", _load_animation("idle", Animation.LOOP_LINEAR))
	for gesture: String in CLIPS[gender]:
		mocap.add_animation(gesture, _load_animation(gesture, Animation.LOOP_NONE))
	mocap.add_animation("fall", load("res://character/%s/animations/fall.res" % gender))
	_anim.add_animation_library("mocap", mocap)
	_anim.animation_finished.connect(_on_animation_finished)
	_anim.play(IDLE)


func dress(look: Dictionary) -> void:
	_appearance.dress(look)


## Cai de costas e se levanta. Devolve false se já estiver no chão.
func fall() -> bool:
	if _state != State.STANDING:
		return false
	_state = State.FALLEN
	_gaze.active = false
	_anim.stop(true)
	_anim.play(FALL, 0.08)
	return true


func _on_animation_finished(animation: StringName) -> void:
	if animation != FALL:
		_anim.play(IDLE, 0.35)
		gesture_finished.emit()
		return
	var gesture := "cheer" if _state == State.FALLEN_CHEER_PENDING else _pick_recovery_gesture()
	_state = State.STANDING
	_gaze.active = true
	play_gesture(gesture)


func _pick_recovery_gesture() -> String:
	var options := RECOVERY_GESTURES.filter(
		func(gesture: String) -> bool: return gesture != _last_recovery
	)
	_last_recovery = options.pick_random()
	return _last_recovery


func play_gesture(gesture: String) -> void:
	if _state != State.STANDING:
		if gesture == "cheer":
			_state = State.FALLEN_CHEER_PENDING
		return
	var clip: Array = CLIPS[_gender][gesture]
	_anim.stop(true)
	_anim.play_section("mocap/" + gesture, clip[0], clip[1], 0.15, clip[2])


## Cada chamada passa para a dança seguinte. Devolve false se estiver no chão.
func dance() -> bool:
	if _state != State.STANDING:
		return false
	play_gesture(DANCES[_next_dance])
	_next_dance = (_next_dance + 1) % DANCES.size()
	return true


func look_toward(point: Vector2) -> void:
	_gaze.target = get_viewport().get_camera_3d().project_position(point, FINGER_DISTANCE)
	_gaze.following = true


func stop_looking() -> void:
	_gaze.following = false


## O toque de um lado empurra o tronco para o outro.
func sway_from(point: Vector2) -> void:
	if _state != State.STANDING:
		return
	var camera := get_viewport().get_camera_3d()
	var middle := camera.unproject_position(_bone_place("Bip01 Spine1")).x
	var reach := TOUCH_REACH * get_viewport().get_visible_rect().size.y
	var side := clampf((point.x - middle) / reach, -1.0, 1.0)
	# Inclina em volta do eixo da câmera e torce um pouco em volta da vertical.
	var axis := (camera.global_basis.z + Vector3.UP * 0.6).normalized() * side
	_gaze.sway(_skeleton.global_basis.inverse() * axis)


## Parte do corpo mais próxima do ponto tocado, ou "" se o toque foi fora do personagem.
func touched_part(point: Vector2) -> String:
	var camera := get_viewport().get_camera_3d()
	var nearest := TOUCH_REACH * get_viewport().get_visible_rect().size.y
	var part := ""
	for bone: String in BONES:
		var distance := camera.unproject_position(_bone_place(bone)).distance_to(point)
		if distance < nearest:
			nearest = distance
			part = BONES[bone]
	return part


func _bone_place(bone: String) -> Vector3:
	var pose := _skeleton.get_bone_global_pose(_skeleton.find_bone(bone))
	return _skeleton.global_transform * pose.origin


func _load_animation(gesture: String, loop: Animation.LoopMode) -> Animation:
	var scene: Node = (
		load("res://character/%s/animations/%s.fbx" % [_gender, gesture]).instantiate()
	)
	var player: AnimationPlayer = scene.get_node("AnimationPlayer")
	var animation := player.get_animation(player.get_animation_list()[0])
	scene.free()
	animation.loop_mode = loop
	return animation
