extends SceneTree
## Renders one still of every story scene for the Journal's film strip (assets/ui/story/stills/<scene>.png,
## FilmStrip), painted by the scenes' own StoryStage. Run it again after a scene's picture changes.
## Nobody the player makes themselves is in one (a still can't know their look). Needs a screen:
##   godot --path . --resolution 480x300 --script res://tools/make_scene_stills.gd

## Scene -> [picture (StoryPage.picture), how many seconds into it]; the chapters: their own page.
const STILLS := {
	"opening": [&"storm_film", 8.4],
	"arrival": [&"rowing_in", 10.4],
	"bram_net": [&"net_dark", 5.0],
	"ocean_day": [&"party_boat", 4.0],  # (a boat at night: a dark frame must not give the day away)
	"next_line": [&"next_line", 1.0],  # (the line's still empty)
	"chapter_deep_sea": [&"chapter:deep_sea", 9.5],
	"chapter_tropical_reef": [&"chapter:tropical_reef", 9.0],
	# (closing pages: from the other end than their opening)
	"healed_kelp_forest": [&"healed:kelp_forest", 1.0],
	"healed_mangrove_coast": [&"healed:mangrove_coast", 9.5],
	"healed_tropical_reef": [&"healed:tropical_reef", 1.0],
	"healed_deep_sea": [&"healed:deep_sea", 1.0],
	"healed_arctic_ocean": [&"healed:arctic_ocean", 9.5],
}
const SIZE := Vector2i(240, 150)


func _initialize() -> void:
	await process_frame
	var people := root.get_node("People")
	for person: Resource in people.all():
		people._met[person.id] = true
	var stage: SubViewport = load("res://scripts/ui/story_stage.gd").new()
	root.add_child(stage)
	DirAccess.make_dir_recursive_absolute("res://assets/ui/story/stills")
	for file in DirAccess.get_files_at("res://data/story"):
		if not file.ends_with(".tres"):
			continue
		var id := file.get_basename()
		var page: Resource = load("res://data/story/" + file).pages[0]
		var which: Array = STILLS.get(id, [page.picture, 4.0])
		stage.show_picture(which[0], page.look)
		stage.set_process(false)
		while stage._time < which[1]:
			stage._time += 0.05
			for move: Callable in stage._moves:
				move.call(stage._time, 0.05)
		for ranger in stage.find_children("Ranger", "", true, false):
			ranger.visible = false
		for i in 4:
			await RenderingServer.frame_post_draw
		var image := stage.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		image.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_BILINEAR)
		image.save_png("res://assets/ui/story/stills/%s.png" % id)
		print(id)
	quit()
