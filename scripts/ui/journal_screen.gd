extends OverlayScreen
## The Ocean Journal, in tabs. Island: the island the ranger is on now, its health
## and objective (and the discovery it gave), and the save code. Animals: every species in
## data/animals/; discovered ones show what you've learned (observed, photos, helped),
## the rest are "???" to find. Plants: data/plants/ likewise. Clues: the Clue Board (ClueMap).
## (The whole ocean, island by island, is the Global Ocean Observatory's, not the Journal's.)

const ISLAND := &"island"
const ANIMALS := &"animals"
const PLANTS := &"plants"
const CLUES := &"clues"
const TAB_NAMES := {ISLAND: "This island", ANIMALS: "Animals", PLANTS: "Plants", CLUES: "Clues"}

## The tab showing (kept between visits).
var tab := ISLAND
var _tab_buttons := {}
## Animals / Plants: only what's been found (a toggle, kept between visits).
var only_found := false
## The animal whose page is open (null = the list).
var page: AnimalData = null
var _found_toggle: CheckButton


func _enter_tree() -> void:
	add_to_group("journal_screen")


func _ready() -> void:
	super()
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for id: StringName in [ISLAND, ANIMALS, PLANTS, CLUES]:
		var button := Button.new()
		button.name = "Tab_" + id
		button.text = TAB_NAMES[id]
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(120, 44)
		button.pressed.connect(show_tab.bind(id))
		tabs.add_child(button)
		_tab_buttons[id] = button
		if id == CLUES:
			ClueMap.notice_dot(button)
	_found_toggle = CheckButton.new()
	_found_toggle.name = "OnlyFound"
	_found_toggle.text = "Only what I've found"
	_found_toggle.focus_mode = Control.FOCUS_NONE
	_found_toggle.toggled.connect(func(on: bool) -> void:
		only_found = on
		refresh())
	tabs.add_child(_found_toggle)
	_page.add_child(tabs)
	_page.move_child(tabs, 1)  # under the title


## Switches to the Island or Animals tab.
func show_tab(id: StringName) -> void:
	tab = id
	page = null
	if visible:
		refresh()


## Opens the Journal on the Clue Board (after the first talk with Tom; when the turtle is freed),
## if anything's on it, with `note` pinned at the top of the board (if any).
## Opens by itself at most twice a game (Fleet flags "board_auto_1" / "board_auto_2"), never again.
func open_clues(note := "", ending := false) -> void:
	if not clues_open() or (Fleet.has_flag(&"board_auto_2") and not ending):  # (the ending's always opens it)
		return
	# Never on top of a talk or another full-screen page: it waits until they're closed.
	var talk := get_tree().get_first_node_in_group("talk_box")
	if (talk and talk.is_open()) or (get_tree().paused and not visible):
		get_tree().create_timer(0.5).timeout.connect(open_clues.bind(note, ending))
		return
	if not ending:
		Fleet.mark(&"board_auto_2" if Fleet.has_flag(&"board_auto_1") else &"board_auto_1")
	tab = CLUES
	page = null
	if visible:
		refresh()
	else:
		open()
	var board := _content.find_child("ClueMap", true, false)
	if board and note != "":
		board.call_deferred("pin_note", note)


## Opens an animal's own page (its photo moments and what it's like in real life).
func open_animal(animal: AnimalData) -> void:
	tab = ANIMALS
	page = animal
	if visible:
		refresh()
	else:
		open()


## The Clues tab shows once there's something on the Clue Board.
static func clues_open() -> bool:
	return Clues.cards().any(func(card: ClueData) -> bool: return Clues.is_visible(card.id))


func _fill() -> void:
	_tab_buttons[CLUES].visible = clues_open()
	if tab == CLUES and not clues_open():
		tab = ISLAND
	(_tab_buttons[tab] as Button).set_pressed_no_signal(true)
	var species := DataFiles.load_all("res://data/animals")
	var found := species.filter(func(a: AnimalData) -> bool: return Journal.in_journal(a.id)).size()
	_title.text = "Ocean Journal  (%d of %d found)" % [found, species.size()]
	_found_toggle.visible = tab in [ANIMALS, PLANTS] and page == null
	_found_toggle.set_pressed_no_signal(only_found)
	if tab == ANIMALS:
		if page:
			_animal_page(page)
			return
		for region: RegionData in Regions.coldest_first():  # (each island's animals together: the owner)
			var here := species.filter(func(a: AnimalData) -> bool: return a.island == region.id)
			var shown := here.filter(func(a: AnimalData) -> bool: return not only_found or Journal.in_journal(a.id))
			if shown.is_empty():
				continue
			var photographed := here.filter(func(a: AnimalData) -> bool: return Journal.in_journal(a.id)).size()
			var spotted := here.filter(func(a: AnimalData) -> bool: return Journal.has(a.id) and not Journal.in_journal(a.id)).size()
			_content.add_child(_island_heading(region, "%d of %d photographed%s" % [photographed, here.size(),
				", %d spotted: take a photo" % spotted if spotted > 0 else ""]))
			for animal: AnimalData in shown:
				_content.add_child(_entry(animal))
		return
	if tab == PLANTS:
		var plants := DataFiles.load_all("res://data/plants")
		for region: RegionData in Regions.coldest_first():
			var shown := plants.filter(func(p: PlantData) -> bool: return p.island == region.id and (not only_found or Journal.has_plant(p.id)))
			if shown.is_empty():
				continue
			_content.add_child(_island_heading(region, ""))
			for plant: PlantData in shown:
				_content.add_child(_plant_entry(plant))
		return
	if tab == CLUES:
		Clues.mark_seen()  # (looked at: the dot goes)
		var board := ClueMap.new()
		board.name = "ClueMap"
		board.custom_minimum_size = Vector2(0, maxf(320.0, get_viewport().get_visible_rect().size.y - 240.0))
		_content.add_child(board)
		return
	var ranger := ControlledBody.active(get_tree())
	var region := Regions.nearest(ranger.global_position if ranger else Vector2.ZERO)
	if not region.health.is_empty():
		_content.add_child(_health(region))
	if not region.goals.is_empty():
		_content.add_child(_objective(region))
	if region.health.is_empty() and region.goals.is_empty():
		_content.add_child(card(region.map_icon, [region.display_name, region.description,
			"Nothing to measure here yet: more is coming to this island soon."]))
	var eco := IslandHealth.ecosystem(get_tree(), region)
	if eco and eco.has_method("squid_hunt") and eco.squid_hunt():
		var squid := card(null, ["Finding the giant squid", eco.squid_hint()])  # (Bram says it too)
		squid.name = "SquidSteps"
		_content.add_child(squid)
	var guesses := _predictions(region)
	if guesses:
		_content.add_child(guesses)
	var seasons := _seasons(region)
	if seasons:
		_content.add_child(seasons)
	var rescues := _rescues()
	if rescues:
		_content.add_child(rescues)
	for thing in _from_fishing(region):
		_content.add_child(thing)
	_content.add_child(_story_card())
	_content.add_child(_funding_card())
	_content.add_child(_backup_card())


## The story so far: its scenes and chapters, to read again (StoryScreen). The game's own, never a
## hint that there's more to come.
func _story_card() -> Control:
	var panel := PanelContainer.new()
	panel.name = "Story"
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var heading := Label.new()
	heading.text = "The story so far"
	heading.add_theme_font_size_override("font_size", 20)
	box.add_child(heading)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 10)
	box.add_child(row)
	var scenes: Array[StringName] = [&"opening", &"arrival"]
	for region_id in Journal.chapters().slice(1):
		scenes.append(StringName("chapter_%s" % region_id))
	if People.has_heard(&"hook_tag"):
		scenes.append(&"bram_net")
	if Fleet.has_flag(People.PARTY_DONE):
		scenes.append(&"ocean_day")
	for id in scenes:
		if not StoryScreen.has(id):
			continue
		var data: StoryData = DataFiles.res(StoryScreen.PATH % id)
		var button := Button.new()
		button.name = "Scene_" + String(id)
		button.text = data.title
		button.custom_minimum_size = Vector2(0, 48)
		for state: String in ["normal", "hover", "pressed"]:  # (little pages, like the book's)
			var paper := StoryScreen.page_box(StoryScreen.PAPER.darkened({"normal": 0.0, "hover": 0.06, "pressed": 0.16}[state]), 6)
			paper.set_content_margin_all(12)
			button.add_theme_stylebox_override(state, paper)
			button.add_theme_color_override("font_color" if state == "normal" else "font_%s_color" % state, StoryScreen.PAPER_INK)
		button.pressed.connect(func() -> void:
			close()
			get_tree().call_group("story_screen", "tell", id))
		row.add_child(button)
	return panel


## An island's name over its animals or plants (one not found yet keeps its name a surprise).
func _island_heading(region: RegionData, note: String) -> Control:
	var heading := Label.new()
	heading.name = "Island_" + String(region.id)
	heading.text = (region.display_name if Regions.is_discovered(region) else "An island you haven't found yet") \
		+ ("   (%s)" % note if note != "" else "")
	heading.add_theme_font_size_override("font_size", 20)
	heading.add_theme_color_override("font_color", Color("f2d58a"))
	return heading


## Predict, then watch: the ranger's guesses here, and what really happened (no score).
func _predictions(region: RegionData) -> Control:
	var list := People.predictions(region.id)
	if list.is_empty():
		return null
	var lines: Array[String] = ["Your predictions"]
	for one in list:
		lines.append("%s asked: %s" % [one.who, one.question])
		lines.append("  You guessed: %s" % one.guess)
		lines.append("  What happened: %s" % one.outcome if one.outcome != "" else "  Still watching...")
	var card_node := card(null, lines)
	card_node.name = "Predictions"
	return card_node


## The island's seasonal moments (data/seasons/): when, and whether the ranger has seen one.
func _seasons(region: RegionData) -> Control:
	var lines: Array[String] = ["Through the year"]
	for event in SeasonEvent.all():
		if event.region != region.id:
			continue
		var seen := Fleet.has_flag(StringName("seen_%s" % event.id))
		lines.append("%s (%s)%s" % [event.title, event.when_text(), ": on now!" if event.is_on() else (": seen" if seen else "")])
		if seen:
			lines.append("  " + event.fact)
	if lines.size() == 1:
		return null
	var card_node := card(null, lines)
	card_node.name = "Seasons"
	return card_node


## The young animal in the ranger's care, and the ones they've released (their own stories).
func _rescues() -> Control:
	var lines: Array[String] = ["Rescues"]
	var caring := Rescues.in_care()
	if caring and Rescues.is_named():
		lines.append("In your care: %s, %s (day %d of %d)" % [Rescues.pet_name(), caring.species.display_name.to_lower(),
			Rescues.day_now(), caring.days])
	for id in Rescues.done:
		var rescue := Rescues.rescue(id)
		if rescue:
			lines.append("Released: %s, %s, %s, %s" % [Rescues.done[id].get("name", ""), rescue.species.display_name.to_lower(),
				GameClock.when_text(int(Rescues.done[id].get("day", 1))), Rescues.shape_text(float(Rescues.done[id].get("shape", 0.7)))])
			var seen: Array = Rescues.done[id].get("seen", [])
			if not seen.is_empty():
				lines.append("  Seen since near: %s" % ", ".join(seen.map(func(r: String) -> String:
					return (DataFiles.res("res://data/regions/%s.tres" % r) as RegionData).display_name)))
	if lines.size() == 1:
		return null
	var picture: Texture2D = caring.species.picture() if caring else null
	return card(picture, lines)


## What has come up on Tom's rod (Fishing), with a fact each: the fish, then the old things.
func _from_fishing(region: RegionData) -> Array[Control]:
	var list: Array[Control] = []
	if region.id != Fishing.ISLAND:
		return list
	for one: CatchData in Fishing.all("fish") + Fishing.all("treasure"):
		if Fleet.has_flag(one.flag()):
			var found := card(one.picture, [one.display_name, "\n".join(PackedStringArray([one.note, one.fact])).strip_edges()], false, true)
			found.name = "Caught_%s" % one.id
			list.append(found)
	return list


## Backing up progress as a save code (see SaveGame.export_code).
## Every way to earn funding, plainly (the owner: new players didn't know them all).
func _funding_card() -> Control:
	var lines: Array[String] = ["Ways to earn funding",
		"- Visitors: build viewing areas and visitor centres. Each morning visitors leave donations there (collect the coin). A healthier island brings more.",
		"- Mail boat: every morning it brings a quarter of what visitors left on your other islands. The rest waits there for you.",
		"- Recycling: bring the litter you pick up to a recycling centre.",
		"- Photos: a species' first photo pays 50, and 20 a day after that.",
		"- Saplings: give spare ones to coastal replanting at a research station, 5 each.",
		"- Ranger activities: the first replay each day pays a research grant."]
	var card_node := card(null, lines)
	card_node.name = "Funding"
	return card_node


func _backup_card() -> Control:
	var panel := PanelContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var note := Label.new()
	note.text = "Keep your progress safe: copy your save code into a notes app now and then. " \
		+ "Load it here if your progress is ever lost, or to carry on on another device."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var status := Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var copy := BuildMode._big_button("Copy save code", Color("3f8a4a"))
	copy.pressed.connect(func() -> void: status.text = _copy_code())
	row.add_child(copy)
	_code_status = status
	var paste := BuildMode._big_button("Load save code", Color("2a78a8"))
	row.add_child(paste)
	# After Load: a way to start over instead (asks first: a second tap). On the web it's in the
	# load box itself (WebCodeBox), so the button here is only for other platforms.
	var fresh := BuildMode._big_button("Start a new game", Color("b5533c"))
	fresh.name = "NewGame"
	fresh.visible = false
	fresh.pressed.connect(func() -> void:
		if fresh.has_meta("sure"):
			SaveGame.start_over()
			return
		fresh.set_meta("sure", true)
		fresh.text = "Tap again: erase all progress"
		status.text = "This starts again from the beginning. Copy your save code first if you want to keep it.")
	paste.pressed.connect(func() -> void:
		status.text = _load_code()
		fresh.visible = not OS.has_feature("web"))
	box.add_child(fresh)  # (its own line: three buttons in a row don't fit a phone)
	box.add_child(status)
	return panel


func _copy_code() -> String:
	var code := SaveGame.export_code()
	if OS.has_feature("web"):  # a real page box: phones can't be trusted with long text otherwise
		WebCodeBox.show_code(code)
		return "Your save code is in the box: copy it, or save it as a file."
	DisplayServer.clipboard_set(code)
	return "Save code copied. Paste it somewhere safe, like your notes app."


func _load_code() -> String:
	if OS.has_feature("web"):
		WebCodeBox.ask_code()
		_waiting_for_code = true
		return "Paste your save code in the box, then tap Load."
	return _use_code(DisplayServer.clipboard_get())


## Loads a pasted code; says what's wrong with it if it can't.
func _use_code(code: String) -> String:
	if code.strip_edges() == "":
		return "Nothing was pasted."
	var problem := SaveGame.code_problem(code)
	if problem != "":
		return problem
	SaveGame.import_code(code)
	return "Loading your progress..."


## Waiting for the web box to hand over a code.
var _waiting_for_code := false
var _code_check := 0.0
var _code_status: Label


func _process(delta: float) -> void:
	if not _waiting_for_code or not OS.has_feature("web"):
		return
	_code_check -= delta
	if _code_check > 0.0:
		return
	_code_check = 0.3
	if WebCodeBox.take_new_game():
		_waiting_for_code = false
		SaveGame.start_over()
		return
	var code := WebCodeBox.take()
	if code != "":
		_waiting_for_code = false
		var said := _use_code(code)
		if is_instance_valid(_code_status):
			_code_status.text = said


## How healthy an island is, and what goes into it.
func _health(region: RegionData) -> Control:
	var tree := get_tree()
	var lines: Array[String] = ["%s: island health %d%%" % [
		region.display_name, roundi(IslandHealth.of(tree, region) * 100.0)]]
	for factor: HealthFactor in region.health:
		lines.append("  - " + IslandHealth.describe(tree, region, factor))
	var entry := card(null, lines)
	entry.name = "Health_" + region.id
	return entry


## An island's objective: each goal and how far along it is, then what it gave.
func _objective(region: RegionData) -> Control:
	var done := Fleet.objective_done(region)
	var lines: Array[String] = ["%s: %s" % [region.display_name, region.objective]]
	for goal: ObjectiveGoal in region.goals:
		lines.append("  - " + Fleet.goal_line(region, goal))
	var found := Fleet.discovery(region.discovery)
	if done and found:
		lines.append("Found: %s. %s" % [found.display_name, found.description])
	elif found:
		lines.append("Complete it to find something special, and to build an Exploration Ship here.")
	var entry := card(found.icon if done and found else null, lines)
	entry.name = "Objective_" + region.id
	return entry


## A species in the list: its picture, name and what it does in the game. Tap it for its page.
func _entry(animal: AnimalData) -> Control:
	if not Journal.in_journal(animal.id):
		var unknown := card(null, ["???", "Spotted, but no photo yet: take one to add it to your Journal." if Journal.has(animal.id)
			else "Not discovered yet. Keep exploring, and take a photo when you find it!"], true)
		unknown.name = "Entry_" + animal.id
		return unknown
	var regular := animal.moments.filter(func(m: PhotoMoment) -> bool: return not m.bonus)
	var moments := regular.filter(func(m: PhotoMoment) -> bool: return Journal.has_moment(animal.id, m.id)).size()
	var bonus := animal.moments.any(func(m: PhotoMoment) -> bool: return m.bonus and Journal.has_moment(animal.id, m.id))
	var lines: Array[String] = [animal.display_name, animal.role if animal.role != "" else animal.fact]
	if not regular.is_empty():
		lines.append("Photo moments: %d / %d%s   ›" % [moments, regular.size(), "  + a bonus photo!" if bonus else ""])
	var entry := card(animal.picture(), lines, false, true)
	entry.name = "Entry_" + animal.id
	_tappable(entry, open_animal.bind(animal).call_deferred)
	return entry


## Calls `action` when `control` is tapped (not when the list is dragged to scroll).
func _tappable(control: Control, action: Callable) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_PASS
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var pressed_at := [Vector2.INF]
	control.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				pressed_at[0] = event.global_position
			elif pressed_at[0].distance_to(event.global_position) < 16.0:
				action.call())


## An animal's own page: its photo moments, then what it's like in real life.
func _animal_page(animal: AnimalData) -> void:
	var back := BuildMode._big_button("‹  All animals", Color("2a78a8"))
	back.name = "Back"
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void:
		page = null
		refresh.call_deferred())  # (not while the button is still handling its press)
	_content.add_child(back)
	var picture := TextureRect.new()
	picture.texture = animal.picture()
	picture.custom_minimum_size = Vector2(128, 128)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	head.add_child(light_tile(picture))
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := Label.new()
	title.text = animal.display_name
	title.add_theme_font_size_override("font_size", 26)
	names.add_child(title)
	var role := Label.new()
	role.text = animal.role
	role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	names.add_child(role)
	head.add_child(names)
	_content.add_child(head)
	if not animal.moments.is_empty():
		var moments := Label.new()
		moments.text = "Photo moments"
		moments.add_theme_font_size_override("font_size", 20)
		_content.add_child(moments)
		_content.add_child(_album(animal))
	var real: Array[String] = ["In real life"]
	if Journal.has_observed(animal.id):
		real.append("Where it lives: %s." % animal.habitat)
		real.append("What it eats: %s." % animal.diet)
	else:
		real.append("Watch one quietly to learn where it lives and what it eats.")
	_content.add_child(card(null, real))
	var facts: Array[String] = ["Did you know?"]
	for fact in [animal.fact, animal.photo_fact, animal.help_fact]:
		if fact != "":
			facts.append("• " + fact)
	_content.add_child(card(null, facts))
	var progress := "Photos: %d" % Journal.photos(animal.id)
	if Journal.helped_count(animal.id) > 0:
		progress += "    Helped: %d" % Journal.helped_count(animal.id)
	if Journal.gifts(animal.id) > 0:
		progress += "    Litter found: %d" % Journal.gifts(animal.id)
	if Journal.nests(animal.id) > 0:
		progress += "    Nests: %d    Hatchlings: %d" % [Journal.nests(animal.id), Journal.hatched_count(animal.id)]
	var mine: Array[String] = ["Your notes", progress]
	_content.add_child(card(null, mine))


## Its photo moments: the kept photo of each one caught, and a hint for the ones still to find.
func _album(animal: AnimalData) -> Control:
	var row := HFlowContainer.new()
	row.name = "Album"
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 10)
	for moment: PhotoMoment in animal.moments:
		var caught := Journal.has_moment(animal.id, moment.id)
		if moment.bonus:
			if caught:  # (a bonus photo only shows once taken: nothing to find)
				row.add_child(_bonus_photo(animal, moment))
			continue
		var cell := VBoxContainer.new()
		var picture := TextureRect.new()
		picture.texture = Journal.moment_picture(animal.id, moment.id) if caught else animal.picture()
		if not picture.texture:
			picture.texture = animal.picture()
		picture.custom_minimum_size = Vector2(160, 120)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if not caught:
			picture.modulate = Color(0, 0, 0, 0.45)  # a silhouette: still to find
		cell.add_child(light_tile(picture) if not caught or picture.texture == animal.picture() else picture)
		var label := Label.new()
		label.text = moment.title if caught else moment.title + "?"
		label.custom_minimum_size.x = 160
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", 13)
		label.modulate = Color.WHITE if caught else Color(1, 1, 1, 0.6)
		cell.add_child(label)
		row.add_child(cell)
	return row


## A bonus photo (a seasonal moment) in a gold frame.
func _bonus_photo(animal: AnimalData, moment: PhotoMoment) -> Control:
	var cell := VBoxContainer.new()
	cell.name = "Bonus"
	var frame := PanelContainer.new()
	var gold := StyleBoxFlat.new()
	gold.bg_color = Color("3a2c10")
	gold.border_color = Color("e8b93a")
	gold.set_border_width_all(4)
	gold.set_corner_radius_all(4)
	gold.set_content_margin_all(4)
	frame.add_theme_stylebox_override("panel", gold)
	var picture := TextureRect.new()
	picture.texture = Journal.moment_picture(animal.id, moment.id)
	if not picture.texture:
		picture.texture = animal.picture()
	picture.custom_minimum_size = Vector2(160, 120)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.add_child(picture)
	cell.add_child(frame)
	var label := Label.new()
	label.text = "Bonus: " + moment.title
	label.custom_minimum_size.x = 168
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color("ffd27a"))
	cell.add_child(label)
	return cell


func _plant_entry(plant: PlantData) -> Control:
	if not Journal.has_plant(plant.id):
		var unknown := card(null, ["???", "Not discovered yet. Keep exploring!"], true)
		unknown.name = "Plant_" + plant.id
		return unknown
	var entry := card(plant.picture, [plant.display_name, plant.role, "Grows: %s." % plant.habitat, plant.fact], false, true)
	entry.name = "Plant_" + plant.id
	return entry

