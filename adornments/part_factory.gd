class_name PartFactory
extends RefCounted
## Malhas e materiais dos enfeites. Peças iguais dividem o mesmo recurso:
## quem quiser um material diferente pede um variant(), sem alterar o original.

# Toda peça lisa sai de SOLID, só com outros valores: ligar um recurso novo no material (outra
# transparência, textura...) compila outro shader, e isso trava o celular por meio segundo.
const SOLID := "res://adornments/solid.tres"
const WING := "res://adornments/wing.tres"

static var _cache := {}  # dura o jogo todo: refazer material recompila o shader e trava a tela


## Compila os materiais em segundo plano, antes de alguém vestir uma fantasia.
static func prepare() -> void:
	for file: String in [SOLID, WING]:
		if file not in _cache:
			ResourceLoader.load_threaded_request(file)


func sphere(radius: float) -> SphereMesh:
	return _shared(
		["sphere", radius],
		func() -> SphereMesh:
			var ball := SphereMesh.new()
			ball.radius = radius
			ball.height = radius * 2
			ball.radial_segments = 24 if radius > 0.02 else 12
			ball.rings = 12 if radius > 0.02 else 6
			return ball
	)


## Cilindro de raio e altura 1; quem usa acerta o tamanho pela escala.
func rod() -> CylinderMesh:
	return _shared("rod", _thin_cylinder.bind(1.0))


func spike() -> CylinderMesh:
	return _shared("spike", _thin_cylinder.bind(0.0))


static func _thin_cylinder(top: float) -> CylinderMesh:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top
	cylinder.bottom_radius = 1.0
	cylinder.height = 1.0
	cylinder.radial_segments = 8
	cylinder.rings = 0
	return cylinder


## Malha demorada de calcular: `create` só roda na primeira vez que `key` aparece.
func mesh(key: Array, create: Callable) -> ArrayMesh:
	return _shared(key, create)


func metal(color: Color) -> StandardMaterial3D:
	return _smooth(color, 0.6, 0.25)


func pearl() -> StandardMaterial3D:
	return _smooth(Color(0.97, 0.94, 0.9), 0.1, 0.18)


func matte(color: Color) -> StandardMaterial3D:
	return _smooth(color, 0.0, 0.8)


## `pattern`: listras ou manchas, como em Catalog.PLUSH_PATTERNS.
func plush(color: Color, pattern := {}) -> ShaderMaterial:
	return _shared(
		["plush", color, pattern],
		func() -> ShaderMaterial:
			var m := ShaderMaterial.new()
			m.shader = load("res://adornments/plush.gdshader")
			m.set_shader_parameter("color", color)
			m.set_shader_parameter("thickness", 0.0)
			for parameter: String in pattern:
				m.set_shader_parameter(parameter, pattern[parameter])
			return m
	)


func satin(color: Color) -> StandardMaterial3D:
	return _smooth(color, 0.0, 0.4)


func tulle(color: Color, opacity: float) -> ShaderMaterial:
	return _shared(
		["tulle", color, opacity],
		func() -> ShaderMaterial:
			var m := ShaderMaterial.new()
			m.shader = load("res://adornments/tulle.gdshader")
			m.set_shader_parameter("color", color)
			m.set_shader_parameter("opacity", opacity)
			return m
	)


func wing() -> StandardMaterial3D:
	return _prepared(WING)


func _prepared(file: String) -> StandardMaterial3D:
	return _shared(
		file,
		func() -> Resource:
			var status := ResourceLoader.load_threaded_get_status(file)
			if status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				return load(file)
			return ResourceLoader.load_threaded_get(file)
	)


func _smooth(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	return _shared(
		["smooth", color, metallic, roughness],
		func() -> StandardMaterial3D:
			var m: StandardMaterial3D = _prepared(SOLID).duplicate()
			m.albedo_color = color
			m.metallic = metallic
			m.roughness = roughness
			return m
	)


## Um material como `base`, mas com outros valores.
func variant(base: StandardMaterial3D, changes: Dictionary) -> StandardMaterial3D:
	return _shared(
		["variant", base, changes],
		func() -> StandardMaterial3D:
			var m := base.duplicate()
			for property: String in changes:
				m.set(property, changes[property])
			return m
	)


func _shared(key: Variant, create: Callable) -> Resource:
	if key not in _cache:
		_cache[key] = create.call()
	return _cache[key]


## Flor de cinco pétalas arredondadas, de frente para +Z.
static func flower(radius: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for petal in 5:
		_blade(st, Basis(Vector3.BACK, TAU * petal / 5), radius, 0.62, 0.3)
	st.generate_normals()
	return MeshJoiner.finish(st)


## Folha deitada em XY, com a ponta em +Y.
static func leaf(length: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_blade(st, Basis(), length, 0.36, 0.2)
	st.generate_normals()
	return MeshJoiner.finish(st)


## Lâmina oval do centro até `length`, que sobe para as bordas como uma colher.
static func _blade(st: SurfaceTool, turn: Basis, length: float, width: float, cup: float) -> void:
	const SIDES := 10
	var middle := turn * Vector3(0, length * 0.55, 0)
	for i in SIDES:
		var corners: Array[Vector3] = []
		for k: int in [i + 1, i]:
			var a := TAU * k / SIDES
			var tall := 0.5 - 0.5 * cos(a)
			corners.append(
				turn * Vector3(sin(a) * width * (0.35 + 0.3 * tall), tall, cup * tall) * length
			)
		for v: Vector3 in [middle, corners[0], corners[1]]:
			st.add_vertex(v)


static func star(outer: float, inner: float, depth: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in 10:
		var a := _tip(i, outer, inner)
		var b := _tip(i + 1, outer, inner)
		for v: Vector3 in [Vector3(0, 0, depth), a, b, Vector3(0, 0, -depth), b, a]:
			st.add_vertex(v)
	st.generate_normals()
	return MeshJoiner.finish(st)


static func _tip(i: int, outer: float, inner: float) -> Vector3:
	var angle := TAU * i / 10
	return Vector3(sin(angle), cos(angle), 0) * (outer if i % 2 == 0 else inner)
