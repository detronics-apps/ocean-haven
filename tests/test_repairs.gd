extends SceneTree
## What the ranger can mend (data/repairs/): one thing an island, broken at first (the well: not there at all); one Fix button
## beside it until it's done, whether or not its hint-giver has told about it (the owner); without the
## wood, or with a boat in the way, the button says so; mended it
## stays mended, also after loading: walkways are walked on, Bram's lamp shines, people fetch water
## from the well (the Reef's pontoon goes round: test_pontoon.gd). The pond under the well stays water.
## Run: godot --headless --path . --script res://tests/test_repairs.gd --quit-after 200000

const SAVE := "user://test_repairs.json"
var _failed := false
var _fleet: Node
var _terrain: GDScript


func _initialize() -> void:
	await process_frame
	seed(3)
	_fleet = root.get_node("Fleet")
	_terrain = load("res://scripts/world/terrain.gd")
	var people := root.get_node("People")
	var inventory := root.get_node("Inventory")
	var funding := root.get_node("Funding")
	var clock := root.get_node("GameClock")
	clock.time_of_day = 0.5
	var world := await _world()
	var player: Node2D = world.get_node("Player")
	var spots := get_nodes_in_group("repairs")
	var regions := {}
	for spot in spots:
		regions[spot.data.region] = true
	_expect(spots.size() == 6 and regions.size() == 6, "one thing to mend on every island")
	_expect(spots.filter(func(s: Node) -> bool: return s.data.new_thing).map(func(s: Node) -> StringName: return s.data.id) == [&"well"], "only the well is built new")

	# --- Where they are ---
	for spot in spots:
		for cell: Vector2i in spot.data.deck:
			_expect(_terrain.at(self, _terrain.centre_of(cell)) == "water", "%s's planks go over water %s" % [spot.data.id, cell])
			_expect(not _terrain.walkable(self, _terrain.centre_of(cell)), "%s can't be walked on yet" % spot.data.id)
		for cell: Vector2i in spot.data.takes:
			for other in get_nodes_in_group("plants") + get_nodes_in_group("reef_patches"):
				_expect(_terrain.cell_of(other.global_position) != cell, "%s: nothing grows at %s" % [spot.data.id, cell])
		var stands := false  # somewhere to stand on foot, near enough for the button
		for x in range(-2, 3):
			for y in range(-2, 3):
				var at: Vector2 = spot.global_position + Vector2(x, y) * 24.0
				stands = stands or (_terrain.walkable(self, at) and at.distance_to(spot.global_position) < spot.RANGE)
		_expect(stands, "%s can be reached on foot" % spot.data.id)
		_expect(spot.info_line().length() <= 60 and "%s mended" % spot.data.display_name != "", "short line")

	# --- Each one: told about, paid for, mended ---
	for spot in spots:
		var data: Resource = spot.data
		var who: Resource
		for person in people.all():
			if person.id == data.person:
				who = person
		_expect(who != null and who.region == data.region and who.role == &"hint", "%s: its island's hint-giver tells about it" % data.id)
		player.global_position = spot.global_position
		inventory.restore({}, {})
		funding.restore({"balance": 500})
		var button := "%s %s" % ["Build" if data.new_thing else "Fix", data.short_name]
		var offered := func() -> bool: return spot.actions().size() == 1 and spot.actions()[0].label == button
		_expect(not spot.is_asked() and offered.call() and not spot._news.visible, "%s: the button is there before anyone's told about it" % data.id)
		if data.new_thing:
			_expect(spot._picture.texture == null and not spot._bucket.visible, "no trace of the %s before it's built" % data.id)
		people.restore({"met": [who.id], "heard": ["tom/rod"]})
		var topic: Resource
		for one in who.topics:
			if one.id == StringName("mend_%s" % data.id):
				topic = one
		_expect(topic != null and topic.aside and topic.once and topic.marks == data.asked_flag(), "%s's ask gives the button" % who.short_name)
		_expect(people._holds(topic, who, false) == (data.id != &"well"), "%s: the well waits for the first turtle area" % data.id)
		people._told(who, topic)
		_expect(spot.is_asked() and offered.call() and spot.info_line().contains("needs") and spot.info_line().length() <= 60, "without wood: the line says what it needs: %s" % spot.info_line())
		spot.mend()
		_expect(not spot.is_mended() and funding.balance == 500, "%s: and nothing's fixed or paid" % data.id)
		inventory.restore({"wood": data.wood}, {})
		var actions: Array = spot.actions()
		_expect(actions.size() == 1 and actions[0].label == "%s %s" % ["Build" if data.new_thing else "Fix", data.short_name], "one button for the %s" % data.short_name)
		if not data.deck.is_empty():  # not with a boat where the planks go
			var boat: Node2D = world.get_node("Boat")
			var was := boat.global_position
			boat.global_position = _terrain.centre_of(data.deck[0])
			spot.mend()
			_expect(offered.call() and "boat" in spot.info_line() and not spot.is_mended() and inventory.available(&"wood") == data.wood, "%s: not with a boat in the way" % data.id)
			boat.global_position = was
		(actions[0].do as Callable).call()
		_expect(spot.is_mended() and inventory.available(&"wood") == 0 and funding.balance == 500 - data.funding, "%s is mended and paid for" % data.id)
		_expect(spot.actions().is_empty() and spot.info_line() == "", "and never asks again")
		for cell: Vector2i in data.deck:
			_expect(_terrain.walkable(self, _terrain.centre_of(cell)), "%s: the ranger can walk on it" % data.id)
		var thanks: Resource
		for one in who.topics:
			if one.id == StringName("mended_%s" % data.id):
				thanks = one
		_expect(thanks != null and people._holds(thanks, who, false) and not people._holds(topic, who, false), "%s says what it means to them" % who.short_name)
		await process_frame

	# --- Mended without being asked: nobody asks for it afterwards, and they still notice ---
	people.restore({"met": spots.map(func(s: Node) -> String: return String(s.data.person)), "heard": ["tom/rod"]})
	for spot in spots:
		for person in people.all():
			if person.id == spot.data.person:
				var said: Resource = people._aside(person)
				_expect(said != null and said.id == StringName("mended_%s" % spot.data.id), "%s thanks the ranger, never asked (%s)" % [person.short_name, said.id if said else "-"])

	# --- The pond stays a pond; nothing's built, dug or filled there ---
	for cell in [Vector2i(10, 3), Vector2i(10, 4)]:
		_expect(_terrain.at(self, _terrain.centre_of(cell)) == "water", "the pond is still there under the well")
		_expect(world.find_child("SandShovel", true, false)._blocked(cell), "and can't be filled in")

	# --- Bram's lamp ---
	clock.time_of_day = 0.95
	var bram: Node2D = world.get_node("Person_bram")
	var tom: Node2D = world.get_node("Person_tom")
	bram._show_lamp()
	_expect(bram._lamp.visible and bram._place.texture == bram.data.place, "mended, Bram's lighthouse shines")
	_fleet.unmark(&"mended_lighthouse_lamp")
	bram._show_lamp()
	_expect(not bram._lamp.visible and bram._place.texture == bram.data.place_broken and not bram._lights.lamp, "before, it's dark")
	tom._show_lamp()
	_expect(tom._lamp.visible, "Tom's always shines")
	_fleet.mark(&"mended_lighthouse_lamp")
	bram._show_lamp()

	# --- Fetching water ---
	clock.time_of_day = 0.5
	player.global_position = Vector2(-300, -100)
	people.restore({"met": ["maya", "tom"]})
	for who_id in ["maya", "tom"]:
		var someone: Node2D = world.get_node("Person_" + who_id)
		someone._settle()
		someone._be_there()
		_expect(someone._go_for_water(), "%s knows the way to the well" % who_id)
		var drew := false
		var carried := false
		for i in 6000:
			someone._walk(0.1)
			if someone._has_water and not drew:
				drew = true
				_expect(someone.global_position.distance_to(world.get_node("Repair_well").global_position) < 48.0, "draws it at the well")
				someone._stand = 0.0
				someone._stretch_legs()
			carried = carried or (someone._has_water and not someone._way.is_empty())
			if drew and someone._way.is_empty():
				break
		_expect(drew and carried and someone.global_position.distance_to(someone.usual_spot()) < 4.0 and not someone._has_water, "%s carries it home" % who_id)

	# --- Saved ---
	var save := root.get_node("SaveGame")
	player.global_position = _terrain.centre_of(Vector2i(140, -2))  # (at the end of the jetty)
	save.save_to(world, SAVE)
	root.remove_child(world)
	world.free()
	_fleet.restore({})
	world = await _world()
	_expect(not world.get_node("Repair_jetty").is_mended(), "a new game starts broken again")
	_expect(not _terrain.walkable(self, _terrain.centre_of(Vector2i(140, -2))), "with no planks")
	root.get_node("Regions").call("discover", load("res://data/regions/kelp_forest.tres")) if root.has_node("Regions") else load("res://scripts/world/regions.gd").discover(load("res://data/regions/kelp_forest.tres"))
	save.load_from(world, SAVE)
	for spot in get_nodes_in_group("repairs"):
		_expect(spot.is_mended() and (spot.data.mended.is_empty() or spot._picture.texture == spot.data.mended[0]), "%s is still mended after loading" % spot.data.id)
		for cell: Vector2i in spot.data.deck:
			_expect(_terrain.walkable(self, _terrain.centre_of(cell)), "%s: still walked on" % spot.data.id)
	DirAccess.remove_absolute(SAVE)

	print("FAIL" if _failed else "PASS: repairs")
	quit(1 if _failed else 0)


func _world() -> Node:
	var world: Node = load("res://scenes/world/ocean_world.tscn").instantiate()
	root.add_child(world)
	for i in 3:
		await process_frame
	return world


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		print("FAIL: ", what)
