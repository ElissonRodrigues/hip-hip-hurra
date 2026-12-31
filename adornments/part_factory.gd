class_name PartFactory
extends RefCounted
## Malhas e materiais dos enfeites. Peças iguais dividem o mesmo recurso:
## quem quiser um material diferente pede um variant(), sem alterar o original.

static var _cache := {}  # dura o jogo todo: refazer material recompila o shader e trava a tela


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


func metal(color: Color) -> StandardMaterial3D:
	return _smooth(color, 0.6, 0.25)


func pearl() -> StandardMaterial3D:
	return _smooth(Color(0.97, 0.94, 0.9), 0.1, 0.18)


func matte(color: Color) -> StandardMaterial3D:
	return _smooth(color, 0.0, 0.8)


func plush(color: Color) -> ShaderMaterial:
	return _shared(
		["plush", color],
		func() -> ShaderMaterial:
			var m := ShaderMaterial.new()
			m.shader = load("res://adornments/plush.gdshader")
			m.set_shader_parameter("color", color)
			m.set_shader_parameter("thickness", 0.0)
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


func _smooth(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	return _shared(
		["smooth", color, metallic, roughness],
		func() -> StandardMaterial3D:
			var m := StandardMaterial3D.new()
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


func _shared(key: Array, create: Callable) -> Resource:
	if key not in _cache:
		_cache[key] = create.call()
	return _cache[key]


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
	return st.commit()


static func _tip(i: int, outer: float, inner: float) -> Vector3:
	var angle := TAU * i / 10
	return Vector3(sin(angle), cos(angle), 0) * (outer if i % 2 == 0 else inner)
