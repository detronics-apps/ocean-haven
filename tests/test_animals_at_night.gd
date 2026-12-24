extends SceneTree
## The animals' day and night (AnimalData.active_at, Animal.settled / lively): by day seabirds are
## hardly ever on their nests, at night they hardly leave them, but they do now and then; day animals
## keep to one place and move far less at night, though never quite still; night animals are out more;
## dolphins carry on as ever. A ranger who sleeps wakes to birds still on their nests, up soon after.
## Run: godot --headless --path . --script res://tests/test_animals_at_night.gd --quit-after 200000

const STEP := 1.0 / 60.0

var _failed := false
var _clock: Node
var _birds := {}
var _others := {}


func _initialize() -> void:
	await process_frame
	seed(8)
	_clock = root.get_node("GameClock")
	var world: Node = load("res://scenes/world/ocean_world.tscn").instantiate()
	root.add_child(world)
	for i in 3:
		await process_frame
	for old in get_nodes_in_group("animals"):
		old.free()
	world.get_node("Player").global_position = Vector2(-300, -100)  # (out of their way)
	paused = true  # (only the animals move, by hand, in fast time: the clock stands where it's put)
	await physics_frame  # (from here on all in one physics frame: every step is as long, however busy the computer)
	seed(8)
	for spec in [["red_footed_booby", Vector2(-60, -60)], ["red_footed_booby", Vector2(-200, -90)]]:
		_birds[_add(world, spec[0], spec[1])] = 0.0
	for spec in [["green_turtle", Vector2(420, 60)], ["bottlenose_dolphin", Vector2(520, 60)], ["ghost_crab", Vector2(230, 60)]]:
		_others[_add(world, spec[0], spec[1])] = 0.0
	var day := _watch(0.5, 400.0)
	var night := _watch(0.96, 400.0)
	print("  day: nest %.0f %%, moved %s   night: nest %.0f %%, moved %s" % [day.nest * 100.0, day.moved, night.nest * 100.0, night.moved])
	_expect(day.nest < 0.2, "by day the boobies are hardly ever on their nests")
	_expect(night.nest > 0.75, "at night they mostly are")
	_expect(night.nest < 1.0, "but they stir now and then")
	_expect(night.moved.green_turtle < day.moved.green_turtle * 0.5, "a turtle moves far less at night")
	_expect(night.moved.green_turtle > 0.0, "and is never quite still")
	_expect(night.moved.ghost_crab > day.moved.ghost_crab, "a ghost crab is out more at night")
	var dolphin: float = night.moved.bottlenose_dolphin / day.moved.bottlenose_dolphin
	_expect(dolphin > 0.7 and dolphin < 1.4, "a dolphin carries on as ever")

	# Slept through: still on their nests at first light, all up soon after.
	_watch(0.5, 60.0)
	_clock.time_of_day = 0.8
	for bird in _birds:
		bird._own_hour = 0.5
	_clock.sleep_until_morning()
	_expect(_birds.keys().all(func(b: Node2D) -> bool: return b.perched), "waking up, the boobies are still on their nests")
	_clock.time_of_day = 0.3
	_run(12.0)
	_expect(_birds.keys().all(func(b: Node2D) -> bool: return not b.perched), "by seven they're up")

	print("FAIL" if _failed else "PASS: birds and animals settle down at night")
	quit(1 if _failed else 0)


func _add(world: Node, id: String, at: Vector2) -> Node2D:
	var animal: Node2D = load("res://scenes/animals/animal.tscn").instantiate()
	animal.data = load("res://data/animals/%s.tres" % id)
	animal.position = at
	world.add_child(animal)
	return animal


## `seconds` at the hour `time`, once they've had half a minute to get used to it: the share of it the
## birds sat on their nests, and how far each of the others moved.
func _watch(time: float, seconds: float) -> Dictionary:
	_clock.time_of_day = time
	_run(40.0)
	var sat := 0
	var steps := int(seconds / STEP)
	var moved := {}
	for i in steps:
		var before := {}
		for animal in _others:
			before[animal] = animal.global_position
		_run(STEP)
		for bird in _birds:
			sat += int(bird.perched)
		for animal in _others:
			moved[String(animal.data.id)] = moved.get(String(animal.data.id), 0.0) + animal.global_position.distance_to(before[animal])
	return {"nest": float(sat) / steps / _birds.size(), "moved": moved}


func _run(seconds: float) -> void:
	for i in maxi(int(seconds / STEP), 1):
		for animal in _birds.keys() + _others.keys():
			animal._physics_process(STEP)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		push_error("FAILED: " + what)
	else:
		print("ok: ", what)
