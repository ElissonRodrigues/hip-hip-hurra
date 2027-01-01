class_name Character
extends Node3D
## O corpo em cena: gestos, queda, olhar e toque. A aparência fica em Appearance.

signal gesture_finished
signal dance_stopped  # acabou ou foi interrompida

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
		"dance_party": [0.3, 25.0, 1.0],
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
		"dance_party": [0.4, 23.5, 0.853],
	},
}
# O que ele faz logo depois de se levantar de uma queda, sorteado sem repetir o último.
const RECOVERY_GESTURES: Array[String] = ["dust_off", "stretch", "angry", "head"]
# Nome no menu, quantas vezes repete e velocidade, acertada para o passo cair no ritmo da música.
# Cada uma tem animations/<dança> em cada personagem e audio/<dança>.ogg.
const DANCES := {
	"dance_chicken": ["Galinha", 1, 1.0],
	"dance_russian": ["Russa", 3, 0.95],
	"dance_charleston": ["Charleston", 5, 1.12],
	"dance_moonwalk": ["Moonwalk", 4, 1.0],
	"dance_lambada": ["Lambada", 1, 0.9],
	"dance_party": ["Balada", 1, 1.0],
}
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
var _has_costume := false
var _body: Node3D
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _gaze: Gaze
var _appearance: Appearance
var _state := State.STANDING
var _last_recovery := ""
var _dance := ""
var _repeats_left := 0
var _rider: Rider


## Lê em segundo plano o que switch_to(gender) vai pedir.
static func load_ahead(gender: String) -> void:
	var folder := "res://character/%s/" % gender
	var files: Array[String] = [folder + "body.fbx", folder + "animations/idle.fbx"]
	for gesture: String in CLIPS[gender]:
		files.append(folder + "animations/%s.fbx" % gesture)
	for dance_name: String in DANCES:
		files.append(folder + "animations/%s.res" % dance_name)
	files.append(folder + "animations/fall.res")
	for kind: String in ["head", "normal", "strands"]:
		files.append(folder + "hairstyles/original/%s.png" % kind)
	for file in files:
		if ResourceLoader.exists(file) and not ResourceLoader.has_cached(file):
			ResourceLoader.load_threaded_request(file)


func switch_to(gender: String) -> void:
	if gender == _gender:
		return
	_gender = gender
	_state = State.STANDING
	_end_dance()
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
	for dance_name: String in DANCES:
		if not mocap.has_animation(dance_name):
			mocap.add_animation(
				dance_name, load("res://character/%s/animations/%s.res" % [gender, dance_name])
			)
	mocap.add_animation("fall", load("res://character/%s/animations/fall.res" % gender))
	_anim.add_animation_library("mocap", mocap)
	_anim.animation_finished.connect(_on_animation_finished)
	_anim.play(IDLE)


func dress(look: Dictionary) -> void:
	_has_costume = look.costume != "none"
	_appearance.dress(look)


func has_costume() -> bool:
	return _has_costume


func is_male() -> bool:
	return _gender == "male"


func is_standing() -> bool:
	return _state == State.STANDING


## Cai de costas e se levanta. Devolve false se já estiver no chão.
func fall() -> bool:
	if _state != State.STANDING:
		return false
	_state = State.FALLEN
	_end_dance()
	_gaze.active = false
	_anim.stop(true)
	_anim.play(FALL, 0.08)
	return true


func _on_animation_finished(animation: StringName) -> void:
	if _dance and _repeats_left > 0:
		_repeats_left -= 1
		_play_clip(_dance, 0.25)
		return
	if animation != FALL:
		_end_dance()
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
	_end_dance()
	_anim.stop(true)
	_play_clip(gesture, 0.15)


func _play_clip(clip_name: String, blend: float) -> void:
	# As danças de outra origem já vêm cortadas: tocam do começo ao fim.
	var speed: float = DANCES.get(clip_name, ["", 1, 1.0])[2]
	var clip: Array = CLIPS[_gender].get(clip_name, [0.0, -1.0, speed])
	_anim.play_section("mocap/" + clip_name, clip[0], clip[1], blend, clip[2])


## Devolve false se estiver no chão.
func dance(dance_name: String) -> bool:
	if _state != State.STANDING:
		return false
	play_gesture(dance_name)
	_dance = dance_name
	_repeats_left = DANCES[dance_name][1] - 1
	return true


func stop_dancing() -> void:
	if _dance:
		_end_dance()
		_anim.play(IDLE, 0.35)


func _end_dance() -> void:
	if _dance:
		_dance = ""
		dance_stopped.emit()


## Passa a dirigir `vehicle`; null volta a ficar de pé.
func ride(vehicle: Vehicle) -> Rider:
	if _rider:
		_rider.free()
		_rider = null
		_skeleton.reset_bone_poses()
	if vehicle:
		_end_dance()
		_anim.play(IDLE)
		_rider = Rider.new()
		_rider.vehicle = vehicle
		_skeleton.add_child(_rider)
	return _rider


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
