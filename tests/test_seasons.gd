extends SceneTree
## Seasons: a 60-day year of four 15-day seasons that starts in late winter (days 1-3), so spring
## begins on day 4. Players see a clock with four colours (SeasonClock), never a day or year number.
## Sea turtles nest every night in spring while their areas have room (4-6 hatch), every 3 nights the
## rest of the year (1-2 hatch); wild mothers come ashore too on spring nights; a night slept through
## still happens (NestingNights).
## Run: godot --headless --path . --script res://tests/test_seasons.gd --quit-after 300000

var _failed := false


func _initialize() -> void:
	root.get_node("People")._met[&"tom"] = true  # (the first turtle only shows once Tom is met)
	await process_frame
	var clock := root.get_node("GameClock")
	var world: Node = load("res://scenes/world/ocean_world.tscn").instantiate()
	root.add_child(world)
	await process_frame

	# --- The calendar ---
	for one: Array in [[1, "winter", 13], [3, "winter", 15], [4, "spring", 1], [18, "spring", 15], [19, "summer", 1],
			[34, "autumn", 1], [49, "winter", 1], [60, "winter", 12], [61, "winter", 13], [64, "spring", 1]]:
		_expect(String(clock.season(one[0])) == one[1] and clock.day_of_season(one[0]) == one[2],
			"day %d: %s, its day %d (%s %d)" % [one[0], one[1], one[2], clock.season(one[0]), clock.day_of_season(one[0])])
	_expect(clock.next_season_start(&"spring", 5.5) == 64 and clock.next_season_start(&"spring", 0.5) == 4
		and clock.next_season_start(&"summer", 5.5) == 19 and clock.next_season_start(&"winter", 5.5) == 49, "when the next season starts")
	_expect(clock.when_text(2) == "in late winter" and clock.when_text(12) == "in your first spring"
		and clock.when_text(61) == "in your first winter" and clock.when_text(70) == "in your second spring", "a day in words")
	clock.time_of_day = 0.0
	clock.day = 1
	_expect(clock.year_turn() == 0.0, "the year starts at the top")
	clock.day = 31
	_expect(is_equal_approx(clock.year_turn(), 0.5), "half a year on: half way round")
	clock.day = 61
	_expect(clock.year_turn() == 0.0 and clock.year() == 2, "a full year: back at the top")
	clock.time_of_day = 0.4
	clock.day = 25
	await process_frame
	await process_frame
	var hud: Node = world.get_node("HUD")
	_expect((hud.get("_funding") as Label).text == str(root.get_node("Funding").balance) and hud.get_node("SeasonClock").visible
		and not hud.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.is_visible_in_tree() and l.text.contains("25")),
		"the HUD shows the funding beside a coin, and the clock: no day number")
	# --- The clock's middle: the sun comes up on the left, is highest at midday, goes down on the right ---
	var dial: GDScript = load("res://scripts/ui/season_clock.gd")
	_expect(dial.in_sky(6.5).x < -10.0 and absf(dial.in_sky(12.25).x) < 1.0 and dial.in_sky(18.0).x > 10.0
		and dial.in_sky(12.25).y < dial.in_sky(8.0).y and dial.in_sky(12.25).y < dial.in_sky(17.0).y, "the sun crosses the clock from left to right")
	_expect(not dial.sun_up(22.0) and dial.in_sky(19.0).x < -10.0 and absf(dial.in_sky(0.25).x) < 1.0 and dial.in_sky(5.5).x > 10.0, "then the moon")
	_expect(clock.morning_text() == "A summer morning", "waking up: %s" % clock.morning_text())

	# --- Turtles nest most in spring ---
	var turtle_data: Resource = load("res://data/animals/green_turtle.tres")
	var turtle: Node = world.get_node("GreenTurtle")
	clock.day = 10
	_expect(turtle.nest_interval() == 3, "no room: in spring she nests every 3 days")
	clock.day = 50
	_expect(turtle.nest_interval() == 12, "the rest of the year only every 12 days")
	_expect(turtle.mature(), "the island's own turtle can nest")

	# --- Young: grown on the 7th day, nesting as soon as they're grown ---
	clock.day = 5
	var young: Node2D = load("res://scenes/animals/animal.tscn").instantiate()
	young.set("data", turtle_data)
	young.set("young", true)
	young.set("born_at", 5.0)
	young.position = Vector2(-500, 100)
	world.add_child(young)
	_expect(is_equal_approx(turtle_data.grow_days, 6.0), "hatchlings are grown on their 7th day")
	young.grow_up()
	clock.day = 20
	_expect(young.mature(), "grown, it can nest too (no waiting for the next spring)")

	# --- A spring nest hatches 4-6: those with room stay, the rest swim off ---
	clock.day = 6
	var area: Node = world.get_node("BuildMode").add_building(load("res://data/buildings/turtle_protection_area.tres"), Vector2i(14, -1))
	clock.day = 50
	_expect(turtle.nest_interval() == 3, "a protection area with room: every 3 nights, outside spring")
	clock.day = 6
	_expect(turtle.nest_interval() == 1, "and every night in spring")
	var babies := func() -> Array:
		return get_nodes_in_group("animals").filter(func(a: Node) -> bool: return a.data == turtle_data and a.young and a.born_at > 5.5)
	var nest: Node2D = load("res://scenes/animals/nest.tscn").instantiate()
	nest.set("species", turtle_data)
	nest.set("laid_at", 5.0)
	nest.position = area.global_position
	nest.set("mother", turtle)
	world.add_child(nest)
	await process_frame
	_expect(turtle.nest_interval() > 1, "her own nest hasn't hatched yet: she waits for it before nesting again")
	nest.set("mother", null)
	_expect(turtle.nest_interval() == 1, "another turtle's nest doesn't hold her back")
	nest.set("mother", turtle)
	var room: int = load("res://scripts/animals/nest.gd").island_room(nest, turtle_data)
	nest.hatch()
	var hatched: Array = babies.call()
	var stayed: int = hatched.filter(func(a: Node) -> bool: return not a.leaving).size()
	_expect(room > 0 and hatched.size() in [4, 5, 6] and stayed == mini(room, hatched.size()),
		"%d hatchlings (4-6 from a spring nest): %d stay in the room there is (%d), the rest swim off" % [hatched.size(), stayed, room])
	for baby: Node in hatched:
		baby.free()
	var hit: Node2D = load("res://scenes/animals/nest.tscn").instantiate()
	hit.set("species", turtle_data)
	hit.set("laid_at", 5.0)
	hit.set("storm_hit", true)
	hit.position = area.global_position
	world.add_child(hit)
	await process_frame
	hit.hatch()
	hatched = babies.call()
	_expect(hatched.size() == 1 and hatched[0].leaving, "a storm-hit nest: its one hatchling is swept out to sea")

	hatched[0].free()
	var late: Node2D = load("res://scenes/animals/nest.tscn").instantiate()
	late.set("species", turtle_data)
	late.set("laid_at", 25.0)
	late.position = area.global_position
	world.add_child(late)
	await process_frame
	_expect(late.hatch() in [1, 2], "a summer nest: 1-2 hatch")
	for baby: Node in babies.call():
		baby.free()

	# --- A spring night slept through: the wild mothers and the island's own turtle have nested ---
	young.free()
	var player: Node2D = world.get_node("Player")
	player.global_position = area.global_position + Vector2(-60, 0)
	turtle.restore_freed()
	turtle.last_nest_day = 0
	clock.day = 10
	clock.time_of_day = 0.80
	var nests := func() -> Array: return get_nodes_in_group("nests").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	world.get_node("NestingNights").dusk()
	var wild := func() -> Array: return get_nodes_in_group("animals").filter(func(a: Node) -> bool:
		return String(a.name).begins_with("WildMother") and not a.is_queued_for_deletion())
	_expect(wild.call().size() == 3, "at dusk in spring 3 wild mothers come in from the sea (%d)" % wild.call().size())
	world.get_node("NestingNights").dusk()
	_expect(wild.call().size() == 3, "only once a night")
	clock.sleep_until_morning()
	await process_frame
	_expect(wild.call().is_empty() and nests.call().size() == 4, "by morning all 4 have nested, and the wild ones are gone (%d nests)" % nests.call().size())
	clock.time_of_day = 0.80
	clock.sleep_until_morning()
	await process_frame
	var racing: Array = babies.call()
	_expect(racing.size() >= 16 and racing.size() <= 25, "the ranger wakes to %d hatchlings racing for the sea" % racing.size())
	_expect(nests.call().size() == 3 + (1 if turtle.last_nest_day == 11 else 0), "and to that night's new nests (%d)" % nests.call().size())
	clock.time_of_day = 0.80
	for i in 6:
		clock.sleep_until_morning()
		clock.time_of_day = 0.80
	_expect(babies.call().filter(func(a: Node) -> bool: return a.leaving).size() <= 24, "never more than 24 heading out at once")
	clock.day = 40
	for nest_left: Node in nests.call():
		nest_left.free()
	world.get_node("NestingNights").dusk()
	_expect(wild.call().is_empty(), "no wild mothers in autumn")

	if not _failed:
		print("PASS")
	quit(1 if _failed else 0)


func _expect(ok: bool, what: String) -> void:
	print("%s: %s" % [what, "ok" if ok else "FAILED"])
	_failed = _failed or not ok
