# Desenha o pano da fantasia de fada em character/*/fairy.png. Precisa de tela (sem --headless).
# godot --path . -s tools/costume/bake_fairy.gd
extends SceneTree

const SIZE := Vector2i(1024, 2048)


func _init() -> void:
	_bake.call_deferred()


func _bake() -> void:
	for gender in Catalog.GENDERS:
		var body: Node = load("res://character/%s/body.fbx" % gender).instantiate()
		var skeleton: Skeleton3D = body.get_node("Skeleton3D")
		var paint := ShaderMaterial.new()
		paint.shader = load("res://tools/costume/fairy_pattern.gdshader")
		var colors := {"satin": Catalog.FAIRY_COLOR, "lace": Color(0.95, 0.86, 0.88)}
		for cloth: String in colors:
			var color: Color = colors[cloth].srgb_to_linear()
			paint.set_shader_parameter(cloth, Vector3(color.r, color.g, color.b))
		for pair: Array in [["shoulder", "UpperArm"], ["wrist", "Hand"]]:
			var bone := skeleton.find_bone("Bip01 L " + pair[1])
			var origin := skeleton.get_bone_global_rest(bone).origin
			paint.set_shader_parameter(pair[0], Vector2(origin.x, origin.y))
		var sheet := ColorRect.new()
		sheet.size = SIZE
		sheet.material = paint
		var view := SubViewport.new()
		view.size = SIZE
		view.transparent_bg = true
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		view.add_child(sheet)
		root.add_child(view)
		for i in 3:
			await process_frame
		view.get_texture().get_image().save_png("res://character/%s/fairy.png" % gender)
		view.free()
		body.free()
	quit()
