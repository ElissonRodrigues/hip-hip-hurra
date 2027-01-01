extends Node3D
## Liga as partes do jogo: cada uma avisa por sinais e só este arquivo conhece todas.

const PREFERENCES := "user://preferences.cfg"
const RACE_MUSIC := "dance_charleston"
const TAP_SLOP := 30.0  # menos que isso é toque, mais que isso é arrastar

var preferences_path := PREFERENCES  # os testes usam outro arquivo
var _wardrobe: Wardrobe
var _score := 0
var _finger_down := false
var _dragging := false
var _touch_start := Vector2.ZERO
var _race: Race

@onready var _character: Character = $Character
@onready var _scenery: Scenery = $Scenery
@onready var _camera: GameCamera = $Camera
@onready var _voice: Voice = $Voice
@onready var _style_panel: StylePanel = %StylePanel
@onready var _title: Label = %TitleLabel
@onready var _status: Label = %StatusLabel
@onready var _text_input: LineEdit = %TextInput
@onready var _microphone: Button = %MicrophoneButton


func _ready() -> void:
	if preferences_path == PREFERENCES:
		LegacyPreferences.migrate(LegacyPreferences.OLD_FILE, PREFERENCES)
	_wardrobe = Wardrobe.new(preferences_path)
	_character.switch_to(_wardrobe.gender)
	_character.dress(_wardrobe.look())
	_character.dance_stopped.connect(%Music.stop)
	_character.gesture_finished.connect(func() -> void: _title.text = "Hip hip...")
	_scenery.switch_to(_wardrobe.selected("background"))

	_style_panel.build(Wardrobe.ROWS)
	_style_panel.show_names(_wardrobe.names())
	_style_panel.change_requested.connect(_change_style)
	_style_panel.closed.connect(_set_style_panel_open.bind(false))
	%StyleButton.pressed.connect(_set_style_panel_open.bind(true))
	%RaceButton.pressed.connect(_open_race)
	%DanceButton.toggled.connect(func(open: bool) -> void: %DanceMenu.visible = open)
	for dance: String in Character.DANCES:
		var option := Button.new()
		option.text = Character.DANCES[dance][0]
		option.custom_minimum_size.y = 100
		option.theme_type_variation = &"SideButton"
		option.pressed.connect(_dance.bind(dance))
		%DanceMenu.add_child(option)
	(%FemaleButton if _wardrobe.gender == "female" else %MaleButton).button_pressed = true
	%MaleButton.pressed.connect(_select_gender.bind("male"))
	%FemaleButton.pressed.connect(_select_gender.bind("female"))

	_text_input.text_changed.connect(_on_text_changed)
	_microphone.pressed.connect(_voice.toggle)
	_voice.heard.connect(_cheer)
	_voice.knocked.connect(_on_knocked)
	_voice.status_changed.connect(_show_listening)
	if not _voice.is_available():
		_microphone.disabled = true
		_status.text = "A voz só funciona no celular"


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _race:
			_close_race()
		elif _style_panel.visible:
			_set_style_panel_open(false)
		else:
			get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_text_input.release_focus()
		_finger_down = true
		_dragging = false
		_touch_start = event.position


# O resto do gesto vem por aqui para continuar valendo quando o dedo passa sobre os botões.
func _input(event: InputEvent) -> void:
	if not _finger_down:
		return
	if event is InputEventMouseMotion:
		_dragging = _dragging or event.position.distance_to(_touch_start) > TAP_SLOP
		if _dragging and _style_panel.visible:
			# Atravessar a tela com o dedo dá uma volta completa.
			_character.rotation.y += (
				TAU * event.relative.x / get_viewport().get_visible_rect().size.x
			)
		elif _dragging:
			_character.look_toward(event.position)
	elif (
		event is InputEventMouseButton
		and not event.pressed
		and event.button_index == MOUSE_BUTTON_LEFT
	):
		_finger_down = false
		_character.stop_looking()
		if not _dragging:
			_react_to_tap(event.position)


func _react_to_tap(point: Vector2) -> void:
	var part := _character.touched_part(point)
	if part:
		_title.text = "Hip hip..."
		_character.play_gesture(part)
		_character.sway_from(point)


func _dance(dance: String) -> void:
	%DanceButton.button_pressed = false
	if not _character.dance(dance):
		return
	_title.text = Character.DANCES[dance][0] + "!"
	_play_music(dance)


func _play_music(song: String) -> void:
	%Music.stream = load("res://audio/%s.ogg" % song)
	%Music.play()


func _open_race() -> void:
	if not _character.is_standing():
		return
	_voice.stop_listening()
	%DanceButton.button_pressed = false
	_race = load("res://race/race.tscn").instantiate()
	_race.started.connect(_play_music.bind(RACE_MUSIC))
	_race.finished.connect(_on_race_finished)
	_race.crashed.connect(%FallSound.play)
	_race.closed.connect(_close_race)
	add_child(_race)
	_race.open(_character)
	_scenery.switch_to(Scenery.FIELD)
	_show_main_screen(false)
	_play_music(RACE_MUSIC)


## Quem venceu grita; se foi o jogador, a torcida responde depois.
func _on_race_finished(won: bool) -> void:
	%Music.stop()
	%ShoutSound.stream = load("res://audio/shout_%s.ogg" % (_wardrobe.gender if won else "male"))
	%ShoutSound.play()
	if won:
		_race.create_tween().tween_callback(_cheer).set_delay(1.4)  # some se a corrida fechar


func _close_race() -> void:
	_race.release()
	_race.queue_free()
	_race = null
	%Music.stop()
	%ShoutSound.stop()
	_camera.make_current()
	_scenery.switch_to(_wardrobe.selected("background"))
	_show_main_screen(true)
	_title.text = "Hip hip..."


func _show_main_screen(shown: bool) -> void:
	$Screen.visible = shown
	$Scenery/Ground.visible = shown and $Scenery/Ground.visible  # a pista traz o próprio chão
	set_process_unhandled_input(shown)


func _on_knocked() -> void:
	if _race or not _character.fall():
		return
	_set_style_panel_open(false)
	_title.text = "Ai!"
	%FallSound.play()
	_camera.follow_fall()


func _select_gender(gender: String) -> void:
	if not _wardrobe.select_gender(gender):
		return
	_character.switch_to(gender)
	_character.dress(_wardrobe.look())
	_style_panel.show_names(_wardrobe.names())
	_title.text = "Hip hip..."
	if not _style_panel.visible:
		_camera.move_to(GameCamera.GAME)


func _change_style(row: String, direction: int) -> void:
	if not _wardrobe.step(row, direction):
		return
	if row == "background":
		_scenery.switch_to(_wardrobe.selected(row))
	else:
		_character.dress(_wardrobe.look())
	_style_panel.show_names(_wardrobe.names())
	if row in ["outfit", "costume", "background"]:
		_camera.move_to(GameCamera.BODY)
	else:
		if row not in ["hairstyle", "hair_color"]:  # o rosto precisa estar à vista
			_character.rotation.y = 0.0
		_camera.move_to(GameCamera.FACE)


func _set_style_panel_open(open: bool) -> void:
	if open:
		_voice.stop_listening()
		%DanceButton.button_pressed = false
	else:
		_character.rotation.y = 0.0
	_style_panel.visible = open
	for node: Control in [
		_title, _text_input, _status, _microphone, %StyleButton, %DanceButton, %RaceButton
	]:
		node.visible = not open
	_camera.move_to(GameCamera.BODY if open else GameCamera.GAME)


func _cheer() -> void:
	_score += 1
	%ScoreLabel.text = "%d %s" % [_score, "hurra" if _score == 1 else "hurras"]
	_title.text = "HURRA!"
	_character.play_gesture("cheer")
	%CheerSound.play()
	for confetti: CPUParticles3D in %Confetti.get_children():
		confetti.restart()


func _on_text_changed(text: String) -> void:
	if HipHip.matches(text):
		_text_input.clear()
		_text_input.release_focus()  # fecha o teclado, que cobriria o personagem
		_cheer()


func _show_listening(text: String, listening: bool) -> void:
	if listening:
		%CheerSound.stop()  # para o microfone não ouvir a torcida nem a música
		if %Music.playing:
			_character.stop_dancing()
			_title.text = "Hip hip..."
	_microphone.accessibility_name = "Parar de ouvir" if listening else "Falar"
	_microphone.theme_type_variation = &"ListeningButton" if listening else &"TalkButton"
	_status.text = text
