extends Node
## Screenshots of the 2D screens: title, loading, and menu pages.
func _ready() -> void:
	var out := "/tmp/ui"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	if Save.read_slot(2) == null: Save.start(2, "Avery")
	var layer := CanvasLayer.new(); add_child(layer)
	var t := TitleScreen.new(); t.main = self; layer.add_child(t)
	await _frames(90); _shot(out, "title")
	t.queue_free()
	var l := LoadingScreen.new(); layer.add_child(l)
	l.begin(); l.set_progress(0.55, "world", "Hanging the chandeliers")
	await _frames(60); _shot(out, "loading")
	l.queue_free()
	var m := GameMenu.new(); m.title_mode = true; layer.add_child(m)
	for p in ["settings_Graphics", "settings_Audio", "settings_Assistance", "saves", "extras", "help"]:
		m.open(p); await _frames(20); _shot(out, p)
	m.queue_free()
	# the in-game HUD over a screenshot of the hall: dialogue, toasts, objective
	var bg := TextureRect.new(); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://docs/media/hall.jpg"))
	if img: bg.texture = ImageTexture.create_from_image(img)
	layer.add_child(bg)
	var hud := HUD.new(); layer.add_child(hud)
	await _frames(5)
	Events.objective_changed.emit("ch1_porter")
	hud.toast("Observation added to the Field Journal: the Night Porter keeps returning to hook 7.", "clue")
	hud.toast("The Field Guide has a thought, if you want it. Press H for a hint.", "hint")
	hud.toast("Achievement: Coat Check\nSettle the Night Porter.", "achievement")
	hud.show_line("The Night Porter", "Oh. Oh, that's... that's every hook. Every single one. Sixty years I've been waiting to say it.", Color(0.65, 0.9, 1.0))
	hud.finish_line()
	await _frames(40); _shot(out, "hud")
	get_tree().quit()
func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame
func _shot(out: String, name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
func show_title() -> void: pass
func start_game(_s: int, _n := "") -> void: pass
