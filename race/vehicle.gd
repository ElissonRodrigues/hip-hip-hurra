class_name Vehicle
extends Node3D
## Um veículo da corrida, de frente para +Z, e os pontos onde o corpo de quem dirige encosta.

# speed: m/s; turn: rapidez para os lados; lean: quanto deita na curva.
# size: largura e comprimento, para as batidas. room: quanto a câmera recua.
# hips, hands, feet: juntas do quadril, do pulso e do tornozelo esquerdos; o lado direito espelha.
const KINDS := {
	"formula":
	{
		name = "Fórmula 1",
		speed = 27.0,
		size = Vector2(1.8, 4.2),
		room = 1.35,
		turn = 7.0,
		lean = -0.04,
		bend = -0.35,
		hips = Vector3(0, 0.36, -0.3),
		hands = Vector3(0.14, 0.72, 0.16),
		feet = Vector3(0.09, 0.3, 0.42),
	},
	"bicycle":
	{
		name = "Bicicleta",
		speed = 15.0,
		size = Vector2(0.9, 2.0),
		turn = 7.0,
		lean = 0.35,
		bend = 0.5,
		hips = Vector3(0, 1.0, -0.24),
		hands = Vector3(0.25, 1.09, 0.27),
		feet = Vector3(0.13, 0.41, -0.05),
	},
	"scooter":
	{
		name = "Patinete",
		speed = 14.0,
		size = Vector2(0.8, 1.6),
		turn = 8.0,
		lean = 0.3,
		bend = 0.12,
		hips = Vector3(0, 0.93, -0.12),
		hands = Vector3(0.24, 1.12, 0.3),
		feet = Vector3(0.05, 0.27, 0.12),
	},
	"motorcycle":
	{
		name = "Moto",
		speed = 22.0,
		size = Vector2(1.0, 2.2),
		turn = 7.0,
		lean = 0.45,
		bend = 0.35,
		hips = Vector3(0, 0.88, -0.28),
		hands = Vector3(0.32, 1.04, 0.2),
		feet = Vector3(0.21, 0.42, -0.12),
	},
	"car":
	{
		name = "Carro",
		speed = 24.0,
		size = Vector2(1.6, 3.2),
		room = 1.2,
		turn = 6.0,
		lean = -0.06,
		bend = -0.12,
		hips = Vector3(0, 0.5, -0.35),
		hands = Vector3(0.17, 0.92, 0.12),
		feet = Vector3(0.13, 0.36, 0.36),
	},
}
const RUBBER := Color(0.08, 0.08, 0.1)
const STEEL := Color(0.75, 0.78, 0.82)
const DARK := Color(0.16, 0.17, 0.22)
const CRANK := Vector3(0, 0.32, 0.0)
const CRANK_LENGTH := 0.16

var kind: Dictionary
var _color: Color
var _wheels: Array[Node3D] = []
var _wheel_radius := 0.34
var _crank: Node3D


func _init(type: String, color: Color) -> void:
	kind = KINDS[type]
	_color = color
	call("_build_" + type)


## Gira rodas e pedais conforme a distância andada.
func roll(meters: float) -> void:
	for wheel in _wheels:
		wheel.rotate_x(meters / _wheel_radius)
	if _crank:
		_crank.rotate_x(meters / _wheel_radius * 0.4)


func hand(side: float) -> Vector3:
	return kind.hands * Vector3(side, 1, 1)


func foot(side: float) -> Vector3:
	if _crank:
		var pedal := _crank.basis * Vector3(0, -CRANK_LENGTH * side, 0) + CRANK
		return pedal + Vector3(side * 0.13, 0.1, -0.07)
	if kind == KINDS.scooter and side < 0:
		return Vector3(-0.05, 0.27, -0.2)
	return kind.feet * Vector3(side, 1, 1)


## Piloto de brinquedo, para os adversários.
func add_doll(suit: Color, skin: Color) -> void:
	var b := Blocks.new()
	var hips: Vector3 = kind.hips
	var up := Vector3(0, cos(kind.bend), sin(kind.bend))
	var neck := hips + up * 0.5
	b.tube(suit, hips + up * 0.05, hips + up * 0.38, 0.15)
	b.ball(skin, neck + Vector3(0, 0.16, 0.03), Vector3(0.13, 0.15, 0.14))
	b.ball(_color, neck + Vector3(0, 0.22, 0), Vector3(0.165, 0.15, 0.18))
	b.box(DARK, neck + Vector3(0, 0.17, 0.14), Vector3(0.2, 0.05, 0.08))
	for side: float in [1.0, -1.0]:
		var shoulder := hips + up * 0.44 + Vector3(side * 0.18, 0, 0)
		var elbow := Rider.joint(shoulder, hand(side), 0.29, 0.29, Vector3(side, -0.6, -0.3))
		b.tube(suit, shoulder, elbow, 0.055).tube(suit, elbow, hand(side), 0.045)
		b.ball(DARK, hand(side), Vector3.ONE * 0.06)
		var hip := hips + Vector3(side * 0.09, 0, 0)
		var knee := Rider.joint(hip, foot(side), 0.4, 0.4, Vector3(side * 0.25, 0.5, 1))
		b.tube(DARK, hip, knee, 0.075).tube(DARK, knee, foot(side), 0.055)
		b.ball(RUBBER, foot(side) + Vector3(0, -0.05, 0.06), Vector3(0.05, 0.05, 0.13))
	add_child(b.instance())


func _build_bicycle() -> void:
	var seat := Vector3(0, 0.82, -0.22)
	var head := Vector3(0, 0.86, 0.36)
	var rear := Vector3(0, 0.34, -0.52)
	var front := Vector3(0, 0.34, 0.56)
	var b := Blocks.new()
	b.tube(_color, CRANK, seat, 0.022).tube(_color, seat + Vector3(0, -0.06, 0.02), head, 0.024)
	b.tube(_color, CRANK, head + Vector3(0, -0.1, 0.03), 0.028)
	for x: float in [-0.045, 0.045]:
		var aside := Vector3(x, 0, 0)
		b.tube(_color, CRANK + aside, rear + aside, 0.013).tube(_color, seat, rear + aside, 0.012)
		b.tube(STEEL, head + aside, front + aside, 0.015)
	b.tube(STEEL, seat, seat + Vector3(0, 0.07, -0.02), 0.014)
	b.ball(DARK, Vector3(0, 0.91, -0.27), Vector3(0.09, 0.035, 0.13))
	b.ball(DARK, Vector3(0, 0.91, -0.15), Vector3(0.035, 0.03, 0.12))
	_handlebar(b, head, 0.25)
	b.box(Color(0.9, 0.1, 0.1), Vector3(0, 0.72, -0.3), Vector3(0.06, 0.05, 0.03))
	add_child(b.instance())
	_wheel(rear, 0.34, 0.022, 10)
	_wheel(front, 0.34, 0.022, 10)
	_crank = Node3D.new()
	_crank.position = CRANK
	var c := Blocks.new().ring(DARK, Vector3(0.05, 0, 0), 0.06, 0.085)
	for side: float in [1.0, -1.0]:
		var end := Vector3(side * 0.07, -CRANK_LENGTH * side, 0)
		c.tube(STEEL, Vector3(side * 0.07, 0, 0), end, 0.013)
		c.box(DARK, end + Vector3(side * 0.06, 0, 0), Vector3(0.09, 0.025, 0.07))
	_crank.add_child(c.instance())
	add_child(_crank)


func _build_scooter() -> void:
	_wheel_radius = 0.12
	var head := Vector3(0, 0.95, 0.36)
	var b := Blocks.new()
	b.box(_color, Vector3(0, 0.15, -0.08), Vector3(0.2, 0.045, 0.74))
	b.box(DARK, Vector3(0, 0.176, -0.08), Vector3(0.17, 0.01, 0.68))
	b.tube(_color, Vector3(0, 0.16, 0.28), Vector3(0, 0.3, 0.46), 0.03)
	b.tube(STEEL, Vector3(0, 0.14, 0.5), head, 0.024)
	b.ball(_color, Vector3(0, 0.25, -0.5), Vector3(0.05, 0.02, 0.13))
	_handlebar(b, head, 0.24)
	add_child(b.instance())
	_wheel(Vector3(0, 0.12, -0.5), 0.12, 0.03, 0)
	_wheel(Vector3(0, 0.12, 0.52), 0.12, 0.03, 0)


func _build_motorcycle() -> void:
	_wheel_radius = 0.33
	var head := Vector3(0, 0.92, 0.36)
	var rear := Vector3(0, 0.33, -0.66)
	var front := Vector3(0, 0.33, 0.74)
	var b := Blocks.new()
	b.ball(_color, Vector3(0, 0.8, 0.12), Vector3(0.15, 0.14, 0.28))
	b.ball(DARK, Vector3(0, 0.74, -0.32), Vector3(0.14, 0.07, 0.34))
	b.ball(_color, Vector3(0, 0.76, -0.68), Vector3(0.1, 0.07, 0.2))
	b.ball(STEEL, Vector3(0, 0.45, 0.06), Vector3(0.14, 0.17, 0.2))
	b.tube(DARK, Vector3(0, 0.45, -0.1), Vector3(0, 0.7, 0.3), 0.05)
	for side: float in [1.0, -1.0]:
		var aside := Vector3(side * 0.09, 0, 0)
		b.tube(STEEL, rear + aside, Vector3(side * 0.08, 0.42, -0.1), 0.03)
		b.tube(STEEL, rear + aside, Vector3(side * 0.08, 0.72, -0.45), 0.022)
		b.tube(STEEL, front + aside, head + aside * 0.8, 0.026)
		b.tube(DARK, Vector3(side * 0.1, 0.32, -0.08), Vector3(side * 0.26, 0.32, -0.08), 0.02)
	b.tube(STEEL, Vector3(-0.15, 0.36, 0.05), Vector3(-0.17, 0.38, -0.75), 0.045)
	b.ball(_color, Vector3(0, 0.66, 0.74), Vector3(0.09, 0.04, 0.22))
	b.ball(DARK, Vector3(0, 0.92, 0.45), Vector3(0.12, 0.12, 0.1))
	b.ball(Color(1, 0.97, 0.8), Vector3(0, 0.92, 0.5), Vector3(0.095, 0.095, 0.08))
	b.ball(Color(0.9, 0.1, 0.1), Vector3(0, 0.77, -0.87), Vector3(0.06, 0.035, 0.03))
	_handlebar(b, head, 0.32)
	add_child(b.instance())
	_wheel(rear, 0.33, 0.075, 5)
	_wheel(front, 0.33, 0.06, 5)


func _build_formula() -> void:
	_wheel_radius = 0.33
	var b := Blocks.new()
	b.box(DARK, Vector3(0, 0.14, 0), Vector3(1.1, 0.05, 2.6))
	b.cone(_color, Vector3(0, 0.36, 1.35), Vector3(0, -0.06, 1).normalized(), 0.27, 0.1, 1.5)
	b.ball(Color.WHITE, Vector3(0, 0.3, 2.1), Vector3(0.1, 0.08, 0.16))
	b.ball(_color, Vector3(0, 0.52, -1.1), Vector3(0.24, 0.36, 0.85))
	b.box(Color.WHITE, Vector3(0, 0.88, -1.15), Vector3(0.03, 0.22, 0.7))
	b.ball(DARK, Vector3(0, 0.92, -0.72), Vector3(0.12, 0.11, 0.1))
	for side: float in [1.0, -1.0]:
		b.tube(_color, Vector3(side * 0.3, 0.4, -0.75), Vector3(side * 0.26, 0.4, 0.7), 0.13)
		b.ball(_color, Vector3(side * 0.5, 0.33, -0.5), Vector3(0.2, 0.17, 0.62))
		b.ball(DARK, Vector3(side * 0.5, 0.35, 0.03), Vector3(0.14, 0.11, 0.1))
		b.tube(STEEL, Vector3(side * 0.26, 0.55, 0.42), Vector3(side * 0.42, 0.68, 0.4), 0.012)
		b.ball(_color, Vector3(side * 0.45, 0.69, 0.39), Vector3(0.08, 0.05, 0.04))
		for z: float in [-1.35, 1.4]:
			for shift: float in [-0.18, 0.18]:
				var inner := Vector3(side * 0.15, 0.34, z + shift)
				b.tube(DARK, inner, Vector3(side * 0.72, 0.33, z), 0.016)
		b.box(DARK, Vector3(side * 0.78, 0.2, 2.15), Vector3(0.03, 0.2, 0.42))
		b.box(_color, Vector3(side * 0.53, 0.75, -1.95), Vector3(0.03, 0.5, 0.45))
	b.box(_color, Vector3(0, 0.13, 2.18), Vector3(1.56, 0.03, 0.3))
	b.box(Color.WHITE, Vector3(0, 0.2, 2.05), Vector3(1.56, 0.03, 0.14))
	b.box(_color, Vector3(0, 0.93, -1.98), Vector3(1.06, 0.04, 0.3))
	b.box(DARK, Vector3(0, 0.8, -1.85), Vector3(1.06, 0.03, 0.2))
	b.tube(DARK, Vector3(0, 0.3, -1.8), Vector3(0, 0.8, -1.95), 0.03)
	b.box(Color(1, 0.05, 0.05), Vector3(0, 0.4, -2.0), Vector3(0.1, 0.14, 0.04))
	b.box(DARK, Vector3(0, 0.7, 0.22), Vector3(0.24, 0.12, 0.03))
	add_child(b.instance())
	for side: float in [1.0, -1.0]:
		_wheel(Vector3(side * 0.8, 0.33, -1.35), 0.33, 0.1, 5)
		_wheel(Vector3(side * 0.8, 0.33, 1.4), 0.33, 0.085, 5)


func _build_car() -> void:
	_wheel_radius = 0.29
	var cream := Color(0.98, 0.95, 0.86)
	var b := Blocks.new()
	b.box(DARK, Vector3(0, 0.24, -0.1), Vector3(1.0, 0.1, 2.0))
	b.ball(_color, Vector3(0, 0.42, 0.95), Vector3(0.6, 0.27, 0.66))
	b.ball(_color, Vector3(0, 0.44, -1.0), Vector3(0.6, 0.27, 0.5))
	b.ball(cream, Vector3(0, 0.46, 0.98), Vector3(0.16, 0.262, 0.64))
	for side: float in [1.0, -1.0]:
		var aside := Vector3(side * 0.53, 0.42, 0)
		b.tube(_color, aside + Vector3(0, 0, -0.95), aside + Vector3(0, 0, 0.8), 0.17)
		b.ball(cream, Vector3(side * 0.36, 0.52, 1.42), Vector3(0.11, 0.11, 0.08))
		b.ball(Color(0.9, 0.1, 0.1), Vector3(side * 0.38, 0.48, -1.42), Vector3(0.08, 0.06, 0.05))
		for z: float in [-0.88, 0.86]:
			b.ball(_color, Vector3(side * 0.66, 0.56, z), Vector3(0.13, 0.11, 0.36))
		b.tube(STEEL, Vector3(side * 0.42, 0.55, 0.5), Vector3(side * 0.36, 0.92, 0.38), 0.018)
	b.tube(STEEL, Vector3(-0.36, 0.92, 0.38), Vector3(0.36, 0.92, 0.38), 0.018)
	b.tube(STEEL, Vector3(-0.5, 0.3, 1.52), Vector3(0.5, 0.3, 1.52), 0.045)
	b.tube(STEEL, Vector3(-0.5, 0.3, -1.45), Vector3(0.5, 0.3, -1.45), 0.045)
	b.tube(cream, Vector3(-0.2, 0.36, -0.35), Vector3(0.2, 0.36, -0.35), 0.09)
	b.tube(cream, Vector3(-0.18, 0.55, -0.58), Vector3(0.18, 0.55, -0.58), 0.12)
	b.tube(cream, Vector3(-0.18, 0.78, -0.63), Vector3(0.18, 0.78, -0.63), 0.11)
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.15
	wheel.outer_radius = 0.19
	b.add(wheel, DARK, Vector3(0, 0.84, 0.16), Basis(Vector3.RIGHT, -1.05))
	b.tube(DARK, Vector3(0, 0.84, 0.16), Vector3(0, 0.6, 0.55), 0.025)
	add_child(b.instance())
	for side: float in [1.0, -1.0]:
		for z: float in [-0.88, 0.86]:
			_wheel(Vector3(side * 0.67, 0.29, z), 0.29, 0.09, 5)


func _handlebar(b: Blocks, head: Vector3, reach: float) -> void:
	var middle := Vector3(0, kind.hands.y - 0.03, head.z - 0.02)
	b.tube(STEEL, head, middle, 0.02)
	for side: float in [1.0, -1.0]:
		var grip := Vector3(side * reach, middle.y, kind.hands.z + 0.07)
		b.tube(STEEL, middle, grip, 0.015)
		b.tube(
			DARK, grip + Vector3(-side * 0.06, 0, 0.01), grip + Vector3(side * 0.05, 0, 0), 0.023
		)


func _wheel(place: Vector3, radius: float, tire: float, spokes: int) -> void:
	var b := Blocks.new()
	b.ring(RUBBER, Vector3.ZERO, radius - tire * 2, radius)
	if spokes == 0:
		b.cone(STEEL, Vector3.ZERO, Vector3.RIGHT, radius - tire, radius - tire, tire)
	for i in spokes:
		var a := TAU * i / spokes
		var end := Vector3(0, cos(a), sin(a)) * (radius - tire * 1.6)
		b.tube(STEEL, Vector3.ZERO, end, 0.005 if spokes > 5 else 0.028)
	b.cone(STEEL, Vector3.ZERO, Vector3.RIGHT, 0.045, 0.045, maxf(tire * 1.6, 0.07))
	var node := b.instance()
	node.position = place
	add_child(node)
	_wheels.append(node)
