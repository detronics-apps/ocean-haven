class_name Fishing
extends Node2D
## Fishing on the Starting Island, out in the world (the owner: no window of its own, no button). With
## Tom's rod (Fleet flag ROD) the ranger walks up to the water and taps it: out comes the rod, the
## float lands, and when it goes under, tap again and pull something out. Tap too early (or walk off)
## and the rod is put away. What comes up depends on the island: mostly rubbish at first, more fish
## the healthier it is, and old things only from the little pond (POND: Tom's grandmother's). Fish are
## food (ControlledBody.eat_fish): take too many, or the small ones, and they stop biting for a few
## days; they always come back. A ranger who's full lets them go by themselves.

const POND: Array[Vector2i] = [Vector2i(10, 3), Vector2i(10, 4)]
const ISLAND := &"home_island"
const ROD := &"fishing_rod"
const RESTING := &"fish_resting"
const LET_GO := &"let_fish_go"
const FLOAT := preload("res://assets/ui/fishing/float.png")
const WEED := preload("res://assets/items/fishing/pond_weed.png")

## The island's water holds this many fish at 0 % health, and this many more at 100 %.
@export var room_at_worst := 2.0
@export var room_more := 8.0
## How fast they come back: at most growth x room / 4 a day, when it's half full. On a healthy
## island that is just over the two fish a day a ranger can eat.
@export var growth := 0.9
## Fewer than this left: they stop biting, until the water is half full again.
@export var stops_at := 1.5
## A small one hasn't had young of its own yet: eating it costs this many.
@export var small_costs := 2.0
@export var small_chance := 0.3
@export var trash_a_day := 4
## How often a bite is rubbish at 0 % and at 100 % health (while there's any left today).
@export var trash_at_worst := 0.75
@export var trash_at_best := 0.2
## How often the pond gives up something old (one a day).
@export var old_thing_chance := 0.3
## This many let go: people have noticed (Fleet flag LET_GO).
@export var let_go_noticed := 3

## How far a throw goes, and how close to the water the ranger has to stand.
@export var reach := 112.0
@export var edge := 40.0
## Seconds until something bites (twice as long with hardly any fish left), and how long the float
## stays under.
@export var bite_after := Vector2(2.0, 4.5)
@export var under := 1.5
const CAST := 0.4
const LIFT := 0.5
const SHOWN := 1.2
const BACK_IN := 0.6

enum { IDLE, CASTING, WAITING, BITE, LIFTING, SHOWING, HOLDING, FREEING }

var stock := 0.0
var resting := false
var trash_today := 0
var found_today := false
var let_go := 0

var state := IDLE
## What's on the hook: {"kind": "fish" / "trash" / "treasure" / "weed", "data", "small"}.
var caught := {}
var _left := 0.0
var _time := 0.0
var _spot := Vector2.ZERO
var _stood := Vector2.ZERO


func _enter_tree() -> void:
	name = "Fishing"
	add_to_group("interactables")
	z_index = 5


func _ready() -> void:
	stock = room() * 0.7
	GameClock.new_day.connect(func(_day: int) -> void: new_day())


# --- The fish ---

## How many fish there's room for: more the healthier the island.
func room() -> float:
	return room_at_worst + room_more * _health()


func _health() -> float:
	return clampf(IslandHealth.of(get_tree(), DataFiles.res("res://data/regions/%s.tres" % ISLAND)), 0.0, 1.0)


## A morning: rubbish has drifted in again, and the fish that are left have young.
func new_day() -> void:
	trash_today = 0
	found_today = false
	var most := room()
	stock = clampf(stock + growth * stock * (1.0 - stock / most), 1.0, most)
	if resting and stock >= most * 0.5:
		resting = false
		Fleet.unmark(RESTING)


## What's on the hook this time.
func bite(in_pond: bool) -> Dictionary:
	var old := old_things_left() if in_pond and not found_today else []
	if not old.is_empty() and randf() < old_thing_chance:
		return {"kind": "treasure", "data": old.pick_random(), "small": false}
	var trash := trash_kinds() if trash_today < trash_a_day else []
	if not trash.is_empty() and (resting or randf() < lerpf(trash_at_worst, trash_at_best, _health())):
		return {"kind": "trash", "data": trash.pick_random(), "small": false}
	if resting:
		return {"kind": "weed", "data": null, "small": false}
	return {"kind": "fish", "data": all("fish").pick_random(), "small": randf() < small_chance}


## The kinds of litter still about (what's stopped at its source doesn't come up here either).
func trash_kinds() -> Array:
	return DataFiles.load_all("res://data/items").filter(func(item: ItemData) -> bool:
		return item.is_litter and not item.ranger_cleans and item.counts_as == &"" and item.flag == &"" and not Fleet.stopped(item.id))


static func all(kind: String) -> Array:
	return DataFiles.load_all("res://data/fishing").filter(func(c: CatchData) -> bool: return c.kind == kind)


## Old things not found yet that can come up now.
func old_things_left() -> Array:
	return all("treasure").filter(func(c: CatchData) -> bool:
		return not Fleet.has_flag(c.flag()) and Array(c.when).all(func(one: String) -> bool: return People.check(one, null)))


## Eaten: the ranger is faster for a while, the water has one fewer (a small one costs it more).
func eat() -> void:
	Fleet.mark(caught.data.flag())
	ControlledBody.eat_fish(get_tree())
	stock = maxf(stock - (small_costs if caught.small else 1.0), 1.0)
	if stock < stops_at:
		resting = true
		Fleet.mark(RESTING)
	Sound.play(&"arrive", -8.0)
	put_away()


## Back into the water.
func free_fish() -> void:
	Fleet.mark(caught.data.flag())
	let_go += 1
	if let_go >= let_go_noticed:
		Fleet.mark(LET_GO)
	_go(FREEING, BACK_IN)


# --- The rod ---

func _unhandled_input(event: InputEvent) -> void:
	var tapped := ControlledBody.is_tap(event)
	if not tapped and not event.is_action_pressed("interact"):
		return
	var ranger := ControlledBody.active(get_tree()) as Player
	if not ranger:
		return
	var at := (make_input_local(event) as InputEventMouseButton).position if tapped else ranger.global_position + Vector2(ranger.facing) * 72.0
	if not tapped and state == IDLE and not get_tree().get_first_node_in_group("hud").nearby_actions().is_empty():
		return  # (the interact key has something better to do)
	if not tapped and state == HOLDING:
		eat()
		get_viewport().set_input_as_handled()
	elif tap(at):
		get_viewport().set_input_as_handled()


## The ranger tapped `at`: throws the line in, pulls it out, or puts the rod away. True when it was
## about fishing (else it's an ordinary tap: walking).
func tap(at: Vector2) -> bool:
	var on_water := not Terrain.walkable(get_tree(), at)
	match state:
		IDLE:
			if not can_cast(at):
				return false
			_cast(at)
		CASTING, WAITING:  # too early
			put_away()
			return on_water
		BITE:
			caught = bite(Terrain.cell_of(_spot) in POND)
			_go(LIFTING, LIFT)
			Sound.play(&"splash", -4.0)
		_:
			return on_water
	return true


## Whether a tap `at` throws the line in: water close by, with the ranger standing still at its edge.
func can_cast(at: Vector2) -> bool:
	var ranger := ControlledBody.active(get_tree()) as Player
	if not ranger or ranger.walking or not Fleet.has_flag(ROD) or Regions.nearest(ranger.global_position).id != ISLAND:
		return false
	var away := at - ranger.global_position
	if away.length() > reach or Terrain.walkable(get_tree(), at):
		return false
	if not [0.4, 0.7, 1.0].any(func(part: float) -> bool:
			return not Terrain.walkable(get_tree(), ranger.global_position + away.normalized() * minf(edge * part, away.length()))):
		return false  # (not at the edge yet: walk there first)
	var tree := get_tree()
	var shovel := tree.get_first_node_in_group("sand_shovel")
	var build := tree.get_first_node_in_group("build_mode")
	return not (shovel and shovel.active) and not (build and build.is_active()) \
		and not tree.get_nodes_in_group("boat").any(func(boat: Node2D) -> bool: return boat.global_position.distance_to(at) < 28.0)


func _cast(at: Vector2) -> void:
	var ranger := ControlledBody.active(get_tree()) as Player
	ranger.stop()
	ranger.face(at - ranger.global_position)
	_stood = ranger.global_position
	_spot = at
	_go(CASTING, CAST)
	Sound.play(&"whoosh", -10.0)


func put_away() -> void:
	state = IDLE
	caught = {}
	queue_redraw()


func _go(next: int, seconds: float) -> void:
	state = next
	_left = seconds


func _wait_for_bite() -> void:
	_go(WAITING, randf_range(bite_after.x, bite_after.y) * lerpf(2.0, 1.0, clampf(stock / room(), 0.0, 1.0)))


func _process(delta: float) -> void:
	if state != IDLE:
		step(delta)
		queue_redraw()


## (Tests drive it directly.)
func step(delta: float) -> void:
	_time += delta
	_left -= delta
	var ranger := ControlledBody.active(get_tree()) as Player
	if state != FREEING and (not ranger or ranger.global_position.distance_to(_stood) > 4.0):  # walked off
		if state == HOLDING:
			free_fish()
		else:
			put_away()
		return
	if _left > 0.0:
		return
	match state:
		CASTING:
			Sound.play(&"plop")
			_wait_for_bite()
		WAITING:
			_go(BITE, under)
			Sound.play(&"plop", 2.0)
		BITE:  # too late: it's gone, the float is back up
			_wait_for_bite()
		LIFTING:
			_out_of_the_water()
		SHOWING:
			if caught.kind == "fish":
				free_fish()
			else:
				put_away()
		FREEING:
			Sound.play(&"splash", -6.0)
			put_away()


func _out_of_the_water() -> void:
	_go(SHOWING, SHOWN)
	match String(caught.kind):
		"trash":
			trash_today += 1
			Inventory.add(caught.data)
			Sound.play(&"pickup")
		"treasure":
			found_today = true
			Fleet.mark(caught.data.flag())
			Sound.play(&"sparkle")
			_note(caught.data.display_name + "! It's in your Journal")
		"weed":
			_note("Only weed. The fish need a few days")
		"fish":
			if ControlledBody.hungry(get_tree()):
				_go(HOLDING, INF)
				_note("A small one, still growing" if caught.small else "A fat %s" % caught.data.display_name.to_lower())
			else:  # (nobody takes more than they can eat)
				_note("You're full, so back it goes")


func _note(text: String) -> void:
	get_tree().call_group("hud", "show_toast", text, true)


func actions() -> Array:
	if state != HOLDING:
		return []
	return [{"label": "Eat", "do": eat}, {"label": "Let go", "do": free_fish}]


# --- The picture ---

func _draw() -> void:
	var ranger := ControlledBody.active(get_tree()) as Player if is_inside_tree() else null
	if state == IDLE or not ranger:
		return
	var feet := ranger.global_position
	var above := feet + Vector2(0, -46)
	match state:
		CASTING, WAITING, BITE:
			_draw_rod(ranger)
		LIFTING:
			_draw_catch(_arc(_spot, above, 1.0 - _left / LIFT))
		SHOWING, HOLDING:
			_draw_catch(above)
		FREEING:
			_draw_catch(_arc(above, _spot, 1.0 - _left / BACK_IN))


static func _arc(from: Vector2, to: Vector2, t: float) -> Vector2:
	t = clampf(t, 0.0, 1.0)
	return from.lerp(to, t) - Vector2(0, sin(t * PI) * 14.0)


func _draw_rod(ranger: Player) -> void:
	var side := -1.0 if ranger.facing == Vector2i.LEFT else 1.0
	var hand := ranger.global_position + Vector2(6.0 * side, -11)
	var tip := hand + (Vector2(5, -17) if ranger.facing == Vector2i.UP else Vector2(5, 8) if ranger.facing == Vector2i.DOWN else Vector2(14.0 * side, -13))
	draw_line(hand, tip, Color("1a121a"), 2.5)
	draw_line(hand, tip, Color("b07a48"), 1.0)
	var at := _spot + Vector2(0, sin(_time * 2.2))
	if state == CASTING:
		at = _arc(tip, _spot, 1.0 - _left / CAST)
	elif state == BITE:
		at = _spot
	draw_polyline(PackedVector2Array([tip, (tip + at) / 2.0 + Vector2(0, 5), at]), Color(1, 1, 1, 0.8), 0.7)
	if state == CASTING:
		_draw_float(at)
		return
	var ring := fmod(_time * (1.6 if state == BITE else 0.5), 1.0)
	draw_set_transform(_spot, 0.0, Vector2(1.0, 0.5))
	draw_arc(Vector2.ZERO, 3.0 + ring * (14.0 if state == BITE else 6.0), 0.0, TAU, 20, Color(1, 1, 1, 0.8 * (1.0 - ring)), 1.0)
	draw_set_transform(Vector2.ZERO)
	if state == WAITING:  # (gone under in a bite)
		_draw_float(at)


func _draw_float(at: Vector2) -> void:
	draw_texture(FLOAT, (at - Vector2(FLOAT.get_width() / 2.0, FLOAT.get_height() * 0.7)).round())


func _draw_catch(at: Vector2) -> void:
	var picture: Texture2D = WEED if caught.data == null else (caught.data.picture if caught.data is CatchData else caught.data.icon)
	var wide := (20.0 if caught.small else 32.0) if caught.kind == "fish" else 18.0
	var size := picture.get_size() * wide / picture.get_width()
	draw_texture_rect(picture, Rect2(at - size / 2.0, size), false)


func to_dict() -> Dictionary:
	return {"stock": stock, "resting": resting, "trash_today": trash_today, "found_today": found_today, "let_go": let_go}


func restore(saved: Dictionary) -> void:
	put_away()
	stock = clampf(float(saved.get("stock", room() * 0.7)), 1.0, room_at_worst + room_more)
	resting = bool(saved.get("resting", false))
	trash_today = int(saved.get("trash_today", 0))
	found_today = bool(saved.get("found_today", false))
	let_go = int(saved.get("let_go", 0))
