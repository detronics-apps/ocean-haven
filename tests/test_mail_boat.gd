extends SceneTree
## The mail boat (MailBoat, Funding.mail): each morning it brings a quarter of what visitors left on
## the islands the ranger isn't on; the rest waits there, and the ranger's own island is as before.
## Run: godot --headless --path . --script res://tests/test_mail_boat.gd --quit-after 200000

var _failed := false


func _initialize() -> void:
	await process_frame
	var funding := root.get_node("Funding")
	var clock := root.get_node("GameClock")
	var world: Node = load("res://scenes/world/ocean_world.tscn").instantiate()
	root.add_child(world)
	for i in 3:
		await process_frame
	clock.time_of_day = 0.4
	var player: Node2D = world.get_node("Player")
	var home: Resource = load("res://data/regions/home_island.tres")
	var kelp: Resource = load("res://data/regions/kelp_forest.tres")
	var build: Node = world.get_node("BuildMode")
	var area: Node = build.add_building(load("res://data/buildings/turtle_protection_area.tres"), Vector2i(14, -1))
	world.get_node("GreenTurtle").set("home_area", area)
	var visitors: int = area.visitors_today()
	_expect(visitors > 0, "the turtle area has visitors (%d)" % visitors)

	player.global_position = home.arrival
	funding._on_new_day(2)
	_expect(funding.mail == 0 and area.pending_funds == visitors, "on that island: it all waits at the building")
	area.pending_funds = 0
	player.global_position = kelp.arrival
	funding._on_new_day(3)
	_expect(funding.mail == roundi(visitors * 0.25) and area.pending_funds == visitors - funding.mail,
		"on another island: a quarter goes by mail (%d), the rest waits (%d)" % [funding.mail, area.pending_funds])
	funding.mail = 40
	var saved: Dictionary = funding.to_dict()
	funding.restore(saved)
	_expect(funding.mail == 40, "post on its way is saved")

	var before: int = funding.balance
	var boat: Node2D = world.get_node("MailBoat")
	for region: Resource in load("res://scripts/world/regions.gd").all():
		boat.set_out(region)
		_expect(boat.visible and boat._to.distance_to(region.arrival) < 300.0,
			"%s: it comes in to %d px from the landing" % [region.display_name, boat._to.distance_to(region.arrival)])
	boat.set_out(kelp)
	for i in 400:
		boat._process(0.1)
		if boat.state == 0:
			break
	_expect(funding.balance == before + 40 and funding.mail == 0, "it brings the post ashore")
	_expect(not boat.visible, "and sails off again")

	if _failed:
		quit(1)
		return
	print("PASS")
	quit()


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		push_error("FAIL: " + what)
	print(("ok   " if ok else "FAIL ") + what)
