extends SceneTree
## The storybook: people answer the reply the ranger picked, sound like themselves, and the story
## scenes (data/story/, StoryScreen) play, turn, skip and finish. Chapters are numbered in the order
## the ranger finds the islands (saved), Tom's secret about the lantern reaches Maya, and Bram's
## scene follows the tag. Also: the lighthouse lamp's hours and the length of the credits.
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
	await _scenes(story)
	await _answers(people)
	await _secrets(world, people, story)
	_chapters(journal)
	await _found(world, story)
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
			_expect(ResourceLoader.exists("res://audio/sfx/%s.wav" % data.pages[i].sound), "its sound: " + data.pages[i].sound)
			_expect(not "{" in story._text.text, "names filled in: " + story._text.text)
			story.next()
		_expect(not story.is_open() and not paused and ended == [data.id], "%s ends and the game goes on" % file)
	await _film(story)
	story.tell(&"arrival")
	story.next()
	story.back()
	_expect(story.page == 0 and story.is_open(), "Back turns back a page")
	story.skip()
	_expect(not story.is_open() and not paused, "Skip leaves the story")
	for region: Resource in load("res://scripts/world/regions.gd").all():
		if region.direction != &"":
			_expect(ResourceLoader.exists("res://data/story/chapter_%s.tres" % region.id), "a chapter for " + region.id)


## The film a new game opens with: it plays by itself without words, a tap doesn't turn it, Skip goes to
## the letter, and from there you can't go back into it. On the web it waits for a tap (sound needs one).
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
	_expect(pages[story.page].film <= 0.0 and story._paper.visible and not sound.film, "it runs on to the letter by itself")
	_expect(not story._back.visible, "no way back into the film")
	story.skip()
	_expect(not story.is_open() and not paused, "Skip leaves the letter")
	story.tell(&"opening")
	story.next()  # (the net going down: it comes in from above, never one frame in the middle of the screen)
	var nets: Array = story._stage._root.get_children().filter(func(n: Node) -> bool: return n is Sprite2D and n.visible and n.modulate == Color.WHITE)
	_expect(pages[story.page].picture == &"net_sinks" and nets.size() == 1 and nets[0].position.y < -60.0, "the sinking net starts above the picture")
	story.skip()
	_expect(story.is_open() and pages[story.page].film <= 0.0, "Skip in the film goes on to the letter")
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
	if again:
		again.pressed.emit()
		_expect(story.is_open() and not screen.visible, "to read again")
		story.skip()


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
