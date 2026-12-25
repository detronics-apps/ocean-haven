class_name Fishing
extends Node2D
## Fishing, out in the world on every island, from the first minute (the owner: no window of its own, no
## button, and nothing to get first: with the rod locked away a tap on the water did nothing at all, and
## nothing said why). The ranger walks up to the water and taps it: out comes the rod and the float
## lands. A little trail of bubbles comes through the water to the float, it's pulled under: tap again
## and pull something out. Tap too early (or walk off) and the rod is put away. Mostly it's a fish
## (each island has its own kinds, never what its animals live on), then rubbish, then a hint for the
## Clue Board, and very rarely a little bag of coins. Fish are food (ControlledBody.eat_fish). There's
## no overfishing: a ranger who's full lets them go by themselves, and sees them swim off.

## They've fished (a Fleet flag, set by the first throw): the food bar shows, and Tom has seen it.
const FISHED := &"fishing_rod"
const LET_GO := &"let_fish_go"
const FLOAT := preload("res://assets/ui/fishing/float.png")

## How often it's rubbish at 0 % and at 100 % health (at most `trash_a_day` pieces: it's recycling
## money), a hint while the island has one left, and a bag of coins. The rest are fish.
@export var trash_at_worst := 0.35
@export var trash_at_best := 0.15
@export var trash_a_day := 4
@export var clue_chance := 0.06
@export var coins_chance := 0.01
@export var coins_worth := 20
## This many let go: people have noticed (Fleet flag LET_GO).
@export var let_go_noticed := 3

## How far a throw goes, and how close to the water the ranger has to stand.
@export var reach := 112.0
@export var edge := 40.0
## Seconds until something bites (the bubbles come for the last APPROACH of them), and how long the
## float stays under.
@export var bite_after := Vector2(2.0, 4.5)
@export var under := 1.5
const CAST := 0.4
const LIFT := 0.5
const SHOWN := 1.2
## A hint is held up longer: there's something to read.
const READ := 5.0
const BACK_IN := 0.6
const APPROACH := 1.4
const SWIM_OFF := 1.8
const TRAIL := 60.0
const SHADOW := Color(0.05, 0.12, 0.18)

enum { IDLE, CASTING, WAITING, BITE, LIFTING, SHOWING, HOLDING, FREEING }

## (All islands together.)
var trash_today := 0
var let_go := 0

var state := IDLE
## What's on the hook: {"kind": "fish" / "trash" / "clue" / "coins", "data"}.
var caught := {}
var _left := 0.0
var _time := 0.0
var _spot := Vector2.ZERO
var _stood := Vector2.ZERO
## Where the bubbles come from.
var _from := Vector2.ZERO
## A fish let go, swimming off: from, to, and how long it still has.
var _off_from := Vector2.ZERO
var _off_to := Vector2.ZERO
var _off_left := 0.0


func _enter_tree() -> void:
	name = "Fishing"
	add_to_group("interactables")
	add_to_group("fishing")
	z_index = 5


func _ready() -> void:
	GameClock.new_day.connect(func(_day: int) -> void: trash_today = 0)


# --- The fish ---

func _here() -> RegionData:
	var ranger := ControlledBody.active(get_tree())
	return Regions.nearest(ranger.global_position if ranger else Vector2.ZERO)


## What's on the hook this time.
func bite() -> Dictionary:
	var roll := randf()
	if roll < coins_chance:
		return {"kind": "coins", "data": all("coins")[0]}
	roll -= coins_chance
	var clues := clues_left()
	if not clues.is_empty() and roll < clue_chance:
		return {"kind": "clue", "data": clues.pick_random()}
	roll -= clue_chance
	var trash := trash_kinds() if trash_today < trash_a_day else []
	if not trash.is_empty() and roll < lerpf(trash_at_worst, trash_at_best, clampf(IslandHealth.of(get_tree(), _here()), 0.0, 1.0)):
		return {"kind": "trash", "data": trash.pick_random()}
	return {"kind": "fish", "data": all("fish").filter(_lives_here).pick_random()}


## The kinds of litter still about (what's stopped at its source doesn't come up here either).
func trash_kinds() -> Array:
	return DataFiles.load_all("res://data/items").filter(func(item: ItemData) -> bool:
		return item.is_litter and not item.ranger_cleans and item.counts_as == &"" and item.flag == &"" and not Fleet.stopped(item.id))


static func all(kind: String) -> Array:
	return DataFiles.load_all("res://data/fishing").filter(func(c: CatchData) -> bool: return c.kind == kind)


func _lives_here(one: CatchData) -> bool:
	return _here().id in one.islands


## Hints not found yet that can come up on this island now.
func clues_left() -> Array:
	return all("clue").filter(func(c: CatchData) -> bool:
		return _lives_here(c) and not Fleet.has_flag(c.flag()) and Array(c.when).all(func(one: String) -> bool: return People.check(one, null)))


## Eaten: the ranger is faster for a while.
func eat() -> void:
	Fleet.mark(caught.data.flag())
	ControlledBody.eat_fish(get_tree())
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
	var on_water := not _dry(at)
	match state:
		IDLE:
			if not can_cast(at):
				return false
			_cast(at)
		CASTING, WAITING:  # too early
			put_away()
			return on_water
		BITE:
			caught = bite()
			_go(LIFTING, LIFT)
			Sound.play(&"splash", -4.0)
		SHOWING when caught.kind == "clue":  # read it
			put_away()
			return on_water
		_:
			return on_water
	return true


## Whether a tap `at` throws the line in: water close by, with the ranger standing still at its edge.
func can_cast(at: Vector2) -> bool:
	var ranger := ControlledBody.active(get_tree()) as Player
	if not ranger or ranger.walking:
		return false
	var away := at - ranger.global_position
	if away.length() > reach or _dry(at):
		return false
	if not [0.4, 0.7, 1.0].any(func(part: float) -> bool:
			return not _dry(ranger.global_position + away.normalized() * minf(edge * part, away.length()))):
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
	Fleet.mark(FISHED)
	Sound.play(&"whoosh", -10.0)


## Land, a deck, or a pontoon's boards.
func _dry(at: Vector2) -> bool:
	if Terrain.walkable(get_tree(), at):
		return true
	var pontoon := Pontoon.near(get_tree(), at)
	return pontoon != null and pontoon.holds(at)


## The ranger's fishing off a pontoon and it moves: the line comes along behind it, until the float
## runs into land.
func carried(by: Vector2) -> void:
	if state == IDLE:
		return
	_stood += by
	_spot += by
	_from += by
	if state in [CASTING, WAITING, BITE] and _dry(_spot):
		put_away()


func put_away() -> void:
	state = IDLE
	caught = {}
	queue_redraw()


func _go(next: int, seconds: float) -> void:
	state = next
	_left = seconds


func _wait_for_bite() -> void:
	_go(WAITING, randf_range(bite_after.x, bite_after.y))
	# The bubbles come over open water, from whichever side has the most of it.
	var best := 0.0
	var turn := randf() * TAU
	for i in 8:
		var way := Vector2.from_angle(turn + i * TAU / 8.0) * Vector2(1.0, 0.7)
		var far := _open_water(_spot, way)
		if far > best:
			best = far
			_from = _spot + way * far


## How far it is water from `at` along `way`, at most TRAIL.
func _open_water(at: Vector2, way: Vector2) -> float:
	var far := 0.0
	while far < TRAIL and not _dry(at + way * (far + 6.0)):
		far += 6.0
	return far


func _process(delta: float) -> void:
	if state != IDLE or _off_left > 0.0:
		step(delta)
		queue_redraw()


## (Tests drive it directly.)
func step(delta: float) -> void:
	_time += delta
	_left -= delta
	_off_left -= delta
	if state == IDLE:
		return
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
			var way := (_spot - _stood).normalized()
			_off_from = _landing()
			_off_to = _off_from + way * _open_water(_off_from, way)
			_off_left = SWIM_OFF
			put_away()


## Where a fish let go goes in: the water's edge, just in front of the ranger.
func _landing() -> Vector2:
	var way := (_spot - _stood).normalized()
	var far := 0.0
	while far < _spot.distance_to(_stood) and _dry(_stood + way * far):
		far += 4.0
	return _stood + way * (far + 8.0)


func _out_of_the_water() -> void:
	_go(SHOWING, SHOWN)
	match String(caught.kind):
		"trash":
			trash_today += 1
			Inventory.add(caught.data)
			Sound.play(&"pickup")
		"clue":
			_left = READ
			Fleet.mark(caught.data.flag())
			Sound.play(&"sparkle")
			_note("%s! %s" % [caught.data.display_name, "It's on the Clue Board" if _on_the_board(caught.data) else "Now what's that about?"])
		"coins":
			Sound.play(&"sparkle")
			Funding.earn(coins_worth, "A little bag of coins!")
		"fish":
			if ControlledBody.hungry(get_tree()):
				_go(HOLDING, INF)
				_note("A fat %s" % caught.data.display_name.to_lower())
			else:  # (nobody takes more than they can eat)
				_note("You're full, so back it goes")


## Whether the note a hint belongs to is on the Clue Board yet (else it's there once the note is).
func _on_the_board(one: CatchData) -> bool:
	return Clues.cards().any(func(card: ClueData) -> bool:
		return Clues.is_visible(card.id) and card.evidence_list().any(func(e: Dictionary) -> bool: return "flag:" + one.flag() in e.when))


func _note(text: String) -> void:
	get_tree().call_group("hud", "show_toast", text, true)


## What a hint says, on the line above the buttons while it's held up.
func info_line() -> String:
	return caught.data.fact if state == SHOWING and caught.kind == "clue" else ""


func actions() -> Array:
	if state != HOLDING:
		return []
	return [{"label": "Eat", "do": eat}, {"label": "Let go", "do": free_fish}]


# --- The picture ---

func _draw() -> void:
	if _off_left > 0.0:
		_draw_swimming_off(1.0 - _off_left / SWIM_OFF)
	var ranger := ControlledBody.active(get_tree()) as Player if is_inside_tree() else null
	if state == IDLE or not ranger:
		return
	var above := ranger.global_position + Vector2(0, -46)
	match state:
		CASTING, WAITING, BITE:
			_draw_rod(ranger)
		LIFTING:
			_draw_splash(_spot, 1.0 - _left / LIFT)
			_draw_catch(_arc(_spot, above, 1.0 - _left / LIFT))
		SHOWING, HOLDING:
			_draw_catch(above)
		FREEING:
			_draw_catch(_arc(above, _landing(), 1.0 - _left / BACK_IN))


## Something on its way to the float: bubbles behind it, a dark shape under the water.
func _draw_coming(t: float) -> void:
	var way := (_spot - _from).normalized()
	var side := way.orthogonal()
	var path := func(k: float) -> Vector2: return _from.lerp(_spot, k) + side * sin(k * 9.0) * 4.0 * (1.0 - k)
	_draw_swimmer(path.call(t), way, 0.35 * minf(t * 4.0, 1.0))
	for i in 7:
		var k := t - 0.05 - i * 0.075
		if k > 0.0:
			var at: Vector2 = path.call(k) + side * (2.5 if i % 2 else -2.5)
			var big := 2.0 if i < 4 else 1.0
			draw_rect(Rect2(at.round(), Vector2(big, big)), Color(1, 1, 1, 0.85 - i * 0.11))


## A fish let go: in with a splash, then off along the bottom, fainter and fainter.
func _draw_swimming_off(t: float) -> void:
	_draw_splash(_off_from, minf(t * 3.0, 1.0))
	if t < 0.12:
		return
	var way := (_off_to - _off_from).normalized()
	var k := ease((t - 0.12) / 0.88, 1.6)
	var at := _off_from.lerp(_off_to, k) + way.orthogonal() * sin(t * 14.0) * 2.0
	_draw_swimmer(at, way, 0.5 * (1.0 - t))
	for i in 4:
		var back := at - way * (9.0 + i * 5.0) + way.orthogonal() * (2.0 if i % 2 else -2.0)
		if (back - _off_from).dot(way) > 0.0:
			draw_rect(Rect2(back.round(), Vector2(2, 2) if i < 2 else Vector2.ONE), Color(1, 1, 1, (0.7 - i * 0.13) * (1.0 - t)))


## A fish's dark shape under the water, its tail going.
func _draw_swimmer(at: Vector2, way: Vector2, alpha: float) -> void:
	draw_set_transform(at, way.angle())
	var body := PackedVector2Array()
	for i in 12:
		body.append(Vector2.from_angle(i * TAU / 12.0) * Vector2(7.0, 2.8))
	draw_colored_polygon(body, Color(SHADOW, alpha))
	var wag := sin(_time * 18.0) * 2.0
	draw_colored_polygon(PackedVector2Array([Vector2(-6, 0), Vector2(-11, wag - 3.0), Vector2(-11, wag + 3.0)]), Color(SHADOW, alpha))
	draw_set_transform(Vector2.ZERO)


## Drops jumping up and a ring going out, `t` from 0 to 1.
func _draw_splash(at: Vector2, t: float) -> void:
	if t >= 1.0:
		return
	draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
	draw_arc(Vector2.ZERO, 3.0 + t * 13.0, 0.0, TAU, 20, Color(1, 1, 1, 0.8 * (1.0 - t)), 1.0)
	draw_set_transform(Vector2.ZERO)
	for i in 6:
		var out := (i - 2.5) * 5.0 * t
		draw_rect(Rect2((at + Vector2(out, -sin(t * PI) * (12.0 - absf(i - 2.5) * 3.0))).round(), Vector2(2, 2) if i % 2 else Vector2.ONE), Color(1, 1, 1, 0.9 * (1.0 - t)))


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
	if state == WAITING and _left < APPROACH:
		_draw_coming(clampf(1.0 - _left / APPROACH, 0.0, 1.0))
	var ring := fmod(_time * (1.6 if state == BITE else 0.5), 1.0)
	draw_set_transform(_spot, 0.0, Vector2(1.0, 0.5))
	draw_arc(Vector2.ZERO, 3.0 + ring * (14.0 if state == BITE else 6.0), 0.0, TAU, 20, Color(1, 1, 1, 0.8 * (1.0 - ring)), 1.0)
	draw_set_transform(Vector2.ZERO)
	if state == WAITING:
		_draw_float(at)
	else:  # pulled under
		var gone := (under - _left) / 0.2
		_draw_splash(_spot, gone * 0.5)
		if gone < 1.0:
			var size := FLOAT.get_size()
			var shown := size * Vector2(1.0, 1.0 - gone)
			draw_texture_rect_region(FLOAT, Rect2((at - Vector2(size.x / 2.0, shown.y - size.y * 0.3)).round(), shown), Rect2(Vector2.ZERO, shown))


func _draw_float(at: Vector2) -> void:
	draw_texture(FLOAT, (at - Vector2(FLOAT.get_width() / 2.0, FLOAT.get_height() * 0.7)).round())


func _draw_catch(at: Vector2) -> void:
	var ours := caught.data is CatchData
	var picture: Texture2D = caught.data.picture if ours else caught.data.icon
	var wide := 32.0 if caught.kind == "fish" else 24.0 if ours else 18.0
	var size := picture.get_size() * wide / picture.get_width()
	draw_texture_rect(picture, Rect2(at - size / 2.0, size), false)


func to_dict() -> Dictionary:
	return {"trash_today": trash_today, "let_go": let_go}


func restore(saved: Dictionary) -> void:
	put_away()
	_off_left = 0.0
	trash_today = int(saved.get("trash_today", 0))
	let_go = int(saved.get("let_go", 0))
