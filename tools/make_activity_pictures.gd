extends SceneTree
## A picture of every ranger activity being played, for its start and levels pages
## (assets/ui/activities/<id>.png, ActivityData.picture): its own board, a few seconds in. Run it again after
## an activity's look changes. Needs a screen:
##   godot --path . --resolution 960x700 --script res://tools/make_activity_pictures.gd

const SIZE := Vector2i(400, 250)


func _initialize() -> void:
	await process_frame
	root.get_node("RangerProfile").created = true
	var world: Node = load("res://scenes/world/ocean_world.tscn").instantiate()
	root.add_child(world)
	for i in 4:
		await process_frame
	world.get_node("HUD").visible = false
	seed(7)
	for activity: Resource in root.get_node("Activities").all():
		var screen: Node = null
		for one in root.find_children("*", "CanvasLayer", true, false):
			if one.is_in_group("activity_" + activity.id):
				screen = one
		screen.activity = activity
		screen.level = 2
		screen.visible = true
		paused = true
		screen._begin()
		_play(screen, activity.id)
		for i in 50:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var board := Rect2i(root.get_final_transform() * (screen._board as Control).get_global_rect())
		var part := Vector2i(mini(board.size.x, int(board.size.y * 1.6)), mini(board.size.y, int(board.size.x / 1.6)))
		image = image.get_region(Rect2i(board.position + (board.size - part) / 2, part))
		image.convert(Image.FORMAT_RGB8)
		image.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
		image.save_png("res://assets/ui/activities/%s.png" % activity.id)
		print(activity.id, " ", board)
		screen.close_screen()
	quit()


## A little way into it, so there's something to see.
func _play(screen: Node, id: StringName) -> void:
	match id:
		&"sonar_sweep":
			screen.tap(Vector2i(3, 3))
			screen.set_marking(true)
			screen.tap(screen.hidden_cells()[0])
		&"otter_dive":
			for i in 40:
				screen.step(1.0 / 30.0, i % 26 < 18)
		&"echo_dive":
			for i in 75:
				screen.step(1.0 / 30.0, Vector2(sin(i / 20.0) * 0.4, 0.0))
