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


func _check(label: String, passed: bool) -> void:
	if not passed:
		_failures += 1
		printerr("errou: ", label)
