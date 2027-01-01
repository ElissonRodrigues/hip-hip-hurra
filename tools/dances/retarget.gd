# Passa as danças gravadas pela CMU (arquivos .bvh) para o esqueleto dos personagens e grava
# character/<gender>/animations/dance_*.res.
# BVH=<pasta com os .bvh> godot --headless --path . -s tools/dances/retarget.gd
extends SceneTree

const FRAMES_PER_SECOND := 30.0
const STAGE_SECONDS := 1.0  # o que ele anda em mais tempo que isso é descontado: fica na tela

# Osso da gravação que comanda cada osso do personagem.
const SOURCES := {
	"": "Hips",
	"Spine": "LowerBack",
	"Spine1": "Spine",
	"Spine2": "Spine1",
	"Neck": "Neck1",
	"Head": "Head",
	"L Clavicle": "LeftShoulder",
	"L UpperArm": "LeftArm",
	"L Forearm": "LeftForeArm",
	"L Hand": "LeftHand",
	"R Clavicle": "RightShoulder",
	"R UpperArm": "RightArm",
	"R Forearm": "RightForeArm",
	"R Hand": "RightHand",
	"L Thigh": "LeftUpLeg",
	"L Calf": "LeftLeg",
	"L Foot": "LeftFoot",
	"R Thigh": "RightUpLeg",
	"R Calf": "RightLeg",
	"R Foot": "RightFoot",
}
# Membros em que a pose de descanso dos dois esqueletos aponta para lados diferentes. O pé não
# entra: nos dois a sola está reta no chão, só a altura do tornozelo muda.
const LIMBS := {"UpperArm": "Forearm", "Forearm": "Hand", "Thigh": "Calf", "Calf": "Foot"}
const NEXT_IN_SOURCE := {"UpperArm": "ForeArm", "Forearm": "Hand", "Thigh": "Leg", "Calf": "Foot"}

# Arquivo da CMU, início e fim em segundos e para que lado ele dança (0 = de frente).
const DANCES := {
	"dance_chicken": ["18_15", 0.0, 12.8, 0.0],
	"dance_russian": ["90_31", 2.6, 7.3, 0.0],
	"dance_charleston": ["93_03", 0.5, 3.4, 0.0],
	"dance_moonwalk": ["90_32", 1.9, 6.0, 65.0],
	"dance_lambada": ["55_02", 0.5, 17.6, 0.0],
}

# Na gravação da russa o ator está apoiado em algo que não aparece: sem isso ele flutua sentado.
# Daqui vêm só tronco e braços; as pernas são calculadas, uma apoiada e a outra chutando.
const SQUAT_DANCE := "dance_russian"
const KICKS := 10  # em cada repetição; par, para emendar
const SQUAT_LEAN := 22.0  # graus para a frente, para o peso cair sobre o pé

# Aqui o pé desliza de propósito; nas outras, fica parado no chão enquanto apoia.
const SLIDING_DANCE := "dance_moonwalk"
const STILL_SPEED := 0.3  # m/s; na gravação, pé mais lento que isso e baixo está apoiado
const LOW := 0.05  # metros acima do ponto mais baixo por perto
const EASE_FRAMES := 4  # para o pé prender e soltar sem tranco

var _names: Array[String] = []
var _parents: Array[int] = []
var _offsets: Array[Vector3] = []
var _rows: Array[PackedFloat64Array] = []
var _row_seconds := 0.0


func _init() -> void:
	for dance: String in DANCES:
		var clip: Array = DANCES[dance]
		_read(OS.get_environment("BVH").path_join(clip[0] + ".bvh"))
		for gender in Catalog.GENDERS:
			var animation := _retarget(gender, clip[1], clip[2], deg_to_rad(clip[3]), dance)
			var file := "res://character/%s/animations/%s.res" % [gender, dance]
			var error := ResourceSaver.save(animation, file, ResourceSaver.FLAG_COMPRESS)
			print(file, ": ", error_string(error))
	quit()


func _read(path: String) -> void:
	_names.clear()
	_parents.clear()
	_offsets.clear()
	_rows.clear()
	var open: Array[int] = [-1]
	var in_motion := false
	for line in FileAccess.get_file_as_string(path).split("\n"):
		var words := line.strip_edges().replace("\t", " ").split(" ", false)
		if words.is_empty():
			continue
		if in_motion:
			if words[0] == "Frame":
				_row_seconds = words[2].to_float()
			elif words[0] != "Frames:":
				var row := PackedFloat64Array()
				for word in words:
					row.append(word.to_float())
				_rows.append(row)
			continue
		match words[0]:
			"ROOT", "JOINT":
				_names.append(words[1])
				_parents.append(open[-1])
				open.append(_names.size() - 1)
			"End":
				open.append(-2)  # ponta: não tem ângulos
			"}":
				open.pop_back()
			"OFFSET":
				if open[-1] >= 0:
					_offsets.append(
						Vector3(words[1].to_float(), words[2].to_float(), words[3].to_float())
					)
			"MOTION":
				in_motion = true
	_rows.pop_front()  # o primeiro quadro é a pose em T


## Giro de cada osso da gravação no mundo. Na pose de descanso todos são zero.
func _turns(row: PackedFloat64Array) -> Array[Basis]:
	var turns: Array[Basis] = []
	for i in _names.size():
		var at := 3 + i * 3
		var turn := (
			Basis(Vector3.BACK, deg_to_rad(row[at]))
			* Basis(Vector3.UP, deg_to_rad(row[at + 1]))
			* Basis(Vector3.RIGHT, deg_to_rad(row[at + 2]))
		)
		turns.append(turn if _parents[i] < 0 else turns[_parents[i]] * turn)
	return turns


func _retarget(gender: String, from: float, to: float, side: float, dance: String) -> Animation:
	var squat := dance == SQUAT_DANCE
	var body: Node = load("res://character/%s/body.fbx" % gender).instantiate()
	var skeleton: Skeleton3D = body.get_node("Skeleton3D")
	var idle_scene: Node = load("res://character/%s/animations/idle.fbx" % gender).instantiate()
	var player: AnimationPlayer = idle_scene.get_node("AnimationPlayer")
	var idle := player.get_animation(player.get_animation_list()[0])

	# Os dedos e o rosto ficam como na espera.
	for track in idle.get_track_count():
		var bone := skeleton.find_bone(idle.track_get_path(track).get_concatenated_subnames())
		if bone >= 0 and idle.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			skeleton.set_bone_pose_rotation(bone, idle.rotation_track_interpolate(track, 0))
		elif bone >= 0 and idle.track_get_type(track) == Animation.TYPE_POSITION_3D:
			skeleton.set_bone_pose_position(bone, idle.position_track_interpolate(track, 0))
	var driven := {}  # osso do personagem -> [osso da gravação, giro de descanso]
	for bone: String in SOURCES:
		var index := _bone(skeleton, bone)
		driven[index] = [
			_names.find(SOURCES[bone]),
			(
				_alignment(skeleton, bone)
				* skeleton.get_bone_global_rest(index).basis.orthonormalized()
			)
		]

	var animation := Animation.new()
	animation.length = to - from
	var tracks: Array[int] = []
	for i in skeleton.get_bone_count():
		var path := "Skeleton3D:" + skeleton.get_bone_name(i)
		tracks.append(animation.add_track(Animation.TYPE_ROTATION_3D))
		animation.track_set_path(tracks[i], path)
		if i > 0:
			var place := animation.add_track(Animation.TYPE_POSITION_3D)
			animation.track_set_path(place, path)
			animation.position_track_insert_key(place, 0, skeleton.get_bone_pose_position(i))
	var root_track := animation.add_track(Animation.TYPE_POSITION_3D)
	animation.track_set_path(root_track, "Skeleton3D:" + skeleton.get_bone_name(0))

	var first := int(from / _row_seconds)
	var last := mini(int(to / _row_seconds), _rows.size() - 1)
	var facing := Basis(Vector3.UP, side) * _facing(first, last)
	var hips_height := _bone_height(skeleton, "L Thigh") - _bone_height(skeleton, "L Foot")
	var source_height := _offset_length("LeftLeg") + _offset_length("LeftFoot")
	var size := hips_height / source_height
	var frames := int(animation.length * FRAMES_PER_SECOND) + 1
	var places: Array[Vector3] = []
	var world: Array[Transform3D] = []  # o Skeleton3D só atualiza as poses globais em cena
	world.resize(skeleton.get_bone_count())
	var poses: Array[Array] = []  # world de cada quadro
	for frame in frames:
		var t := frame / FRAMES_PER_SECOND
		var row := _rows[mini(first + roundi(t / _row_seconds), last)]
		var turns := _turns(row)
		var place := facing * Vector3(row[0], row[1], row[2]) * size
		var beat := KICKS * t / animation.length
		if squat:
			place = Vector3(0, hips_height * (0.56 + 0.1 * pow(cos(beat * PI), 4.0)), -0.06)
		var legs := {}
		for i in skeleton.get_bone_count():
			var parent := skeleton.get_bone_parent(i)
			var base := world[parent] if parent >= 0 else Transform3D(Basis(), place)
			var pose := skeleton.get_bone_pose_rotation(i)
			if i in driven:
				var turn: Basis = facing * turns[driven[i][0]] * driven[i][1]
				if squat:
					turn = Basis(Vector3.RIGHT, deg_to_rad(SQUAT_LEAN)) * turn
				var limb := skeleton.get_bone_name(i)
				if squat and limb.ends_with("Thigh"):
					var hip := (
						(base * Transform3D(Basis(), skeleton.get_bone_pose_position(i))).origin
					)
					legs.merge(_squat_leg(skeleton, limb.get_slice(" ", 1) + " ", hip, beat))
				turn = legs.get(i, turn)
				pose = (base.basis.inverse() * turn).get_rotation_quaternion()
			var step := skeleton.get_bone_pose_position(i) if parent >= 0 else Vector3.ZERO
			world[i] = base * Transform3D(Basis(pose), step)
			animation.rotation_track_insert_key(tracks[i], t, pose)
		places.append(place)
		poses.append(world.duplicate())
	var moves: Array[Vector3] = []  # do lugar da gravação para o do palco
	var floors: Array[float] = []
	for frame in frames:
		floors.append(
			minf(_height(skeleton, poses[frame], "L "), _height(skeleton, poses[frame], "R "))
		)
	for frame in frames:
		var move := -_average(places, frame)
		move.y = 0.0 if squat else -_smooth(floors, frame)
		moves.append(move)
		animation.position_track_insert_key(
			root_track, frame / FRAMES_PER_SECOND, places[frame] + move
		)
	if not squat:
		for leg: String in ["L ", "R "]:
			var goals := _plant(skeleton, poses, moves, floors, leg, dance != SLIDING_DANCE)
			for frame in frames:
				_bend_leg(skeleton, animation, tracks, poses[frame], leg, goals[frame], frame)
	animation.optimize()
	body.free()
	idle_scene.free()
	return animation


## Quanto o pé está acima de onde fica em descanso.
func _height(skeleton: Skeleton3D, pose: Array, side: String) -> float:
	var lowest := INF
	for bone: String in ["Toe0", "Foot"]:
		var index := _bone(skeleton, side + bone)
		lowest = minf(lowest, pose[index].origin.y - skeleton.get_bone_global_rest(index).origin.y)
	return lowest


func _smooth(values: Array[float], frame: int) -> float:
	var sum := 0.0
	for i in range(frame - 2, frame + 3):
		sum += values[clampi(i, 0, values.size() - 1)]
	return sum / 5.0


## Onde o tornozelo deve estar em cada quadro, no espaço da gravação: parado e encostado no chão
## enquanto o pé apoia, nunca abaixo dele.
func _plant(
	skeleton: Skeleton3D,
	poses: Array[Array],
	moves: Array[Vector3],
	floors: Array[float],
	side: String,
	hold: bool
) -> Array[Vector3]:
	var ankle := _bone(skeleton, side + "Foot")
	var toe := _bone(skeleton, side + "Toe0")  # é a ponta que fica parada: o calcanhar gira
	var count := poses.size()
	var stage: Array[Vector3] = []
	var is_down: Array[bool] = []
	for i in count:
		stage.append(poses[i][toe].origin + moves[i])
		var before: Vector3 = poses[maxi(i - 1, 0)][toe].origin
		var after: Vector3 = poses[mini(i + 1, count - 1)][toe].origin
		var speed := (
			Vector2(after.x - before.x, after.z - before.z).length() * FRAMES_PER_SECOND / 2
		)
		is_down.append(
			hold and speed < STILL_SPEED and _height(skeleton, poses[i], side) - floors[i] < LOW
		)
	var shifts: Array[Vector3] = []
	shifts.resize(count)
	var start := 0
	while start < count:
		var end := start
		while end < count and is_down[end] == is_down[start]:
			end += 1
		if is_down[start] and end - start >= EASE_FRAMES:
			var middle := Vector3.ZERO
			for i in range(start, end):
				middle += stage[i] / (end - start)
			for i in range(start, end):
				shifts[i] = middle - stage[i]
				shifts[i].y = -_height(skeleton, poses[i], side) - moves[i].y
		start = end
	var goals: Array[Vector3] = []
	for i in count:
		var shift := Vector3.ZERO
		for k in range(i - EASE_FRAMES, i + EASE_FRAMES + 1):
			shift += shifts[clampi(k, 0, count - 1)] / (2 * EASE_FRAMES + 1)
		var under := -(_height(skeleton, poses[i], side) + moves[i].y + shift.y)
		shift.y += maxf(under, 0.0)
		goals.append(poses[i][ankle].origin + shift)
	return goals


## Dobra a perna para o tornozelo chegar em `goal`, com o joelho para o lado em que já estava.
func _bend_leg(
	skeleton: Skeleton3D,
	animation: Animation,
	tracks: Array[int],
	pose: Array,
	side: String,
	goal: Vector3,
	frame: int
) -> void:
	var thigh := _bone(skeleton, side + "Thigh")
	var calf := _bone(skeleton, side + "Calf")
	var foot := _bone(skeleton, side + "Foot")
	var hip: Vector3 = pose[thigh].origin
	var knee: Vector3 = pose[calf].origin
	var ankle: Vector3 = pose[foot].origin
	var front := (knee - (hip + ankle) / 2).slide((ankle - hip).normalized())
	var end := (
		hip + (goal - hip).limit_length((hip.distance_to(knee) + knee.distance_to(ankle)) * 0.995)
	)
	var bent := Rider.joint(hip, end, hip.distance_to(knee), knee.distance_to(ankle), front)
	var upper := Basis(Quaternion((knee - hip).normalized(), (bent - hip).normalized()))
	var lower := Basis(Quaternion((ankle - knee).normalized(), (end - bent).normalized()))
	var parent: Basis = pose[skeleton.get_bone_parent(thigh)].basis
	var turns: Array[Basis] = [
		parent, upper * pose[thigh].basis, lower * pose[calf].basis, pose[foot].basis
	]
	for i in 3:
		animation.rotation_track_insert_key(
			tracks[[thigh, calf, foot][i]],
			frame / FRAMES_PER_SECOND,
			(turns[i].inverse() * turns[i + 1]).get_rotation_quaternion()
		)


## Giros de coxa, canela e pé (osso -> giro no mundo) para o quadril em `hip`.
func _squat_leg(skeleton: Skeleton3D, side: String, hip: Vector3, beat: float) -> Dictionary:
	var out := 1.0 if side == "L " else -1.0
	var rest := {}
	for bone: String in ["Thigh", "Calf", "Foot"]:
		rest[bone] = skeleton.get_bone_global_rest(_bone(skeleton, side + bone))
	var thigh: float = rest.Thigh.origin.distance_to(rest.Calf.origin)
	var calf: float = rest.Calf.origin.distance_to(rest.Foot.origin)
	var kicks := int(floor(beat)) % 2 == (0 if out > 0 else 1)
	var kick := pow(sin(fposmod(beat, 1.0) * PI), 1.5) if kicks else 0.0
	# Agachado, na ponta do pé; no chute, perna quase reta para a frente.
	var support := Vector3(out * 0.09, rest.Foot.origin.y + 0.05, 0.02)
	var kicked := hip + Vector3(out * 0.12, -0.12, 1.0).normalized() * (thigh + calf) * 0.97
	var ankle := support.lerp(kicked, kick)
	var reach := (ankle - hip).limit_length((thigh + calf) * 0.98)
	var along := reach.length()
	var way := reach / along
	var knee_side := Vector3(out * 0.55, 0.25, 1.0).lerp(Vector3(out * 0.1, 1.0, 0.2), kick)
	var bend := knee_side.slide(way).normalized()
	var ahead := (thigh * thigh - calf * calf + along * along) / (2.0 * along)
	var knee := way * ahead + bend * sqrt(maxf(thigh * thigh - ahead * ahead, 0.0))
	var upper := _limb_turn(rest.Thigh, rest.Calf.origin, knee, bend)
	var lower := _limb_turn(rest.Calf, rest.Foot.origin, reach - knee, bend)
	var flat := Basis(Vector3.UP, out * 0.45) * Basis(Vector3.RIGHT, 0.45)
	var pointed: Basis = (
		lower * rest.Calf.basis.orthonormalized().inverse() * Basis(Vector3.RIGHT, 0.2)
	)
	var foot := Basis(flat.get_rotation_quaternion().slerp(pointed.get_rotation_quaternion(), kick))
	return {
		_bone(skeleton, side + "Thigh"): upper,
		_bone(skeleton, side + "Calf"): lower,
		_bone(skeleton, side + "Foot"): foot * rest.Foot.basis.orthonormalized(),
	}


## Giro que leva o osso do descanso para `way`, com o joelho virado para `front`.
func _limb_turn(rest: Transform3D, next: Vector3, way: Vector3, front: Vector3) -> Basis:
	var before := Basis.looking_at(next - rest.origin, Vector3.BACK)
	return Basis.looking_at(way, front) * before.inverse() * rest.basis.orthonormalized()


## Leva a direção do membro do personagem em descanso para a da gravação em descanso.
func _alignment(skeleton: Skeleton3D, bone: String) -> Basis:
	var limb := bone.get_slice(" ", 1)
	if limb not in LIMBS:
		return Basis()
	var side := bone.left(2)
	var next := _names.find(("Left" if side == "L " else "Right") + NEXT_IN_SOURCE[limb])
	var ours := (
		skeleton.get_bone_global_rest(_bone(skeleton, side + LIMBS[limb])).origin
		- skeleton.get_bone_global_rest(_bone(skeleton, bone)).origin
	)
	return Basis(Quaternion(ours.normalized(), _offsets[next].normalized()))


## Gira a dança para que, na média, ele fique de frente para a câmera.
func _facing(first: int, last: int) -> Basis:
	var sum := Vector3.ZERO
	for i in range(first, last, 10):
		sum += _turns(_rows[i])[0].z
	return Basis(Vector3.UP, -atan2(sum.x, sum.z))


func _average(places: Array[Vector3], frame: int) -> Vector3:
	var reach := int(STAGE_SECONDS * FRAMES_PER_SECOND)
	var sum := Vector3.ZERO
	for i in range(frame - reach, frame + reach + 1):
		var inside := clampi(i, 0, places.size() - 1)
		# Fora da gravação, continua andando no mesmo rumo.
		sum += 2 * places[inside] - places[clampi(2 * inside - i, 0, places.size() - 1)]
	return sum / (2 * reach + 1)


func _offset_length(bone: String) -> float:
	return _offsets[_names.find(bone)].length()


func _bone(skeleton: Skeleton3D, bone: String) -> int:
	return skeleton.find_bone(("Bip01 " + bone).strip_edges())


func _bone_height(skeleton: Skeleton3D, bone: String) -> float:
	return skeleton.get_bone_global_rest(_bone(skeleton, bone)).origin.y
