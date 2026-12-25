extends SceneTree
## Renders the story scenes' backdrops (assets/ui/story/beach.png, arrival.png and arrival_wide.png, StoryStage) from
## the game's own Starting Island: the beach below Tom's lighthouse, with nobody and nothing on
## it (the scenes put people, turtles and litter there themselves). Never the player's save.
## Needs a screen:
##   godot --path . --resolution 480x300 --script res://tools/make_story_pictures.gd

## Picture -> [where its middle is (world), its size]: at the ground art's own detail, two pixels to a
## world pixel. "arrival_wide" is the same beach with a little more above it and the open sea beside it (the
## film of the ranger rowing in looks along it).
const PICTURES := {
	"beach": [Vector2(-140, 325), Vector2i(480, 300)],
	"arrival": [Vector2(-20, 372), Vector2i(480, 300)],
	"arrival_wide": [Vector2(100, 412), Vector2i(960, 540)],
}


func _initialize() -> void:
	await process_frame
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.mode = Window.MODE_WINDOWED
	var world: Node = load("res://scenes/world/ocean_world.tscn").instantiate()
	root.add_child(world)
	for i in 12:
		await process_frame
	for layer in world.get_children():
		if layer is CanvasLayer:
			layer.visible = false
	for group in ["animals", "debris", "nests", "boat"]:
		for node in get_nodes_in_group(group):
			node.visible = false
	for person in get_nodes_in_group("people"):
		for part in person.get_children():
			# (everything but their place: them, their shadow, the "!", the lamp)
			if part is Node2D and not part is Sprite2D or part is Label or (part is Sprite2D and not part.top_level):
				part.visible = false
	for tint: CanvasModulate in world.find_children("*", "CanvasModulate", true, false):
		tint.process_mode = Node.PROCESS_MODE_DISABLED
		tint.color = Color.WHITE
	world.process_mode = Node.PROCESS_MODE_DISABLED
	for ground: Node in get_nodes_in_group("ground"):  # (healthy colours: the scenes tint them)
		ground.modulate = Color.WHITE
		for layer in ground.get_parent().find_children("*", "CanvasItem", true, false):
			if layer is TileMapLayer or layer.name == "TerrainEdges":
				layer.modulate = Color.WHITE
	var camera := Camera2D.new()
	camera.zoom = Vector2.ONE * 2.0
	root.add_child(camera)
	camera.make_current()
	for id: String in PICTURES:
		var size: Vector2i = PICTURES[id][1]
		root.size = size  # (each its own: in a bigger window the story's boat ended up on the sand)
		camera.position = PICTURES[id][0]
		for i in 4:
			await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if image.get_size() != size:
			printerr("%s: %s instead of %s, not saved" % [id, image.get_size(), size])
			continue
		image.convert(Image.FORMAT_RGB8)
		image.save_png("res://assets/ui/story/%s.png" % id)
		print(id, " ", image.get_size())
	quit()
