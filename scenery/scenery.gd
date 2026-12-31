class_name Scenery
extends Node3D
## Lugar em volta do personagem: o campo desenhado ou uma foto panorâmica.

const FIELD := "field"
const NAMES := {
	FIELD: "Campo",
	"living_room": "Sala",
	"forest": "Floresta",
	"garden": "Jardim",
	"beach": "Praia",
	"stadium": "Estádio",
	"city": "Cidade",
}
# Cor e força do sol, cor e força da luz ambiente, para o personagem combinar com a foto.
const LIGHTS := {
	FIELD: [Color(1, 0.96, 0.88), 1.2, Color.WHITE, 0.7],
	"living_room": [Color(1, 0.88, 0.68), 0.7, Color(1, 0.9, 0.75), 0.75],
	"forest": [Color(1, 0.98, 0.85), 0.75, Color(0.85, 1, 0.82), 0.7],
	"garden": [Color(1, 0.97, 0.9), 1.2, Color(0.9, 0.96, 1), 0.7],
	"beach": [Color(1, 0.78, 0.6), 0.9, Color(0.95, 0.85, 0.95), 0.7],
	"stadium": [Color(1, 0.98, 0.94), 0.9, Color(0.95, 0.98, 1), 0.8],
	"city": [Color(1, 0.96, 0.9), 0.7, Color(0.88, 0.94, 1), 0.8],
}

@onready var _environment: Environment = $Environment.environment
@onready var _sun: DirectionalLight3D = $Sun


func switch_to(place: String) -> void:
	var is_photo := place != FIELD
	$Ground.visible = not is_photo
	$Panorama.visible = is_photo
	$Panorama.material_override.set_shader_parameter(
		"photo", load("res://scenery/%s.jpg" % place) if is_photo else null
	)
	var light: Array = LIGHTS[place]
	_sun.light_color = light[0]
	_sun.light_energy = light[1]
	_environment.ambient_light_source = (
		Environment.AMBIENT_SOURCE_COLOR if is_photo else Environment.AMBIENT_SOURCE_SKY
	)
	_environment.ambient_light_color = light[2]
	_environment.ambient_light_energy = light[3]
