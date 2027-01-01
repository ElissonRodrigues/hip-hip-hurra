class_name Obstacle
extends MeshInstance3D
## Algo no caminho da corrida. Quem é atropelado voa e volta para o lugar na outra volta.

# reach: alcance da batida (lado, frente); keep: quanto da velocidade sobra;
# sway: quantos metros vai e volta de lado.
const KINDS := {
	"cone": {reach = Vector2(0.65, 0.9), keep = 0.45},
	"hay": {reach = Vector2(1.05, 1.0), keep = 0.3},
	"barrier": {reach = Vector2(1.5, 0.8), keep = 0.15},
	"tire": {reach = Vector2(0.75, 0.9), keep = 0.3, sway = 2.8},
	"oil": {reach = Vector2(1.0, 1.1), keep = 1.0},
}

static var _meshes := {}

var type: String
var along: float
var side: float
var _circuit: Circuit
var _middle: float
var _time := randf() * TAU
var _back_at := 0.0  # distância em que volta a valer


func _init(kind: String, circuit: Circuit, place: float, aside: float) -> void:
	type = kind
	along = place
	side = aside
	_middle = aside
	_circuit = circuit
	if type not in _meshes:
		_meshes[type] = call("_build_" + type)
	mesh = _meshes[type]
	_settle()


func reach() -> Vector2:
	return KINDS[type].reach


func is_standing(distance: float) -> bool:
	return distance >= _back_at


func move(delta: float, distance: float) -> void:
	if not is_standing(distance):
		return
	if "sway" in KINDS[type]:
		_time += delta
		side = _middle * 0.2 + sin(_time) * KINDS[type].sway
		_settle()
		rotate_object_local(Vector3.BACK, -side / 0.4)
	elif _back_at > 0.0:
		_settle()
	_back_at = 0.0
	show()


## Sai voando para longe de quem bateu, que está em `distance` e `from`.
func fly(distance: float, from: float) -> void:
	_back_at = distance + _circuit.lap / 2
	var way := 1.0 if side > from else -1.0
	var landing := _circuit.frame(distance + 8, from + way * 6).origin + Vector3.UP * 2.5
	var flight := create_tween().set_parallel()
	flight.tween_property(self, "position", landing, 0.6)
	flight.tween_property(self, "rotation", Vector3(7, 0, way * 5), 0.6)
	flight.chain().tween_callback(hide)


func _settle() -> void:
	var height := 0.42 if type == "tire" else 0.04
	transform = _circuit.frame(along, side).translated(Vector3.UP * height)


static func _build_cone() -> Mesh:
	var orange := Color(1, 0.35, 0.02)
	var b := Blocks.new()
	b.box(orange, Vector3(0, 0.02, 0), Vector3(0.5, 0.04, 0.5))
	b.cone(orange, Vector3(0, 0.38, 0), Vector3.UP, 0.19, 0.03, 0.7)
	b.cone(Color.WHITE, Vector3(0, 0.4, 0), Vector3.UP, 0.145, 0.105, 0.17)
	return b.mesh()


static func _build_hay() -> Mesh:
	var straw := Color(0.88, 0.68, 0.25)
	var b := Blocks.new()
	b.box(straw, Vector3(0, 0.4, 0), Vector3(1.4, 0.8, 0.8))
	for x: float in [-0.4, 0.4]:
		b.box(Color(0.7, 0.15, 0.1), Vector3(x, 0.4, 0), Vector3(0.05, 0.82, 0.82))
	for i in 40:  # palhas soltas
		var root := Vector3(randf_range(-0.68, 0.68), randf_range(0.1, 0.8), [-0.4, 0.4][i % 2])
		var tip := root + Vector3(randf_range(-0.12, 0.12), randf_range(-0.04, 0.1), root.z * 0.2)
		b.tube(straw.lightened(randf() * 0.3), root, tip, 0.012)
	return b.mesh()


static func _build_barrier() -> Mesh:
	var red := Color(0.88, 0.08, 0.08)
	var b := Blocks.new()
	for y: float in [0.45, 0.85]:
		for i in 6:
			var color := red if i % 2 else Color.WHITE
			b.box(color, Vector3(-1.0 + i * 0.4, y, 0), Vector3(0.4, 0.26, 0.08))
	for x: float in [-0.95, 0.95]:
		b.box(Color(0.3, 0.32, 0.38), Vector3(x, 0.5, 0.06), Vector3(0.09, 1.0, 0.06))
		b.box(Color(0.3, 0.32, 0.38), Vector3(x, 0.04, 0), Vector3(0.12, 0.08, 0.7))
		b.ball(Color(1, 0.7, 0.05), Vector3(x, 1.08, 0), Vector3.ONE * 0.1)
	return b.mesh()


## Pneu de pé, que rola de um lado para o outro da pista; a origem fica no eixo.
static func _build_tire() -> Mesh:
	var b := Blocks.new()
	var tread := TorusMesh.new()
	tread.inner_radius = 0.2
	tread.outer_radius = 0.42
	tread.rings = 24
	tread.ring_segments = 10
	var upright := Basis(Vector3.RIGHT, PI / 2)
	b.add(tread, Color(0.07, 0.07, 0.08), Vector3.ZERO, upright)
	for i in 6:  # marcas claras, para se ver que ele gira
		var way := Vector3(cos(TAU * i / 6), sin(TAU * i / 6), 0)
		b.ball(Color(1, 0.85, 0.1), way * 0.31 + Vector3(0, 0, -0.1), Vector3.ONE * 0.05)
	return b.mesh()


static func _build_oil() -> Mesh:
	var b := Blocks.new()
	for blob: Array in [[0, 0, 0.75], [0.6, 0.3, 0.4], [-0.6, -0.25, 0.45], [0.15, 0.75, 0.3]]:
		var size := Vector3(blob[2], 0.012, blob[2])
		b.ball(Color(0.01, 0.01, 0.02), Vector3(blob[0], 0, blob[1]), size)
	for i in 3:  # reflexo colorido, para se destacar do asfalto
		var color := Color.from_hsv(0.55 + i * 0.15, 0.7, 0.75)
		var size := Vector3(0.62 - i * 0.15, 0.012, 0.45 - i * 0.11)
		b.ball(color, Vector3(0.12, 0.006 + i * 0.002, 0.08), size)
	return b.mesh()
