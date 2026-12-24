extends SceneTree
## Fishing on the Starting Island (Fishing): Tom hands over his rod; the ranger walks up to the water
## and taps it, and taps again when the float goes under; too early puts the rod away. More fish the
## healthier the island is; eating keeps the ranger a bit faster, and once full a fish goes back by
## itself; take too many and they stop biting, but they always come back. Old things only come from
## the little pond.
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
	_expect(fishing.POND.all(func(c: Vector2i) -> bool: return terrain.at(self, terrain.centre_of(c)) == "water"), "the little pond is water")
	# The east beach, at the water's edge (found by walking out from the pond).
	var shore: Vector2 = terrain.centre_of(Vector2i(10, 0))
	while terrain.walkable(self, shore + Vector2(8, 0)):
		shore += Vector2(8, 0)
	var sea := shore + Vector2(60, 0)
	player.global_position = shore

	# Tom's rod.
	_expect(not fishing.tap(sea), "before the rod: tapping the water is just an ordinary tap")
	var tom: Resource = load("res://data/people/tom.tres")
	people._met[&"tom"] = true
	var rod: Array = tom.topics.filter(func(t: Resource) -> bool: return t.id == &"rod")
	people._told(tom, rod[0])
	_expect(fleet.has_flag(&"fishing_rod") and fishing.actions().is_empty(), "Tom's rod: no button for it")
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
	fishing.small_chance = 0.0
	fishing.stock = 8.0
	_expect(fishing.tap(sea) and fishing.state == fishing.CASTING and player.facing == Vector2i.RIGHT, "a tap: the rod comes out, facing the water")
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
	fishing.step(20.0)
	_expect(fishing.state == fishing.BITE, "then the float goes under")
	fishing.step(5.0)
	_expect(fishing.state == fishing.WAITING, "too late: the float is back up, the line stays in")
	fishing.put_away()
	_catch(fishing, sea)
	_expect(fishing.state == fishing.HOLDING and fishing.actions().map(func(a: Dictionary) -> String: return a.label) == ["Eat", "Let go"], "a fish: eat it, or let it go")
	fishing.actions()[1].do.call()
	_expect(fishing.state == fishing.FREEING and is_equal_approx(fishing.stock, 8.0) and fishing.let_go == 1, "let go: as many fish as before")
	fishing.step(5.0)
	_expect(fishing.state == fishing.IDLE, "and it's over")
	_catch(fishing, sea)
	player.global_position -= Vector2(20, 0)
	fishing.step(0.01)
	_expect(fishing.state == fishing.FREEING and fishing.let_go == 2, "walking off with it lets it go")
	player.global_position = shore
	fishing.step(5.0)
	_catch(fishing, sea)
	fishing.actions()[0].do.call()
	_expect(fishing.state == fishing.IDLE and is_equal_approx(fishing.stock, 7.0) and _body.food_level(self) > 0.2, "eaten")
	_body.food_until = clock.now() + 2.0
	_catch(fishing, sea)
	_expect(fishing.state == fishing.SHOWING and fishing.actions().is_empty(), "full: no choice to make")
	fishing.step(5.0)
	_expect(fishing.state == fishing.FREEING and fishing.let_go == 3 and is_equal_approx(fishing.stock, 7.0), "it goes back by itself")
	fishing.step(5.0)
	_expect(fleet.has_flag(&"let_fish_go"), "a few let go: Tom has seen it")
	_body.food_until = -1.0

	# What comes up.
	seed(5)
	fishing.trash_today = 0
	var trash := 0
	for i in 60:
		var one: Dictionary = fishing.bite(false)
		_expect(one.kind != "treasure", "nothing old out at sea")
		if one.kind == "trash":
			trash += 1
			fishing.trash_today += 1
			_expect(one.data.is_litter and not one.data.ranger_cleans, "rubbish: %s" % one.data.id)
	_expect(trash == fishing.trash_a_day, "at most %d pieces of rubbish a day (%d)" % [fishing.trash_a_day, trash])
	fishing.trash_today = 0
	fishing.trash_at_worst = 1.0
	fishing.trash_at_best = 1.0
	var litter: int = inventory.total()
	_catch(fishing, sea)
	_expect(fishing.state == fishing.SHOWING and inventory.total() == litter + 1 and fishing.trash_today == 1, "rubbish goes in the bag")
	fishing.step(5.0)
	_expect(fishing.state == fishing.IDLE, "and the rod is put away")
	_expect(fishing.old_things_left().size() == 4, "the net float waits until the tag has been found")
	fleet.mark(&"net_tag_found")
	_expect(fishing.old_things_left().size() == 5, "the tag found: the float can come up")
	fishing.old_thing_chance = 1.0
	player.global_position = terrain.centre_of(Vector2i(9, 3))
	var pond: Vector2 = terrain.centre_of(Vector2i(10, 3))
	_catch(fishing, pond)
	_expect(fishing.caught.kind == "treasure" and fishing.found_today and fleet.has_flag(fishing.caught.data.flag()), "from the pond: something old")
	fishing.put_away()
	_expect(fishing.old_things_left().size() == 4 and fishing.bite(true).kind != "treasure", "found once, one a day")
	player.global_position = shore
	fleet.mark(&"caught_net_float")
	var clue: Resource = load("res://data/clues/o2_net_tag.tres")
	_expect(clue.evidence_list().any(func(e: Dictionary) -> bool: return e.id == "pond_float" and people.check(e.when[0], null)), "the float is evidence on the net tag's note")

	# Eating.
	var mullet := {"kind": "fish", "data": load("res://data/fishing/striped_mullet.tres"), "small": false}
	_expect(_body.food_level(self) == 0.0 and _body.hungry(self), "nothing eaten: hungry, and nothing worse than that")
	fishing.stock = 10.0
	for i in 4:
		_expect(_body.hungry(self), "room for fish %d" % (i + 1))
		fishing.caught = mullet
		fishing.eat()
	_expect(is_equal_approx(_body.food_level(self), 1.0) and not _body.hungry(self), "four fish: full")
	_expect(is_equal_approx(fishing.stock, 6.0), "four fewer in the water")
	fishing.caught = {"kind": "fish", "data": mullet.data, "small": true}
	fishing.eat()
	_expect(is_equal_approx(fishing.stock, 4.0), "a small one costs more")
	player.set("_target", player.global_position + Vector2(-400, 0))
	player.set("_has_target", true)
	player._physics_process(1.0 / 60.0)
	var fed_speed: float = player.velocity.length()
	_body.food_until = -1.0
	player.set("_has_target", true)
	player._physics_process(1.0 / 60.0)
	_expect(is_equal_approx(fed_speed / player.velocity.length(), 1.15) and is_equal_approx(player.velocity.length(), player.speed), "fed: a bit faster; not fed: the usual pace")

	# Too many, and they stop biting; they always come back.
	fishing.room_more = 0.0
	fishing.room_at_worst = 6.0
	fishing.stock = 6.0
	while not fishing.resting:
		fishing.caught = mullet
		fishing.eat()
	_expect(fishing.stock >= 1.0 and fleet.has_flag(&"fish_resting"), "too many: they stop biting, but never all of them are gone")
	fishing.trash_today = 99
	_expect(fishing.bite(false).kind == "weed", "then only weed comes up")
	var days := 0
	while fishing.resting and days < 30:
		fishing.new_day()
		days += 1
	_expect(days >= 2 and days <= 5 and not fleet.has_flag(&"fish_resting"), "back after a few days (%d)" % days)
	fishing.room_at_worst = 10.0  # a healthy island: two a day for ever, four a day gives fewer
	var eaten := {}
	for each in [2, 4]:
		fishing.stock = 7.0
		fishing.resting = false
		eaten[each] = 0
		for day in 60:
			for i in each:
				if not fishing.resting:
					fishing.caught = mullet
					fishing.eat()
					eaten[each] += 1
			fishing.new_day()
	_expect(eaten[2] == 120 and eaten[4] < eaten[2], "two a day lasts for ever (%d in 60 days); four a day gives fewer (%d)" % [eaten[2], eaten[4]])

	# The bars have no words; the Journal; saving.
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
	_expect(journal.find_child("Caught_net_float", true, false) != null and journal.find_child("Caught_milkfish", true, false) == null or fleet.has_flag(&"caught_milkfish"), "what's been caught is in the Journal, nothing else")
	journal.close()
	fishing.stock = 7.0
	var saved: Dictionary = fishing.to_dict()
	fishing.restore({})
	_expect(fishing.let_go == 0, "a save from before fishing starts fresh")
	fishing.restore(saved)
	_expect(fishing.let_go == 3 and is_equal_approx(fishing.stock, 7.0), "saved")
	_body.food_until = -1.0

	if not _failed:
		print("PASS")
	quit(1 if _failed else 0)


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
