class_name Race
extends Node3D
## Minijogo de corrida. Quem dirige fica parado na origem e a pista é que anda.

signal started
signal finished(won: bool)
signal crashed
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
	[Color(0.12, 0.45, 0.95), Color(1, 0.75, 0.15), Color(0.95, 0.75, 0.6), 1.8, 9.0, 2.6, 0.965],
	[Color(0.1, 0.7, 0.3), Color(0.95, 0.95, 0.95), Color(0.45, 0.28, 0.2), -1.8, 6.0, -2.6, 0.985],
	[Color(1, 0.65, 0.05), Color(0.55, 0.25, 0.8), Color(0.8, 0.55, 0.4), 1.8, 3.0, 2.6, 1.0],
]
const RIVAL_NAMES: Array[String] = ["azul", "verde", "laranja"]
const SHOUT := "Hakuna matata!"
const OBSTACLE_GAP := 0.8  # segundos de um para o outro
const SKID_SECONDS := 0.9
const BOOST_REACH := Vector2(1.0, 1.2)
const DRAFT := 1.08  # o vácuo de quem vai na frente ajuda a ultrapassar
const SHAKE := 0.12  # metros que a câmera treme na batida
const SHARPNESS := 0.6  # resolução do 3D; com mais, o celular quente cai de 60 para 45 quadros/s
const ROAD := preload("res://race/road.tres")
const CHASE := [Vector3(0, 2.7, -5.0), Vector3(0, 1.0, 5.0)]
const FRONT := [Vector3(-1.7, 1.5, 5.2), Vector3(0, 0.75, 0)]

static var _boost_mesh: Mesh
static var _is_inside := false  # em primeira pessoa; vale até fechar o jogo

var state := State.CHOOSING
var distance := 0.0
var length := 0.0
var _type := "formula"
var _character: Character
var _rider: Rider
var _vehicle: Vehicle
var _fingers := {}  # dedo -> ponto da tela
var _steering := 0.0  # 1: direita; -1: esquerda
var _brake := false
var _speed := 0.0
var _side := 0.0
var _target := 0.0
var _boost := 0.0  # segundos que faltam
var _shake := 0.0  # 1 na batida, some logo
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
	%View.set_pressed_no_signal(_is_inside)


## Recebe o personagem do jogo, com a roupa que estiver usando.
func open(character: Character) -> void:
	_character = character
	_camera.make_current()
	get_viewport().scaling_3d_scale = SHARPNESS
	Character.load_ahead(_carrier_gender())  # sem isto, escolher "Humano" trava
	_prepare()


## Devolve o personagem como veio.
func release() -> void:
	set_process(false)  # ainda daria um passo neste quadro, já sem o personagem
	_character.ride(null)
	_character.transform = Transform3D()
	get_viewport().scaling_3d_scale = ProjectSettings.get_setting("rendering/scaling_3d/scale")


func _carrier_gender() -> String:
	return "female" if _character.is_male() else "male"


func start() -> void:
	if _vehicle.type != _type:
		_prepare()
	_go_to_start()
	_fit_circuit()
	_place_rivals()
	_place_obstacles()
	state = State.COUNTDOWN
	_countdown = 3.0
	_shot = CHASE
	%Chooser.hide()
	%Controls.show()
	%View.show()
	%Hint.text = "Desvie e use o vácuo!"
	started.emit()


func _choose(step: int) -> void:
	var types := Vehicle.KINDS.keys()
	_type = types[posmod(types.find(_type) + step, types.size())]
	_prepare()


func _go_to_start() -> void:
	distance = 0.0
	_speed = 0.0
	_side = -1.8
	_target = _side
	_boost = 0.0
	_skid = 0.0
	_shake = 0.0
	_rider = _character.ride(_vehicle)  # senta de novo quem estava comemorando


## A volta dura o mesmo tempo com qualquer veículo.
func _fit_circuit() -> void:
	var goal: float = _vehicle.kind.speed * LAP_SECONDS
	if not _circuit or not is_equal_approx(_circuit.goal, goal):
		if _circuit:
			_circuit.free()
			_rivals.clear()
			_obstacles.clear()
			_boosts.clear()
		_circuit = Circuit.new(goal, ROAD.duplicate())
		add_child(_circuit)
	length = _circuit.lap * LAPS + Circuit.LINE


## Mostra o veículo escolhido. O resto só muda na largada: refazer tudo a cada toque travava.
func _prepare() -> void:
	state = State.CHOOSING
	_shot = FRONT
	if _rider:
		_character.ride(null)
	if _vehicle:
		_vehicle.free()
	_vehicle = Vehicle.new(_type, Color(0.92, 0.12, 0.25))
	add_child(_vehicle)
	_vehicle.add_carrier(_carrier_gender())
	_go_to_start()
	if not _circuit:
		_fit_circuit()
	%Name.text = _vehicle.kind.name
	%Start.text = "Largar!"
	%Place.text = "Corrida"
	%Hint.text = "Escolha o veículo"
	%Progress.value = 0
	%Chooser.show()
	%Controls.hide()
	%View.hide()
	_place_everything(0.0)


func _place_rivals() -> void:
	if not _rivals.is_empty() and _rivals[0].node.type != _type:
		for rival in _rivals:
			rival.node.free()
		_rivals.clear()
	for i in RIVALS.size():
		var look: Array = RIVALS[i]
		if i == _rivals.size():
			var node := Vehicle.new(_type, look[0])
			node.add_doll(look[1], look[2])
			_circuit.add_child(node)
			_rivals.append({node = node})
		_rivals[i].merge(
			{distance = look[4], side = look[3], lane = look[5], pace = look[6], speed = 0.0}, true
		)


func _place_obstacles() -> void:
	for node: Node3D in _obstacles + _boosts:
		node.free()
	_obstacles.clear()
	_boosts.clear()
	if not _boost_mesh:
		_boost_mesh = _build_boost()
	var types := Obstacle.KINDS.keys()
	for i in range(3, int(LAP_SECONDS / OBSTACLE_GAP) - 1):
		var along: float = i * OBSTACLE_GAP * _vehicle.kind.speed
		if i % 5 == 0:
			var node := MeshInstance3D.new()
			node.mesh = _boost_mesh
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


static func _build_boost() -> Mesh:
	var arrows := Blocks.new()
	for z: float in [-0.6, 0.0, 0.6]:
		for side: float in [1.0, -1.0]:
			var tip := Vector3(0, 0.0, z + 0.45)
			arrows.tube(Color(1, 0.85, 0.1), tip, Vector3(side * 0.7, 0.0, z), 0.07)
	return arrows.mesh()


# Os botões comuns só enxergam um dedo; aqui dá para virar e acelerar juntos.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed:
		_fingers.erase(event.index)
	elif event is InputEventScreenTouch and _is_over(%View, event.position):
		_is_inside = not _is_inside
		%View.set_pressed_no_signal(_is_inside)
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		_fingers[event.index] = event.position


func _read_controls() -> void:
	_steering = float(_is_held(%Right)) - float(_is_held(%Left))
	_brake = _is_held(%Brake)


func _is_held(control: Button) -> bool:
	var held := _fingers.values().any(func(at: Vector2) -> bool: return _is_over(control, at))
	control.set_pressed_no_signal(held)
	return held


func _is_over(control: Button, at: Vector2) -> bool:
	return control.is_visible_in_tree() and control.get_global_rect().has_point(at)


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
	var is_drafting := _is_drafting()
	if is_drafting:
		top *= DRAFT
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
	%Hint.text = "Vácuo!" if is_drafting else "Volta %d de %d" % [lap, LAPS]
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
	%View.hide()
	if place == 1:
		_rider.create_tween().tween_property(_rider, "cheer", 1.0, 0.4)
	finished.emit(place == 1)


func _leader() -> String:
	var first := 0
	for i in _rivals.size():
		if _rivals[i].distance > _rivals[first].distance:
			first = i
	return RIVAL_NAMES[first]


## Colado atrás de alguém, na mesma faixa.
func _is_drafting() -> bool:
	var size: Vector2 = _vehicle.kind.size
	for rival in _rivals:
		var gap: float = rival.distance - distance - size.y
		if gap > 0.0 and gap < _vehicle.kind.speed * 0.5 and absf(rival.side - _side) < size.x:
			return true
	return false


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
		_shake = 1.0
		crashed.emit()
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
		rival.speed = move_toward(rival.speed, goal, delta * top * 0.45)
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
		for other: Dictionary in _rivals + [{distance = distance, side = _side}]:
			var ahead := _ahead(other.distance, rival.distance)
			var room: float = _vehicle.kind.size.x + 0.4
			if ahead > 0.0 and ahead < top * 0.6 and absf(other.side - wanted) < room:
				wanted = other.side + (room if other.side < 0.0 else -room)
				break
		rival.side = lerpf(rival.side, wanted, 1.0 - exp(-2.5 * delta))
		rival.node.roll(rival.speed * delta)


## Ninguém atravessa ninguém: de lado, um empurra o outro; por trás, quem bate perde o embalo.
func _keep_apart() -> void:
	var me := {distance = distance, side = _side, speed = _speed}
	var everyone: Array[Dictionary] = _rivals.duplicate()
	everyone.append(me)
	var size: Vector2 = _vehicle.kind.size
	for again in 8:  # separar dois pode encostar um deles num terceiro
		for i in everyone.size():
			for k in i:
				var a := everyone[i]
				var b := everyone[k]
				var ahead := _ahead(a.distance, b.distance)
				var aside: float = a.side - b.side
				if not _touches(ahead, aside, size):
					continue
				var missing := size.x - absf(aside)
				if missing < size.y - absf(ahead):
					var left := a if aside > 0.0 else b
					var right := b if aside > 0.0 else a
					left.side += missing / 2.0
					right.side -= missing / 2.0
					# Na beira da pista, só quem está por dentro cede.
					var out: float = maxf(left.side - ROAD_LIMIT, 0.0)
					out += minf(right.side + ROAD_LIMIT, 0.0)
					left.side -= out
					right.side -= out
				else:
					var behind := b if ahead > 0.0 else a
					var front := a if ahead > 0.0 else b
					behind.distance -= size.y - absf(ahead)
					behind.speed = minf(behind.speed, front.speed)
	_target += me.side - _side
	_side = me.side
	distance = me.distance
	_speed = me.speed


func _place_everything(delta: float) -> void:
	var before := _side
	_side = lerpf(_side, _target, 1.0 - exp(-_vehicle.kind.turn * delta))
	var drift := (_side - before) / delta if delta > 0.0 else 0.0
	if state == State.RUNNING or state == State.FINISHED:
		_keep_apart()
	drift += _circuit.curvature(distance) * _speed * 3.0
	var tilt := clampf(drift / 6.0, -1.0, 1.0)
	var smooth := 1.0 - exp(-10.0 * delta)
	_vehicle.position = Vector3(_side, _vehicle.bounce(), 0)
	_vehicle.rotation.z = lerpf(_vehicle.rotation.z, -tilt * _vehicle.kind.lean, smooth)
	var spin := sin(_skid * 14.0) * 0.6 if _skid > 0.0 else 0.0
	_vehicle.rotation.y = lerpf(_vehicle.rotation.y, tilt * 0.2 + spin, smooth)
	_vehicle.roll(_speed * delta)
	_vehicle.rotation.x = _vehicle.pitch()
	_character.transform = _vehicle.transform * _rider.place()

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

	_move_camera(delta)


func _move_camera(delta: float) -> void:
	var near := 1.0 if delta == 0.0 else 1.0 - exp(-4.0 * delta)
	var wide := lerpf(56.0, 66.0, _speed / _vehicle.kind.speed) if _shot == CHASE else 62.0
	_camera.fov = lerpf(_camera.fov, 76.0 if _boost > 0.0 else wide, near)
	_shake = move_toward(_shake, 0.0, delta * 3.0)
	_camera.v_offset = sin(_shake * 30.0) * _shake * SHAKE
	if _is_inside and _shot == CHASE:
		_look_from_inside()
		return
	_camera.near = 0.05
	var follow := Vector3(_side * (0.75 if _shot == CHASE else 1.0), 0, 0)
	_camera.position = _camera.position.lerp(
		_shot[0] * _vehicle.kind.get("room", 1.0) + follow, near
	)
	var gaze := Transform3D(Basis(), _camera.position).looking_at(_shot[1] + follow)
	_camera.basis = _camera.basis.slerp(gaze.basis, near)


## Dos olhos de quem dirige para a pista adiante. O horizonte fica reto, para não enjoar.
func _look_from_inside() -> void:
	# Recua para as mãos aparecerem; de fantasia ou no colo, o corpo taparia a pista.
	var back := 0.0 if _character.has_costume() or "aside" in _vehicle.kind else 0.3
	_camera.near = 0.3 + back * 0.7  # esconde o próprio rosto e o focinho da fantasia
	_camera.position = _character.transform * _rider.eyes
	_camera.position -= Vector3(0, _vehicle.bounce() * 0.7, back)  # o corpo pula mais que os olhos
	var ahead := _circuit.transform * _circuit.frame(distance + 14.0, _side).origin
	_camera.look_at_from_position(_camera.position, ahead + Vector3.DOWN * 1.6)
