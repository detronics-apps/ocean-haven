extends SceneTree
## The day's round: by day the islands' people stand at their usual spot and now and then go for a
## little walk and come back; at dusk they walk home, go in, and then their windows light up; at night
## there's nobody to talk to (the goal line says so); in the morning they come out again. Buildings'
## lights come on in the evening, go out by midnight, come on before dawn and go out when it's light;
## recycling centres stay dark with their doors shut. The ranger carries a lantern after dark. The
## birds sing at dawn, the tune is gone late at night and the sea is louder.
## Run: godot --headless --path . --script res://tests/test_night.gd --quit-after 200000

var _failed := false
var _clock: Node


func _initialize() -> void:
	await process_frame
	seed(4)
	_clock = root.get_node("GameClock")
	var people := root.get_node("People")
	people.restore({"met": ["maya", "tom"]})
	var world: Node = load("res://scenes/world/ocean_world.tscn").instantiate()
	root.add_child(world)
	for i in 3:
		await process_frame
	var build: Node = world.get_node("BuildMode")
	var house: Node = build.add_building(load("res://data/buildings/house.tres"), Vector2i(-6, -6))
	var centre: Node = build.add_building(load("res://data/buildings/recycling_centre.tres"), Vector2i(-10, -6))
	var dock: Node = build.add_building(load("res://data/buildings/dock.tres"), Vector2i(-1, 6))
	var player: Node2D = world.get_node("Player")
	var maya: Node2D = world.get_node("Person_maya")
	var tom: Node2D = world.get_node("Person_tom")
	player.global_position = Vector2(-300, -100)  # (out of their way)

	# --- By day ---
	await _at(12.0)
	var spot: Vector2 = maya.usual_spot()
	_expect(maya.global_position == spot and not maya.indoors and not tom.indoors, "by day they're at their usual spots")
	for dark: String in ["recycling_centre", "recycling_centre_2", "recycling_centre_3", "source/box_return_depot", "source/net_return_point"]:
		var at := "res://assets/buildings/%s" % dark
		_expect(not ResourceLoader.exists(at + "_lit.png") and ResourceLoader.exists(at + "_shut.png"), "nobody there at night: shut, no lights (%s)" % dark)
	_expect(not house.lights.is_lit() and not player.get_node("Lantern").visible, "no lights by day")
	var furthest := 0.0
	var off_land := 0
	maya._stand = 0.0
	for i in 1500:  # (a walk, seen in fast time: the clock stands still)
		_clock.time_of_day = 0.5
		maya._process(0.1)
		furthest = maxf(furthest, maya.global_position.distance_to(spot))
		if not load("res://scripts/world/terrain.gd").walkable(self, maya.global_position):
			off_land += 1
	_expect(furthest > 24.0 and furthest < 220.0, "Maya goes for little walks (up to %d px from her spot)" % furthest)
	_expect(off_land == 0, "never on the water")
	maya._stand = 1000.0
	for i in 400:
		maya._process(0.1)
		if maya.global_position.distance_to(spot) < 1.0:
			break
		maya._stand = minf(maya._stand, 0.0)
	_expect(maya.global_position.distance_to(spot) < 1.0, "and comes back to it")
	maya._stand = 0.0
	maya._process(1.0)
	player.global_position = maya.global_position + Vector2(30, 0)
	var stopped := maya.global_position
	for i in 20:
		maya._process(0.1)
	_expect(maya.global_position == stopped and not maya.actions().is_empty(), "with the ranger near they stop and can be talked to")
	player.global_position = Vector2(-300, -100)

	# --- Dusk: home they go, and then the light comes on ---
	await _at(18.4)
	_expect(not maya.indoors and player.get_node("Lantern")._light != null, "still out at dusk")
	_clock.time_of_day = 19.4 / 24.0
	maya._seen_at = _clock.now()  # (no jump: the evening just went by)
	tom._seen_at = _clock.now()
	maya._check = 0.0
	maya._process(0.1)
	_expect(not maya.indoors and maya._going_in, "at dusk Maya sets off home")
	var tent: Node = maya._place.get_node("Lights")
	tent._look = 0.0
	tent._process(0.1)
	_expect(not tent.is_lit(), "their tent is dark until they're in")
	for i in 200:
		maya._process(0.1)
		tom._process(0.1)
	await create_timer(0.6).timeout
	_expect(maya.indoors and tom.indoors and not maya._look.visible, "and goes in")
	tent._look = 0.0
	tent._process(0.1)
	_expect(tent.is_lit(), "then the tent lights up")
	player.global_position = maya.global_position + Vector2(20, 10)
	_expect(maya.actions().is_empty() and maya.info_line() == "Maya is in for the night", "nobody to talk to at the door (%s)" % maya.info_line())
	_expect(people.goal_text(&"home_island").begins_with("Sleep first"), "the goal line says to come back (%s)" % people.goal_text(&"home_island"))
	await _at(20.5)
	_expect(house.lights.is_lit() and player.get_node("Lantern").visible, "houses are lit, and the ranger carries a lantern")
	_expect(centre.lights._door.visible and not centre.lights.is_lit() and centre.lights.texture == null, "the recycling centre is shut and dark")
	_expect(dock.lights == null, "docks have no lights")

	# --- Late: everything's dark but the lighthouse ---
	await _at(1.0)
	_expect(not house.lights.is_lit() and not tent.is_lit(), "late at night the houses are dark")
	_expect(tom.get_node("Lamp")._light.enabled and tom._place.get_node("Lights").is_lit(), "only the lighthouse is on")
	_expect(player.get_node("Lantern").visible, "and the ranger's lantern")

	# --- Morning ---
	player.global_position = Vector2(-300, -100)
	await _at(5.9)
	_expect(house.lights.is_lit() and tent.is_lit() and maya.indoors, "before dawn the lights come on again")
	_clock.time_of_day = 6.5 / 24.0
	maya._seen_at = _clock.now()
	maya._check = 0.0
	maya._process(0.1)
	_expect(not maya.indoors and maya.global_position.distance_to(maya._door()) < 4.0, "in the morning Maya comes out of the tent")
	for i in 100:
		maya._process(0.1)
	_expect(maya.global_position.distance_to(spot) < 1.0, "and walks to the usual spot")
	# (somewhere far to be that day, like the party table: round the lagoon, never over it)
	var toms: Vector2 = tom.usual_spot()
	tom._usual = maya._usual + Vector2(0, -56)
	tom._come_out()
	off_land = 0
	for i in 1500:
		tom._check = 99.0
		tom._process(0.1)
		if not load("res://scripts/world/terrain.gd").walkable(self, tom.global_position):
			off_land += 1
	_expect(off_land == 0 and tom.global_position.distance_to(tom._usual) < 1.0 and toms.distance_to(tom._usual) > 400.0, "Tom walks round the lagoon, never on the water (%d steps wet)" % off_land)
	await _at(9.0)
	_expect(not house.lights.is_lit() and not player.get_node("Lantern").visible and not centre.lights._door.visible, "by day it's all out, and the centre is open")

	# --- Slept through: in bed at 6, then out they come ---
	_clock.time_of_day = 0.9
	_clock.sleep_until_morning()
	maya._check = 0.0
	maya._process(0.1)
	_expect(maya.indoors, "the ranger wakes before they're up")

	# --- A damaged house is dark; someone whose work moved goes home there ---
	house.damaged = true
	await _at(20.5)
	_expect(not house.lights.is_lit(), "a storm-damaged house stays dark")
	await _at(12.0)
	var station: Node = build.add_building(load("res://data/buildings/marine_rescue_station.tres"), Vector2i(4, -8))
	await _at(12.0)
	_expect(maya._home == station and maya.usual_spot().distance_to(station.global_position) < 120.0, "Maya's by the station now")
	await _at(20.5)
	_expect(maya.indoors and station.lights.is_lit(), "and at night in it, with the lights on")

	# --- Every island's people can get in and out ---
	for person: Node2D in get_nodes_in_group("people"):
		_expect(person._door().distance_to(person.usual_spot()) < 110.0, "%s's door is close by (%d px)" % [person.data.short_name, person._door().distance_to(person.usual_spot())])

	# --- The sounds of the day ---
	var sound := root.get_node("Sound")
	var heard := func(hour: float) -> Array:
		_clock.time_of_day = hour / 24.0
		return [snappedf(sound.daytime(), 0.01), snappedf(sound.birdsong(), 0.01), snappedf(sound.sea_db(), 0.1)]
	var noon: Array = heard.call(13.0)
	var evening: Array = heard.call(20.5)
	var late: Array = heard.call(2.0)
	var dawn: Array = heard.call(7.0)
	_expect(noon == [1.0, 0.0, 0.0], "midday: the tune, no birds (%s)" % [noon])
	_expect(evening[0] < 0.5 and evening[0] > 0.2 and evening[2] > 2.0, "evening: thinner, more sea (%s)" % [evening])
	_expect(late[0] == 0.0 and late[1] == 0.0 and late[2] == 5.0, "late: only the hum and the sea (%s)" % [late])
	_expect(dawn[1] == 1.0 and dawn[2] < 0.0, "dawn: the birds (%s)" % [dawn])
	for track: Resource in sound.get("_tracks").values():
		_expect(track.dawn_birds.size() == 2 and track.dawn_birds.all(func(b: Resource) -> bool: return b != null), "%s has its birds" % track.region)

	if not _failed:
		print("PASS")
	quit(1 if _failed else 0)


## Jumps to `hour` and lets everyone look at the clock.
func _at(hour: float) -> void:
	_clock.time_of_day = 0.5 if hour != 12.0 else 0.4
	for person in get_nodes_in_group("people"):
		person._seen_at = -1.0
		person._check = 0.0
	_clock.time_of_day = hour / 24.0
	for person in get_nodes_in_group("people"):
		person._process(0.01)
	for i in 2:
		await process_frame
	for lights in root.find_children("Lights", "HouseLights", true, false):
		lights._look = 0.0
		lights._process(0.01)


func _expect(ok: bool, what: String) -> void:
	print("%s: %s" % [what, "ok" if ok else "FAILED"])
	_failed = _failed or not ok
