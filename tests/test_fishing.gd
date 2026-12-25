extends SceneTree
## Fishing (Fishing), on every island, from the first minute: the ranger walks up to the water
## and taps it, bubbles come to the float, and it's tapped again when it goes under; too early puts the
## rod away. Mostly fish, then rubbish, then a hint for the Clue Board, very rarely a bag of coins.
## Eating keeps the ranger a bit faster, and once full a fish goes back by itself and swims off.
## Run: godot --headless --path . --script res://tests/test_fishing.gd --quit-after 300000

var _failed := false
var _body: GDScript


func _initialize() -> void:
	await process_frame
	var fleet := root.get_node("Fleet")
	var people := root.get_node("People")
	var clock := root.get_node("GameClock")
	var inventory := root.get_node("Inventory")
	fleet.restore({})
	people.restore({})
	var world: Node = load("res://scenes/world/ocean_world.tscn").instantiate()
	root.add_child(world)
	for i in 3:
		await process_frame
	_body = load("res://scripts/player/controlled_body.gd")
	_body.food_until = -1.0
	_body.water_until = -1.0
	var fishing: Node2D = world.get_node("Fishing")
	fishing.set_process(false)
	var player: Node2D = world.get_node("Player")
	player.set_physics_process(false)
	var terrain: GDScript = load("res://scripts/world/terrain.gd")
	fishing.clue_chance = 0.0
	fishing.coins_chance = 0.0
	# The east beach, at the water's edge.
	var shore: Vector2 = terrain.centre_of(Vector2i(10, 0))
	while terrain.walkable(self, shore + Vector2(8, 0)):
		shore += Vector2(8, 0)
	var sea := shore + Vector2(60, 0)
	player.global_position = shore

	# Nothing to get first (the owner tapped the water on their phone and nothing happened).
	_expect(fishing.can_cast(sea) and fishing.actions().is_empty() and not fleet.has_flag(&"fishing_rod"), "a new game: the ranger can fish straight away, with no button for it")
	var tom: Resource = load("res://data/people/tom.tres")
	people._met[&"tom"] = true
	var rod: Resource = tom.topics.filter(func(t: Resource) -> bool: return t.id == &"rod")[0]
	_expect(people.spoken(rod, tom)[0].contains("under the seat"), "Tom tells whoever hasn't tried it yet")
	_expect(fishing.can_cast(sea) and fishing.can_cast(shore + Vector2(50, 40)), "at the edge, tapping the water throws the line in")
	_expect(not fishing.can_cast(shore + Vector2(200, 0)) and not fishing.can_cast(shore - Vector2(40, 0)), "far out, or on land, is walking")
	player.global_position = shore - Vector2(64, 0)
	_expect(not fishing.can_cast(shore + Vector2(30, 0)), "not at the edge yet: walk there first")
	player.global_position = shore
	player.walking = true
	_expect(not fishing.can_cast(sea), "nor while walking along the shore")
	player.walking = false
	var boat: Node2D = world.get_node("Boat")
	var moored := boat.global_position
	boat.global_position = sea
	_expect(not fishing.can_cast(sea), "tapping the boat is for the boat")
	boat.global_position = moored
	var shovel: Node = get_first_node_in_group("sand_shovel")
	shovel.active = true
	_expect(not fishing.can_cast(sea), "nor with the shovel out")
	shovel.active = false

	# Throw it in, pull it out.
	fishing.trash_today = 99
	_expect(fishing.tap(sea) and fishing.state == fishing.CASTING and player.facing == Vector2i.RIGHT, "a tap: the rod comes out, facing the water")
	_expect(fleet.has_flag(&"fishing_rod") and people.spoken(rod, tom)[0].contains("Saw you fishing"), "Tom has seen it: he doesn't explain what they already know")
	fishing.step(1.0)
	_expect(fishing.state == fishing.WAITING, "the float is on the water")
	fishing.put_away()
	var click := InputEventMouseButton.new()  # (a real tap on the screen)
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = root.get_canvas_transform() * sea
	root.push_input(click, true)
	_expect(fishing.state == fishing.CASTING and not player.get("_has_target"), "a real tap throws the line in, and the ranger stays put")
	fishing.step(1.0)
	_expect(fishing.tap(sea) and fishing.state == fishing.IDLE, "too early: the rod is put away, as if nothing happened")
	fishing.tap(sea)
	fishing.step(1.0)
	_expect(not fishing.tap(shore - Vector2(60, 0)) and fishing.state == fishing.IDLE, "a tap on land puts it away and walks there")
	fishing.tap(sea)
	fishing.step(1.0)
	player.global_position -= Vector2(20, 0)
	fishing.step(0.01)
	_expect(fishing.state == fishing.IDLE, "walking off puts it away too")
	player.global_position = shore
	fishing.tap(sea)
	fishing.step(1.0)
	_expect(not terrain.walkable(self, fishing._from) and not terrain.walkable(self, (fishing._from + sea) / 2.0) and fishing._from.distance_to(sea) > 20.0, "the bubbles come through open water")
	fishing.step(20.0)
	_expect(fishing.state == fishing.BITE, "then the float goes under")
	fishing.step(5.0)
	_expect(fishing.state == fishing.WAITING, "too late: the float is back up, the line stays in")
	fishing.put_away()
	_catch(fishing, sea)
	_expect(fishing.state == fishing.HOLDING and fishing.actions().map(func(a: Dictionary) -> String: return a.label) == ["Eat", "Let go"], "a fish: eat it, or let it go")
	fishing.actions()[1].do.call()
	_expect(fishing.state == fishing.FREEING and fishing.let_go == 1, "let go")
	fishing.step(1.0)
	_expect(fishing.state == fishing.IDLE and fishing._off_left > 0.0, "into the water, and the ranger can get on")
	_expect(not terrain.walkable(self, fishing._off_from) and not terrain.walkable(self, fishing._off_to) and fishing._off_from.distance_to(shore) < 40.0 and fishing._off_from.distance_to(fishing._off_to) > 20.0, "it swims off from the shore, in the water")
	fishing.step(5.0)
	_expect(fishing._off_left <= 0.0, "until it's gone")
	_catch(fishing, sea)
	player.global_position -= Vector2(20, 0)
	fishing.step(0.01)
	_expect(fishing.state == fishing.FREEING and fishing.let_go == 2, "walking off with it lets it go")
	player.global_position = shore
	fishing.step(5.0)
	_catch(fishing, sea)
	fishing.actions()[0].do.call()
	_expect(fishing.state == fishing.IDLE and _body.food_level(self) > 0.2, "eaten")
	_body.food_until = clock.now() + 2.0
	_catch(fishing, sea)
	_expect(fishing.state == fishing.SHOWING and fishing.actions().is_empty(), "full: no choice to make")
	fishing.step(5.0)
	_expect(fishing.state == fishing.FREEING and fishing.let_go == 3, "it goes back by itself")
	fishing.step(5.0)
	_expect(fleet.has_flag(&"let_fish_go"), "a few let go: Tom has seen it")
	_body.food_until = -1.0

	# What comes up: mostly fish, then rubbish, then hints, then coins, on the worst and the best island.
	seed(5)
	fleet.mark(&"net_tag_found")
	fishing.clue_chance = 0.06
	fishing.coins_chance = 0.01
	fishing.trash_a_day = 99999
	for share in [fishing.trash_at_worst, fishing.trash_at_best]:
		var tally := {"fish": 0, "trash": 0, "clue": 0, "coins": 0}
		var keep := [fishing.trash_at_worst, fishing.trash_at_best]
		fishing.trash_at_worst = share
		fishing.trash_at_best = share
		for i in 4000:
			var one: Dictionary = fishing.bite()
			tally[one.kind] += 1
			if one.kind == "trash" and (not one.data.is_litter or one.data.ranger_cleans):
				_expect(false, "rubbish: %s" % one.data.id)
		fishing.trash_at_worst = keep[0]
		fishing.trash_at_best = keep[1]
		_expect(tally.fish > 2000 and tally.fish > tally.trash and tally.trash > tally.clue and tally.clue > tally.coins and tally.coins > 0, "fish, then rubbish, then hints, then coins: %s" % tally)
	fishing.trash_a_day = 4
	fishing.trash_today = 4
	fishing.clue_chance = 0.0
	_expect(range(200).all(func(_i: int) -> bool: return fishing.bite().kind in ["fish", "coins"]), "at most 4 pieces of rubbish a day")
	fishing.coins_chance = 1.0
	var funding: Node = root.get_node("Funding")
	for i in 2:
		var before: int = funding.balance
		_catch(fishing, sea)
		_expect(fishing.caught.kind == "coins" and funding.balance == before + fishing.coins_worth, "a bag of coins, and not only once")
		fishing.put_away()
	fishing.coins_chance = 0.0
	fleet.unmark(&"net_tag_found")
	fishing.trash_today = 0
	fishing.trash_at_worst = 1.0
	fishing.trash_at_best = 1.0
	var litter: int = inventory.total()
	_catch(fishing, sea)
	_expect(fishing.state == fishing.SHOWING and inventory.total() == litter + 1 and fishing.trash_today == 1, "rubbish goes in the bag")
	fishing.step(5.0)
	_expect(fishing.state == fishing.IDLE, "and the rod is put away")
	_expect(fishing.clues_left().is_empty(), "the net float waits until the turtle's tag has been found")
	fleet.mark(&"net_tag_found")
	fishing.clue_chance = 1.0
	_catch(fishing, sea)
	_expect(fishing.caught.kind == "clue" and fleet.has_flag(&"caught_net_float") and fishing.info_line() != "", "then it comes up, and says something")
	fishing.step(2.0)
	_expect(fishing.state == fishing.SHOWING, "held up long enough to read")
	fishing.tap(sea)
	_expect(fishing.state == fishing.IDLE and fishing.info_line() == "", "a tap puts it away")
	_expect(fishing.clues_left().is_empty() and fishing.bite().kind != "clue", "once")
	var clue: Resource = load("res://data/clues/o2_net_tag.tres")
	_expect(clue.evidence_list().any(func(e: Dictionary) -> bool: return e.id == "pond_float" and people.check(e.when[0], null)), "and it's evidence on the net tag's note")

	# Every island: its own fish, and one hint.
	fishing.trash_today = 99
	fishing.clue_chance = 0.0
	var clues := root.get_node("Clues")
	var own := {}
	for region: Resource in load("res://scripts/systems/data_files.gd").load_all("res://data/regions"):
		var at: Vector2 = _shore_of(world, terrain, region)
		_expect(at != Vector2.INF, "%s: somewhere to stand at the water" % region.id)
		player.global_position = at
		var out := Vector2.ZERO
		for way in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			if out == Vector2.ZERO and fishing.can_cast(at + way * 48.0):
				out = way
		_expect(out != Vector2.ZERO, "%s: a tap on the water there throws the line in" % region.id)
		var kinds := {}
		for i in 30:
			kinds[fishing.bite().data.id] = true
		own[region.id] = kinds.keys()
		var hints: Array = fishing.all("clue").filter(func(c: Resource) -> bool: return region.id in c.islands)
		_expect(hints.size() == 1 and hints[0].fact.length() <= 60, "%s: one hint" % region.id)
		var notes: Array = clues.cards().filter(func(c: Resource) -> bool: return c.evidence_list().any(func(e: Dictionary) -> bool: return "flag:" + hints[0].flag() in e.when))
		_expect(notes.size() == 1, "%s: it belongs to a note" % region.id)
		var state: Dictionary = clues._state.duplicate(true)
		clues._state[notes[0].id] = {"open": 1, "done": 1, "text": "Solved.", "ev": []}
		fleet.mark(hints[0].flag())
		clues.check(true)
		_expect(String(hints[0].id if region.id != &"home_island" else &"pond_float") in clues._state[notes[0].id].ev and clues.statement(notes[0]) == "Solved.", "%s: it's added even to a solved note" % region.id)
		clues._state = state
		_expect(not kinds.is_empty() and kinds.keys().all(func(id: StringName) -> bool: return not ResourceLoader.exists("res://data/animals/%s.tres" % id)), "%s: %s, none of the island's own animals" % [region.id, kinds.keys()])
	_expect(own.size() == 6 and own[&"home_island"] != own[&"arctic_ocean"] and own[&"kelp_forest"] == [&"barred_surfperch"], "each island has its own kinds")
	player.global_position = shore

	# Eating.
	var mullet := {"kind": "fish", "data": load("res://data/fishing/striped_mullet.tres")}
	_expect(_body.food_level(self) == 0.0 and _body.hungry(self), "nothing eaten: hungry, and nothing worse than that")
	for i in 4:
		_expect(_body.hungry(self), "room for fish %d" % (i + 1))
		fishing.caught = mullet
		fishing.eat()
	_expect(is_equal_approx(_body.food_level(self), 1.0) and not _body.hungry(self), "four fish: full")
	player.set("_target", player.global_position + Vector2(-400, 0))
	player.set("_has_target", true)
	player._physics_process(1.0 / 60.0)
	var fed_speed: float = player.velocity.length()
	_body.food_until = -1.0
	player.set("_has_target", true)
	player._physics_process(1.0 / 60.0)
	_expect(is_equal_approx(fed_speed / player.velocity.length(), 1.15) and is_equal_approx(player.velocity.length(), player.speed), "fed: a bit faster; not fed: the usual pace")

	# The bars have no words; the Journal; saving.
	_body.food_until = clock.now() + 2.0
	var food: Control = world.get_node("HUD/StatusColumn/FoodGauge")
	var water: Control = world.get_node("HUD/StatusColumn/WaterGauge")
	food.set("_wait", 0.0)
	water.set("_wait", 0.0)
	await process_frame
	await process_frame
	_expect(food.visible and food.level > 0.9 and food.get_child_count() == 0, "food is a plain bar, no words")
	_expect(not water.visible, "the water bar only comes with clean water")
	var journal: Node = world.get_node("JournalScreen")
	journal.tab = &"island"
	journal.open()
	_expect(journal.find_child("Caught_striped_mullet", true, false) != null and journal.find_child("Caught_arctic_char", true, false) == null, "the fish caught here are in the Journal, nothing else")
	journal.close()
	fishing.let_go = 4
	var saved: Dictionary = fishing.to_dict()
	fishing.restore({})
	_expect(fishing.let_go == 0, "a save from before fishing starts fresh")
	fishing.restore({"stock": 3.0, "resting": true, "let_go": 2})
	_expect(fishing.let_go == 2, "a save from the first version carries on")
	fishing.restore(saved)
	_expect(fishing.let_go == 4, "saved")
	_body.food_until = -1.0

	if not _failed:
		print("PASS")
	quit(1 if _failed else 0)


## A spot on `region`'s land with water beside it (looking out from its middle).
func _shore_of(_world: Node, terrain: GDScript, region: Resource) -> Vector2:
	var regions: GDScript = load("res://scripts/world/regions.gd")
	for ground: TileMapLayer in get_nodes_in_group("ground"):
		for cell: Vector2i in ground.get_used_cells():
			var at: Vector2 = ground.to_global(ground.map_to_local(cell))
			if regions.nearest(at).id != region.id:
				break
			if terrain.walkable(self, at) and not terrain.walkable(self, at + Vector2(32, 0)) and not terrain.walkable(self, at + Vector2(48, 0)):
				return at + Vector2(8, 0)
	return Vector2.INF


## Throws the line in at `at` and pulls at the right moment.
func _catch(fishing: Node, at: Vector2) -> void:
	fishing.tap(at)
	fishing.step(1.0)
	fishing.step(20.0)
	fishing.tap(at)
	fishing.step(1.0)


func _expect(ok: bool, what: String) -> void:
	print("%s: %s" % [what, "ok" if ok else "FAILED"])
	_failed = _failed or not ok
