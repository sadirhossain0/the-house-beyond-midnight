extends "res://src/dev/playtest.gd"
## Beauty shots from inside the running game: Avery in the foreground, facing the lens, with the
## room and its cast behind. godot --path . res://src/dev/beauty.tscn -- --out=/tmp/beauty --preset=high
## The shot's camera, re-applied every frame: a framed line of dialogue ending elsewhere would
## otherwise release the cinematic camera back to the follow camera mid-shot.
var _hold := []

func _process(dt: float) -> void:
	super(dt)
	if _hold.size() == 3 and gs and gs.player:
		gs.player.rig.cinematic(_hold[0], _hold[1], _hold[2])
		gs.player.rig._blend = 1.0

func run() -> void:
	await idle()
	gs.hud.visible = false
	if "--arch=1" in OS.get_cmdline_user_args():
		await arch_shots()
		return
	for f in ["intro_done", "entered_house", "clue_clocks", "has_lantern", "pip_met", "porter_met", "host_met"]: Game.set_flag(f)
	gs.player.give_lantern()
	var cam := gs.player.rig
	# [name, room, avatar position, what stands behind them, camera distance, side angle, camera height, raise lantern]
	var poses := [
		["drive", "exterior", Vector3(1.0, -0.55, -15.2), Vector3(2.8, 0.2, -18.6), 2.7, 0.45, 0.55, false],
		["house", "exterior", Vector3(0.2, -0.55, -7.2), Vector3(0.0, 2.2, 0.0), 3.0, -0.3, 0.45, false],
		["hall", "hall", Vector3(0.0, 0.05, 8.0), Vector3(0.0, 3.5, 19.0), 2.8, 0.35, 0.55, false],
		["hall_lantern", "hall", Vector3(-2.6, 0.05, 9.4), Vector3(-6.0, 1.2, 12.5), 2.4, -0.5, 0.45, true],
		["corridor", "corridor", Vector3(-24.0, 0.05, 4.0), Vector3(-33.0, 0.9, 4.2), 2.6, 0.25, 0.5, true],
		["cloakroom", "cloakroom", Vector3(-28.0, 0.05, 8.2), Vector3(-29.6, 0.9, 10.6), 2.4, 0.6, 0.55, false],
		["ballroom_then", "ballroom", Vector3(19.0, 0.05, 6.0), Vector3(28.0, 1.6, 6.0), 3.0, 0.35, 0.7, false],
		["ballroom_host", "ballroom", Vector3(31.6, 0.05, 5.0), Vector3(33.6, 0.9, 6.0), 2.6, 1.0, 0.5, false],
		["balcony", "balcony", Vector3(24.0, 0.05, 20.6), Vector3(25.0, 0.9, 22.6), 2.4, 0.7, 0.5, false],
	]
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = a.substr(7)
	for p in poses:
		if only != "" and not (p[0] in only.split(",")): continue
		if p[1] == "ballroom": gs.world.set_room_state("ballroom", "then")
		var pos: Vector3 = p[2]; var behind: Vector3 = p[3]
		var away := (pos - behind); away.y = 0; away = away.normalized().rotated(Vector3.UP, p[5])
		var cpos: Vector3 = pos + away * p[4] + Vector3(0, 0.6 + p[6], 0)
		await go(pos, atan2(cpos.x - pos.x, cpos.z - pos.z))
		gs.world.set_current(p[1], true)
		if p[7]: Input.action_press("use_tool")
		else: Input.action_release("use_tool")
		var av: Character = gs.player.avatar
		av.expression = "happy" if not p[7] else "determined"
		var look: Vector3 = pos + Vector3(0, 0.75, 0) + (behind - pos).normalized() * 0.8
		await idle()   # let any scene the room triggers play out first
		_hold = [cpos, look, 50.0]
		for i in 36:
			av._idle_t = -100.0; av._idle_special = 0.0
			av.look_at_target = cpos
			await get_tree().process_frame
		await shot(p[0])


## Architecture close-ups (joinery, plasterwork, frames) with the avatar standing behind the lens so
## the lantern lights the wall: --arch=1
func arch_shots() -> void:
	var cam := gs.player.rig
	var lamp := OmniLight3D.new()   # a photographer's lamp so the joinery reads; not in the game
	lamp.light_color = Color(1.0, 0.82, 0.6); lamp.light_energy = 1.6; lamp.omni_range = 9.0; lamp.shadow_enabled = true
	lamp.visible = not ("--lamp=0" in OS.get_cmdline_user_args())   # --lamp=0: the game's own lighting only
	gs.world.add_child(lamp)
	# [name, room, state, camera, look at]
	var views := [
		["arch_hall_door", "hall", "", Vector3(-6.2, 1.55, 6.6), Vector3(-10.0, 1.5, 4.0)],
		["arch_hall_window", "hall", "", Vector3(-2.0, 1.7, 4.2), Vector3(-3.8, 2.6, 0.0)],
		["arch_hall_cornice", "hall", "", Vector3(4.0, 9.5, 12.0), Vector3(10.0, 12.6, 16.0)],
		["arch_corridor", "corridor", "", Vector3(-12.5, 1.45, 4.0), Vector3(-20.0, 1.3, 2.6)],
		["arch_ballroom", "ballroom", "then", Vector3(21.0, 2.0, 11.0), Vector3(25.0, 2.6, 17.9)],
		["arch_clock", "hall", "", Vector3(1.8, 4.4, 14.9), Vector3(0.0, 4.6, 19.0), 2.55],
		["arch_desk", "hall", "", Vector3(-5.4, 1.65, 11.0), Vector3(-6.6, 1.2, 13.6)],
		["arch_trunk", "guestroom", "", Vector3(-21.4, 1.35, -0.2), Vector3(-23.5, 0.6, -1.55)],
		["arch_cloak", "cloakroom", "", Vector3(-27.6, 1.35, 7.3), Vector3(-29.4, 0.9, 9.0)],
		["arch_piano", "ballroom", "then", Vector3(30.2, 2.3, -0.4), Vector3(32.2, 1.0, -3.1)],
		["arch_harp", "ballroom", "then", Vector3(36.9, 2.2, 11.0), Vector3(38.8, 1.8, 12.6)],
	]
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = a.substr(7)
	for v in views:
		if only != "" and not (v[0] in only.split(",")): continue
		if v[2] != "": gs.world.set_room_state(v[1], v[2])
		var cpos: Vector3 = v[3]; var look: Vector3 = v[4]
		var back := (cpos - look); back.y = 0; back = back.normalized()
		var stand := cpos + back * 0.9
		stand.y = v[5] if v.size() > 5 else 0.05
		await go(stand, atan2(-back.x, -back.z))
		gs.world.set_current(v[1], true)
		await idle()
		gs.player.avatar.visible = false
		lamp.global_position = cpos + Vector3(0, 0.3, 0)
		_hold = [cpos, look, 55.0]
		for i in 30: await get_tree().process_frame
		await shot(v[0])
