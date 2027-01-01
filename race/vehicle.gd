class_name Vehicle
extends Node3D
## Um veículo da corrida, de frente para +Z, e os pontos onde o corpo de quem dirige encosta.

# speed: m/s; turn: rapidez para os lados; lean: quanto deita na curva.
# size: largura e comprimento, para as batidas. room: quanto a câmera recua.
# cycle: metros por passada completa; hop: altura do pulo.
# hips, hands, feet: juntas do quadril, do pulso e do tornozelo esquerdos; o lado direito espelha.
const KINDS := {
	"formula":
	{
		name = "Fórmula 1",
		speed = 27.0,
		size = Vector2(1.8, 4.6),
		room = 1.35,
		turn = 7.0,
		lean = -0.04,
		bend = -0.35,
		hips = Vector3(0, 0.36, -0.3),
		hands = Vector3(0.14, 0.72, 0.16),
		feet = Vector3(0.09, 0.3, 0.42),
	},
	"bicycle":
	{
		name = "Bicicleta",
		speed = 15.0,
		size = Vector2(0.9, 2.1),
		turn = 7.0,
		lean = 0.35,
		bend = 0.5,
		hips = Vector3(0, 1.0, -0.24),
		hands = Vector3(0.25, 1.09, 0.27),
		feet = Vector3(0.13, 0.41, -0.05),
	},
	"scooter":
	{
		name = "Patinete",
		speed = 14.0,
		size = Vector2(0.8, 1.6),
		turn = 8.0,
		lean = 0.3,
		bend = 0.12,
		hips = Vector3(0, 0.93, -0.12),
		hands = Vector3(0.24, 1.12, 0.3),
		feet = Vector3(0.05, 0.27, 0.12),
	},
	"motorcycle":
	{
		name = "Moto",
		speed = 22.0,
		size = Vector2(1.0, 2.4),
		turn = 7.0,
		lean = 0.45,
		bend = 0.35,
		hips = Vector3(0, 0.88, -0.28),
		hands = Vector3(0.32, 1.04, 0.2),
		feet = Vector3(0.21, 0.42, -0.12),
	},
	"car":
	{
		name = "Carro",
		speed = 24.0,
		size = Vector2(1.6, 3.2),
		room = 1.2,
		turn = 6.0,
		lean = -0.06,
		bend = -0.12,
		hips = Vector3(0, 0.5, -0.35),
		hands = Vector3(0.17, 0.92, 0.12),
		feet = Vector3(0.13, 0.36, 0.36),
	},
	"horse":
	{
		name = "Cavalo",
		speed = 18.0,
		size = Vector2(1.1, 2.8),
		room = 1.3,
		turn = 6.0,
		lean = 0.2,
		bend = 0.2,
		cycle = 7.0,
		hop = 0.12,
		hips = Vector3(0, 1.5, -0.12),
		hands = Vector3(0.09, 1.66, 0.34),
		feet = Vector3(0.36, 0.86, 0.02),
	},
	"chicken":
	{
		name = "Galinha",
		speed = 16.0,
		size = Vector2(1.4, 1.8),
		room = 1.25,
		turn = 7.0,
		lean = 0.25,
		bend = 0.2,
		cycle = 5.0,
		hop = 0.1,
		hips = Vector3(0, 1.49, -0.16),
		hands = Vector3(0.13, 1.62, 0.3),
		feet = Vector3(0.44, 0.9, 0.16),
	},
	"frog":
	{
		name = "Sapo",
		speed = 16.0,
		size = Vector2(2.0, 2.2),
		room = 1.2,
		turn = 7.0,
		lean = 0.25,
		bend = 0.3,
		cycle = 14.0,
		hop = 0.75,
		hips = Vector3(0, 1.02, -0.12),
		hands = Vector3(0.23, 1.16, 0.32),
		feet = Vector3(0.54, 0.52, 0.12),
	},
	"cockroach":
	{
		name = "Barata",
		speed = 20.0,
		size = Vector2(2.3, 2.4),
		room = 1.15,
		turn = 9.0,
		lean = 0.12,
		bend = 0.25,
		cycle = 4.0,
		hop = 0.04,
		hips = Vector3(0, 0.76, -0.15),
		hands = Vector3(0.24, 1.02, 0.3),
		feet = Vector3(0.5, 0.42, 0.3),
	},
	"human":
	{
		name = "Humano",
		speed = 15.0,
		size = Vector2(1.3, 1.3),
		room = 1.3,
		turn = 7.0,
		lean = 0.2,
		bend = -0.8,  # recostado, de lado no colo
		aside = PI / 2,
		cycle = 4.6,  # igual ao do chinelo, que dá a pose de quem carrega
		hop = 0.07,
		hips = Vector3(0.06, 1.12, 0.36),
	},
	"football":
	{
		name = "Bola de futebol",
		speed = 17.0,
		size = Vector2(1.4, 1.4),
		room = 1.25,
		turn = 7.0,
		lean = 0.3,
		bend = 0.12,
		cycle = 5.0,
		hips = Vector3(0, 1.84, -0.02),
	},
	"flipflop":
	{
		name = "Chinelo",
		speed = 15.0,
		size = Vector2(0.8, 1.4),
		turn = 8.0,
		lean = 0.2,
		bend = 0.2,
		cycle = 4.6,
		hop = 0.07,
		hips = Vector3(0, 0.92, 0),
	},
	"stilts":
	{
		name = "Pernas de pau",
		speed = 13.0,
		size = Vector2(0.9, 1.4),
		room = 1.25,
		turn = 7.0,
		lean = 0.2,
		bend = 0.08,
		cycle = 5.0,
		hips = Vector3(0, 1.5, 0),
	},
	"pogo":
	{
		name = "Pula-pula",
		speed = 14.0,
		size = Vector2(0.8, 1.2),
		room = 1.15,
		turn = 7.0,
		lean = 0.25,
		bend = 0.12,
		cycle = 11.0,
		hop = 0.5,
		hips = Vector3(0, 1.17, -0.14),
		hands = Vector3(0.2, 1.36, 0.2),
		feet = Vector3(0.13, 0.48, -0.02),
	},
}
const RUBBER := Color(0.08, 0.08, 0.1)
const STEEL := Color(0.75, 0.78, 0.82)
const DARK := Color(0.16, 0.17, 0.22)
const CRANK := Vector3(0, 0.32, 0.0)
const CRANK_LENGTH := 0.16
const DOLL_LEG := 0.4  # coxa e canela do piloto de brinquedo
const SPRING := 0.12  # quanto a mola do pula-pula cede
const SOLE := 0.05  # altura da sola do chinelo
const BALL := 0.5  # raio da bola de futebol
const PEG := 0.72  # altura do apoio na perna de pau
const GRIP := 1.62  # e de onde a mão segura

var type: String
var kind: Dictionary
var _color: Color
var _wheels: Array[Node3D] = []
var _wheel_radius := 0.34
var _crank: Node3D
var _phase := 0.0  # ângulo da passada
var _energy := 0.0  # 0 parado, 1 andando
var _legs: Array[Node3D] = []  # do cavalo ou de pau
var _wings: Array[Node3D] = []
var _head: Node3D
var _spring: Node3D
var _runner: Vehicle  # quem corre levando o outro no colo
var _is_carrying := false
var _doll_legs: Array[Node3D] = []


func _init(kind_name: String, color: Color) -> void:
	type = kind_name
	kind = KINDS[type]
	_color = color
	call("_build_" + type)


## Gira rodas e pedais conforme a distância andada.
func roll(meters: float) -> void:
	for wheel in _wheels:
		wheel.rotate_x(meters / _wheel_radius)
	if _crank:
		_crank.rotate_x(meters / _wheel_radius * 0.4)
	if "cycle" in kind:
		_phase += TAU * meters / kind.cycle
		_energy = lerpf(_energy, 1.0 if meters > 0.02 else 0.0, 0.1)
		if kind == KINDS.horse:
			_gallop()
		elif kind == KINDS.chicken:
			_strut()
		elif kind == KINDS.frog:
			_leap()
		elif kind == KINDS.cockroach:
			_scurry()
		elif kind == KINDS.flipflop:
			_flap()
		elif kind == KINDS.stilts:
			for i in 2:
				_aim(_legs[i], _stilt_tip(1.0 - i * 2.0), _stilt_top(1.0 - i * 2.0))
		elif kind == KINDS.pogo:  # a ponta fica no chão até a mola esticar toda
			_spring.position.y = -minf(bounce(), SPRING)
	if _runner:
		_runner.roll(meters)
	_move_doll_legs()


## Altura do pulo agora.
func bounce() -> float:
	return kind.get("hop", 0.0) * absf(sin(_phase)) * _energy


## Quanto empina agora: o sapo sobe de nariz para cima.
func pitch() -> float:
	if kind == KINDS.frog:
		return -cos(_phase) * signf(sin(_phase)) * 0.3 * _energy
	return 0.0


func hand(side: float) -> Vector3:
	if kind == KINDS.stilts:
		return _along_stilt(side, GRIP)
	if kind == KINDS.football:  # braços abertos, para se equilibrar
		var sway := sin(_phase * 0.5) * 0.16 * _energy
		return Vector3(side * 0.66, 2.24 + side * sway, 0.12)
	if _runner:  # um braço no pescoço de quem carrega, o outro na barriga
		return Vector3(-0.02, 1.44, -0.13) if side > 0 else Vector3(0.05, 1.3, 0.5)
	if _is_carrying:  # um braço sob os joelhos, o outro nas costas de quem vai no colo
		return Vector3(0.36, 1.06, 0.5) if side > 0 else Vector3(-0.26, 1.16, 0.5)
	if kind == KINDS.flipflop:  # braço de corrida, ao contrário da perna do mesmo lado
		var swing := -sin(_stride(side)) * _energy
		return Vector3(side * 0.24, 1.14 + swing * 0.1, 0.24 + swing * 0.24)
	return kind.hands * Vector3(side, 1, 1)


## Para onde quem vai em cima está virado.
func facing() -> Basis:
	return Basis(Vector3.UP, kind.get("aside", 0.0))


## Para onde o cotovelo dobra: aberto no guidão, para trás ao correr.
func elbow(side: float) -> Vector3:
	return Vector3(side * 0.25, -0.5, -1) if kind == KINDS.flipflop else Vector3(side, -0.6, -0.3)


func foot(side: float) -> Vector3:
	if _crank:
		var pedal := _crank.basis * Vector3(0, -CRANK_LENGTH * side, 0) + CRANK
		return pedal + Vector3(side * 0.13, 0.1, -0.07)
	if kind == KINDS.stilts:
		return _along_stilt(side, PEG) + Vector3(side * -0.07, 0.1, -0.03)
	if kind == KINDS.football:
		# O alto da bola anda para a frente: quem está em cima dá passos para trás.
		var step := -sin(_stride(side)) * 0.2 * _energy
		var top := sqrt(BALL * BALL - step * step - 0.01) + BALL
		return Vector3(side * 0.1, top + 0.1 + _lift(side) * 0.2, step - 0.04)
	if kind == KINDS.flipflop:
		var forward := sin(_stride(side)) * 0.4 * _energy
		var sole := 0.0 if _is_carrying else SOLE
		return Vector3(side * 0.12, sole + 0.1 + _lift(side) * 0.3, forward)
	if kind == KINDS.scooter and side < 0:
		return Vector3(-0.05, 0.27, -0.2)
	if _runner:
		return Vector3(0.68, 0.82, 0.36 - side * 0.07)
	return kind.feet * Vector3(side, 1, 1)


## Quanto a ponta do pé aponta para baixo.
func foot_pitch(side: float) -> float:
	return _lift(side) * 0.9 if kind == KINDS.flipflop else 0.0


func _stride(side: float) -> float:
	return _phase + (0.0 if side > 0 else PI)


## 1 no alto da passada, 0 com o pé no chão.
func _lift(side: float) -> float:
	return maxf(cos(_stride(side)), 0.0) * _energy


## Põe um personagem de verdade para carregar o jogador; os adversários vão com bonecos.
func add_carrier(gender: String) -> void:
	if not _runner:
		return
	var carrier := Character.new()
	add_child(carrier)
	carrier.switch_to(gender)
	carrier.dress(Catalog.PLAIN_LOOK)
	carrier.transform = carrier.ride(_runner).place()


## Piloto de brinquedo, para os adversários.
func add_doll(suit: Color, skin: Color) -> void:
	if _runner:
		_runner.add_doll(suit.darkened(0.45), skin.lerp(Color(0.6, 0.4, 0.3), 0.5))
	var b := Blocks.new()
	var hips: Vector3 = kind.hips
	var up := facing() * Vector3(0, cos(kind.bend), sin(kind.bend))
	var neck := hips + up * 0.5
	b.tube(suit, hips + up * 0.05, hips + up * 0.38, 0.15)
	b.ball(skin, neck + Vector3(0, 0.16, 0.03), Vector3(0.13, 0.15, 0.14))
	b.ball(_color, neck + Vector3(0, 0.22, 0), Vector3(0.165, 0.15, 0.18))
	b.box(DARK, neck + Vector3(0, 0.17, 0.14), Vector3(0.2, 0.05, 0.08))
	for side: float in [1.0, -1.0]:
		var shoulder := hips + up * 0.44 + facing() * Vector3(side * 0.18, 0, 0)
		var bent := Rider.joint(shoulder, hand(side), 0.29, 0.29, elbow(side))
		b.tube(suit, shoulder, bent, 0.055).tube(suit, bent, hand(side), 0.045)
		b.ball(DARK, hand(side), Vector3.ONE * 0.06)
		for lower: bool in [false, true]:
			var leg := Blocks.new()
			leg.tube(DARK, Vector3.ZERO, Vector3(0, DOLL_LEG, 0), 0.055 if lower else 0.075)
			if lower:
				leg.ball(RUBBER, Vector3(0, DOLL_LEG, 0.06), Vector3(0.05, 0.05, 0.13))
			var node := leg.instance()
			add_child(node)
			_doll_legs.append(node)
	add_child(b.instance())
	_move_doll_legs()


func _move_doll_legs() -> void:
	for i in _doll_legs.size():
		var side := 1.0 if i < 2 else -1.0
		var hip: Vector3 = kind.hips + facing() * Vector3(side * 0.09, 0, 0)
		var ankle := foot(side)
		var pole := facing() * Vector3(side * 0.25, 0.5, 1)
		var knee := Rider.joint(hip, ankle, DOLL_LEG, DOLL_LEG, pole)
		if i % 2:
			_aim(_doll_legs[i], knee, ankle)
		else:
			_aim(_doll_legs[i], hip, knee)


## Põe o começo da peça em `from`, com o +Y dela apontando para `to`.
func _aim(part: Node3D, from: Vector3, to: Vector3) -> void:
	part.transform = Transform3D(Basis(Quaternion(Vector3.UP, (to - from).normalized())), from)


func _gallop() -> void:
	for i in 4:
		# Dianteiras quase juntas, traseiras meia passada depois.
		var angle := _phase + (i % 2) * 0.5 + (0.0 if i < 2 else PI * 0.9)
		_legs[i].rotation.x = sin(angle) * 0.65 * _energy
		_legs[i].get_child(0).rotation.x = maxf(-cos(angle), 0.0) * 1.2 * _energy


func _strut() -> void:
	for i in 2:
		var angle := _phase + PI * i
		_legs[i].rotation.x = sin(angle) * 0.75 * _energy
		_legs[i].get_child(0).rotation.x = maxf(-cos(angle), 0.0) * 1.3 * _energy
		_wings[i].rotation.z = (1.0 - i * 2.0) * (0.15 + absf(sin(_phase * 2.0)) * 0.9 * _energy)
	_head.position.z = sin(_phase * 2.0) * 0.07 * _energy


## Encolhido no chão; no ar, as pernas de trás esticam e as da frente recolhem.
func _leap() -> void:
	var stretch := absf(sin(_phase)) * _energy
	for i in 2:
		var side := 1.0 - i * 2.0
		var hip := Vector3(side * 0.38, 0.5, -0.38)
		var ankle := Vector3(side * 0.62, 0.07, -0.2).lerp(
			Vector3(side * 0.42, 0.12, -1.2), stretch
		)
		var knee := Rider.joint(hip, ankle, 0.5, 0.5, Vector3(side * 0.6, 0.7, 0.4))
		var parts := _legs.slice(i * 4, i * 4 + 4)
		_aim(parts[0], hip, knee)
		_aim(parts[1], knee, ankle)
		parts[2].position = ankle
		parts[2].rotation.x = stretch * 1.9
		parts[3].rotation.x = stretch * 1.0


## Três pernas de cada vez, como os insetos: a do meio de um lado com as pontas do outro.
func _scurry() -> void:
	for i in 6:
		var side := 1.0 if i < 3 else -1.0
		var angle := _phase + PI * (i % 2)
		_legs[i].rotation.y = -side * sin(angle) * 0.4 * _energy
		_legs[i].rotation.z = side * maxf(cos(angle), 0.0) * 0.3 * _energy


## O chinelo segue o pé, preso só pela ponta: no ar, o calcanhar dele cai.
func _flap() -> void:
	for i in 2:
		var side := 1.0 - i * 2.0
		var turn := Basis(Vector3.RIGHT, foot_pitch(side))
		var toe := foot(side) + turn * Vector3(side * 0.02, -SOLE - 0.1, 0.13)
		var drop := Basis(Vector3.RIGHT, -0.45 * _lift(side))
		_legs[i].transform = Transform3D(turn * drop * Basis.from_scale(Vector3.ONE * 0.24), toe)


func _stilt_tip(side: float) -> Vector3:
	var angle := _stride(side)
	var lift := maxf(cos(angle), 0.0) * 0.16
	return Vector3(side * 0.24, lift * _energy, sin(angle) * 0.42 * _energy)


func _stilt_top(side: float) -> Vector3:
	return Vector3(side * 0.34, 1.85, 0.2)


func _along_stilt(side: float, reach: float) -> Vector3:
	var tip := _stilt_tip(side)
	return tip + (_stilt_top(side) - tip).normalized() * reach


func _build_horse() -> void:
	var coat := Color(0.5, 0.27, 0.13)
	var mane := Color(0.13, 0.07, 0.05)
	var muzzle := Vector3(0, 1.64, 1.36)
	var b := Blocks.new()
	b.ball(coat, Vector3(0, 1.12, 0), Vector3(0.27, 0.29, 0.7))
	b.ball(coat, Vector3(0, 1.17, 0.46), Vector3(0.25, 0.32, 0.31))
	b.ball(coat, Vector3(0, 1.17, -0.46), Vector3(0.28, 0.31, 0.34))
	var nape := Vector3(0, 1.93, 0.98)
	var neck := Vector3(0, 1.28, 0.55)
	b.cone(coat, (neck + nape) / 2, (nape - neck).normalized(), 0.21, 0.11, 0.78)
	b.ball(coat, nape, Vector3(0.115, 0.13, 0.14))
	b.tube(coat, nape + Vector3(0, -0.03, 0.05), muzzle, 0.085)
	b.ball(mane.lightened(0.12), muzzle + Vector3(0, -0.01, 0.03), Vector3(0.085, 0.085, 0.08))
	b.ball(Color.WHITE, Vector3(0, 1.86, 1.17), Vector3(0.035, 0.09, 0.09))
	for i in 9:
		var place := (
			neck.lerp(nape, i / 8.0) + Vector3(0, 0.12, -0.13).lerp(Vector3(0, 0.13, 0), i / 8.0)
		)
		b.ball(mane, place, Vector3(0.045, 0.1, 0.09))
	for side: float in [1.0, -1.0]:
		var ear := nape + Vector3(side * 0.065, 0.15, -0.02)
		b.cone(coat, ear, Vector3(side * 0.2, 1, 0).normalized(), 0.04, 0.005, 0.14)
		b.ball(RUBBER, nape + Vector3(side * 0.1, 0.0, 0.09), Vector3(0.02, 0.028, 0.028))
		var hands := hand(side)
		b.tube(DARK, muzzle + Vector3(side * 0.08, 0.05, -0.05), hands, 0.011)
		var stirrup: Vector3 = kind.feet * Vector3(side, 1, 1)
		b.tube(DARK, Vector3(side * 0.26, 1.36, -0.08), stirrup + Vector3(0, 0.03, 0.03), 0.014)
		b.box(STEEL, stirrup + Vector3(0, -0.11, 0.06), Vector3(0.12, 0.02, 0.07))
	b.ball(_color, Vector3(0, 1.17, -0.12), Vector3(0.295, 0.28, 0.3))
	b.ball(DARK, Vector3(0, 1.42, -0.14), Vector3(0.17, 0.06, 0.27))
	b.ball(DARK, Vector3(0, 1.48, 0.1), Vector3(0.05, 0.09, 0.05))
	b.tube(mane, Vector3(0, 1.32, -0.74), Vector3(0, 1.18, -0.98), 0.06)
	b.tube(mane, Vector3(0, 1.18, -0.98), Vector3(0, 0.68, -1.06), 0.075)
	add_child(b.instance())
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var upper := Blocks.new()
		upper.tube(coat, Vector3.ZERO, Vector3(0, -0.45, 0), 0.085)
		var leg := upper.instance()
		leg.position = Vector3(side * 0.16, 1.0, 0.46 if i < 2 else -0.5)
		var lower := Blocks.new()
		lower.tube(coat, Vector3.ZERO, Vector3(0, -0.4, 0), 0.055)
		lower.tube(Color.WHITE, Vector3(0, -0.3, 0), Vector3(0, -0.42, 0), 0.057)
		lower.cone(RUBBER, Vector3(0, -0.5, 0.01), Vector3.UP, 0.085, 0.06, 0.1)
		var shin := lower.instance()
		shin.position.y = -0.45
		leg.add_child(shin)
		add_child(leg)
		_legs.append(leg)


func _build_chicken() -> void:
	var white := Color(0.97, 0.95, 0.9)
	var red := Color(0.88, 0.08, 0.08)
	var yellow := Color(1, 0.65, 0.08)
	var b := Blocks.new()
	b.ball(white, Vector3(0, 1.02, -0.05), Vector3(0.36, 0.38, 0.52))
	b.ball(white, Vector3(0, 1.12, 0.3), Vector3(0.27, 0.32, 0.27))
	b.cone(white, Vector3(0, 1.45, 0.42), Vector3(0, 0.95, 0.3).normalized(), 0.22, 0.12, 0.5)
	for i in 5:  # rabo em leque
		var way := Vector3((i - 2) * 0.16, 0.6, -0.42)
		var root := Vector3((i - 2) * 0.05, 1.15, -0.42)
		b.tube(white.darkened(0.06 * (i % 2)), root, root + way * 0.75, 0.075)
	b.ball(_color, Vector3(0, 1.2, -0.12), Vector3(0.3, 0.22, 0.27))
	b.ball(DARK, Vector3(0, 1.4, -0.15), Vector3(0.18, 0.06, 0.24))
	for side: float in [1.0, -1.0]:
		var stirrup: Vector3 = kind.feet * Vector3(side, 1, 1)
		b.tube(DARK, Vector3(side * 0.27, 1.32, -0.06), stirrup + Vector3(0, 0.03, 0.03), 0.014)
		b.box(STEEL, stirrup + Vector3(0, -0.11, 0.06), Vector3(0.12, 0.02, 0.07))
	add_child(b.instance())
	var h := Blocks.new()
	h.ball(white, Vector3(0, 1.8, 0.53), Vector3(0.15, 0.17, 0.17))
	h.cone(yellow, Vector3(0, 1.78, 0.76), Vector3.BACK, 0.075, 0.005, 0.2)
	for i in 3:
		h.ball(
			red, Vector3(0, 1.97 - absf(i - 1) * 0.03, 0.43 + i * 0.09), Vector3(0.03, 0.08, 0.06)
		)
	for side: float in [1.0, -1.0]:
		h.ball(red, Vector3(side * 0.03, 1.64, 0.68), Vector3(0.03, 0.07, 0.03))
		h.ball(Color.WHITE, Vector3(side * 0.115, 1.84, 0.61), Vector3(0.035, 0.05, 0.05))
		h.ball(RUBBER, Vector3(side * 0.137, 1.845, 0.63), Vector3(0.02, 0.028, 0.028))
	_head = h.instance()
	add_child(_head)
	for side: float in [1.0, -1.0]:
		var wing := Blocks.new()
		for i in 3:
			var feather := Vector3(side * 0.03, -0.12 - i * 0.05, -0.05 - i * 0.12)
			wing.ball(white.darkened(0.05 * i), feather, Vector3(0.05, 0.17, 0.22))
		var node := wing.instance()
		node.position = Vector3(side * 0.33, 1.22, -0.12)
		add_child(node)
		_wings.append(node)
		var upper := Blocks.new()
		upper.ball(white, Vector3(0, -0.08, 0), Vector3(0.13, 0.2, 0.15))
		upper.tube(yellow, Vector3.ZERO, Vector3(0, -0.36, 0), 0.04)
		var leg := upper.instance()
		leg.position = Vector3(side * 0.17, 0.75, -0.05)
		var lower := Blocks.new()
		lower.tube(yellow, Vector3.ZERO, Vector3(0, -0.35, 0), 0.036)
		for toe: Vector3 in [Vector3(-0.11, 0, 0.18), Vector3(0, 0, 0.22), Vector3(0.11, 0, 0.18)]:
			lower.tube(yellow, Vector3(0, -0.35, 0), toe + Vector3(0, -0.355, 0), 0.03)
		lower.tube(yellow, Vector3(0, -0.35, 0), Vector3(0, -0.355, -0.11), 0.028)
		var shin := lower.instance()
		shin.position.y = -0.36
		leg.add_child(shin)
		add_child(leg)
		_legs.append(leg)


func _build_frog() -> void:
	var green := Color(0.27, 0.66, 0.16)
	var dark := Color(0.13, 0.42, 0.09)
	var belly := Color(0.93, 0.93, 0.62)
	var b := Blocks.new()
	b.ball(green, Vector3(0, 0.56, -0.08), Vector3(0.46, 0.37, 0.6))
	b.ball(green, Vector3(0, 0.7, 0.42), Vector3(0.44, 0.28, 0.4))
	b.ball(belly, Vector3(0, 0.47, 0.2), Vector3(0.4, 0.32, 0.5))
	b.ball(belly, Vector3(0, 0.6, 0.45), Vector3(0.42, 0.25, 0.39))
	for spot: Vector3 in [
		Vector3(0.22, 0.8, -0.42), Vector3(-0.26, 0.76, -0.4), Vector3(0, 0.78, -0.52)
	]:
		b.ball(dark, spot, Vector3(0.1, 0.06, 0.09))
	var last := Vector3.ZERO
	for i in 13:  # boca de orelha a orelha
		var a := lerpf(-1.25, 1.25, i / 12.0)
		var next := Vector3(sin(a) * 0.44, 0.66 + absf(a) * 0.05, 0.42 + cos(a) * 0.4)
		if i > 0:
			b.tube(Color(0.35, 0.08, 0.08), last, next, 0.014)
		last = next
	b.ball(_color, Vector3(0, 0.66, -0.12), Vector3(0.4, 0.29, 0.28))
	b.ball(DARK, Vector3(0, 0.93, -0.14), Vector3(0.19, 0.06, 0.24))
	for side: float in [1.0, -1.0]:
		var eye := Vector3(side * 0.24, 0.98, 0.5)
		b.ball(green, eye, Vector3(0.15, 0.15, 0.15))
		b.ball(
			Color(1, 0.95, 0.7), eye + Vector3(side * 0.02, 0.02, 0.05), Vector3(0.12, 0.12, 0.12)
		)
		b.ball(RUBBER, eye + Vector3(side * 0.03, 0.025, 0.14), Vector3(0.075, 0.045, 0.04))
		b.ball(dark, Vector3(side * 0.06, 0.82, 0.78), Vector3(0.018, 0.014, 0.018))
		var stirrup: Vector3 = kind.feet * Vector3(side, 1, 1)
		b.tube(DARK, Vector3(side * 0.34, 0.86, -0.06), stirrup + Vector3(0, 0.03, 0.03), 0.014)
		b.box(STEEL, stirrup + Vector3(0, -0.11, 0.06), Vector3(0.12, 0.02, 0.07))
	add_child(b.instance())
	for side: float in [1.0, -1.0]:
		var thigh := Blocks.new().tube(green, Vector3.ZERO, Vector3(0, 0.5, 0), 0.13)
		var shin := Blocks.new().tube(green, Vector3.ZERO, Vector3(0, 0.5, 0), 0.075)
		var foot_blocks := Blocks.new()
		var arm := Blocks.new()
		arm.tube(green, Vector3.ZERO, Vector3(side * 0.08, -0.4, 0.06), 0.075)
		for toe: float in [-0.5, 0.0, 0.5]:
			var way := Vector3(sin(toe), 0, cos(toe))
			foot_blocks.tube(green, Vector3.ZERO, way * 0.34, 0.04)
			foot_blocks.ball(dark, way * 0.34, Vector3(0.06, 0.035, 0.06))
			var palm := Vector3(side * 0.08, -0.42, 0.06)
			arm.tube(green, palm, palm + way * 0.18, 0.032)
			arm.ball(dark, palm + way * 0.18, Vector3(0.045, 0.03, 0.045))
		for part: Blocks in [thigh, shin, foot_blocks, arm]:
			var node := part.instance()
			add_child(node)
			_legs.append(node)
		_legs[-1].position = Vector3(side * 0.34, 0.47, 0.36)
	_leap()


func _build_cockroach() -> void:
	var shell := Color(0.42, 0.16, 0.05)
	var dark := Color(0.2, 0.07, 0.03)
	var amber := Color(0.72, 0.38, 0.12)
	var b := Blocks.new()
	b.ball(dark, Vector3(0, 0.36, -0.1), Vector3(0.38, 0.16, 0.88))
	for ring in 5:  # anéis da barriga, que aparecem dos lados
		b.ball(
			amber,
			Vector3(0, 0.34, -0.75 + ring * 0.24),
			Vector3(0.405 - absf(ring - 2) * 0.03, 0.1, 0.09)
		)
	b.ball(amber, Vector3(0, 0.46, 0.58), Vector3(0.38, 0.17, 0.27))
	b.ball(dark, Vector3(0, 0.52, 0.58), Vector3(0.22, 0.135, 0.17))
	b.ball(shell, Vector3(0, 0.38, 0.86), Vector3(0.18, 0.15, 0.15))
	# Asas fechadas: um casco achatado, com a emenda no meio e um veio de cada lado.
	var middle := Vector3(0, 0.42, -0.28)
	var half := Vector3(0.41, 0.17, 0.92)
	b.ball(shell, middle, half)
	for vein: float in [-0.5, 0.0, 0.5]:
		var before := Vector3.ZERO
		for i in 15:
			var a := lerpf(0.5, 2.95, i / 14.0)
			var around := Vector3(sin(a) * sin(vein), sin(a) * cos(vein), cos(a))
			var point := middle + around * half
			if i > 0:
				b.tube(dark, before, point, 0.012 if vein == 0.0 else 0.007)
			before = point
	b.ball(_color, Vector3(0, 0.51, -0.12), Vector3(0.33, 0.13, 0.27))
	b.ball(DARK, Vector3(0, 0.64, -0.15), Vector3(0.18, 0.06, 0.24))
	for side: float in [1.0, -1.0]:
		b.ball(Color.WHITE, Vector3(side * 0.13, 0.45, 0.94), Vector3(0.06, 0.07, 0.05))
		b.ball(RUBBER, Vector3(side * 0.135, 0.46, 0.98), Vector3(0.03, 0.04, 0.03))
		b.tube(amber, Vector3(side * 0.12, 0.38, -0.9), Vector3(side * 0.24, 0.42, -1.15), 0.02)
		# As antenas são as rédeas.
		var root := Vector3(side * 0.07, 0.5, 0.94)
		var last := root
		for i in range(1, 13):
			var next := root.bezier_interpolate(
				Vector3(side * 0.15, 1.1, 1.1),
				hand(side) + Vector3(0, 0.12, 0.3),
				hand(side),
				i / 12.0
			)
			b.tube(dark, last, next, 0.016)
			last = next
		b.tube(dark, last, last + Vector3(side * 0.22, 0.02, -0.5), 0.011)
		var stirrup: Vector3 = kind.feet * Vector3(side, 1, 1)
		b.tube(DARK, Vector3(side * 0.27, 0.58, -0.05), stirrup + Vector3(0, -0.02, 0.02), 0.014)
		b.box(STEEL, stirrup + Vector3(0, -0.11, 0.06), Vector3(0.12, 0.02, 0.07))
	add_child(b.instance())
	for side: float in [1.0, -1.0]:
		for reach: float in [0.22, 0.0, -0.3]:
			var leg := Blocks.new()
			var knee := Vector3(side * 0.34, 0.14, reach)
			var ankle := Vector3(side * 0.6, -0.27, reach * 1.8)
			leg.tube(shell, Vector3.ZERO, knee, 0.05).tube(dark, knee, ankle, 0.028)
			leg.tube(dark, ankle, ankle + Vector3(side * 0.1, -0.03, reach * 0.3), 0.018)
			for i in range(1, 4):  # espinhos
				var thorn := knee.lerp(ankle, i / 4.0)
				leg.tube(dark, thorn, thorn + Vector3(side * 0.07, 0.03, 0), 0.008)
			var node := leg.instance()
			node.position = Vector3(side * 0.28, 0.33, reach * 1.6 + 0.12)
			add_child(node)
			_legs.append(node)


func _build_human() -> void:
	_runner = Vehicle.new("flipflop", _color)
	_runner._is_carrying = true
	for sandal in _runner._legs:  # corre igual, mas com o próprio sapato
		sandal.hide()
	add_child(_runner)


## Bola clássica: doze gomos pretos nas pontas de um icosaedro, com as costuras entre eles.
func _build_football() -> void:
	_wheel_radius = BALL
	var golden := (1.0 + sqrt(5.0)) / 2.0
	var corners: Array[Vector3] = []
	for a: float in [1.0, -1.0]:
		for b: float in [golden, -golden]:
			for corner: Vector3 in [Vector3(0, a, b), Vector3(a, b, 0), Vector3(b, 0, a)]:
				corners.append(corner.normalized() * BALL)
	var blocks := Blocks.new()
	var leather := SphereMesh.new()
	leather.radius = BALL
	leather.height = BALL * 2
	leather.radial_segments = 40
	leather.rings = 20
	blocks.add(leather, Color(0.96, 0.96, 0.94), Vector3.ZERO)
	var patch := CylinderMesh.new()
	patch.radial_segments = 5
	patch.rings = 0
	patch.bottom_radius = 0.185
	patch.top_radius = 0.11
	patch.height = 0.045
	for corner in corners:
		var up := corner.normalized()
		var toward := Vector3.ZERO
		for other in corners:
			if other == corner or other.distance_to(corner) > BALL * 1.1:
				continue
			toward = (other - corner).slide(up).normalized()
			if corner < other:  # cada costura uma vez só
				var from := corner.lerp(other, 0.33).normalized() * BALL
				var to := corner.lerp(other, 0.67).normalized() * BALL
				var middle := (from + to).normalized() * BALL
				blocks.tube(DARK, from, middle, 0.008).tube(DARK, middle, to, 0.008)
		blocks.add(patch, RUBBER, up * (BALL - 0.015), Basis(up.cross(toward), up, toward))
	var ball := blocks.instance()
	ball.position.y = BALL
	add_child(ball)
	_wheels.append(ball)


## Um chinelo por pé, bem maior que o pé. A origem fica embaixo do dedo.
func _build_flipflop() -> void:
	# Meia largura da sola, do calcanhar à ponta; o desenho é 4 vezes maior que a peça.
	const OUTLINE: Array[float] = [0.36, 0.37, 0.36, 0.36, 0.39, 0.44, 0.49, 0.5, 0.48]
	for side: float in [1.0, -1.0]:
		var b := Blocks.new()
		for i in 33:
			var at := i / 4.0
			var low := mini(int(at), OUTLINE.size() - 2)
			var radius := lerpf(OUTLINE[low], OUTLINE[low + 1], at - low)
			var place := Vector3(0, 0, lerpf(-1.45, 0.05, i / 32.0))
			var top := place + Vector3(0, 0.175, 0)
			b.cone(_color, place + Vector3(0, 0.07, 0), Vector3.UP, radius, radius, 0.14)
			b.cone(Color(0.97, 0.97, 0.94), top, Vector3.UP, radius, radius, 0.07)
		var knot := Vector3(0, 0.5, -0.1)
		b.tube(_color, Vector3(0, 0.2, 0), knot, 0.05)
		b.ball(_color, knot, Vector3(0.09, 0.07, 0.1))
		for edge: float in [1.0, -1.0]:
			var root := Vector3(edge * 0.35, 0.19, -0.85)
			var last := knot
			for i in range(1, 11):
				var next := knot.bezier_interpolate(
					knot + Vector3(edge * 0.15, 0.2, -0.2),
					Vector3(edge * 0.42, 0.75, -0.6),
					root,
					i / 10.0
				)
				b.tube(_color, last, next, 0.055)
				last = next
			b.ball(_color, root, Vector3(0.09, 0.04, 0.11))
		var node := b.instance()
		add_child(node)
		_legs.append(node)
	_flap()


func _build_stilts() -> void:
	for side: float in [1.0, -1.0]:
		var b := Blocks.new()
		b.tube(Color(0.72, 0.5, 0.26), Vector3(0, 0.03, 0), Vector3(0, 1.95, 0), 0.03)
		b.tube(RUBBER, Vector3(0, 0.035, 0), Vector3(0, 0.08, 0), 0.036)
		for y: float in [0.3, 0.45, 1.3]:
			b.cone(_color, Vector3(0, y, 0), Vector3.UP, 0.034, 0.034, 0.08)
		b.box(_color, Vector3(-side * 0.08, PEG, 0.02), Vector3(0.15, 0.05, 0.2))
		var stilt := b.instance()
		add_child(stilt)
		_legs.append(stilt)
		_aim(stilt, _stilt_tip(side), _stilt_top(side))


func _build_pogo() -> void:
	var b := Blocks.new()
	b.tube(_color, Vector3(0, 0.42, 0), Vector3(0, 1.3, 0.14), 0.04)
	b.tube(DARK, Vector3(-0.24, 0.36, 0), Vector3(0.24, 0.36, 0), 0.028)
	b.cone(_color, Vector3(0, 0.38, 0), Vector3.UP, 0.075, 0.075, 0.05)
	_handlebar(b, Vector3(0, 1.28, 0.14), 0.2)
	add_child(b.instance())
	var low := Blocks.new()
	low.tube(STEEL, Vector3(0, 0.06, 0), Vector3(0, 0.45, 0), 0.02)
	low.cone(RUBBER, Vector3(0, 0.035, 0), Vector3.UP, 0.06, 0.045, 0.07)
	for i in 6:
		var coil := TorusMesh.new()
		coil.inner_radius = 0.04
		coil.outer_radius = 0.062
		coil.rings = 16
		coil.ring_segments = 6
		low.add(coil, STEEL, Vector3(0, 0.1 + i * 0.045, 0), Basis(Vector3.RIGHT, 0.2))
	_spring = low.instance()
	add_child(_spring)


func _build_bicycle() -> void:
	var seat := Vector3(0, 0.82, -0.22)
	var head := Vector3(0, 0.86, 0.36)
	var rear := Vector3(0, 0.34, -0.52)
	var front := Vector3(0, 0.34, 0.56)
	var b := Blocks.new()
	b.tube(_color, CRANK, seat, 0.022).tube(_color, seat + Vector3(0, -0.06, 0.02), head, 0.024)
	b.tube(_color, CRANK, head + Vector3(0, -0.1, 0.03), 0.028)
	for x: float in [-0.045, 0.045]:
		var aside := Vector3(x, 0, 0)
		b.tube(_color, CRANK + aside, rear + aside, 0.013).tube(_color, seat, rear + aside, 0.012)
		b.tube(STEEL, head + aside, front + aside, 0.015)
	b.tube(STEEL, seat, seat + Vector3(0, 0.07, -0.02), 0.014)
	b.ball(DARK, Vector3(0, 0.91, -0.27), Vector3(0.09, 0.035, 0.13))
	b.ball(DARK, Vector3(0, 0.91, -0.15), Vector3(0.035, 0.03, 0.12))
	_handlebar(b, head, 0.25)
	b.box(Color(0.9, 0.1, 0.1), Vector3(0, 0.72, -0.3), Vector3(0.06, 0.05, 0.03))
	add_child(b.instance())
	_wheel(rear, 0.34, 0.022, 10)
	_wheel(front, 0.34, 0.022, 10)
	_crank = Node3D.new()
	_crank.position = CRANK
	var c := Blocks.new().ring(DARK, Vector3(0.05, 0, 0), 0.06, 0.085)
	for side: float in [1.0, -1.0]:
		var end := Vector3(side * 0.07, -CRANK_LENGTH * side, 0)
		c.tube(STEEL, Vector3(side * 0.07, 0, 0), end, 0.013)
		c.box(DARK, end + Vector3(side * 0.06, 0, 0), Vector3(0.09, 0.025, 0.07))
	_crank.add_child(c.instance())
	add_child(_crank)


func _build_scooter() -> void:
	_wheel_radius = 0.12
	var head := Vector3(0, 0.95, 0.36)
	var b := Blocks.new()
	b.box(_color, Vector3(0, 0.15, -0.08), Vector3(0.2, 0.045, 0.74))
	b.box(DARK, Vector3(0, 0.176, -0.08), Vector3(0.17, 0.01, 0.68))
	b.tube(_color, Vector3(0, 0.16, 0.28), Vector3(0, 0.3, 0.46), 0.03)
	b.tube(STEEL, Vector3(0, 0.14, 0.5), head, 0.024)
	b.ball(_color, Vector3(0, 0.25, -0.5), Vector3(0.05, 0.02, 0.13))
	_handlebar(b, head, 0.24)
	add_child(b.instance())
	_wheel(Vector3(0, 0.12, -0.5), 0.12, 0.03, 0)
	_wheel(Vector3(0, 0.12, 0.52), 0.12, 0.03, 0)


func _build_motorcycle() -> void:
	_wheel_radius = 0.33
	var head := Vector3(0, 0.92, 0.36)
	var rear := Vector3(0, 0.33, -0.66)
	var front := Vector3(0, 0.33, 0.74)
	var b := Blocks.new()
	b.ball(_color, Vector3(0, 0.8, 0.12), Vector3(0.15, 0.14, 0.28))
	b.ball(DARK, Vector3(0, 0.74, -0.32), Vector3(0.14, 0.07, 0.34))
	b.ball(_color, Vector3(0, 0.76, -0.68), Vector3(0.1, 0.07, 0.2))
	b.ball(STEEL, Vector3(0, 0.45, 0.06), Vector3(0.14, 0.17, 0.2))
	b.tube(DARK, Vector3(0, 0.45, -0.1), Vector3(0, 0.7, 0.3), 0.05)
	for side: float in [1.0, -1.0]:
		var aside := Vector3(side * 0.09, 0, 0)
		b.tube(STEEL, rear + aside, Vector3(side * 0.08, 0.42, -0.1), 0.03)
		b.tube(STEEL, rear + aside, Vector3(side * 0.08, 0.72, -0.45), 0.022)
		b.tube(STEEL, front + aside, head + aside * 0.8, 0.026)
		b.tube(DARK, Vector3(side * 0.1, 0.32, -0.08), Vector3(side * 0.26, 0.32, -0.08), 0.02)
	b.tube(STEEL, Vector3(-0.15, 0.36, 0.05), Vector3(-0.17, 0.38, -0.75), 0.045)
	b.ball(_color, Vector3(0, 0.66, 0.74), Vector3(0.09, 0.04, 0.22))
	b.ball(DARK, Vector3(0, 0.92, 0.45), Vector3(0.12, 0.12, 0.1))
	b.ball(Color(1, 0.97, 0.8), Vector3(0, 0.92, 0.5), Vector3(0.095, 0.095, 0.08))
	b.ball(Color(0.9, 0.1, 0.1), Vector3(0, 0.77, -0.87), Vector3(0.06, 0.035, 0.03))
	_handlebar(b, head, 0.32)
	add_child(b.instance())
	_wheel(rear, 0.33, 0.075, 5)
	_wheel(front, 0.33, 0.06, 5)


func _build_formula() -> void:
	_wheel_radius = 0.33
	var b := Blocks.new()
	b.box(DARK, Vector3(0, 0.14, 0), Vector3(1.1, 0.05, 2.6))
	b.cone(_color, Vector3(0, 0.36, 1.35), Vector3(0, -0.06, 1).normalized(), 0.27, 0.1, 1.5)
	b.ball(Color.WHITE, Vector3(0, 0.3, 2.1), Vector3(0.1, 0.08, 0.16))
	b.ball(_color, Vector3(0, 0.52, -1.1), Vector3(0.24, 0.36, 0.85))
	b.box(Color.WHITE, Vector3(0, 0.88, -1.15), Vector3(0.03, 0.22, 0.7))
	b.ball(DARK, Vector3(0, 0.92, -0.72), Vector3(0.12, 0.11, 0.1))
	for side: float in [1.0, -1.0]:
		b.tube(_color, Vector3(side * 0.3, 0.4, -0.75), Vector3(side * 0.26, 0.4, 0.7), 0.13)
		b.ball(_color, Vector3(side * 0.5, 0.33, -0.5), Vector3(0.2, 0.17, 0.62))
		b.ball(DARK, Vector3(side * 0.5, 0.35, 0.03), Vector3(0.14, 0.11, 0.1))
		b.tube(STEEL, Vector3(side * 0.26, 0.55, 0.42), Vector3(side * 0.42, 0.68, 0.4), 0.012)
		b.ball(_color, Vector3(side * 0.45, 0.69, 0.39), Vector3(0.08, 0.05, 0.04))
		for z: float in [-1.35, 1.4]:
			for shift: float in [-0.18, 0.18]:
				var inner := Vector3(side * 0.15, 0.34, z + shift)
				b.tube(DARK, inner, Vector3(side * 0.72, 0.33, z), 0.016)
		b.box(DARK, Vector3(side * 0.78, 0.2, 2.15), Vector3(0.03, 0.2, 0.42))
		b.box(_color, Vector3(side * 0.53, 0.75, -1.95), Vector3(0.03, 0.5, 0.45))
	b.box(_color, Vector3(0, 0.13, 2.18), Vector3(1.56, 0.03, 0.3))
	b.box(Color.WHITE, Vector3(0, 0.2, 2.05), Vector3(1.56, 0.03, 0.14))
	b.box(_color, Vector3(0, 0.93, -1.98), Vector3(1.06, 0.04, 0.3))
	b.box(DARK, Vector3(0, 0.8, -1.85), Vector3(1.06, 0.03, 0.2))
	b.tube(DARK, Vector3(0, 0.3, -1.8), Vector3(0, 0.8, -1.95), 0.03)
	b.box(Color(1, 0.05, 0.05), Vector3(0, 0.4, -2.0), Vector3(0.1, 0.14, 0.04))
	b.box(DARK, Vector3(0, 0.7, 0.22), Vector3(0.24, 0.12, 0.03))
	add_child(b.instance())
	for side: float in [1.0, -1.0]:
		_wheel(Vector3(side * 0.8, 0.33, -1.35), 0.33, 0.1, 5)
		_wheel(Vector3(side * 0.8, 0.33, 1.4), 0.33, 0.085, 5)


func _build_car() -> void:
	_wheel_radius = 0.29
	var cream := Color(0.98, 0.95, 0.86)
	var b := Blocks.new()
	b.box(DARK, Vector3(0, 0.24, -0.1), Vector3(1.0, 0.1, 2.0))
	b.ball(_color, Vector3(0, 0.42, 0.95), Vector3(0.6, 0.27, 0.66))
	b.ball(_color, Vector3(0, 0.44, -1.0), Vector3(0.6, 0.27, 0.5))
	b.ball(cream, Vector3(0, 0.46, 0.98), Vector3(0.16, 0.262, 0.64))
	for side: float in [1.0, -1.0]:
		var aside := Vector3(side * 0.53, 0.42, 0)
		b.tube(_color, aside + Vector3(0, 0, -0.95), aside + Vector3(0, 0, 0.8), 0.17)
		b.ball(cream, Vector3(side * 0.36, 0.52, 1.42), Vector3(0.11, 0.11, 0.08))
		b.ball(Color(0.9, 0.1, 0.1), Vector3(side * 0.38, 0.48, -1.42), Vector3(0.08, 0.06, 0.05))
		for z: float in [-0.88, 0.86]:
			b.ball(_color, Vector3(side * 0.66, 0.56, z), Vector3(0.13, 0.11, 0.36))
		b.tube(STEEL, Vector3(side * 0.42, 0.55, 0.5), Vector3(side * 0.36, 0.92, 0.38), 0.018)
	b.tube(STEEL, Vector3(-0.36, 0.92, 0.38), Vector3(0.36, 0.92, 0.38), 0.018)
	b.tube(STEEL, Vector3(-0.5, 0.3, 1.52), Vector3(0.5, 0.3, 1.52), 0.045)
	b.tube(STEEL, Vector3(-0.5, 0.3, -1.45), Vector3(0.5, 0.3, -1.45), 0.045)
	b.tube(cream, Vector3(-0.2, 0.36, -0.35), Vector3(0.2, 0.36, -0.35), 0.09)
	b.tube(cream, Vector3(-0.18, 0.55, -0.58), Vector3(0.18, 0.55, -0.58), 0.12)
	b.tube(cream, Vector3(-0.18, 0.78, -0.63), Vector3(0.18, 0.78, -0.63), 0.11)
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.15
	wheel.outer_radius = 0.19
	b.add(wheel, DARK, Vector3(0, 0.84, 0.16), Basis(Vector3.RIGHT, -1.05))
	b.tube(DARK, Vector3(0, 0.84, 0.16), Vector3(0, 0.6, 0.55), 0.025)
	add_child(b.instance())
	for side: float in [1.0, -1.0]:
		for z: float in [-0.88, 0.86]:
			_wheel(Vector3(side * 0.67, 0.29, z), 0.29, 0.09, 5)


func _handlebar(b: Blocks, head: Vector3, reach: float) -> void:
	var middle := Vector3(0, kind.hands.y - 0.03, head.z - 0.02)
	b.tube(STEEL, head, middle, 0.02)
	for side: float in [1.0, -1.0]:
		var grip := Vector3(side * reach, middle.y, kind.hands.z + 0.07)
		b.tube(STEEL, middle, grip, 0.015)
		b.tube(
			DARK, grip + Vector3(-side * 0.06, 0, 0.01), grip + Vector3(side * 0.05, 0, 0), 0.023
		)


func _wheel(place: Vector3, radius: float, tire: float, spokes: int) -> void:
	var b := Blocks.new()
	b.ring(RUBBER, Vector3.ZERO, radius - tire * 2, radius)
	if spokes == 0:
		b.cone(STEEL, Vector3.ZERO, Vector3.RIGHT, radius - tire, radius - tire, tire)
	for i in spokes:
		var a := TAU * i / spokes
		var end := Vector3(0, cos(a), sin(a)) * (radius - tire * 1.6)
		b.tube(STEEL, Vector3.ZERO, end, 0.005 if spokes > 5 else 0.028)
	b.cone(STEEL, Vector3.ZERO, Vector3.RIGHT, 0.045, 0.045, maxf(tire * 1.6, 0.07))
	var node := b.instance()
	node.position = place
	add_child(node)
	_wheels.append(node)
