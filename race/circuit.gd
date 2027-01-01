class_name Circuit
extends Node3D
## Circuito fechado no estilo Fórmula 1. Tudo se localiza por `along` (metros desde o início
## da volta) e `side` (metros do meio; positivo é a esquerda de quem corre).

const LINE := 12.0  # a chegada fica um pouco à frente de quem larga em último
const HALF_WIDTH := 4.2
const EDGE := 7.0  # até onde vai a brita
# Desenho visto de cima, em metros (x, z): reta dos boxes, grampo, esses e curva final.
const LAYOUT: Array[Vector2] = [
	Vector2(0, 0),
	Vector2(0, 55),
	Vector2(0, 105),
	Vector2(-24, 134),
	Vector2(-54, 122),
	Vector2(-58, 88),
	Vector2(-86, 66),
	Vector2(-84, 34),
	Vector2(-54, 16),
	Vector2(-56, -14),
	Vector2(-86, -36),
	Vector2(-72, -68),
	Vector2(-34, -72),
	Vector2(-5, -48),
]
const RED := Color(0.9, 0.08, 0.1)
const PAINT: Array[Color] = [
	RED, Color.WHITE, Color(1, 0.8, 0.1), Color(0.15, 0.45, 0.95), Color(0.1, 0.65, 0.35)
]

static var _meshes := {}

var goal: float  # tamanho pedido para a volta
var lap := 0.0
var _curve := Curve3D.new()
var _lights: Array[MeshInstance3D] = []


## `size`: tamanho desejado da volta, em metros.
func _init(size: float, road: ShaderMaterial) -> void:
	goal = size
	_curve.bake_interval = 1.0
	_draw_curve(1.0)
	_draw_curve(goal / _curve.get_baked_length())
	lap = _curve.get_baked_length()
	road.set_shader_parameter("line", LINE)
	road.set_shader_parameter("half_width", HALF_WIDTH)
	_build_road(road)
	_build_gantry()
	_build_stands()
	_build_barriers()
	_build_trees()


## Lugar na pista, com +Z apontando para onde se corre.
func frame(along: float, side := 0.0) -> Transform3D:
	var here := _curve.sample_baked(fposmod(along, lap), true)
	var ahead := _curve.sample_baked(fposmod(along + 1.0, lap), true)
	var behind := _curve.sample_baked(fposmod(along - 1.0, lap), true)
	var turn := Basis.looking_at(ahead - behind, Vector3.UP, true)
	return Transform3D(turn, here + turn.x * side)


## Quanto a pista vira, em radianos por metro; positivo é para a esquerda.
func curvature(along: float) -> float:
	return frame(along - 3).basis.z.signed_angle_to(frame(along + 3).basis.z, Vector3.UP) / 6.0


## Acende as primeiras `count` luzes vermelhas do pórtico.
func show_lights(count: int) -> void:
	for i in _lights.size():
		_lights[i].visible = i < count


func _draw_curve(size: float) -> void:
	_curve.clear_points()
	var count := LAYOUT.size()
	for i in count + 1:
		var here := LAYOUT[i % count] * size
		var way := (LAYOUT[(i + 1) % count] - LAYOUT[(i - 1 + count) % count]) * size / 6.0
		var handle := Vector3(way.x, 0, way.y)
		_curve.add_point(Vector3(here.x, 0, here.y), -handle, handle)


func _build_road(material: ShaderMaterial) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	st.set_normal(Vector3.UP)
	var rows := int(lap / 1.5)
	for i in rows + 1:
		var along := lap * i / rows
		st.set_color(Color(clampf(absf(curvature(along)) * _turn_radius(), 0, 1), 0, 0))
		for side: float in [-EDGE, EDGE]:
			st.set_uv(Vector2(side, along))
			st.add_vertex(frame(along, side).origin + Vector3.UP * 0.03)
	_show(st.commit(), material)

	var grass := PlaneMesh.new()
	grass.size = Vector2(900, 900)
	var grass_material: ShaderMaterial = material.duplicate()
	grass_material.set_shader_parameter("only_grass", true)
	_show(grass, grass_material)


## Raio, em metros, a partir do qual um trecho conta como curva fechada.
func _turn_radius() -> float:
	return lap / 22.0


func _show(mesh: Mesh, material: Material = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## Pórtico da largada, com as cinco luzes vermelhas.
func _build_gantry() -> void:
	var b := Blocks.new()
	for side: float in [5.6, -5.6]:
		b.box(Color(0.2, 0.22, 0.28), Vector3(side, 2.8, 0), Vector3(0.35, 5.6, 0.35))
	b.box(Color(0.2, 0.22, 0.28), Vector3(0, 5.6, 0), Vector3(11.6, 1.2, 0.4))
	b.box(Color(0.05, 0.05, 0.07), Vector3(0, 4.7, 0), Vector3(3.2, 0.62, 0.3))
	var gantry := _show(b.mesh())
	gantry.transform = frame(LINE)
	gantry.add_child(_sign("HIP HIP HURRA", 5.6, -0.22, 0.0065))
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color(1, 0.05, 0.03)
	for i in 5:
		var light := _show(Blocks.new().ball(RED, Vector3.ZERO, Vector3.ONE * 0.23).mesh(), red)
		light.transform = frame(LINE) * Transform3D(Basis(), Vector3(1.2 - i * 0.6, 4.7, -0.16))
		_lights.append(light)
	show_lights(0)


func _sign(text: String, height: float, depth: float, size: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = preload("res://ui/fonts/fredoka.ttf")
	label.font_size = 128
	label.outline_size = 0
	label.pixel_size = size
	label.position = Vector3(0, height, depth)
	label.rotation.y = PI
	return label


static func _stand_mesh() -> Mesh:
	var stand := Blocks.new()
	for row in 6:
		stand.box(
			Color(0.62, 0.65, 0.72),
			Vector3(row * 1.0, 0.5 + row * 0.35, 0),
			Vector3(1.0, 1.0 + row * 0.7, 18)
		)
		for seat in 20:
			var place := Vector3(row, 1.25 + row * 0.7, -8.5 + seat * 0.9 + randf() * 0.3)
			stand.box(PAINT.pick_random(), place, Vector3(0.3, 0.6, 0.45))
			var head := place + Vector3(0, 0.45, 0)
			stand.box(Color(0.85, 0.62, 0.48), head, Vector3(0.24, 0.26, 0.24))
	stand.box(RED, Vector3(3.2, 7.6, 0), Vector3(7.0, 0.2, 18.4))
	for z: float in [-8.8, 0.0, 8.8]:
		stand.box(Color.WHITE, Vector3(5.6, 3.8, z), Vector3(0.2, 7.6, 0.2))
	return stand.mesh()


static func _pit_mesh() -> Mesh:
	var pit := Blocks.new()
	pit.box(Color(0.9, 0.91, 0.94), Vector3(-2.5, 2.2, 0), Vector3(5, 4.4, 18))
	pit.box(RED, Vector3(-2.4, 4.6, 0), Vector3(5.6, 0.4, 18.4))
	for i in 4:
		pit.box(Color(0.12, 0.13, 0.17), Vector3(0, 1.4, -6.6 + i * 4.4), Vector3(0.1, 2.8, 3.6))
	return pit.mesh()


## Arquibancadas cheias de um lado da reta; boxes do outro.
func _build_stands() -> void:
	var straight := lap * 0.2
	var stands: Array[Transform3D] = []
	var pits: Array[Transform3D] = []
	for i in int(straight / 20.0) + 1:
		stands.append(frame(LINE + i * 20.0, 9.0))
		pits.append(frame(LINE + i * 20.0, -9.5))
	_repeat(_shared_mesh(_stand_mesh), stands)
	_repeat(_shared_mesh(_pit_mesh), pits)


static func _tires_mesh() -> Mesh:
	var tires := Blocks.new(12)
	for level in 3:
		var place := Vector3(0, 0.15 + level * 0.3, 0)
		tires.cone(Color.WHITE, place, Vector3.UP, 0.42, 0.42, 0.28)
		tires.cone(Color(0.1, 0.1, 0.1), place, Vector3.UP, 0.2, 0.2, 0.285)
	return tires.mesh()


## Pneus empilhados do lado de fora das curvas fechadas.
func _build_barriers() -> void:
	var places: Array[Transform3D] = []
	var colors: Array[Color] = []
	for i in int(lap / 0.9):
		var turn := curvature(i * 0.9)
		if absf(turn) * _turn_radius() > 0.55:
			places.append(frame(i * 0.9, -signf(turn) * (EDGE + 0.3)))
			colors.append(RED if int(i / 4.0) % 2 else Color.WHITE)
	_repeat(_shared_mesh(_tires_mesh), places, colors)


static func _tree_mesh() -> Mesh:
	var tree := Blocks.new(8)
	tree.tube(Color(0.35, 0.22, 0.12), Vector3.ZERO, Vector3(0, 1.6, 0), 0.16)
	tree.ball(Color(0.13, 0.42, 0.14), Vector3(0, 2.7, 0), Vector3(1.2, 1.3, 1.2))
	tree.ball(Color(0.18, 0.5, 0.17), Vector3(0.5, 3.5, 0.2), Vector3(0.8, 0.8, 0.8))
	return tree.mesh()


func _build_trees() -> void:
	var places: Array[Transform3D] = []
	for i in 260:
		var place := frame(randf() * lap, randf_range(10, 30) * [1, -1].pick_random()).origin
		var is_free := place.x < 5.0 and _curve.get_closest_point(place).distance_to(place) > 9.5
		# A faixa ao lado da reta é dos boxes.
		if is_free and not (place.x > -18.0 and place.z > 0.0 and place.z < lap * 0.25):
			var turn := Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.9, 1.7))
			places.append(Transform3D(turn, place))
	_repeat(_shared_mesh(_tree_mesh), places)


## As malhas não dependem do tamanho da volta: servem para todas as corridas.
static func _shared_mesh(build: Callable) -> Mesh:
	var key := build.get_method()
	if key not in _meshes:
		_meshes[key] = build.call()
	return _meshes[key]


## Muitas cópias da mesma malha num desenho só.
func _repeat(mesh: Mesh, places: Array[Transform3D], colors: Array[Color] = []) -> void:
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.use_colors = not colors.is_empty()
	copies.mesh = mesh
	copies.instance_count = places.size()
	for i in places.size():
		copies.set_instance_transform(i, places[i])
		if copies.use_colors:
			copies.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = copies
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
