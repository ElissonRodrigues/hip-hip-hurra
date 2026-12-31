class_name Voice
extends Node
## Liga o jogo ao plugin Android que escuta o microfone e sente batidas.
## Só este arquivo conhece o plugin; os testes usam um falso em attach_plugin().

signal heard
signal knocked
signal status_changed(text: String, listening: bool)

const PERMISSION := "android.permission.RECORD_AUDIO"

var _plugin: Object
var _listening := false


func _ready() -> void:
	if Engine.has_singleton("HurraVoice"):
		attach_plugin(Engine.get_singleton("HurraVoice"))


func attach_plugin(plugin: Object) -> void:
	_plugin = plugin
	_plugin.connect("heard", _on_heard)
	_plugin.connect("knocked", knocked.emit)
	_plugin.connect("failed", _set_status.bind(false))
	_plugin.call("startKnockDetection")
	get_tree().on_request_permissions_result.connect(_on_permission_result)


func is_available() -> bool:
	return _plugin != null


func toggle() -> void:
	if _listening:
		stop_listening()
	elif OS.request_permission(PERMISSION):
		_start_listening()


func stop_listening() -> void:
	if _listening:
		_plugin.call("stopListening")
		_set_status("Toque no microfone e diga hip hip", false)


func _start_listening() -> void:
	_set_status("Pode falar: hip hip!", true)  # antes de iniciar, para o jogo calar a torcida a tempo
	_plugin.call("startListening")


func _on_permission_result(permission: String, granted: bool) -> void:
	if permission != PERMISSION:
		return
	if granted:
		_start_listening()
	else:
		_set_status("Sem o microfone, ainda dá para digitar", false)


func _on_heard() -> void:
	_set_status("Hip hip... hurra!", false)
	heard.emit()


func _set_status(text: String, listening: bool) -> void:
	_listening = listening
	status_changed.emit(text, listening)
