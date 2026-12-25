extends SceneTree
## A finger on a phone: a slide that starts anywhere on a page (a card, a tile, a button) scrolls it,
## the Journal's film strip slides sideways, and a tap is still a tap.
## Run: godot --headless --path . --script res://tests/test_finger_scroll.gd --quit-after 200000

var _ok := true


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(844, 390)  # (a phone on its side, drawn as big as on one)
	root.content_scale_factor = 1.5
	var world: Node = load("res://scenes/world/ocean_world.tscn").instantiate()
	root.add_child(world)
	await _frames(5)
	Input.emulate_touch_from_mouse = true  # (ScrollContainer only follows a finger with a touch screen)
	var journal: Node = world.get_node("JournalScreen")
	for tab in [&"island", &"animals"]:
		journal.tab = tab
		await _slides(journal, "the Journal's %s page" % tab)
	await _slides(world.find_child("BuildMenu", true, false), "the Make menu")
	await _strip(journal, world.find_child("StoryScreen", true, false))
	if _ok:
		print("PASS")
	quit(0 if _ok else 1)


func _slides(screen: Node, what: String) -> void:
	screen.open()
	await _frames(6)
	var page: ScrollContainer = screen._content.get_parent()
	var area := page.get_global_rect()
	_expect(page.get_v_scroll_bar().max_value > area.size.y + 60.0, "%s is longer than the screen" % what)
	for across: float in [0.12, 0.4, 0.85]:
		for down: float in [0.45, 0.85]:
			page.scroll_vertical = 0
			await _frames(3)
			var at := area.position + area.size * Vector2(across, down)
			await _finger(at, at + Vector2(2, -70))
			_expect(screen.visible and page.scroll_vertical > 30, "%s slides from %s (%d)" % [what, at, page.scroll_vertical])
			await _frames(12)
	screen.close()


## Sideways slides the strip, up and down scrolls the page, a tap plays the scene.
func _strip(journal: Node, story: Node) -> void:
	journal.tab = &"island"
	journal.open()
	await _frames(6)
	var strip: ScrollContainer = journal.find_child("FilmStrip", true, false)
	var page: ScrollContainer = journal._content.get_parent()
	strip.scroll_horizontal = 0
	page.scroll_vertical = 0
	await _frames(3)
	var on_film := strip.get_global_rect().position + Vector2(120, 90)
	await _finger(on_film, on_film + Vector2(-90, 4))
	_expect(strip.scroll_horizontal > 40 and page.scroll_vertical < 10 and not story.is_open(), "sideways slides the film, and plays nothing (%d, page %d)" % [strip.scroll_horizontal, page.scroll_vertical])
	await _frames(60)
	await _finger(on_film, on_film + Vector2(3, -80))
	_expect(page.scroll_vertical > 30 and not story.is_open(), "up and down on the film scrolls the page (%d)" % page.scroll_vertical)
	await _frames(60)
	page.scroll_vertical = 0
	strip.scroll_horizontal = 0
	await _frames(3)
	await _finger(on_film, on_film + Vector2(3, 2))
	_expect(story.is_open() and story.scene.id == &"opening" and not journal.visible, "a tap plays the scene, even with a trembling finger")


func _finger(from: Vector2, to: Vector2) -> void:
	var on_screen := root.get_final_transform()
	for step in 8:
		var event: InputEventMouse
		if step == 0 or step == 7:
			event = InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = step == 0
		else:
			event = InputEventMouseMotion.new()
			event.relative = on_screen.basis_xform(to - from) / 6.0
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if step < 7 else 0
		event.position = on_screen * from.lerp(to, clampf(step / 6.0, 0.0, 1.0))
		event.global_position = event.position
		root.push_input(event)
		await process_frame


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_ok = false
		push_error("FAIL: " + message)
		print("FAIL: " + message)
