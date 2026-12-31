class_name PartFactory
extends RefCounted
## Malhas e materiais dos enfeites. Peças iguais dividem o mesmo recurso:
## quem for alterar um material precisa antes de um duplicate().

var _cache := {}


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


func plush(color: Color, thickness := 0.0) -> ShaderMaterial:
	return _shared(
		["plush", color, thickness],
		func() -> ShaderMaterial:
			var m := ShaderMaterial.new()
			m.shader = load("res://adornments/plush.gdshader")
			m.set_shader_parameter("color", color)
			m.set_shader_parameter("thickness", thickness)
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
