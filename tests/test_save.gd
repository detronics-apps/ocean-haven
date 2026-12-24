extends SceneTree
## Save, "restart" (wipe everything), load into a fresh world: inventory,
## discoveries, collected litter, built sanctuary, positions and boat all come
## back. A damaged save is set aside as .bad, never overwritten.
## Run: godot --headless --path . --script res://tests/test_save.gd

const PATH := "user://test_save.json"

# Autoloads looked up at runtime: --script compiles before autoloads exist.
var _save: Node
var _inventory: Node
var _journal: Node
var _failed := false


func _initialize() -> void:
	root.get_node("People")._met[&"tom"] = true  # (the first turtle only shows once Tom is met)
	await process_frame  # let the tree start, so added worlds get _ready()
	_save = root.get_node("SaveGame")
	_inventory = root.get_node("Inventory")
	_journal = root.get_node("Journal")
	for f in [PATH, PATH + ".bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))

	# --- Play a bit, then save ---
	var world := _new_world()
	load("res://scripts/animals/arrivals.gd").restore(world, ["Dolphin1", "Dolphin3", "Crab2"])  # the pod and crabs of a recovered island
	_inventory.add(load("res://data/items/plastic_bottle.tres"), 7)
	_journal.discover(load("res://data/animals/green_turtle.tres"))
	_journal.restore(_journal.ids(), _journal.details().merged({"arrived_days": [["kelp_forest", 7]], "now_days": [["home_island", 9]], "chapters": ["mangrove_coast", "kelp_forest"]}, true))
	var debris := world.get_node("Debris1")
	_save.mark_collected(debris)
	debris.free()
	var build_mode := world.get_node("BuildMode")
	build_mode.start(load("res://data/buildings/tent.tres"), true)
	_expect(build_mode.place_at(Vector2i(-1, -1)), "pitched the tent")
	_inventory.restore(_inventory.to_dict(), {"wood": 6})  # in a Ranger House
	# An Exploration Ship at a dock, and one an older version moored with no dock.
	var ship: Resource = load("res://data/buildings/expedition_boat.tres")
	build_mode.add_building(load("res://data/buildings/dock.tres"), Vector2i(-1, 6))
	build_mode.add_building(load("res://data/buildings/dock.tres"), Vector2i(-2, 5))
	build_mode.add_building(ship, Vector2i(-3, 6))
	var kelp_mooring: Vector2 = load("res://data/regions/kelp_forest.tres").boat_mooring
	build_mode.add_building(ship, Vector2i((kelp_mooring / 32.0).floor()) + Vector2i(-2, 1))
	build_mode.add_building(load("res://data/buildings/turtle_protection_area.tres"), Vector2i(14, -1))
	_expect(_inventory.take(5) and _inventory.use(&"wood", 2), "built the sanctuary (2 wood; and used 5 of the 7 bottles on something else)")
	var area: Node = get_nodes_in_group("buildings").filter(func(b: Node) -> bool: return b.data.id == &"turtle_protection_area")[0]
	area.add_funds(25)
	area.tier = 2
	area.built_day = 3
	area.damaged = true  # by a storm
	var events := root.get_node("RareEvents")
	events.warn(load("res://data/events/coastal_storm.tres"))
	var turtle_data: Resource = load("res://data/animals/green_turtle.tres")
	var nest: Node2D = load("res://scenes/animals/nest.tscn").instantiate()
	nest.set("species", turtle_data)
	nest.set("laid_at", 3.9)
	nest.set("protected_until", 5.5)
	nest.set("storm_hit", true)
	nest.position = Vector2(300, 0)
	world.add_child(nest)
	var baby: Node2D = load("res://scenes/animals/animal.tscn").instantiate()
	baby.set("data", turtle_data)
	baby.set("young", true)
	baby.position = Vector2(-500, 100)
	world.add_child(baby)
	var grown: Node2D = load("res://scenes/animals/animal.tscn").instantiate()
	grown.set("data", turtle_data)
	grown.set("born_at", 1.5)  # hatched here and grown up
	grown.set("last_nest_day", 3)
	grown.set("home_radius", 200.0)
	grown.position = Vector2(-560, 200)
	world.add_child(grown)
	root.get_node("Funding").restore({"balance": 100})
	var missions := root.get_node("Missions")
	missions.send(load("res://data/missions/turtle_monitoring.tres"), load("res://data/regions/home_island.tres"))
	root.get_node("Funding").restore({"balance": 77})
	world.get_node("Dolphin1").tangle(load("res://data/items/fishing_line.tres"))  # caught by litter left about
	world.get_node("GreenTurtle").injure()  # hurt by a storm
	var kelp_bed: Node2D = world.get_node("KelpIsland/Ecosystem/Kelp3")
	kelp_bed.health = 0.77
	kelp_bed.urchins = 4.0
	var cut_tree: Node = world.get_node("StarterIsland/Palm3")
	_save.mark_cut(cut_tree)
	cut_tree.free()
	world.get_node("LitterSpawner").spawn_at(load("res://data/items/plastic_bag.tres"), Vector2(-700, -300), true)
	(world.get_node("Player") as Node2D).global_position = Vector2(-100, 50)
	(world.get_node("Boat") as Node2D).global_position = Vector2(16, 300)
	world.get_node("Boat").restore_aboard()
	var clock := root.get_node("GameClock")
	clock.day = 4
	clock.time_of_day = 0.8
	var profile := root.get_node("RangerProfile")
	profile.set_choice("hair", 3)
	profile.finish_creation()
	var regions: GDScript = load("res://scripts/world/regions.gd")
	var kelp: Resource = load("res://data/regions/kelp_forest.tres")
	regions.discover(kelp)
	var fleet := root.get_node("Fleet")
	var home: Resource = load("res://data/regions/home_island.tres")
	fleet.complete(home)
	fleet.install(&"salvaged_sonar_core")
	fleet.complete(kelp)
	fleet.install(&"kelp_fibre")
	fleet.add_count(&"shed_kelp", 3)
	root.get_node("Journal").discover_plant(load("res://data/plants/giant_kelp.tres"))
	var arctic: Resource = load("res://data/regions/arctic_ocean.tres")
	regions.discover(arctic)  # without the Cargo Module: locked again on loading
	missions._done["home_island/rescue_boat"] = 3
	world.get_node("MangroveIsland/Ecosystem").set("_silt", {Vector2i(6, 1): 0.6})
	world.get_node("HookIsland/Ecosystem/Sector3").knowledge = 0.45
	world.get_node("HookIsland/Ecosystem/Sector5").dive_marked = true
	world.get_node("PolarIsland/Ecosystem").set("_season", 1.25)
	load("res://scripts/player/controlled_body.gd").water_until = 7.5
	var people := root.get_node("People")
	people.restore({})
	people.talk(load("res://data/people/tom.tres"))
	(people.get("_guesses") as Dictionary)["maya/guess_nest"] = "A turtle will nest!"
	(people.get("_observed") as Dictionary)["bram/noise_light"] = 2
	people.finish_talk()
	root.get_node("Rescues").restore({"current": {"id": "home_turtle", "name": "Milo", "since": 2.0, "stage": 1, "cared": -1},
		"storm_count": {"kelp_otter": 1}, "storm_waiting": ["mangrove_flamingo"]})
	_inventory.picked[&"foam_box"] = 4
	_inventory.picked_on[&"kelp_forest"] = 12
	load("res://scripts/ui/camera_zoom.gd").set_level(1.4)
	root.get_node("Sound").load_state({"music": 0.3, "sounds": 0.5, "muted": true})
	var echo: Resource = load("res://data/activities/echo_dive.tres")
	root.get_node("Activities").restore({"done": ["echo_dive"], "bests": {"echo_dive": {"0": 21.5}}})
	root.get_node("Activities").reached(echo, 1, 1234.0)
	var clues := root.get_node("Clues")
	clues.restore({"o1_turtles": {"open": 2, "ev": ["caught"]}, "s4a_sources": {"open": 3, "ev": ["rings", "foam"], "done": 4, "text": "Litter doesn't come from nowhere."},
		"_seen": ["o1_turtles"]})
	_expect(clues.unseen() == 1, "one card on the Clue Board not looked at yet: the Journal shows a dot")
	var picked_before: Dictionary = _inventory.picked.duplicate()
	_expect(_save.save_to(world, PATH), "saved")
	load("res://scripts/player/controlled_body.gd").water_until = -1.0
	world.free()

	# --- "Restart": empty state, fresh world, load ---
	regions.restore([])
	fleet.restore({})
	missions.restore({})
	events.restore({})
	root.get_node("People").restore({})
	root.get_node("Rescues").restore({})
	_inventory.restore({})
	_inventory.litter_collected = 0
	_inventory.picked.clear()
	_inventory.picked_on.clear()
	load("res://scripts/ui/camera_zoom.gd").set_level(1.0)
	root.get_node("Sound").load_state({})
	root.get_node("Activities").restore({})
	clues.restore({})
	_journal.restore([])
	clock.day = 1
	clock.time_of_day = 0.3
	profile.restore({}, false)
	root.get_node("Funding").restore({})
	world = _new_world()
	_expect(_save.load_from(world, PATH), "loaded")
	_expect(profile.look["hair"] == 3 and profile.created, "avatar look restored")
	_expect(clues.is_open(&"o1_turtles") and clues.is_answered(&"s4a_sources") and not clues.is_answered(&"o1_turtles")
		and clues.statement(clues.card(&"s4a_sources")) == "Litter doesn't come from nowhere.", "Clue Board restored (open, answered, its statement)")
	_expect(clues.unseen() == 1, "which cards were looked at is kept")
	clues.mark_seen()
	_expect(clues.unseen() == 0, "looking at the board clears the dot")
	clues.restore({"o1_turtles": {"open": 2}})
	_expect(clues.unseen() == 0, "an older save: what's already on the board counts as seen")
	_expect(root.get_node("Funding").balance == 77, "funding restored")
	_expect(world.get_node("StarterIsland/Palm3").is_queued_for_deletion(), "a cut-down tree stays cut down")
	_expect(clock.day == 4 and absf(clock.time_of_day - 0.8) < 0.01, "day and time restored")
	_expect(_inventory.count(&"plastic_bottle") == 2, "inventory restored (2 bottles)")
	_expect(_inventory.stored(&"wood") == 4, "stored wood restored (6 - 2 for the sanctuary)")
	_expect(_journal.has(&"green_turtle"), "discovery restored")
	_expect(_journal.arrived_day(load("res://data/regions/kelp_forest.tres")) == 7, "the day the ranger first got to an island")
	_expect(_journal.chapter_number(&"mangrove_coast") == 2 and _journal.chapter_number(&"kelp_forest") == 3, "the islands' chapters, in the order they were found")
	_expect(_journal.now_day(load("res://data/regions/home_island.tres")) == 9, "the day an island's now picture was taken")
	_expect(regions.is_discovered(kelp) and not regions.is_discovered(load("res://data/regions/deep_sea.tres")),
		"discovered islands restored")
	_expect(world.get_node("Debris1").is_queued_for_deletion(), "collected litter stays gone")
	_expect(_inventory.litter_collected == 7, "litter collected ever restored (%d)" % _inventory.litter_collected)
	_expect(is_equal_approx(load("res://scripts/ui/camera_zoom.gd").level, 1.4), "the zoom is restored")
	load("res://scripts/ui/camera_zoom.gd").set_level(1.0)
	var sound := root.get_node("Sound")
	_expect(is_equal_approx(sound.music_volume, 0.3) and is_equal_approx(sound.sound_volume, 0.5) and sound.muted,
		"the sound settings are restored (music, sounds, muted)")
	sound.load_state({})
	var activities := root.get_node("Activities")
	_expect(activities.story_done(echo) and is_equal_approx(activities.best(echo, 0), 21.5) and is_equal_approx(activities.best_depth(echo, 1), 1234.0),
		"activities restored: story done, best times, deepest dives")
	var otter: Resource = load("res://data/activities/otter_dive.tres")
	activities.restore({"done": ["otter_dive"], "bests": {"otter_dive": {"0": 20.0}}, "most": {"otter_dive": {"0/urchins": 9.0, "0/seconds": 80.0}}})
	_expect(activities.story_done(otter) and activities.best(otter, 0) == INF and activities.most(otter, 0, "urchins") == 0.0,
		"old Otter Dive records (endless levels, a 5-urchin story time) start fresh; the story stays done")
	activities.restore({"done": ["otter_dive"], "bests": {"otter_dive": {"0": 40.0}}, "most": {"otter_dive": {"0/urchins": 10.0}}})
	_expect(is_equal_approx(activities.best(otter, 0), 40.0), "new Otter Dive records are kept")
	activities.restore({"done": ["otter_dive"], "granted": {"otter_dive": 7}})
	var granted: Dictionary = activities.to_dict().granted
	_expect(int(granted.get("otter_dive", 0)) == 7, "the day each activity's research grant was last paid is saved")
	activities.restore({})
	_expect(_inventory.picked_on.get(&"kelp_forest", 0) == 12, "litter picked up per island restored (Regions.helped)")
	_expect(_inventory.picked == picked_before, "litter picked up per kind restored (%s)" % [_inventory.picked])
	_expect(fleet.is_installed(&"kelp_fibre") and fleet.level() == 2 and fleet.objective_done(home), "objectives and fleet upgrades restored")
	_expect(fleet.count_of(&"shed_kelp") == 3, "gathered shed kelp restored")
	_expect(root.get_node("Journal").has_plant(&"giant_kelp"), "plants found are restored")
	_expect(not regions.is_discovered(arctic), "an island found without the upgrade it needs is locked again")
	_expect(missions.active != null and missions.active.id == &"turtle_monitoring", "a mission that's out is still out")
	_expect(missions.times_done(load("res://data/missions/rescue_boat.tres"), home) == 3, "how often each mission has run is restored")
	_expect(is_equal_approx(world.get_node("MangroveIsland/Ecosystem").silt_of(Vector2i(6, 1)), 0.6), "silt in the Mangrove Coast's channels is restored")
	_expect(is_equal_approx(world.get_node("HookIsland/Ecosystem/Sector3").knowledge, 0.45) and world.get_node("HookIsland/Ecosystem/Sector5").dive_marked,
		"how well the Deep Sea's dark areas are known, and the area marked for a dive, are restored")
	_expect(is_equal_approx(world.get_node("PolarIsland/Ecosystem").get("_season"), 1.25), "the Polar Ocean's ice season is restored")
	_expect(is_equal_approx(load("res://scripts/player/controlled_body.gd").water_until, 7.5), "the ranger's water is restored")
	_expect(root.get_node("People").has_met(load("res://data/people/tom.tres")), "the people the ranger has met are remembered")
	_expect(root.get_node("People").predictions(&"home_island").size() == 1, "the ranger's predictions are remembered")
	_expect(int((root.get_node("People").get("_observed") as Dictionary).get("bram/noise_light", 0)) == 2, "how often people have mentioned each observation is remembered")
	_expect(root.get_node("Rescues").pet_name() == "Milo", "the young animal in the ranger's care is remembered")
	_expect(root.get_node("Rescues").storm_count.get(&"kelp_otter") == 1 and &"mangrove_flamingo" in root.get_node("Rescues")._storm_waiting,
		"storm rescues (cared for, and waiting) are remembered")
	var caught: Node = world.get_node_or_null("Dolphin1")
	_expect(caught != null and world.get_node_or_null("Crab2") != null, "animals that arrived are back")
	_expect(caught.tangled and caught.tangle_item.id == &"fishing_line", "an animal caught again is still caught")
	var cells := {}
	for b in get_nodes_in_group("buildings"):
		if b.data.id in [&"tent", &"turtle_protection_area"]:
			cells[b.data.id] = b.cell
	_expect(cells == {&"tent": Vector2i(-1, -1), &"turtle_protection_area": Vector2i(14, -1)},
		"buildings restored where they were placed")
	var ships := get_nodes_in_group("buildings").filter(func(b: Node) -> bool: return b.data.id == &"expedition_boat")
	_expect(ships.size() == 1 and ships[0].cell == Vector2i(-3, 6), "an Exploration Ship with no dock is removed on loading; the docked one stays")
	var restored_area: Node = get_nodes_in_group("buildings").filter(func(b: Node) -> bool: return b.data.id == &"turtle_protection_area")[0]
	_expect(restored_area.tier == 2 and restored_area.capacity() == 5 and restored_area.built_day == 3,
		"upgrade tier and build day restored")
	_expect(restored_area.get_node("Sprite2D").texture == restored_area.data.tier_textures[1], "and its tier's picture")
	_expect(restored_area.damaged and events.is_coming(), "storm damage and a coming storm are saved")
	_expect(restored_area.pending_funds == 25,
		"uncollected donations restored")
	var nests := get_nodes_in_group("nests")
	_expect(nests.size() == 1 and nests[0].position == Vector2(300, 0) and is_equal_approx(nests[0].laid_at, 3.9),
		"nest restored")
	_expect(is_equal_approx(nests[0].protected_until, 5.5) and nests[0].storm_hit, "its protection and storm damage restored")
	_expect(world.get_node("GreenTurtle").injured, "a hurt animal is still hurt after loading (until rescued)")
	var kelp_back: Node2D = world.get_node("KelpIsland/Ecosystem/Kelp3")
	_expect(is_equal_approx(kelp_back.health, 0.77) and is_equal_approx(kelp_back.urchins, 4.0), "the Kelp Forest's beds are restored")
	var babies := get_nodes_in_group("animals").filter(func(a: Node) -> bool: return a.young)
	_expect(babies.size() == 1 and babies[0].position.distance_to(Vector2(-500, 100)) < 1.0, "hatchling restored")
	var grown_ups := get_nodes_in_group("animals").filter(func(a: Node) -> bool: return not a.young and is_equal_approx(a.born_at, 1.5))
	_expect(grown_ups.size() == 1 and grown_ups[0].position.distance_to(Vector2(-560, 200)) < 1.0
		and grown_ups[0].last_nest_day == 3 and grown_ups[0].home_radius == 200.0, "a grown-up hatchling restored (still grown up)")
	var washed_in := get_nodes_in_group("debris").filter(func(d: Node) -> bool: return d.spawned)
	_expect(washed_in.size() == 1 and washed_in[0].position == Vector2(-700, -300)
		and washed_in[0].item.id == &"plastic_bag", "washed-in litter restored")
	_expect((world.get_node("Player") as Node2D).global_position == Vector2(-100, 50), "ranger position restored")
	_expect((world.get_node("Boat") as Node2D).global_position == Vector2(16, 300), "boat position restored")
	_expect(world.get_node("Boat").controlled and not world.get_node("Player").visible, "still aboard")
	world.free()

	# --- A save code round-trips, even with line breaks pasted in; junk is refused ---
	var text := FileAccess.get_file_as_string(PATH)
	var code: String = _save.encode(text)
	_expect(code.begins_with("BH1:") and code.length() < text.length(), "save code is compact")
	_expect(_save.decode(code.insert(20, "\n ")) == text, "save code decodes to the save")
	_expect(_save.decode("BH1:hello") == "" and _save.decode("hello") == "", "junk code refused")
	# Copied from a phone or a notes app: extra text, quotes, line breaks, odd spaces, a stray dot.
	var messy := "My code: \"" + code.substr(0, 60) + "\u00a0\n" + code.substr(60, 40) + "\u200b " + code.substr(100) + "\"."
	_expect(_save.decode(messy) == text and _save.code_problem(messy) == "", "a messy paste still loads")
	_expect(_save.code_problem(code.substr(0, code.length() / 2)).contains("cut off"), "half a code: 'it looks cut off'")
	_expect(_save.code_problem("hello").contains("isn't a BlueHaven save code"), "not a code at all: says so")

	# --- An older save: a ship built before its island's objective was done is removed (its
	# funding returned), and islands it found are locked again; the ranger goes home ---
	fleet.restore({})
	regions.restore([])
	root.get_node("Funding").restore({"balance": 0})
	world = _new_world()
	build_mode = world.get_node("BuildMode")
	build_mode.add_building(load("res://data/buildings/dock.tres"), Vector2i(-1, 6))
	build_mode.add_building(load("res://data/buildings/dock.tres"), Vector2i(-2, 5))
	build_mode.add_building(ship, Vector2i(-3, 6))
	regions.discover(kelp)
	world.get_node("Boat").restore_ashore()
	(world.get_node("Player") as Node2D).global_position = kelp.arrival
	_expect(_save.save_to(world, PATH), "saved an older-style game")
	world.free()
	regions.restore([])
	root.get_node("Funding").restore({"balance": 0})
	world = _new_world()
	_expect(_save.load_from(world, PATH), "loaded it")
	ships = get_nodes_in_group("buildings").filter(func(b: Node) -> bool: return b.data.id == &"expedition_boat")
	_expect(ships.is_empty() and root.get_node("Funding").balance == ship.cost_funding,
		"the unearned ship is gone and its funding returned (%d)" % root.get_node("Funding").balance)
	_expect(not regions.is_discovered(kelp), "the Kelp Forest must be explored again")
	_expect((world.get_node("Player") as Node2D).global_position == home.arrival, "the ranger is back home")
	world.free()

	# --- A damaged save is kept aside, not overwritten ---
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("{ not json")
	file.close()
	world = _new_world()
	_expect(not _save.load_from(world, PATH), "damaged save not loaded")
	_expect(FileAccess.file_exists(PATH + ".bad") and not FileAccess.file_exists(PATH), "damaged save kept as .bad")
	world.free()

	# --- An older save past its first year: Ocean Day is the next time the hand comes round ---
	world = _new_world()
	root.get_node("GameClock").day = 103
	root.get_node("Fleet").restore({})
	_save.save_to(world, PATH)
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	(old["people"] as Dictionary).erase("party_day")  # (saved before there was one)
	var rewrite := FileAccess.open(PATH, FileAccess.WRITE)
	rewrite.store_string(JSON.stringify(old))
	rewrite.close()
	world.free()
	world = _new_world()
	root.get_node("GameClock").day = 1
	root.get_node("People").party_day()
	_expect(_save.load_from(world, PATH) and root.get_node("People").party_day() == 121,
		"day 103 in an older save: Ocean Day is day 121 (%d)" % root.get_node("People").party_day())
	world.free()

	# --- "Start a new game" (the website's button): the save is thrown away ---
	world = _new_world()
	_expect(_save.save_to(world, PATH) and FileAccess.file_exists(PATH), "(a save to start over from)")
	_save.erase(PATH)
	_expect(not FileAccess.file_exists(PATH) and not _save.load_from(world, PATH), "a new game: the save is gone, nothing to load")
	# The Journal's save code card: after Load, a "Start a new game" button that asks first.
	var card: Control = world.get_node("JournalScreen").call("_backup_card")
	var fresh: Button = card.find_child("NewGame", true, false)
	var load_button: Button = card.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Load save code")[0]
	_expect(fresh != null and not fresh.visible, "no new-game button until Load is pressed")
	load_button.pressed.emit()
	fresh.pressed.emit()
	_expect(fresh.visible and fresh.text.begins_with("Tap again"), "after Load: Start a new game, which asks first (a second tap)")
	card.free()
	world.free()

	for f in [PATH, PATH + ".bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	if not _failed:
		print("PASS")
	quit(1 if _failed else 0)


func _new_world() -> Node:
	var world: Node = load("res://scenes/world/ocean_world.tscn").instantiate()
	root.add_child(world)
	return world



func _expect(ok: bool, what: String) -> void:
	print("%s: %s" % [what, "ok" if ok else "FAILED"])
	_failed = _failed or not ok
