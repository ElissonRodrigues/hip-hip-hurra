# godot --headless --path . -s tests/test_hip_hip.gd
extends SceneTree

var _failures := 0


func _init() -> void:
	_check(
		HipHip.matches,
		["hip hip", "Hip, hip!", "HIP-HIP hurra", "híp híp", "hiphip"],
		["", "hip", "hip hi", "hip hop", "equipe tipo hipopótamo", "ship ship"]
	)
	print("ok" if _failures == 0 else "FALHOU")
	quit(_failures)


func _check(rule: Callable, accepted: Array, rejected: Array) -> void:
	for list: Array in [accepted, rejected]:
		for text: String in list:
			if rule.call(text) != (list == accepted):
				_failures += 1
				printerr(rule.get_method(), " errou em: ", text)
