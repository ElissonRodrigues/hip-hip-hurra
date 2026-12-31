# godot --headless --path . -s tests/test_race.gd
# Corre com cada veículo até a chegada e confere se a tela principal volta como estava.
extends SceneTree

const STEP := 1.0 / 30


func _init() -> void:
	_run_tests.call_deferred()


func _run_tests() -> void:
	seed(1)  # obstáculos e árvores são sorteados
	var failures: Array[String] = []
	var game: Node = load("res://main.tscn").instantiate()
	game.preferences_path = "user://test_race.cfg"
	root.add_child(game)
	await process_frame
	var character: Character = game._character
	var wins := [0]
	for type: String in Vehicle.KINDS:
		game._open_race()
		var race: Race = game._race
		race.set_process(false)
		race.finished.connect(func(won: bool) -> void: wins[0] += int(won))
		race._type = type
		for careful: bool in [true, false]:
			race.start()
			if careful:
				race._obstacles.clear()  # pista livre: tem que dar para ganhar
			var before: int = wins[0]
			var time := 0.0
			while race.state != Race.State.FINISHED and time < 200.0:
				race._gas = true
				race._target = 0.0
				if not careful:
					for obstacle in race._obstacles:
						obstacle.side = race._side  # bate em todos: tem que perder
				race.advance(STEP)
				time += STEP
			if time >= 200.0:
				failures.append(type + " não chega")
			var shout: AudioStream = game.get_node("%ShoutSound").stream
			var winner: String = game._wardrobe.gender if careful else "male"
			if not shout or not shout.resource_path.ends_with("shout_%s.ogg" % winner):
				failures.append(type + " chega sem o grito de quem venceu")
			if (wins[0] > before) != careful:
				failures.append("%s: pista livre %s, vitória %s" % [type, careful, not careful])
			print("%s %s: %.0f s, %s" % [type, careful, time, race.get_node("%Place").text])
		race.start()
		for obstacle in race._obstacles:
			race.distance = obstacle.along
			race._side = obstacle.side
			race._speed = 10.0
			race._skid = 0.0
			race._hit_obstacles()
			if race._speed == 10.0 and race._skid == 0.0:
				failures.append(obstacle.type + " não atrapalha")
		race.start()
		await process_frame
		for control: String in ["Right", "Gas"]:  # dois dedos ao mesmo tempo
			var finger := InputEventScreenTouch.new()
			finger.index = race._fingers.size()
			finger.pressed = true
			finger.position = race.get_node("%" + control).get_global_rect().get_center()
			root.push_input(finger, true)
		race._read_controls()
		if race._steering != 1.0 or not race._gas or race._brake:
			failures.append("os botões não respondem aos dedos")
		for k in 120:
			race.advance(STEP)
		if race._speed <= 0.0 or race._target >= race.RIVALS[1][3]:
			failures.append(type + " não obedece aos botões")
		game._on_knocked()
		await process_frame
		game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		await process_frame
		if game._race or not game.get_node("Screen").visible or character.position != Vector3.ZERO:
			failures.append(type + " não devolve a tela principal")
	if not character.dance("dance_party"):
		failures.append("não dança depois da corrida")

	for failure in failures:
		print("FAILED: ", failure)
	print("race ok" if failures.is_empty() else "race FAILED")
	quit(0 if failures.is_empty() else 1)
