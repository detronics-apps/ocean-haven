extends SceneTree
## The storybook: people answer the reply the ranger picked, sound like themselves, and the story
## scenes (data/story/, StoryScreen) play, turn, skip and finish. Chapters are numbered in the order
## the ranger finds the islands (saved), Tom's secret about the lantern reaches Maya, and Bram's
## scene follows the tag. An island's chapter closes once it's healthy and its discovery is fitted; the
## Starting Island's on the empty line of Maya's notebook. Also: the lighthouse lamp's hours and the length of the credits.
## Run: godot --headless --path . --script res://tests/test_story.gd --quit-after 200000

var _failed := false


func _initialize() -> void:
	await process_frame
	_scripts()
	root.get_node("RangerProfile").created = true
	root.get_node("RangerProfile").set_ranger_name("Sam")
	var world: Node = load("res://scenes/world/ocean_world.tscn").instantiate()
	root.add_child(world)
	for i in 3:
		await process_frame
	var people: Node = root.get_node("People")
	var journal: Node = root.get_node("Journal")
	var story: Node = world.get_node("StoryScreen")
	for person: Resource in people.all():  # (everyone comes to the party)
		people._met[person.id] = true
	await _scenes(story)
	people.restore({})
	await _answers(people)
	await _secrets(world, people, story)
	_chapters(journal)
	await _found(world, story)
	await _closings(world, people, story)
	_lamp(world)
	var words := 0
	for part: Variant in _texts(load("res://data/ending/final_word.tres")):
		words += (part as String).split(" ", false).size()
	_expect(words > 150 and words < 420, "the credits' final word is short (%d words)" % words)
	print("FAILED" if _failed else "PASS: the storybook")
	quit(1 if _failed else 0)


## Every line the people say.
func _scripts() -> void:
	var said := {}  # line -> who
	for file in DirAccess.get_files_at("res://data/people"):
		var person: Resource = load("res://data/people/" + file.trim_suffix(".remap"))
		var topics: Array = person.topics.duplicate()
		topics.append_array(person.observations)
		if person.want:
			topics.append(person.want)
		for topic: Resource in topics:
			for list: Array in [Array(topic.lines), Array(topic.instead), Array(topic.stuck)]:
				for i in list.size():
					var line: String = list[i]
					var where := "%s/%s: %s" % [person.id, topic.id, line]
					if line.begins_with("> "):
						_expect(line.count("|") == 1, "two replies to pick from: " + where)
						_expect(i + 1 < list.size() and (list[i + 1] as String).begins_with("< "), "they answer it: " + where)
					elif line.begins_with("< "):
						_expect(line.count("|") == 1, "an answer to each reply: " + where)
						_expect(i > 0 and (list[i - 1] as String).begins_with("> "), "an answer follows a reply: " + where)
					else:
						_expect(not "|" in line, "no stray |: " + where)
					_expect(line.split(" ", false).size() <= 75, "short enough to read: " + where)
					_expect(not "menu" in line.to_lower(), "nobody talks about menus: " + where)
					if line.length() > 30:
						_expect(said.get(line, person.id) == person.id, "nobody says someone else's line: " + where)
						said[line] = person.id
			if topic.scene != &"":
				_expect(ResourceLoader.exists("res://data/story/%s.tres" % topic.scene), "its scene exists: %s" % topic.scene)
		_expect(_topic(person, &"changed") != null and _topic(person, &"changed").once, "%s has noticed a change in the ranger" % person.id)
	_expect(said.size() > 200, "the people have plenty to say (%d lines)" % said.size())


func _scenes(story: Node) -> void:
	_expect(not story.is_open() and not paused, "no story plays by itself for a ranger who's already here")
	for file in DirAccess.get_files_at("res://data/story"):
		var data: Resource = load("res://data/story/" + file.trim_suffix(".remap"))
		_expect(data.id == StringName(file.get_basename()) and data.title != "" and not data.pages.is_empty(), "a whole scene: " + file)
		var ended := []
		story.finished.connect(func(id: StringName) -> void: ended.append(id), CONNECT_ONE_SHOT)
		story.tell(data.id)
		_expect(story.is_open() and paused, "the game waits for " + file)
		for i in data.pages.size():
			_expect(story.page == i, "page %d of %s" % [i + 1, file])
			_expect((data.pages[i].text == "") == (data.pages[i].film > 0.0), "words to read, unless it's a film: page %d of %s" % [i + 1, file])
			await process_frame
			await process_frame
			var picture: Node = story._stage
			_expect(picture._root.get_child_count() > 0, "a picture for page %d of %s" % [i + 1, file])
			_dry_feet(picture, "page %d of %s" % [i + 1, file])
			_expect(ResourceLoader.exists("res://audio/sfx/%s.wav" % data.pages[i].sound), "its sound: " + data.pages[i].sound)
			_expect(not "{" in story._text.text, "names filled in: " + story._text.text)
			story.next()
		_expect(not story.is_open() and not paused and ended == [data.id], "%s ends and the game goes on" % file)
	await _film(story)
	story.tell(&"bram_net")
	story.next()
	story.back()
	_expect(story.page == 0 and story.is_open(), "Back turns back a page")
	story.skip()
	_expect(not story.is_open() and not paused, "Skip leaves the story")
	for region: Resource in load("res://scripts/world/regions.gd").all():
		if region.direction != &"":
			for part: String in ["chapter", "healed"]:
				_expect(ResourceLoader.exists("res://data/story/%s_%s.tres" % [part, region.id]), "how %s was found, and how it was left: %s" % [region.id, part])


## Nobody ever stands in the sea, and no boat lies on the sand (the owner), at any moment of the picture.
func _dry_feet(stage: Node, where: String) -> void:
	var backdrop: Node = stage._root.get_node_or_null("Backdrop")
	if not backdrop:
		return
	var ground: Image = backdrop.texture.get_image()
	if ground.is_compressed():
		ground.decompress()
	var water := func(at: Vector2) -> bool:
		var c := ground.get_pixelv(Vector2i(at))
		return c.b > c.r + 0.08
	var room := Rect2(Vector2.ZERO, ground.get_size())
	var avatar: GDScript = load("res://scripts/player/avatar.gd")
	for second in 14:
		stage._time = second
		for move: Callable in stage._moves:
			move.call(float(second), 0.016)
		for one: Node in stage._root.get_children():
			if one.get_script() == avatar and one.visible and room.has_point(one.position):
				_expect(not water.call(one.position), "%s, second %d: nobody stands in the sea %s" % [where, second, one.position])
			elif one.name == "Rowboat":
				for part: Vector2 in [Vector2(-26, 4), Vector2(26, 4), Vector2(0, 8)]:
					_expect(not room.has_point(one.position + part) or water.call(one.position + part), "%s, second %d: the boat is on the water %s" % [where, second, one.position])


## The film a new game opens with: it plays by itself without words, a tap doesn't turn it, Skip goes to
## Maya's story, and from there you can't go back into it; her letter is the last page, then the ranger is
## made, and rows in themselves. On the web it waits for a tap (sound needs one).
func _film(story: Node) -> void:
	var sound: Node = root.get_node("Sound")
	story.tell_after_tap(&"opening")
	_expect(paused and story.scene == null or not sound.film, "nothing plays before the tap")
	story.skip()
	_expect(paused and story.is_open(), "there's nothing to skip yet")
	story._tap.call_deferred()
	await process_frame
	await process_frame
	var pages: Array = story.scene.pages
	_expect(story.scene.id == &"opening" and story.page == 0 and pages[0].film > 0.0, "the tap starts the film")
	_expect(sound.film and not story._paper.visible and not story._words.visible and not story._back.visible, "a film has the screen to itself")
	story._tap()
	_expect(story.page == 0, "a tap doesn't turn it")
	Engine.time_scale = 20.0
	for i in 4000:
		if pages[story.page].film <= 0.0:
			break
		await process_frame
	Engine.time_scale = 1.0
	_expect(pages[story.page].film <= 0.0 and story._paper.visible and not sound.film, "it runs on to Maya's story by itself")
	_expect(pages[story.page].picture == &"beach_then" and pages[-1].picture == &"letter", "Maya as a child first, her letter last")
	_expect(not story._back.visible, "no way back into the film")
	story.skip()
	_expect(not story.is_open() and not paused, "Skip leaves the pages")
	story.tell(&"opening")
	story.next()  # (the net going down: it comes in from above, never one frame in the middle of the screen)
	var nets: Array = story._stage._root.get_children().filter(func(n: Node) -> bool: return n is Sprite2D and n.visible and n.modulate == Color.WHITE)
	_expect(pages[story.page].picture == &"net_sinks" and nets.size() == 1 and nets[0].position.y < -60.0, "the sinking net starts above the picture")
	story.skip()
	_expect(story.is_open() and pages[story.page].film <= 0.0, "Skip in the film goes on to Maya's story")
	story.skip()
	story.tell(&"arrival")
	pages = story.scene.pages
	_expect(pages[0].picture == &"rowing_in" and pages[0].film > 0.0 and story._stage._root.get_node("Rowboat/Ranger").person == null,
		"then the ranger rows in, as the player just made them")
	story.skip()
	_expect(story.is_open() and story._number.text == "Chapter One", "and Chapter One begins")
	story.skip()


## What they say back follows the reply that was picked.
func _answers(people: Node) -> void:
	var box := get_first_node_in_group("talk_box")
	var maya: Resource = load("res://data/people/maya.tres")
	for pick in 2:
		var lines: Array[Dictionary] = people._lines(maya, ["Hello.", "> One | Two", "< You said one. | You said two."] as Array[String])
		box.open(maya, lines)
		box.next()
		_expect(box.is_choosing(), "the ranger picks a reply")
		_expect(box._face.get_child_count() > 0, "a face beside the words")
		box.choose(pick)
		_expect(box._text.text == ["You said one.", "You said two."][pick], "answers reply %d: %s" % [pick, box._text.text])
		box.next()
		_expect(not box.is_open(), "the talk ends")
		await process_frame


## Tom's secret about Maya and her mum, then Maya's side of it; Bram's net after its tag.
func _secrets(_world: Node, people: Node, story: Node) -> void:
	var tom: Resource = load("res://data/people/tom.tres")
	var maya: Resource = load("res://data/people/maya.tres")
	var lantern: Resource = _topic(tom, &"lantern")
	var back: Resource = _topic(maya, &"lantern_back")
	_expect(lantern and lantern.once and lantern.aside, "Tom has something he can't keep to himself")
	_expect(back and "heard:lantern" in back.when, "Maya's side comes after Tom's")
	_expect(not people.check("heard:lantern", maya), "not before Tom has told")
	people._told(tom, lantern)
	_expect(people.check("heard:lantern", maya), "Maya's side opens once Tom has told")
	var bram: Resource = load("res://data/people/bram.tres")
	people._told(bram, _topic(bram, &"hook_tag"))
	people.finish_talk()
	_expect(story.is_open() and story.scene.id == &"bram_net", "Bram's net plays after he's told about the tag")
	story.skip()
	people.finish_talk()
	_expect(not story.is_open(), "and only once")
	await process_frame


func _chapters(journal: Node) -> void:
	var regions: GDScript = load("res://scripts/world/regions.gd")
	_expect(journal.chapter_number(&"home_island") == 1, "the Starting Island is chapter one")
	for id: String in ["mangrove_coast", "kelp_forest"]:
		var region: Resource = load("res://data/regions/%s.tres" % id)
		_expect(journal.chapter_number(StringName(id)) == journal.chapters().size() + 1, "an island being found is the next chapter")
		regions.discover(region)
		journal.note_arrival(region)
	_expect(journal.chapter_number(&"mangrove_coast") == 2 and journal.chapter_number(&"kelp_forest") == 3, "numbered in the order they were found")
	_expect(journal.chapters() == ([&"home_island", &"mangrove_coast", &"kelp_forest"] as Array[StringName]), "in order: %s" % [journal.chapters()])


## Finding an island opens its chapter while the screen is still black; a trip back doesn't.
func _found(world: Node, story: Node) -> void:
	var reef: Resource = load("res://data/regions/tropical_reef.tres")
	var journal: Node = root.get_node("Journal")
	journal._chapters.clear()  # (a save from before chapters were kept: only the days are known)
	journal._arrived[&"mangrove_coast"] = 2
	journal._arrived[&"kelp_forest"] = 5
	root.get_node("GameClock").day = 9
	load("res://scripts/world/regions.gd").discover(reef)
	journal.note_arrival(reef)
	var hud: Node = world.get_node("HUD")
	hud.voyage(reef, true)
	await create_timer(3.0).timeout
	_expect(story.is_open() and story.scene.id == &"chapter_tropical_reef", "the Reef's chapter opens")
	_expect(story._number.text == "Chapter Four", "chapter four, the way this ranger went (%s)" % story._number.text)
	story.next()
	await create_timer(1.2).timeout
	_expect(not paused and hud._fade.color.a < 0.05, "then the ranger is ashore")
	hud.voyage(load("res://data/regions/home_island.tres"), false)
	await create_timer(3.0).timeout
	_expect(not story.is_open(), "sailing back tells nothing twice")
	var screen: Node = world.find_child("JournalScreen", true, false)
	screen.open()
	screen.show_tab(screen.ISLAND)
	var again: Button = screen.find_child("Scene_chapter_tropical_reef", true, false)
	_expect(again != null and screen.find_child("Scene_bram_net", true, false) != null, "the Journal keeps the story so far")
	_film_strip(screen)
	if again:
		again.pressed.emit()
		_expect(story.is_open() and not screen.visible, "to read again")
		story.skip()


## After a talk on a healthy island with its discovery fitted, its closing page, once; and once Maya has told
## her mum the number, the empty line of the notebook.
func _closings(world: Node, people: Node, story: Node) -> void:
	var fleet: Node = root.get_node("Fleet")
	var kelp: Resource = load("res://data/regions/kelp_forest.tres")
	var health: GDScript = load("res://scripts/systems/island_health.gd")
	var player: Node2D = world.get_node("Player")
	fleet.restore({})
	player.global_position = kelp.center
	await process_frame
	people.finish_talk()
	_expect(not story.is_open(), "nothing closes before the island's discovery is on the ships")
	fleet.restore({"found": [String(kelp.discovery)], "installed": [String(kelp.discovery)]})
	var well: bool = health.of(self, kelp) >= 0.7
	people.finish_talk()
	_expect(well or not story.is_open(), "nor while the island isn't well")
	var factors: Array = kelp.health.duplicate()
	kelp.health.assign(factors.filter(func(f: Resource) -> bool: return f.kind == &"clean"))  # (nothing wrong with it)
	for piece in get_nodes_in_group("debris"):
		piece.free()
	_expect(health.of(self, kelp) >= 0.7, "the Kelp Forest is well (%.2f)" % health.of(self, kelp))
	people.finish_talk()
	_expect(story.is_open() and story.scene.id == &"healed_kelp_forest", "then its chapter closes")
	_expect(story._number.text.begins_with("The end of Chapter"), "as the end of its chapter (%s)" % story._number.text)
	story.skip()
	people.finish_talk()
	_expect(not story.is_open(), "once")
	kelp.health.assign(factors)
	var maya: Resource = load("res://data/people/maya.tres")
	player.global_position = Vector2(0, 40)
	await process_frame
	people._talking = maya
	people.finish_talk()
	_expect(not story.is_open(), "the notebook's line stays empty until she's told her mum")
	people._heard["maya/want/done"] = true
	people._talking = load("res://data/people/tom.tres")
	people.finish_talk()
	_expect(not story.is_open(), "(it isn't Tom's to tell)")
	people._talking = maya
	people.finish_talk()
	_expect(story.is_open() and story.scene.id == &"next_line" and fleet.has_flag(&"next_line"), "the number goes on the empty line")
	story.skip()
	people.finish_talk()
	_expect(not story.is_open(), "once")
	var strip: GDScript = load("res://scripts/ui/film_strip.gd")
	_expect(strip.seen(&"next_line") and strip.seen(&"healed_kelp_forest") and not strip.seen(&"healed_deep_sea"), "the Journal's film has them")
	_expect(strip.scenes().find(&"healed_kelp_forest") == strip.scenes().find(&"chapter_kelp_forest") + 1, "right after how it was found")


## The Journal's film strip: a frame for every scene, the ones to come blacked out, without a name.
func _film_strip(screen: Node) -> void:
	var strip: Node = screen.find_child("FilmStrip", true, false)
	var scenes := Array(DirAccess.get_files_at("res://data/story")).filter(func(f: String) -> bool: return f.ends_with(".tres"))
	var frames: Array = strip._row.get_children()
	_expect(frames.size() == scenes.size(), "a frame for every scene (%d of %d)" % [frames.size(), scenes.size()])
	for frame: Button in frames:
		var still: TextureRect = frame.get_child(0)
		var title: Label = frame.get_child(1)
		_expect(still.texture != null, "%s has its still (tools/make_scene_stills.gd)" % frame.name)
		if String(frame.name).begins_with("Missing_"):
			_expect(frame.disabled and title.text == "?" and still.modulate.v > 0.1 and still.modulate.v < 0.6, "%s: blacked out, vaguely there, no name" % frame.name)
	_expect(strip.find_child("Missing_ocean_day", true, false) != null, "the last scene is still to come")


func _lamp(world: Node) -> void:
	var lamp: GDScript = load("res://scripts/world/lighthouse_lamp.gd")
	_expect(lamp.brightness(0.5) == 0.0 and lamp.brightness(0.95) == 1.0 and lamp.brightness(0.1) == 1.0, "lit at night, out by day")
	var lamps := world.find_children("Lamp", "", true, false).size()
	_expect(lamps == 2, "Tom's and Bram's lighthouses have a lamp (%d)" % lamps)


func _topic(person: Resource, id: StringName) -> Resource:
	for topic: Resource in person.topics:
		if topic.id == id:
			return topic
	return null


## Every text in resource `data`.
func _texts(data: Resource) -> Array:
	var list := []
	for property in data.get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var value: Variant = data.get(property.name)
			if value is String:
				list.append(value)
			elif value is PackedStringArray or value is Array:
				for one: Variant in value:
					if one is String:
						list.append(one)
	return list


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		printerr("FAIL: ", what)
