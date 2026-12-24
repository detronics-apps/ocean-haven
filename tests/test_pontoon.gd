extends SceneTree
## Leilani's pontoon (Pontoon): mended, it goes round the Reef's lagoon by itself and lies a few seconds
## at every island; the ranger walks on and off at each and is never left in the water; it never goes over
## sand (also new sand in its way), waits for the ranger's boat and nudges empty ones aside; the line
## comes along when fishing from it; Leilani and Kai ride it once round and go home; saved on the way.
## Run: godot --headless --path . --script res://tests/test_pontoon.gd --quit-after 200000

const SAVE := "user://test_pontoon.json"
var _failed := false
var _terrain: GDScript
var _pontoon: Node2D
var _player: CharacterBody2D
## Checked every step while the ranger is about: never off the boards and the land, never over sand.
var _watch := true


func _initialize() -> void:
	await process_frame
	seed(5)
	# 20 times as fast, in the phone's 30 steps a second.
	Engine.time_scale = 20.0
	Engine.physics_ticks_per_second = 600
	Engine.max_physics_steps_per_frame = 40
	_terrain = load("res://scripts/world/terrain.gd")
	var fleet := root.get_node("Fleet")
	var clock := root.get_node("GameClock")
	var people := root.get_node("People")
	var world := await _world()
	clock.set_process(false)
	clock.time_of_day = 0.45
	fleet.restore({"completed": [], "found": ["mangrove_resin"], "installed": ["mangrove_resin"], "flags": [], "counts": {}})  # (what the Reef takes)
	load("res://scripts/world/regions.gd").discover(load("res://data/regions/tropical_reef.tres"))
	physics_frame.connect(_check)
	var stops: int = _pontoon.data.stops.size()
	_expect(stops == 8, "a stop at every island of the ring and the two little ones in the lagoon")

	# --- Broken, it lies there ---
	var at := _pontoon.global_position
	_player.global_position = at + Vector2(0, 34)
	await _steps(60)
	_go(at + Vector2(0, -8))
	await _steps(60)
	_expect(_pontoon.global_position == at and _player.global_position.y > at.y + 8.0, "broken: it stays where it is and nobody walks on it")

	# --- Mended: on it, once round, off and on again at every island ---
	fleet.mark(&"mended_dive_raft")
	_pontoon.show_state()
	_pontoon._wait = _pontoon.data.waits
	_go(at + Vector2(0, -8))
	await _until(func() -> bool: return _pontoon.holds(_player.global_position) and not _player._has_target, 5.0)
	_expect(_aboard(), "the ranger walks onto it")
	var seen := {}
	var quickest := INF
	for i in stops:
		await _until(func() -> bool: return not _pontoon._route.is_empty(), 12.0)
		var left := _pontoon.global_position
		await _steps(30)
		for way in 8:  # (a tap out on the open water: to the edge of the boards, no further)
			var out := Vector2.from_angle(way * TAU / 8.0)
			if range(1, 8).all(func(n: int) -> bool: return _terrain.at(self, _pontoon.global_position + out * n * 30.0) == "water"):
				_go(_player.global_position + out * 200.0)
		var far: float = _pontoon._route[-1].distance_to(left)
		var arrived := await _until(func() -> bool: return _pontoon._route.is_empty(), 60.0)
		_expect(arrived and _aboard(), "carried to stop %d" % _pontoon._next)
		quickest = minf(quickest, far)
		for stop in stops:
			if _pontoon.lies_at(stop):
				seen[stop] = true
				var land: Vector2 = _pontoon.landing(stop).land
				_go(land)
				_expect(await _until(func() -> bool: return _player.global_position.distance_to(land) < 3.0, 3.0), "off at stop %d" % stop)
				_go(_pontoon.global_position + Vector2(0, -8))
				_expect(await _until(func() -> bool: return _aboard() and not _player._has_target, 3.0), "and on again at stop %d" % stop)
	_expect(seen.size() == stops, "it lies at every island once round: %s" % [seen.keys()])
	_expect(quickest > 64.0, "the stops lie apart")
	_expect(_pontoon.data.speed < _player.speed and _pontoon.data.speed * 2.0 < world.get_node("Boat").speed, "a boat is much faster")

	# --- Fishing off it: the line comes along ---
	fleet.mark(&"fishing_rod")
	await _until(func() -> bool: return not _pontoon._route.is_empty(), 12.0)
	await _steps(90)
	var fishing := world.get_node("Fishing")
	var from := _player.global_position
	_player.global_position = _pontoon.global_position + Vector2(0, -2)
	await _steps(2)
	var spot := Vector2.INF
	for way in 16:
		var out: Vector2 = _player.global_position + Vector2.from_angle(way * TAU / 16.0) * 60.0
		if spot == Vector2.INF and fishing.can_cast(out) and fishing._open_water(out, (_pontoon._route[0] - _pontoon.global_position).normalized()) > 50.0:
			spot = out
	_expect(spot != Vector2.INF and fishing.tap(spot), "the line can be thrown in from the boards")
	from = _player.global_position
	await _steps(20)
	_expect(fishing.state != fishing.IDLE and _player.global_position.distance_to(from) > 5.0
		and (fishing._spot - spot).distance_to(_player.global_position - from) < 1.0, "it comes along as the pontoon moves")
	fishing.put_away()

	# --- Saved out on the lagoon, the ranger on it ---
	await _until(func() -> bool: return not _pontoon._route.is_empty() and _pontoon._gone > 60.0, 30.0)
	var there := _pontoon.global_position
	var stood := _player.global_position
	var next: int = _pontoon._next
	root.get_node("SaveGame").save_to(world, SAVE)
	_watch = false
	root.remove_child(world)
	world.free()
	fleet.restore({})
	world = await _world()
	_expect(_pontoon.global_position == _pontoon.data.spot, "a new game: back at its place, broken")
	root.get_node("SaveGame").load_from(world, SAVE)
	DirAccess.remove_absolute(SAVE)
	_watch = true
	_expect(_pontoon.global_position.distance_to(there) < 1.0 and _player.global_position.distance_to(stood) < 1.0 and _aboard() and _pontoon._next == next,
		"loaded where they were, on their way")
	_expect(await _until(func() -> bool: return _pontoon.lies_at(next), 60.0) and _aboard(), "and on to the next island")

	# --- New sand in the way: round it ---
	var ground: TileMapLayer = _terrain.island_ground(self, _pontoon.global_position)
	await _until(func() -> bool: return not _pontoon._route.is_empty(), 12.0)
	await _steps(30)
	next = _pontoon._next
	var halfway: Vector2 = _pontoon.global_position.lerp(_pontoon._route[-1], 0.5)
	for x in range(-1, 2):
		for y in range(-1, 2):
			var point := halfway + Vector2(x, y) * 32.0
			if _terrain.cell_of(point) not in _pontoon.cells() and _terrain.at(self, point) == "water":
				ground.set_cell(ground.local_to_map(ground.to_local(point)), 0, _sand(ground))
	_expect(_terrain.at(self, halfway) == "sand", "sand came up in its way")
	_expect(await _until(func() -> bool: return _pontoon.lies_at(next), 90.0) and _aboard(), "it goes round new sand")

	# --- Boats ---
	var boat: CharacterBody2D = world.get_node("ReefBoat") if world.has_node("ReefBoat") else world.get_node("Boat")
	await _until(func() -> bool: return not _pontoon._route.is_empty() and _pontoon._gone > 40.0, 30.0)
	var way: Vector2 = (_pontoon._route[0] - _pontoon.global_position).normalized()
	boat.global_position = _pontoon.global_position + Vector2(0, -5) + way * 60.0
	next = _pontoon._next
	var boat_at := boat.global_position
	_expect(await _until(func() -> bool: return _pontoon.lies_at(next), 60.0) and _aboard(), "an empty boat doesn't stop it")
	_expect(boat.global_position != boat_at and _terrain.at(self, boat.global_position) == "water", "it's nudged aside, still on the water")
	_player.global_position = _pontoon.landing(next).land  # (off it, into the boat)
	await _until(func() -> bool: return not _pontoon._route.is_empty() and _pontoon._gone > 40.0, 30.0)
	way = (_pontoon._route[0] - _pontoon.global_position).normalized()
	boat.global_position = _pontoon.global_position + Vector2(0, -5) + way * Vector2(60, 40)
	boat.restore_aboard()
	await _steps(30)
	var waiting := _pontoon.global_position
	await _steps(60)
	_expect(_pontoon.global_position == waiting, "it waits for the ranger's boat")
	boat._target = _pontoon.global_position - way * 200.0  # (straight at it)
	boat._has_target = true
	await _steps(90)
	_expect(not Rect2(-32, -21, 64, 31).grow(-1.0).has_point(boat.global_position - _pontoon.global_position), "the boat can't sail over it")
	boat.restore_ashore()
	_player.global_position = _pontoon.landing(0).land
	boat.global_position = Vector2(19872, 16)
	_player.stop()

	# --- Leilani and Kai ride it once round, and go home ---
	people.restore({"met": ["leilani", "kai"], "heard": []})
	_player.global_position = _terrain.centre_of(Vector2i(622, 5))  # (nobody waits for the ranger here)
	for id in ["leilani", "kai"]:
		var someone: Node2D = world.get_node("Person_" + id)
		someone._be_there()
		var home := someone.global_position
		someone._ride = null
		var topics: Array = someone.data.topics
		someone.data.topics = topics.filter(func(_t: Resource) -> bool: return false)  # (nothing new to say)
		someone._stand = 0.0
		_expect(someone._go_for_a_ride(), "%s sets off for the pontoon" % id)
		_expect(await _until(func() -> bool: return someone.aboard != null, 200.0), "%s steps on" % id)
		var went := {}
		_expect(await _until(func() -> bool:
			for stop in stops:
				if _pontoon.lies_at(stop):
					went[stop] = true
			var dry: bool = someone.aboard == null or someone.crossing != null or _pontoon.holds(someone.global_position)
			if not dry:
				_expect(false, "%s stays on the boards" % id)
			return someone.aboard == null or not dry, 260.0), "%s steps off again" % id)
		_expect(went.size() == stops, "%s went all the way round (%d)" % [id, went.size()])
		_expect(await _until(func() -> bool: return someone._way.is_empty() and someone.global_position.distance_to(home) < 4.0, 120.0), "%s is home again" % id)
		someone.data.topics = topics

	print("FAIL" if _failed else "PASS: pontoon")
	quit(1 if _failed else 0)


func _aboard() -> bool:
	return _pontoon.holds(_player.global_position)


func _go(to: Vector2) -> void:
	_player._target = to
	_player._has_target = true


func _sand(ground: TileMapLayer) -> Vector2i:
	for cell in ground.get_used_cells():
		if ground.get_cell_tile_data(cell).get_custom_data("terrain") == "sand":
			return ground.get_cell_atlas_coords(cell)
	return Vector2i.ZERO


func _check() -> void:
	if _failed or not _watch or not is_instance_valid(_pontoon) or not _pontoon.is_mended():
		return
	if _player.controlled and not _terrain.walkable(self, _player.global_position) and not _pontoon.holds(_player.global_position):
		_expect(false, "the ranger's in the water at %s, the pontoon at %s" % [_player.global_position, _pontoon.global_position])
	for corner in [Vector2(-29, -18), Vector2(29, -18), Vector2(-29, 7), Vector2(29, 7), Vector2(0, -18), Vector2(0, 7)]:
		if _terrain.at(self, _pontoon.global_position + corner) != "water":
			_expect(false, "over land at %s" % _pontoon.global_position)
			break


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


## Waits until `done` holds, at most `seconds` of the game's time.
func _until(done: Callable, seconds: float) -> bool:
	for i in int(seconds * 30.0):
		if done.call():
			return true
		await physics_frame
	return done.call()


func _world() -> Node:
	var world: Node = load("res://scenes/world/ocean_world.tscn").instantiate()
	root.add_child(world)
	for i in 3:
		await process_frame
	_pontoon = world.get_node("Repair_dive_raft")
	_player = world.get_node("Player")
	return world


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		print("FAIL: ", what)
		quit(1)  # (the rest builds on it)
