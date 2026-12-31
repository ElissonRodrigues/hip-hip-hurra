# godot --headless --path . -s tests/test_voice.gd
# O jogo inteiro com um plugin falso no lugar do celular.
extends SceneTree


# Nomes no padrão do Java, como no plugin de verdade.
# gdlint: disable=function-name
class FakePlugin:
	extends Object
	signal heard
	signal knocked
	signal failed(text: String)
	var requests: Array[String] = []

	func startKnockDetection() -> void:
		requests.append("startKnockDetection")

	func startListening() -> void:
		requests.append("startListening")

	func stopListening() -> void:
		requests.append("stopListening")


# gdlint: enable=function-name

var _failures := 0


func _init() -> void:
	_run_tests.call_deferred()


func _run_tests() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	game.preferences_path = "user://test_voice.cfg"
	root.add_child(game)
	var plugin := FakePlugin.new()
	var voice: Voice = game._voice
	voice.attach_plugin(plugin)
	_check("começa sentindo batidas", plugin.requests == ["startKnockDetection"])
	await _test_touch(game)
	_test_dance(game)

	voice._on_permission_result(Voice.PERMISSION, false)
	_check(
		"sem permissão não escuta", plugin.requests.size() == 1 and "digitar" in game._status.text
	)
	voice._on_permission_result(Voice.PERMISSION, true)
	_check(
		"com permissão escuta",
		(
			plugin.requests[-1] == "startListening"
			and game._microphone.accessibility_name == "Parar de ouvir"
		)
	)
	plugin.heard.emit()
	_check(
		"ouviu vira hurra",
		(
			game._score == 1
			and game._title.text == "HURRA!"
			and game._microphone.accessibility_name == "Falar"
		)
	)

	voice._start_listening()
	plugin.failed.emit("Não ouvi")
	_check(
		"falha aparece e solta o botão",
		game._status.text == "Não ouvi" and game._microphone.accessibility_name == "Falar"
	)
	voice._start_listening()
	voice.toggle()
	_check("segundo toque para", plugin.requests[-1] == "stopListening")
	voice._start_listening()
	game._set_style_panel_open(true)
	_check("abrir o painel para", plugin.requests[-1] == "stopListening")
	var requests := plugin.requests.size()
	game._set_style_panel_open(true)
	_check("parado não para de novo", plugin.requests.size() == requests)

	plugin.knocked.emit()
	_check(
		"batida derruba e fecha o painel",
		game._title.text == "Ai!" and not game._style_panel.visible
	)

	game.free()
	plugin.free()
	print("voice ok" if _failures == 0 else "FALHOU")
	quit(_failures)


func _test_touch(game: Node) -> void:
	await process_frame
	var character: Character = game._character
	var skeleton := character._skeleton
	var bone := skeleton.get_bone_global_pose(skeleton.find_bone("Bip01 Head"))
	var head: Vector2 = game._camera.unproject_position(skeleton.global_transform * bone.origin)
	_drag(head, Vector2(10, 0))
	_check(
		"toque com o dedo tremendo mexe na cabeça",
		character._anim.current_animation == "mocap/head"
	)
	for side: float in [-1.0, 1.0]:
		_drag(head + Vector2(side * 60, 0), Vector2.ZERO)
		var axis := skeleton.global_basis * character._gaze._sway_axis
		_check("toque de um lado empurra para o outro", signf(axis.z) == side)
	character._anim.play(Character.IDLE)

	_drag(head, Vector2(200, 0), false)
	_check("arrastar leva o olhar", character._gaze.following and character.rotation.y == 0.0)
	_release(head)
	_check(
		"soltar para o olhar sem virar toque",
		not character._gaze.following and character._anim.current_animation == Character.IDLE
	)

	game._set_style_panel_open(true)
	_drag(Vector2(300, 600), Vector2(270, 0))
	var turn := TAU * 270 / root.get_visible_rect().size.x
	_check(
		"arrastar com o painel aberto gira",
		is_equal_approx(character.rotation.y, turn) and not character._gaze.following
	)
	game._set_style_panel_open(false)


func _test_dance(game: Node) -> void:
	var anim: AnimationPlayer = game._character._anim
	var button: Button = game.get_node("%DanceButton")
	var dances: Array[String] = []
	for i in Character.DANCES.size():
		button.pressed.emit()
		dances.append(anim.current_animation)
	_check(
		"cada toque no botão muda a dança",
		dances == Character.DANCES.map(func(dance: String) -> String: return "mocap/" + dance)
	)
	anim.advance(60.0)
	_check(
		"a dança acaba e ele volta a esperar",
		anim.current_animation == Character.IDLE and game._title.text == "Hip hip..."
	)


## Encosta o dedo, arrasta e, se `lift`, solta.
func _drag(from: Vector2, distance: Vector2, lift := true) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = from
	root.push_input(press, true)
	var motion := InputEventMouseMotion.new()
	motion.position = from + distance
	motion.relative = distance
	root.push_input(motion, true)
	if lift:
		_release(from + distance)


func _release(point: Vector2) -> void:
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = point
	root.push_input(release, true)


func _check(label: String, passed: bool) -> void:
	if not passed:
		_failures += 1
		printerr("errou: ", label)
