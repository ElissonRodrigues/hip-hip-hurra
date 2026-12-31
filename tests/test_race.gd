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
			var overlaps := 0
			while race.state != Race.State.FINISHED and time < 200.0:
				race._target = _way_around(race)
				if not careful:
					for obstacle in race._obstacles:
						obstacle.side = race._side  # bate em todos: tem que perder
				race.advance(STEP)
				time += STEP
				if _overlaps(race):
					overlaps += 1
			if overlaps:
				failures.append("%s: um atravessa o outro em %d quadros" % [type, overlaps])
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
		for control: String in ["Right", "View"]:  # dois dedos ao mesmo tempo
			var finger := InputEventScreenTouch.new()
			finger.index = race._fingers.size()
			finger.pressed = true
			finger.position = race.get_node("%" + control).get_global_rect().get_center()
			root.push_input(finger, true)
		race._read_controls()
		if race._steering != 1.0 or not race._is_inside or race._brake:
			failures.append("os botões não respondem aos dedos")
		for k in 120:
			race.advance(STEP)
		if race._speed <= 0.0 or race._target >= race.RIVALS[1][3]:
			failures.append(type + " não obedece aos botões")
		var eyes: Vector3 = race._camera.position - race._vehicle.position
		if absf(eyes.x) > 0.5 or absf(eyes.z) > 0.9 or eyes.y < 0.6 or eyes.y > 2.9:
			failures.append("%s: primeira pessoa fora do rosto, em %s" % [type, eyes])
		race._is_inside = false
		game._on_knocked()
		race.set_process(true)  # fechar no meio do quadro não pode deixar a corrida andar mais um passo
		await process_frame
		game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		if race.is_processing():
			failures.append(type + ": a corrida continua depois de fechada")
		await process_frame
		if game._race or not game.get_node("Screen").visible or character.position != Vector3.ZERO:
			failures.append(type + " não devolve a tela principal")
	if not character.dance("dance_party"):
		failures.append("não dança depois da corrida")

	for failure in failures:
		print("FAILED: ", failure)
	print("race ok" if failures.is_empty() else "race FAILED")
	quit(0 if failures.is_empty() else 1)


## Fica no meio da pista e desvia de quem vai na frente, como um jogador faria.
func _way_around(race: Race) -> float:
	var room: float = race._vehicle.kind.size.x + 0.3
	for rival in race._rivals:
		var ahead := race._ahead(rival.distance, race.distance)
		if ahead > 0.0 and ahead < 10.0 and absf(rival.side) < room:
			return rival.side + (room if rival.side < 0.0 else -room)
	return 0.0


## Algum veículo entrou mais de 5 cm em outro?
func _overlaps(race: Race) -> bool:
	var places: Array[Vector2] = [Vector2(race._side, race.distance)]
	for rival in race._rivals:
		places.append(Vector2(rival.side, rival.distance))
	var size: Vector2 = race._vehicle.kind.size - Vector2.ONE * 0.05
	for i in places.size():
		for k in i:
			var ahead := race._ahead(places[i].y, places[k].y)
			if absf(places[i].x - places[k].x) < size.x and absf(ahead) < size.y:
				return true
	return false
