class_name Race
extends Node3D
## Minijogo de corrida. Quem dirige fica parado na origem e a pista é que anda.

signal started
signal finished(won: bool)
signal closed

enum State { CHOOSING, COUNTDOWN, RUNNING, FINISHED }

const LAPS := 2
const LAP_SECONDS := 21.0  # a pista cresce com a velocidade do veículo
const ROAD_LIMIT := 3.7  # até onde o meio do veículo vai para cada lado
const CURB := 3.4  # daqui para fora a zebra segura o veículo
const DRIFT := 0.06  # quanto a curva joga para fora
const STEER_SPEED := 6.5  # m/s para o lado com o botão apertado
const RIVALS := [
	# cor, roupa, pele, lado e metros à frente na largada, faixa, ritmo
	[Color(0.12, 0.45, 0.95), Color(1, 0.75, 0.15), Color(0.95, 0.75, 0.6), 1.8, 9.0, 2.5, 0.94],
	[Color(0.1, 0.7, 0.3), Color(0.95, 0.95, 0.95), Color(0.45, 0.28, 0.2), -1.8, 6.0, -2.5, 0.97],
	[Color(1, 0.65, 0.05), Color(0.55, 0.25, 0.8), Color(0.8, 0.55, 0.4), 1.8, 3.0, 0.0, 0.99],
]
const RIVAL_NAMES: Array[String] = ["azul", "verde", "laranja"]
const SHOUT := "Hakuna matata!"
const OBSTACLE_GAP := 0.8  # segundos de um para o outro
const SKID_SECONDS := 0.9
const BOOST_REACH := Vector2(1.0, 1.2)
const ROAD := preload("res://race/road.tres")
const CHASE := [Vector3(0, 2.7, -5.0), Vector3(0, 1.0, 5.0)]
const FRONT := [Vector3(-1.7, 1.5, 5.2), Vector3(0, 0.75, 0)]

var state := State.CHOOSING
var distance := 0.0
var length := 0.0
var _type := "formula"
var _character: Character
var _rider: Rider
var _vehicle: Vehicle
var _fingers := {}  # dedo -> ponto da tela
var _steering := 0.0  # 1: direita; -1: esquerda
var _gas := false
var _brake := false
var _speed := 0.0
var _side := 0.0
var _target := 0.0
var _boost := 0.0  # segundos que faltam
var _countdown := 0.0
var _rivals: Array[Dictionary] = []
var _skid := 0.0  # segundos escorregando no óleo
var _skid_side := 1.0
var _obstacles: Array[Obstacle] = []
var _boosts: Array[Node3D] = []
var _shot: Array = FRONT
var _circuit: Circuit

@onready var _camera: Camera3D = $Camera


func _ready() -> void:
	%Previous.pressed.connect(_choose.bind(-1))
	%Next.pressed.connect(_choose.bind(1))
	%Start.pressed.connect(start)
	%Exit.pressed.connect(closed.emit)


## Recebe o personagem do jogo, com a roupa que estiver usando.
func open(character: Character) -> void:
	_character = character
	_camera.make_current()
	_prepare()


## Devolve o personagem como veio.
func release() -> void:
	_character.ride(null)
	_character.transform = Transform3D()


func start() -> void:
	_prepare()
	state = State.COUNTDOWN
	_countdown = 3.0
	_shot = CHASE
	%Chooser.hide()
	%Controls.show()
	%Hint.text = "Segure Acelerar"
	started.emit()


func _choose(step: int) -> void:
	var types := Vehicle.KINDS.keys()
	_type = types[posmod(types.find(_type) + step, types.size())]
	_prepare()


func _prepare() -> void:
	state = State.CHOOSING
	distance = 0.0
	_speed = 0.0
	_side = -1.8
	_target = _side
	_boost = 0.0
	_skid = 0.0
	_shot = FRONT
	if _rider:
		_character.ride(null)
	if _circuit:
		_circuit.free()
	if _vehicle:
		_vehicle.free()
	_vehicle = Vehicle.new(_type, Color(0.92, 0.12, 0.25))
	add_child(_vehicle)
	_vehicle.add_carrier("female" if _character.is_male() else "male")
	_rider = _character.ride(_vehicle)
	_circuit = Circuit.new(_vehicle.kind.speed * LAP_SECONDS, ROAD.duplicate())
	add_child(_circuit)
	length = _circuit.lap * LAPS + Circuit.LINE
	_place_rivals()
	_place_obstacles()
	%Name.text = _vehicle.kind.name
	%Start.text = "Largar!"
	%Place.text = "Corrida"
	%Hint.text = "Escolha o veículo"
	%Progress.value = 0
	%Chooser.show()
	%Controls.hide()
	_place_everything(0.0)


func _place_rivals() -> void:
	_rivals.clear()
	for look: Array in RIVALS:
		var rival := Vehicle.new(_type, look[0])
		rival.add_doll(look[1], look[2])
		_circuit.add_child(rival)
		_rivals.append(
			{node = rival, distance = look[4], side = look[3], lane = look[5], pace = look[6]}
		)


func _place_obstacles() -> void:
	_obstacles.clear()
	_boosts.clear()
	var boost := Blocks.new()
	for z: float in [-0.6, 0.0, 0.6]:
		for side: float in [1.0, -1.0]:
			var tip := Vector3(0, 0.0, z + 0.45)
			boost.tube(Color(1, 0.85, 0.1), tip, Vector3(side * 0.7, 0.0, z), 0.07)
	var boost_mesh := boost.mesh()
	var types := Obstacle.KINDS.keys()
	for i in range(3, int(LAP_SECONDS / OBSTACLE_GAP) - 1):
		var along: float = i * OBSTACLE_GAP * _vehicle.kind.speed
		if i % 5 == 0:
			var node := MeshInstance3D.new()
			node.mesh = boost_mesh
			var side := randf_range(-CURB, CURB) * 0.7
			node.set_meta("along", along)
			node.set_meta("side", side)
			node.transform = _circuit.frame(along, side).translated(Vector3.UP * 0.03)
			_circuit.add_child(node)
			_boosts.append(node)
			continue
		if types.is_empty():  # sorteia sem repetir até passar por todos
			types = Obstacle.KINDS.keys()
		var type: String = types.pop_at(randi() % types.size())
		var obstacle := Obstacle.new(type, _circuit, along, randf_range(-CURB, CURB) * 0.85)
		_circuit.add_child(obstacle)
		_obstacles.append(obstacle)


# Os botões comuns só enxergam um dedo; aqui dá para virar e acelerar juntos.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed:
		_fingers.erase(event.index)
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		_fingers[event.index] = event.position


func _read_controls() -> void:
	_steering = float(_is_held(%Right)) - float(_is_held(%Left))
	_gas = _is_held(%Gas)
	_brake = _is_held(%Brake)


func _is_held(control: Button) -> bool:
	var held := (
		control.is_visible_in_tree() and _fingers.values().any(control.get_global_rect().has_point)
	)
	control.set_pressed_no_signal(held)
	return held


func _process(delta: float) -> void:
	if _vehicle:
		_read_controls()
		advance(delta)


## Um passo da corrida; os testes chamam direto para não esperar.
func advance(delta: float) -> void:
	match state:
		State.COUNTDOWN:
			_countdown -= delta
			%Place.text = str(ceili(_countdown))
			_circuit.show_lights(ceili((3.0 - _countdown) / 0.6))
			if _countdown <= 0.0:
				_circuit.show_lights(0)
				state = State.RUNNING
				%Hint.text = ""
		State.RUNNING:
			_run(delta)
		State.FINISHED:
			_speed = move_toward(_speed, 0.0, delta * _vehicle.kind.speed)
			distance += _speed * delta
			_move_rivals(delta)
	_place_everything(delta)


func _run(delta: float) -> void:
	_boost = maxf(_boost - delta, 0.0)
	var top: float = _vehicle.kind.speed * (1.35 if _boost > 0.0 else 1.0)
	if absf(_side) > CURB:
		top *= 0.8
	var push := _circuit.curvature(distance) * _speed * _speed * DRIFT * delta
	# Parado não vira. Direita, daqui de trás, é -X.
	_skid = maxf(_skid - delta, 0.0)
	if _skid > 0.0:  # no óleo o volante não responde
		push += _skid_side * 3.0 * delta
	else:
		push += (_steering * STEER_SPEED * minf(_speed / _vehicle.kind.speed * 2.0, 1.0) * delta)
	_target = clampf(_target - push, -ROAD_LIMIT, ROAD_LIMIT)
	var change := 0.5
	if _brake:
		top = 0.0
		change = 1.0
	elif not _gas and _boost == 0.0:
		top = 0.0
		change = 0.2
	_speed = move_toward(_speed, top, delta * _vehicle.kind.speed * change)
	distance += _speed * delta
	_hit_obstacles()
	_move_rivals(delta)
	var place := 1
	for rival in _rivals:
		if rival.distance > distance:
			place += 1
	%Place.text = "%dº" % place
	%Progress.value = distance / length
	var lap := clampi(int((distance - Circuit.LINE) / _circuit.lap) + 1, 1, LAPS)
	%Hint.text = "Volta %d de %d" % [lap, LAPS]
	if distance >= length:
		_finish(place)


func _finish(place: int) -> void:
	state = State.FINISHED
	_shot = FRONT
	%Place.text = "%dº lugar%s" % [place, "!" if place == 1 else ""]
	%Hint.text = SHOUT if place == 1 else "O piloto %s: %s" % [_leader(), SHOUT]
	%Start.text = "De novo"
	%Chooser.show()
	%Controls.hide()
	if place == 1:
		_rider.create_tween().tween_property(_rider, "cheer", 1.0, 0.4)
	finished.emit(place == 1)


func _leader() -> String:
	var first := 0
	for i in _rivals.size():
		if _rivals[i].distance > _rivals[first].distance:
			first = i
	return RIVAL_NAMES[first]


func _hit_obstacles() -> void:
	for obstacle in _obstacles:
		var ahead := _ahead(obstacle.along, distance)
		if (
			not obstacle.is_standing(distance)
			or not _touches(ahead, obstacle.side - _side, obstacle.reach())
		):
			continue
		if obstacle.type == "oil":
			if _skid == 0.0:
				_skid = SKID_SECONDS
				_skid_side = [1.0, -1.0].pick_random()
			continue
		obstacle.fly(distance, _side)
		_speed *= Obstacle.KINDS[obstacle.type].keep
		_boost = 0.0
	for boost in _boosts:
		if _touches(
			_ahead(boost.get_meta("along"), distance), boost.get_meta("side") - _side, BOOST_REACH
		):
			_boost = 1.2


## Metros até o obstáculo, contando que a pista dá a volta; negativo se já passou.
func _ahead(along: float, from: float) -> float:
	return wrapf(along - from, -_circuit.lap / 2, _circuit.lap / 2)


func _touches(ahead: float, aside: float, reach: Vector2) -> bool:
	return absf(aside) < reach.x and absf(ahead) < reach.y


func _move_rivals(delta: float) -> void:
	var top: float = _vehicle.kind.speed
	for rival in _rivals:
		# Quem fica para trás acelera um pouco e quem dispara espera: a disputa dura até o fim.
		var help := clampf((distance - rival.distance) * 0.004, -0.08, 0.08)
		var wave := sin(rival.distance * 0.03 + rival.lane) * 0.04
		var goal: float = top * (rival.pace + help + wave) if rival.distance < length + 25 else 0.0
		rival.speed = move_toward(rival.get("speed", 0.0), goal, delta * top * 0.45)
		rival.distance += rival.speed * delta
		var wanted: float = rival.lane
		for obstacle in _obstacles:
			var ahead := _ahead(obstacle.along, rival.distance)
			var room := obstacle.reach().x + 0.5
			if (
				obstacle.is_standing(distance)
				and ahead > 0.0
				and ahead < top
				and absf(obstacle.side - wanted) < room
			):
				wanted = obstacle.side + (room if obstacle.side < 0.0 else -room)
				break
		if (
			state == State.RUNNING
			and _touches(rival.distance - distance, rival.side - _side, _vehicle.kind.size)
		):
			# Encostou: um empurra o outro para o lado.
			var push := (1.0 if rival.side > _side else -1.0) * delta * 4.0
			rival.side = clampf(rival.side + push, -ROAD_LIMIT, ROAD_LIMIT)
			_target = clampf(_target - push, -ROAD_LIMIT, ROAD_LIMIT)
			wanted = rival.side
		rival.side = lerpf(rival.side, wanted, 1.0 - exp(-2.5 * delta))
		rival.node.roll(rival.speed * delta)


func _place_everything(delta: float) -> void:
	var before := _side
	_side = lerpf(_side, _target, 1.0 - exp(-_vehicle.kind.turn * delta))
	var drift := (_side - before) / delta if delta > 0.0 else 0.0
	drift += _circuit.curvature(distance) * _speed * 3.0
	var tilt := clampf(drift / 6.0, -1.0, 1.0)
	var smooth := 1.0 - exp(-10.0 * delta)
	_vehicle.position = Vector3(_side, _vehicle.bounce(), 0)
	_vehicle.rotation.z = lerpf(_vehicle.rotation.z, -tilt * _vehicle.kind.lean, smooth)
	var spin := sin(_skid * 14.0) * 0.6 if _skid > 0.0 else 0.0
	_vehicle.rotation.y = lerpf(_vehicle.rotation.y, tilt * 0.2 + spin, smooth)
	_vehicle.roll(_speed * delta)
	_vehicle.rotation.x = _vehicle.pitch()
	_character.transform = _vehicle.transform * Transform3D(Basis(), _rider.seat())

	_circuit.transform = _circuit.frame(distance).inverse()
	for obstacle in _obstacles:
		obstacle.move(delta, distance)
	for rival in _rivals:
		rival.node.transform = _circuit.frame(rival.distance, rival.side)
		rival.node.position.y += rival.node.bounce()
		rival.node.rotate_object_local(Vector3.RIGHT, rival.node.pitch())
		# Na chegada, ninguém para entre a câmera e quem correu.
		var ahead: float = rival.distance - distance
		var is_in_front := state == State.FINISHED and ahead > 2.0 and ahead < 9.0
		rival.node.visible = state != State.CHOOSING and not is_in_front

	var follow := Vector3(_side * (0.75 if _shot == CHASE else 1.0), 0, 0)
	var near := 1.0 if delta == 0.0 else 1.0 - exp(-4.0 * delta)
	_camera.position = _camera.position.lerp(
		_shot[0] * _vehicle.kind.get("room", 1.0) + follow, near
	)
	var gaze := Transform3D(Basis(), _camera.position).looking_at(_shot[1] + follow)
	_camera.basis = _camera.basis.slerp(gaze.basis, near)
	_camera.fov = lerpf(_camera.fov, 74.0 if _boost > 0.0 else 62.0, near)
