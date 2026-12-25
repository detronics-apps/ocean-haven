extends OverlayScreen
## The Ocean Journal: an open notebook with coloured tabs, more pictures than words (the owner: "just a lot
## of text"). This island: the story so far as a strip of film to slide and play again (FilmStrip), then the
## island the ranger is on: its health in pictures and bars, what to do here, the young ones released, the
## fish caught. Animals: every species in data/animals/, a tile each, dark until it's photographed; tap one
## for its page. Plants: data/plants/ likewise. Clues: the Clue Board (ClueMap).
## (The whole ocean, island by island, is the Global Ocean Observatory's, not the Journal's.)

const ISLAND := &"island"
const ANIMALS := &"animals"
const PLANTS := &"plants"
const CLUES := &"clues"
const TAB_NAMES := {ISLAND: "This island", ANIMALS: "Animals", PLANTS: "Plants", CLUES: "Clues"}
const TAB_COLOURS := {ISLAND: Color("c4694f"), ANIMALS: Color("3f86a3"), PLANTS: Color("5f8f4c"), CLUES: Color("a87d38")}

## The notebook's page, the cards on it, and the ink.
const PAPER := Color("e9dcbc")
const CARD := Color("f8f1de")
const EDGE := Color("c5b183")
const INK := Color("2a2a30")
const SOFT_INK := Color("6a5f4d")
const HEAD_INK := Color("1d4f63")
const SEASON_COLOURS := {&"spring": Color("6fae5a"), &"summer": Color("d9574a"), &"autumn": Color("e0b13e"), &"winter": Color("4f86b8")}
## A picture for what an island's ecosystem scores itself (HealthFactor kind "eco"): data/<this>.tres.
const ECO_PICTURES := {&"corridor": "animals/polar_bear", &"terns": "animals/arctic_tern", &"planning": "buildings/seal_pupping_zone",
	&"knowledge": "buildings/deep_camera", &"gear": "items/ghost_net", &"quiet": "buildings/hydrophone_buoy", &"squid": "animals/giant_squid",
	&"water": "items/clean_water", &"mangroves": "plants/red_mangrove", &"nests": "animals/american_flamingo", &"coral": "plants/reef_coral"}
## Every way to earn funding, plainly (the owner: new players didn't know them all): [picture, words].
const WAYS := [["buildings/dolphin_viewing_area", "Visitors: they pay at viewing areas and visitor centres each morning. Collect the coin."],
	["res://assets/boats/mail_boat.png", "Mail boat: each morning it brings a quarter of what your other islands earned."],
	["buildings/recycling_centre", "Recycling: bring your litter to a recycling centre."],
	["animals/green_turtle", "Photos: 50 for a new animal, then 20 a day for each."],
	["items/sapling", "Spare saplings: 5 each at a research station."],
	["res://assets/ui/missions/acoustic_survey.svg", "Activities: the first one you play again each day."]]

## The tab showing (kept between visits).
var tab := ISLAND
var _tab_buttons := {}
var _tabs: HBoxContainer
## Animals / Plants: only what's been found (a toggle, kept between visits).
var only_found := false
## The animal or plant whose page is open (null = the tiles).
var page: Resource = null
## Held upright: one column, bigger words.
var _tall := false
var _font := 17


func _enter_tree() -> void:
	add_to_group("journal_screen")


func _ready() -> void:
	super()
	_tabs = HBoxContainer.new()
	_tabs.name = "Tabs"
	_tabs.add_theme_constant_override("separation", 4)
	var group := ButtonGroup.new()
	for id: StringName in [ISLAND, ANIMALS, PLANTS, CLUES]:
		var button := Button.new()
		button.name = "Tab_" + id
		button.text = TAB_NAMES[id]
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var flap := StyleBoxFlat.new()  # (a paper tab sticking out of the page; the open one is part of it)
			flap.bg_color = PAPER if "pressed" in state else (TAB_COLOURS[id] as Color).lightened(0.12 if state == "hover" else 0.0)
			flap.corner_radius_top_left = 10
			flap.corner_radius_top_right = 10
			flap.content_margin_left = 14
			flap.content_margin_right = 14
			button.add_theme_stylebox_override(state, flap)
		for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
			button.add_theme_color_override(state, INK)
		button.pressed.connect(show_tab.bind(id))
		_tabs.add_child(button)
		_tab_buttons[id] = button
		if id == CLUES:
			ClueMap.notice_dot(button)
	_title.text = "Ocean Journal"
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = PAPER
	sheet.set_corner_radius_all(10)
	sheet.set_content_margin_all(14)
	var scroll := _content.get_parent() as ScrollContainer
	scroll.add_theme_stylebox_override("panel", sheet)
	scroll.scroll_deadzone = 12  # (a finger that trembles on a picture still taps it)
	var bar := scroll.get_v_scroll_bar()
	for state: String in ["scroll", "grabber", "grabber_highlight", "grabber_pressed"]:
		(bar.get_theme_stylebox(state) as StyleBoxFlat).bg_color = Color(0.35, 0.27, 0.14, 0.12 if state == "scroll" else (0.45 if state == "grabber" else 0.65))
	_page.add_theme_constant_override("separation", 0)
	_lay_out()
	get_viewport().size_changed.connect(func() -> void:
		_lay_out()
		if visible:
			refresh())


## Fits the page to the screen: on its side the tabs share the title's line, upright they're under it.
func _lay_out() -> void:
	var view := get_viewport().get_visible_rect().size
	_tall = view.y > view.x
	_font = 23 if _tall else 17
	var look := Theme.new()
	look.default_font_size = _font
	look.set_color("font_color", "Label", INK)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		look.set_color(state, "CheckButton", INK)
	var paper := StyleBoxFlat.new()
	paper.bg_color = CARD
	paper.border_color = EDGE
	paper.set_border_width_all(2)
	paper.set_corner_radius_all(6)
	paper.set_content_margin_all(12)
	look.set_stylebox("panel", "PanelContainer", paper)
	(_content.get_parent() as Control).theme = look
	var header := _title.get_parent()
	if _tabs.get_parent():
		_tabs.get_parent().remove_child(_tabs)
	if _tall:
		_page.add_child(_tabs)
		_page.move_child(_tabs, 1)  # under the title
	else:
		header.add_child(_tabs)
		header.move_child(_tabs, 1)
	_tabs.size_flags_vertical = Control.SIZE_SHRINK_END
	_close.add_theme_font_size_override("font_size", _font)
	for button: Button in _tab_buttons.values():
		button.custom_minimum_size.y = 56 if _tall else 46
		button.add_theme_font_size_override("font_size", _font + 1)


## Switches to the Island or Animals tab.
func show_tab(id: StringName) -> void:
	tab = id
	page = null
	(_content.get_parent() as ScrollContainer).scroll_vertical = 0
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
	_open_page(animal)


func _open_page(of: Resource) -> void:
	page = of
	(_content.get_parent() as ScrollContainer).scroll_vertical = 0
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
	for id: StringName in _tab_buttons:
		(_tab_buttons[id] as Button).set_pressed_no_signal(id == tab)
	match tab:
		ANIMALS:
			if page:
				_animal_page(page)
			else:
				_all_tiles(DataFiles.load_all("res://data/animals"), Journal.in_journal, _entry)
		PLANTS:
			if page:
				_plant_page(page)
			else:
				_all_tiles(DataFiles.load_all("res://data/plants"), Journal.has_plant, _plant_entry)
		CLUES:
			Clues.mark_seen()  # (looked at: the dot goes)
			var board := ClueMap.new()
			board.name = "ClueMap"
			board.theme = ThemeDB.get_default_theme()  # (its own colours, not the page's ink)
			board.custom_minimum_size = Vector2(0, maxf(300.0, get_viewport().get_visible_rect().size.y - (250.0 if _tall else 170.0)))
			_content.add_child(board)
		_:
			_island_page()


# --- This island ---

func _island_page() -> void:
	_story()
	var ranger := ControlledBody.active(get_tree())
	var region := Regions.nearest(ranger.global_position if ranger else Vector2.ZERO)
	var sides := _columns()
	_health(sides[0], region)
	_objective(sides[1], region)
	_squid(sides[1], region)
	_rescues(sides[1])
	_predictions(sides[1], region)
	_seasons(sides[0], region)
	_from_fishing(sides[0], region)
	_funding(_content)
	_content.add_child(_backup_card())


## The story so far: its scenes and chapters, to play again (StoryScreen).
func _story() -> void:
	var box := VBoxContainer.new()
	box.name = "Story"
	box.add_theme_constant_override("separation", 6)
	box.add_child(_words("The story so far", 1.25, HEAD_INK))
	var strip := FilmStrip.new()
	strip.show_scenes(Vector2(288, 180) if _tall else Vector2(208, 130), _font - 2)
	strip.picked.connect(func(id: StringName) -> void:
		close()
		get_tree().call_group("story_screen", "tell", id))
	box.add_child(strip)
	_content.add_child(box)


## How healthy the island is, and what goes into it: a picture and a bar each.
func _health(into: Container, region: RegionData) -> void:
	if region.health.is_empty():
		return
	var health := IslandHealth.of(get_tree(), region)
	var box := _section(into, "Health_" + region.id)
	var top := _row(box)
	top.add_child(_picture(region.map_icon, 3.2))
	var names := _stack(top)
	names.add_child(_words(region.display_name, 1.35, HEAD_INK))
	names.add_child(_words("island health", 0.9, SOFT_INK))
	var percent := _words("%d%%" % roundi(health * 100.0), 1.9)
	percent.size_flags_horizontal = Control.SIZE_SHRINK_END
	percent.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(percent)
	box.add_child(_bar(health, 0.9))
	for factor: HealthFactor in region.health:
		var row := _row(box)
		row.add_child(_picture(_factor_picture(factor), 2.0))
		var lines := _stack(row)
		lines.add_theme_constant_override("separation", 3)
		var said := IslandHealth.describe(get_tree(), region, factor).split(": ", true, 1)
		var words := _row(lines)
		words.add_child(_words(said[0], 0.95))
		if said.size() > 1:  # (the bar shows how far off full it is: no "10 for full health")
			var value := said[1].get_slice(" (", 0) if "health" in said[1].get_slice(" (", 1) else said[1]
			if value.length() > 20:  # (a longer one gets the line below to itself)
				lines.add_child(_words(value, 0.85, SOFT_INK))
			else:
				var amount := _words(value, 0.95, SOFT_INK)
				amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				amount.size_flags_stretch_ratio = 0.35 if value.length() < 9 else 0.8
				words.add_child(amount)
		lines.add_child(_bar(IslandHealth.score(get_tree(), region, factor), 0.45))


func _factor_picture(factor: HealthFactor) -> Texture2D:
	match factor.kind:
		&"clean":
			return _picture_in("items/%s" % (factor.target if factor.target != &"" else &"plastic_bottle"))
		&"kelp":
			return _picture_in("plants/giant_kelp")
		&"eco":
			return _picture_in(ECO_PICTURES.get(factor.target, "animals/%s" % factor.target))
	return _picture_in("animals/%s" % factor.target)


## An island's objective: each goal ticked or how far along it is, then what it gave.
func _objective(into: Container, region: RegionData) -> void:
	if region.goals.is_empty():
		return
	var done := Fleet.objective_done(region)
	var box := _section(into, "Objective_" + region.id, region.objective)
	for goal: ObjectiveGoal in region.goals:
		var met := done or Fleet.goal_met(goal)
		var row := _row(box)
		row.add_child(_tick(met))
		var lines := _stack(row)
		var at := _how_from(goal.text)
		lines.add_child(_words(goal.text.left(at), 1.0, SOFT_INK if met else INK))
		if at < goal.text.length() and not met:
			var how := goal.text.substr(at + 2)
			how = how.trim_suffix(")") if goal.text[at] == " " else how
			lines.add_child(_words(how.left(1).to_upper() + how.substr(1), 0.85, SOFT_INK))
		if goal.amount > 1 and not met:
			lines.add_child(_words("%d / %d" % [Fleet.progress(goal), goal.amount], 0.95, SOFT_INK))
			lines.add_child(_bar(float(Fleet.progress(goal)) / goal.amount, 0.45))
	var found := Fleet.discovery(region.discovery)
	if found:
		var row := _row(box)
		row.add_child(_picture(found.icon, 3.0, not done))
		var lines := _stack(row)
		lines.add_child(_words(found.display_name if done else "Something special to find", 1.0, HEAD_INK))
		lines.add_child(_words(found.description if done else "Finish this to find it, and to build your ship.", 0.9, SOFT_INK))


## Where a goal's text goes on from what to do to how ("Gather shed kelp: each morning..."): said small.
static func _how_from(text: String) -> int:
	var at := text.length()
	for mark: String in [": ", " ("]:
		if text.contains(mark) and (mark == ": " or text.ends_with(")")):
			at = mini(at, text.find(mark))
	return at


func _squid(into: Container, region: RegionData) -> void:
	var eco := IslandHealth.ecosystem(get_tree(), region)
	if not (eco and eco.has_method("squid_hunt") and eco.squid_hunt()):
		return
	var row := _row(_section(into, "SquidSteps", "Finding the giant squid"))
	row.add_child(_picture(_picture_in("animals/giant_squid"), 3.0, true))
	row.add_child(_words(eco.squid_hint()))  # (Bram says it too)


## The young animal in the ranger's care, and the ones they've released (their own stories).
func _rescues(into: Container) -> void:
	var caring := Rescues.in_care()
	if caring and not Rescues.is_named():
		caring = null
	if not caring and Rescues.done.is_empty():
		return
	var box := _section(into, "Rescues", "Your rescues")
	if caring:
		_rescue_row(box, caring, Rescues.pet_name(), "In your care: day %d of %d" % [Rescues.day_now(), caring.days])
	for id in Rescues.done:
		var rescue := Rescues.rescue(id)
		if not rescue:
			continue
		var was: Dictionary = Rescues.done[id]
		var note := "Released %s, %s" % [GameClock.when_text(int(was.get("day", 1))), Rescues.shape_text(float(was.get("shape", 0.7)))]
		var seen: Array = was.get("seen", [])
		if not seen.is_empty():
			note += ". Seen since near: %s" % ", ".join(seen.map(func(r: String) -> String:
				return (DataFiles.res("res://data/regions/%s.tres" % r) as RegionData).display_name))
		_rescue_row(box, rescue, was.get("name", ""), note)


func _rescue_row(box: Container, rescue: RescueData, called: String, note: String) -> void:
	var row := _row(box)
	row.add_child(light_tile(_picture(rescue.species.picture(), 2.6)))
	var lines := _stack(row)
	lines.add_child(_words(called, 1.2, HEAD_INK))
	lines.add_child(_words(note, 0.9, SOFT_INK))


## Predict, then watch: the ranger's guesses here, and what really happened (no score).
func _predictions(into: Container, region: RegionData) -> void:
	var list := People.predictions(region.id)
	if list.is_empty():
		return
	var box := _section(into, "Predictions", "Your guesses")
	for one in list:
		var row := _row(box)
		var face := light_tile(TalkBox.face(one.person, _font * 3.0))
		face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(face)
		var lines := _stack(row)
		lines.add_child(_words(one.question))
		lines.add_child(_words("You said: %s" % one.guess, 0.95, HEAD_INK))
		lines.add_child(_words(one.outcome if one.outcome != "" else "Still watching...", 0.95, SOFT_INK))


## The island's seasonal moments (data/seasons/): when, and whether the ranger has seen one.
func _seasons(into: Container, region: RegionData) -> void:
	var here := SeasonEvent.all().filter(func(e: SeasonEvent) -> bool: return e.region == region.id)
	if here.is_empty():
		return
	var box := _section(into, "Seasons", "Through the year")
	for event: SeasonEvent in here:
		var seen := Fleet.has_flag(StringName("seen_%s" % event.id))
		var row := _row(box)
		row.add_child(_picture(_picture_in("animals/%s" % event.species), 3.0, not seen))
		var lines := _stack(row)
		lines.add_child(_words(event.title, 1.1, HEAD_INK))
		var when := _words("On now!" if event.is_on() else event.when_text(), 0.95, (SEASON_COLOURS[event.season] as Color).darkened(0.25))
		lines.add_child(when)
		if seen:
			lines.add_child(_words(event.fact, 0.9, SOFT_INK))


## The fish of this island's waters (Fishing), once one's been caught: a dark shape for the others; tap one to
## read about it.
func _from_fishing(into: Container, region: RegionData) -> void:
	var list := Fishing.all("fish").filter(func(c: CatchData) -> bool: return region.id in c.islands)
	var caught := list.filter(func(c: CatchData) -> bool: return Fleet.has_flag(c.flag()))
	if caught.is_empty():
		return
	var box := _section(into, "Fish", "Fish you've caught: %d of %d" % [caught.size(), list.size()])
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	box.add_child(row)
	var about := _words("Tap one to read about it.", 0.9, SOFT_INK)
	for one: CatchData in list:
		var is_caught := one in caught
		var tile := VBoxContainer.new()
		tile.name = ("Caught_%s" if is_caught else "Fish_%s") % one.id
		tile.add_child(light_tile(_picture(one.picture, 4.2, not is_caught)))
		var label := _words(one.display_name if is_caught else "?", 0.85)
		label.custom_minimum_size.x = _font * 4.6
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.add_child(label)
		if is_caught:
			_tappable(tile, func() -> void: about.text = one.fact)
		row.add_child(tile)
	box.add_child(about)


func _funding(into: Container) -> void:
	var box := _section(into, "Funding", "Ways to earn funding")
	var ways := GridContainer.new()
	ways.columns = 1 if _tall else 3
	ways.add_theme_constant_override("h_separation", 18)
	ways.add_theme_constant_override("v_separation", 10)
	box.add_child(ways)
	for way: Array in WAYS:
		var row := _row(ways)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(_picture(_picture_in(way[0]), 2.8))
		row.add_child(_words(way[1], 0.95))


## Backing up progress as a save code (see SaveGame.export_code).
func _backup_card() -> Control:
	var panel := PanelContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(_words("Keep your progress safe", 1.25, HEAD_INK))
	box.add_child(_words("Copy your save code into a notes app now and then. Load it if your progress is ever lost, or on another device.", 0.95))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var status := Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var copy := BuildMode._big_button("Copy save code", Color("3f8a4a"))
	copy.custom_minimum_size.x = 210
	copy.pressed.connect(func() -> void: status.text = _copy_code())
	row.add_child(copy)
	_code_status = status
	var paste := BuildMode._big_button("Load save code", Color("2a78a8"))
	paste.custom_minimum_size.x = 210
	row.add_child(paste)
	# After Load: a way to start over instead (asks first: a second tap). On the web it's in the
	# load box itself (WebCodeBox), so the button here is only for other platforms.
	var fresh := BuildMode._big_button("Start a new game", Color("b5533c"))
	fresh.custom_minimum_size.x = 380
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


# --- Animals and plants ---

## Every one of `all` as a tile, island by island (coldest first), with how many are found.
func _all_tiles(all: Array, is_found: Callable, tile: Callable) -> void:
	var found := all.filter(func(one: Resource) -> bool: return is_found.call(one.id)).size()
	var top := _row(_content)
	var count := _words("%d of %d found" % [found, all.size()], 1.25, HEAD_INK)
	count.size_flags_horizontal = Control.SIZE_FILL
	count.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(count)
	var bar := _bar(float(found) / all.size(), 0.8, Color("e0b13e"))
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(bar)
	var toggle := CheckButton.new()
	toggle.name = "OnlyFound"
	toggle.text = "Only found"
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.set_pressed_no_signal(only_found)
	toggle.toggled.connect(func(on: bool) -> void:
		only_found = on
		refresh.call_deferred())
	top.add_child(toggle)
	var unknown := HFlowContainer.new()
	unknown.name = "StillToFind"
	unknown.add_theme_constant_override("h_separation", 8)
	unknown.add_theme_constant_override("v_separation", 8)
	for region: RegionData in Regions.coldest_first():  # (each island's together: the owner)
		var here := all.filter(func(one: Resource) -> bool: return one.island == region.id)
		var shown := here.filter(func(one: Resource) -> bool: return not only_found or is_found.call(one.id))
		if shown.is_empty():
			continue
		if not Regions.is_discovered(region):  # (no name, and not how many islands: each is a surprise)
			for one: Resource in shown:
				unknown.add_child(tile.call(one, false))
			continue
		var heading := _row(_content)
		heading.name = "Island_" + String(region.id)
		heading.add_child(_picture(region.map_icon, 1.9))
		heading.add_child(_words(region.display_name, 1.25, HEAD_INK))
		var got := _words("%d of %d" % [here.filter(func(one: Resource) -> bool: return is_found.call(one.id)).size(), here.size()], 1.0, SOFT_INK)
		got.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		heading.add_child(got)
		var tiles := GridContainer.new()
		tiles.columns = 3 if _tall else 5
		tiles.add_theme_constant_override("h_separation", 10)
		tiles.add_theme_constant_override("v_separation", 10)
		_content.add_child(tiles)
		for one: Resource in shown:
			tiles.add_child(tile.call(one, true))
		for i in tiles.columns - shown.size():  # (a short row's tiles stay as wide as the others)
			var gap := Control.new()
			gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE  # (a finger here still slides the page)
			tiles.add_child(gap)
	if unknown.get_child_count() > 0:
		_content.add_child(_words("Further away, still to find", 1.25, HEAD_INK))
		_content.add_child(unknown)
	else:
		unknown.free()


## A species' tile: its picture (a dark shape until it's photographed), its name, a dot for each photo
## moment. Tap it for its page.
func _entry(animal: AnimalData, known: bool) -> Control:
	var found := Journal.in_journal(animal.id)
	if not known and not found:
		return _unknown("Entry_" + animal.id)
	var name_now := animal.display_name if found else ("Spotted: no photo yet" if Journal.has(animal.id) else "???")
	var tile := _tile("Entry_" + animal.id, animal.picture(), name_now, found)
	if found:
		tile.get_child(0).add_child(_dots(animal))
		_tappable(tile, open_animal.bind(animal).call_deferred)
	return tile


func _plant_entry(plant: PlantData, known: bool) -> Control:
	var found := Journal.has_plant(plant.id)
	if not known and not found:
		return _unknown("Plant_" + plant.id)
	var tile := _tile("Plant_" + plant.id, plant.picture, plant.display_name if found else "???", found)
	if found:
		_tappable(tile, _open_page.bind(plant).call_deferred)
	return tile


## Something on an island that hasn't been found yet: a small blank.
func _unknown(id: String) -> Control:
	var mark := _words("?", 1.3, SOFT_INK)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.custom_minimum_size = Vector2.ONE * _font * 2.2
	var tile := light_tile(mark)
	tile.name = id
	tile.modulate.a = 0.6
	return tile


func _tile(id: String, picture: Texture2D, title: String, found: bool) -> Control:
	var panel := PanelContainer.new()
	panel.name = id
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	box.add_child(light_tile(_picture(picture, 5.0, not found)))
	var label := _words(title, 0.95, INK if found else SOFT_INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(label)
	if not found:
		panel.self_modulate = Color(1, 1, 1, 0.55)
	return panel


## A dot for every photo moment of `animal`, gold once it's caught (and one more, with a ring, for the bonus).
func _dots(animal: AnimalData) -> Control:
	var colours: Array[Color] = []
	for moment: PhotoMoment in animal.moments:
		var caught := Journal.has_moment(animal.id, moment.id)
		if caught or not moment.bonus:
			colours.append((Color("d0402e") if moment.bonus else Color("e0a92e")) if caught else Color(0, 0, 0, 0.16))
	var dots := Control.new()
	dots.name = "Moments"
	dots.custom_minimum_size.y = _font * 0.8
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.draw.connect(func() -> void:
		var apart := _font * 0.85
		for i in colours.size():
			dots.draw_circle(Vector2(dots.size.x / 2.0 + (i - (colours.size() - 1) / 2.0) * apart, dots.size.y / 2.0), _font * 0.28, colours[i]))
	return dots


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


## The top of an animal's or a plant's page: back, its picture, its name and what it does.
func _page_top(back_text: String, picture: Texture2D, title: String, role: String) -> VBoxContainer:
	var back := BuildMode._big_button("‹  " + back_text, Color("2a78a8"))
	back.name = "Back"
	back.custom_minimum_size = Vector2(_font * 9.0, 48)
	back.add_theme_font_size_override("font_size", _font + 1)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void:
		page = null
		refresh.call_deferred())  # (not while the button is still handling its press)
	_content.add_child(back)
	var head := _row(_content)
	head.add_child(light_tile(_picture(picture, 8.0)))
	var names := _stack(head)
	names.add_child(_words(title, 1.6, HEAD_INK))
	if role != "":
		names.add_child(_words(role))
	return names


## An animal's own page: its photo moments, then what it's like in real life.
func _animal_page(animal: AnimalData) -> void:
	var names := _page_top("All animals", animal.picture(), animal.display_name, animal.role)
	var chips := HFlowContainer.new()
	chips.name = "Notes"
	chips.add_theme_constant_override("h_separation", 8)
	names.add_child(chips)
	for one: Array in [["Photos", Journal.photos(animal.id)], ["Helped", Journal.helped_count(animal.id)], ["Litter found", Journal.gifts(animal.id)],
			["Nests", Journal.nests(animal.id)], ["Hatchlings", Journal.hatched_count(animal.id)]]:
		if one[1] > 0:
			chips.add_child(_chip("%s: %d" % one))
	if not animal.moments.is_empty():
		_section(_content, "Moments", "Photo moments").add_child(_album(animal))
	var sides := _columns()
	var life := _section(sides[0], "RealLife", "In real life")
	if Journal.has_observed(animal.id):
		life.add_child(_words("Home", 0.9, SOFT_INK))
		life.add_child(_words(animal.habitat))
		life.add_child(_words("Food", 0.9, SOFT_INK))
		life.add_child(_words(animal.diet))
	else:
		life.add_child(_words("Watch one quietly to learn where it lives and what it eats."))
	var facts := _section(sides[1], "Facts", "Did you know?")
	for fact in [animal.fact, animal.photo_fact, animal.help_fact]:
		if fact != "":
			var row := _row(facts)
			row.add_child(_dot(TAB_COLOURS[ANIMALS]))
			row.add_child(_words(fact, 0.95))


func _plant_page(plant: PlantData) -> void:
	_page_top("All plants", plant.picture, plant.display_name, plant.role)
	var sides := _columns()
	_section(sides[0], "RealLife", "Where it grows").add_child(_words(plant.habitat))
	_section(sides[1], "Facts", "Did you know?").add_child(_words(plant.fact, 0.95))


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
		label.add_theme_font_size_override("font_size", roundi(_font * 0.85))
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
	label.add_theme_font_size_override("font_size", roundi(_font * 0.85))
	label.add_theme_color_override("font_color", Color("ffd27a"))
	cell.add_child(label)
	return cell


# --- Pieces of a page (sizes in letters: `_font`) ---

## Two columns side by side, or one twice (upright).
func _columns() -> Array[Container]:
	var row := _row(_content)
	row.add_theme_constant_override("separation", 12)
	var list: Array[Container] = []
	for i in 1 if _tall else 2:
		list.append(_stack(row))
		list[i].size_flags_vertical = Control.SIZE_FILL
		list[i].add_theme_constant_override("separation", 12)
	if _tall:
		list.append(list[0])
	return list


## A card on the page, with a heading; returns what goes in it.
func _section(into: Container, id: String, heading := "") -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.name = id
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	panel.add_child(box)
	if heading != "":
		box.add_child(_words(heading, 1.25, HEAD_INK))
	into.add_child(panel)
	return box


func _row(into: Container) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	into.add_child(row)
	return row


func _stack(into: Container) -> VBoxContainer:
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	into.add_child(stack)
	return stack


func _words(text: String, size := 1.0, colour := INK) -> Label:
	var label := Label.new()
	label.text = text.replace(" %", "\u00a0%")  # (never a % alone on the next line)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.add_theme_font_size_override("font_size", roundi(_font * size))
	label.add_theme_color_override("font_color", colour)
	return label


## `texture` in a square `letters` wide; `dark`: only its shape (not found yet).
func _picture(texture: Texture2D, letters: float, dark := false) -> TextureRect:
	var side := _font * letters
	var picture := TextureRect.new()
	picture.texture = texture
	picture.custom_minimum_size = Vector2(side, side)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# (big building pictures shrink smoothly; the small animals keep their pixels)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if texture and texture.get_width() > side * 1.6 else CanvasItem.TEXTURE_FILTER_NEAREST
	if dark:
		picture.modulate = Color(0, 0, 0, 0.5)
	return picture


## The picture of something in the game: "animals/<id>", "items/<id>"... (data/), or a file.
static func _picture_in(what: String) -> Texture2D:
	if what.begins_with("res://"):
		return DataFiles.res(what)
	var path := "res://data/%s.tres" % what
	if not ResourceLoader.exists(path):
		return null
	var data: Resource = DataFiles.res(path)
	if data is AnimalData:
		return (data as AnimalData).picture()
	for field: String in ["icon", "picture", "menu_texture", "texture"]:
		if data.get(field) is Texture2D:
			return data.get(field)
	return null


## A bar filled to `value` (0..1), red to green unless it has a colour of its own.
func _bar(value: float, letters: float, colour := Color.TRANSPARENT) -> Control:
	var full := clampf(value, 0.0, 1.0)
	var bar := Control.new()
	bar.custom_minimum_size.y = maxf(_font * letters, 6.0)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		var room := Rect2(Vector2.ZERO, bar.size)
		bar.draw_rect(room, Color("4a3f2c"))
		bar.draw_rect(room.grow(-2), Color("cdbf9c"))
		bar.draw_rect(Rect2(Vector2(2, 2), Vector2((bar.size.x - 4) * full, bar.size.y - 4)), colour if colour.a > 0.0 else HealthGauge.colour_at(full)))
	return bar


## A round tick box: green and ticked once it's done.
func _tick(done: bool) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2.ONE * _font * 1.5
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.draw.connect(func() -> void:
		var r := box.size.x / 2.0
		box.draw_circle(Vector2(r, r), r, Color("4a3f2c"))
		box.draw_circle(Vector2(r, r), r - 2.0, Color("58a85c") if done else Color("f3ead2"))
		if done:
			box.draw_polyline(PackedVector2Array([Vector2(r * 0.55, r), Vector2(r * 0.9, r * 1.4), Vector2(r * 1.5, r * 0.6)]), Color.WHITE, _font * 0.18))
	return box


func _dot(colour: Color) -> Control:
	var dot := Control.new()
	dot.custom_minimum_size = Vector2.ONE * _font * 0.6
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.draw.connect(func() -> void: dot.draw_circle(Vector2(_font * 0.3, _font * 0.75), _font * 0.24, colour))
	return dot


func _chip(text: String) -> Control:
	var chip := PanelContainer.new()
	var round := StyleBoxFlat.new()
	round.bg_color = Color("d3e3dd")
	round.set_corner_radius_all(12)
	round.content_margin_left = 10
	round.content_margin_right = 10
	round.content_margin_top = 3
	round.content_margin_bottom = 3
	chip.add_theme_stylebox_override("panel", round)
	var label := _words(text, 0.9)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	chip.add_child(label)
	return chip
