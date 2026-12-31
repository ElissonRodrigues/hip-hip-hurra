class_name GameCamera
extends Camera3D
## Enquadramentos do jogo e o movimento entre eles.

const GAME := {position = Vector3(0, 1.5, 4.6), tilt = -2.0}
# Com o painel aberto, o personagem fica na metade de cima.
const BODY := {position = Vector3(0, 1.5, 6.2), tilt = -13.0}
const FACE := {position = Vector3(0, 1.32, 1.6), tilt = 0.0}
const FALLEN_TILT := -11.0

var _motion: Tween


func move_to(shot: Dictionary) -> void:
	_restart_motion().set_parallel()
	_motion.tween_property(self, "position", shot.position, 0.35)
	_motion.tween_property(self, "rotation_degrees:x", shot.tilt, 0.35)


## Desce para mostrar quem caiu e volta junto com ele.
func follow_fall() -> void:
	_restart_motion()
	_motion.tween_property(self, "position", GAME.position, 0.2)  # pode vir do painel de estilo
	_motion.tween_property(self, "rotation_degrees:x", FALLEN_TILT, 0.4)
	_motion.tween_property(self, "rotation_degrees:x", GAME.tilt, 1.0).set_delay(2.4)


func _restart_motion() -> Tween:
	if _motion:
		_motion.kill()
	_motion = create_tween().set_trans(Tween.TRANS_SINE)
	return _motion
