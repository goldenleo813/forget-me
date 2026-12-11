class_name BattleScene
extends Node
## Runs one fight in the fog, right where you met the memory: your memory steps out, the two face off,
## and every move is timed to the beat.

enum Result { WON, RAN, LOST }

var ui: BattleUI
var cam: FollowCamera
var player: Player
var book: MemoryBook

var _focus: Node3D
var _ally_model: MemoryCreature
var _foe_model: MemoryCreature
var _team: Array[Battle.Fighter] = []
var _ally: Battle.Fighter
var _foe: Battle.Fighter


func setup(battle_ui: BattleUI, camera: FollowCamera, p: Player, memories: MemoryBook) -> void:
	ui = battle_ui
	cam = camera
	player = p
	book = memories


func run(wild: MemoryCreature, level: int) -> Result:
	_foe_model = wild
	_foe = Battle.Fighter.new(wild.id, level)
	_team.clear()
	for id in book.team():
		_team.append(Battle.Fighter.new(id, book.levels.get(id, 5)))   # healed for every fight in the prototype
	_ally = _team[0]

	# Stage: your memory steps out between you and the wild one; the camera swings round to the side.
	var to := wild.global_position - player.global_position
	to.y = 0
	var dir := to.normalized() if to.length() > 0.01 else Vector3.FORWARD
	wild.wander = false
	_spawn_ally(wild.global_position - dir * 3.0)
	_face(_ally_model, dir)
	_face(wild, -dir)
	player.global_position = wild.global_position - dir * 4.6 + Vector3.UP * 0.1
	_focus = Node3D.new()
	add_child(_focus)
	_focus.global_position = (wild.global_position + _ally_model.global_position) / 2.0 + Vector3.DOWN * 0.5
	cam.target = _focus
	cam.yaw = atan2(-dir.x, -dir.z) + PI / 2.0 + 0.35
	cam.arm.spring_length = 6.0

	ui.show_fighters(_ally, _foe)
	await ui.say("The memory of %s stirs in the fog!" % _foe.name, 1.2)
	await ui.say("Go, %s!" % _ally.name, 0.9)

	var result := Result.LOST
	while true:
		var action := await ui.choose(_ally, _alive_others().size() > 0)
		if action == BattleUI.Action.RUN:
			await ui.say("You back away into the fog.", 0.9)
			result = Result.RAN
			break
		if action == BattleUI.Action.SWAP:
			_swap_to(_alive_others()[0])
			await ui.say("Go, %s!" % _ally.name, 0.8)
			await _foe_turn()
		else:
			var move: StringName = _ally.moves[action]
			if Battle.first(_ally, _foe) == _ally:
				await _ally_turn(move)
				if not _foe.fainted():
					await _foe_turn()
			else:
				await _foe_turn()
				if not _ally.fainted():
					await _ally_turn(move)
		if _foe.fainted():
			await ui.say("%s sinks down, worn out and still." % _foe.name, 1.2)
			result = Result.WON
			break
		if _ally.fainted():
			await ui.say("%s fades back into you." % _ally.name, 1.0)
			var others := _alive_others()
			if others.is_empty():
				await ui.say("Everything goes white...", 1.4)
				result = Result.LOST
				break
			_swap_to(others[0])
			await ui.say("Go, %s!" % _ally.name, 0.8)

	_teardown()
	return result


func _ally_turn(move: StringName) -> void:
	var m: Dictionary = Battle.MOVES[move]
	await ui.say("%s uses %s!" % [_ally.name, m.name], 0.5)
	var g := await ui.play_rhythm(m.beats, true, MemoryBook.TYPES[m.type])
	var dmg := Battle.damage(_ally, _foe, move, Rhythm.attack_mult(g), 1.0, randf_range(0.9, 1.0))
	await _hit(_ally_model, _foe_model, dmg)
	_foe.hurt(dmg)
	ui.update_hp(_ally, _foe)
	var fx := Battle.effect_text(move, _foe)
	if fx != "":
		await ui.say(fx, 0.8)


func _foe_turn() -> void:
	var move := Battle.ai_move(_foe, _ally)
	var m: Dictionary = Battle.MOVES[move]
	await ui.say("%s uses %s!" % [_foe.name, m.name], 0.5)
	var g := await ui.play_rhythm(m.beats, false, MemoryBook.TYPES[m.type])
	var dmg := Battle.damage(_foe, _ally, move, 1.0, Rhythm.defend_mult(g), randf_range(0.9, 1.0))
	await _hit(_foe_model, _ally_model, dmg)
	_ally.hurt(dmg)
	ui.update_hp(_ally, _foe)
	var fx := Battle.effect_text(move, _ally)
	if fx != "":
		await ui.say(fx, 0.8)


## The attacker lunges, the target recoils, and the damage floats up.
func _hit(attacker: MemoryCreature, target: MemoryCreature, dmg: int) -> void:
	var start := attacker.position
	var toward := (target.position - attacker.position) * 0.45
	var t := create_tween()
	t.tween_property(attacker, "position", start + toward, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(attacker, "position", start, 0.2)
	await get_tree().create_timer(0.12).timeout
	var shake := create_tween()
	var base := target.body.position.x
	for i in 4:
		shake.tween_property(target.body, "position:x", base + (0.15 if i % 2 == 0 else -0.15), 0.04)
	shake.tween_property(target.body, "position:x", base, 0.04)
	var label := Label3D.new()
	label.text = str(dmg)
	label.font_size = 96
	label.outline_size = 18
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = target.global_position + Vector3.UP * 1.4
	add_child(label)
	var rise := create_tween().set_parallel()
	rise.tween_property(label, "position:y", label.position.y + 0.8, 0.7)
	rise.tween_property(label, "modulate:a", 0.0, 0.7).set_delay(0.3)
	rise.chain().tween_callback(label.queue_free)
	await get_tree().create_timer(0.35).timeout


func _alive_others() -> Array[Battle.Fighter]:
	var out: Array[Battle.Fighter] = []
	for f in _team:
		if f != _ally and not f.fainted():
			out.append(f)
	return out


func _swap_to(f: Battle.Fighter) -> void:
	var at := _ally_model.global_position
	var facing := _ally_model.body.rotation.y
	_ally_model.queue_free()
	_ally = f
	_spawn_ally(at)
	_ally_model.body.rotation.y = facing
	ui.show_fighters(_ally, _foe)


func _spawn_ally(at: Vector3) -> void:
	_ally_model = MemoryCreature.new()
	_ally_model.setup(_ally.id, at)
	_ally_model.wander = false
	get_parent().add_child(_ally_model)


func _face(c: MemoryCreature, dir: Vector3) -> void:
	c.body.rotation.y = atan2(-dir.x, -dir.z)


func _teardown() -> void:
	ui.visible = false
	if is_instance_valid(_ally_model):
		_ally_model.queue_free()
	if is_instance_valid(_focus):
		_focus.queue_free()
	cam.target = player
	cam.arm.spring_length = 7.0
	_foe_model.wander = true
