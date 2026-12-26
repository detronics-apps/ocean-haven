class_name Person
extends Node2D
## Someone on an island (PersonData). They've a usual spot, at their place (a camp, a lighthouse) or
## beside the building their work moved to, where the ranger can count on finding them; by day they
## now and then go for a little walk round it and come back. At dusk they walk home with a lantern
## and go in (then their windows light up: HouseLights), so at night there's nobody about to talk to;
## in the morning they come out again. The ranger talks to them with the action button; a "!"
## above them means they've something new to say (People.has_news).

## How close the ranger (on foot or in a boat) must be to talk.
const TALK_RANGE := 60.0
## How far to look for a free spot if something has been built where they stand.
const FREE_RINGS := 4
## Hours: when the first of them goes home (each up to BED_SPREAD later, always the same), and when
## they come out again (the ranger wakes at 6: they see it).
const BED := 18.7
const BED_SPREAD := 0.6
const UP := 6.05
const UP_SPREAD := 0.35
## Walking: pixels a second; how long they stand between walks and at each stop (seconds), how far a
## walk goes (tiles), and how near the ranger can come before they stop and wait for them.
const PACE := 24.0
const STAND := Vector2(30, 80)
const STOP := Vector2(2, 6)
const STROLL_TILES := 4
const WAIT_FOR_RANGER := 56.0
## A jump in the clock longer than this (parts of a day: a night's sleep, a voyage, a loaded save):
## they're simply where they should be by now, without the walk.
const JUMP := 0.01
## Now and then the walk is to the island's well, once it's mended (RepairSpot), and back with a pail.
const WATER_CHANCE := 0.35
const DRAWING := 5.0
const FURTHER := 8
## Or they ride the island's pontoon once round (Pontoon), if one of its stops is that near.
const RIDE_CHANCE := 0.3
const PAIL := preload("res://assets/buildings/mending/bucket.png")

@export var data: PersonData

var _place: Sprite2D
var _news: Label
var _check := 0.0
## In for the night.
var indoors := false
## Someone visiting goes in with the person they came to see.
var host: Person
var _look: Avatar
var _shadow: Shadow
var _home: Building
var _lamp: LighthouseLamp
var _lights: HouseLights
var _well: RepairSpot
var _pail: Sprite2D
var _has_water := false
## The pontoon they're waiting for or on their way to ride, its stop, and the sand they step off onto
## and back on; `aboard` while it carries them, `crossing` while they step on or off (it waits).
var _ride: Pontoon
var _ride_stop := 0
var _landing := Vector2.INF
var aboard: Pontoon
var crossing: Pontoon
var _been_round := false
var _usual := Vector2.INF
var _way := PackedVector2Array()
var _going_in := false
var _stand := 0.0
var _stops := 0
var _seen_at := -1.0


func _enter_tree() -> void:
	add_to_group("people")
	add_to_group("interactables")
	add_to_group("occupies")


func _ready() -> void:
	name = ("Visitor_%s" if data.role == People.VISITOR else "Person_%s") % data.id
	if data.place:
		_place = Sprite2D.new()
		_place.texture = data.place
		_place.centered = false
		_place.top_level = true  # stays at their spot when they move to their building
		_place.scale = Vector2.ONE * data.place_scale
		_place.global_position = data.spot + data.place_offset - Vector2(0, data.place.get_height() * data.place_scale)
		_place.z_index = -1
		add_child(_place)
		# (a soft shadow right at its foot, as under every building: in the place's own pixels)
		var foot := Shadow.drawn(data.place)
		var shadow := Shadow.under(_place, null, foot.size.x * 0.9, Vector2(foot.position.x + foot.size.x / 2.0, foot.end.y - Shadow.TUCK / data.place_scale))
		shadow.scale.y = clampf(foot.size.x * data.place_scale * 0.27, 5.0, Shadow.TALL) / 64.0 / data.place_scale
		if data.lamp != Vector2.ZERO:
			_lamp = LighthouseLamp.new()
			_lamp.name = "Lamp"
			_lamp.top_level = true
			_lamp.global_position = _place.global_position + data.lamp * data.place_scale
			add_child(_lamp)
		_lights = HouseLights.on(_place)
		if _lights:
			_lights.waits_for = self
		_show_lamp()
	_look = look_of(data)
	add_child(_look)
	_shadow = Shadow.under(self, null, 22.0, Vector2(0, -2))  # (round the boots: lower, they seemed to float)
	HandLantern.give(self, _look)
	_pail = Sprite2D.new()
	_pail.texture = PAIL
	_pail.scale = Vector2.ONE * 0.4
	_pail.visible = false
	add_child(_pail)
	_news = Label.new()
	_news.text = "!"
	_news.add_theme_font_size_override("font_size", 28)
	_news.add_theme_constant_override("outline_size", 8)
	_news.add_theme_color_override("font_color", Color("f6d36b"))
	_news.add_theme_color_override("font_outline_color", Color.BLACK)
	_news.scale = Vector2(0.5, 0.5)
	_news.position = Vector2(-4, -50)
	_news.z_index = 100
	add_child(_news)
	settle()


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 1.0
		settle()
		_show_lamp()
		_news.visible = not indoors and People.has_news(data)
		_news.add_theme_color_override("font_color", Color("ff6a4d") if People.nervous(data) else Color("f6d36b"))  # (red: scared)
	_walk(delta)
	_pail.visible = _has_water and not indoors and not _way.is_empty()
	if _pail.visible:  # (in the hand on the side they're walking to)
		_pail.position = Vector2(8.0 * signf(_look.scale.x), -6.0) + Vector2(0, roundf(_look.position.y))


## A lighthouse's lamp, out until it's been mended (PersonData.mended_by).
func _show_lamp() -> void:
	if not _lamp:
		return
	var works := data.mended_by == &"" or Fleet.has_flag(StringName("mended_%s" % data.mended_by))
	var picture := data.place if works else data.place_broken
	if _lamp.visible == works and _place.texture == picture and (not _lights or _lights.lamp == works):
		return
	_place.texture = picture
	_lamp.visible = works
	if _lights:
		_lights.lamp = works


# --- Their day ---

## Whether `person` is in for the night now (never on Ocean Day's evening).
static func in_bed(person: PersonData) -> bool:
	if People.is_ocean_day() and person.region == People.OCEAN_DAY_ISLAND:
		return false
	var late := float(hash(String(person.id)) % 100) / 100.0
	var hour := GameClock.time_of_day * 24.0
	return hour >= BED + late * BED_SPREAD or hour < UP + late * UP_SPREAD


## Where the ranger can count on finding them by day.
func usual_spot() -> Vector2:
	return _usual


## Once a second (and as the party begins: People.ocean_day): whether it's time to go in, come out, or stretch their legs.
func settle() -> void:
	var moved := _find_usual()
	var jumped := absf(GameClock.now() - _seen_at) > JUMP
	_seen_at = GameClock.now()
	if _ride and not jumped and (aboard or crossing or not in_bed(data)):
		_go_round()
		return
	_ride = null
	aboard = null
	crossing = null
	if in_bed(data):
		if jumped:
			_go_in(true)
		elif not indoors and not _going_in:
			_head_home()
		return
	if indoors:
		if (jumped and not moved and GameClock.time_of_day * 24.0 > UP + 2.0) or People.party_place(data) != Vector2.INF:
			_be_there()  # (the party's begun: they're at the table already, as the guests are)
		else:
			_come_out()
	elif moved or jumped:
		_be_there()
	elif _way.is_empty():
		_stand -= 1.0
		if _stand <= 0.0:
			_stretch_legs()


## At their usual spot, just standing.
func _be_there() -> void:
	_show(true)
	_way.clear()
	_going_in = false
	_well = null
	_has_water = false
	_stops = 0
	_stand = randf_range(STAND.x, STAND.y)
	global_position = _usual


func _head_home() -> void:
	_going_in = true
	_way = _path_to(_usual, FURTHER) if global_position.distance_to(_usual) > 4.0 else PackedVector2Array([_usual])
	if _way.is_empty():  # (too far, or no way there on foot)
		_go_in()
		return
	_way.append(_door())


func _go_in(at_once := false) -> void:
	_way.clear()
	_going_in = false
	_well = null
	_has_water = false
	if indoors:
		return
	if at_once:
		_show(false)
		global_position = _door()
		return
	indoors = true
	_news.visible = false
	var fade := create_tween()
	fade.tween_property(_look, "modulate:a", 0.0, 0.4)
	fade.parallel().tween_property(_shadow, "modulate:a", 0.0, 0.4)
	fade.tween_callback(func() -> void:
		if indoors:
			_show(false)
			global_position = _door())


func _come_out() -> void:
	global_position = _door()
	_show(true)
	_look.set_view(Avatar.View.FRONT)
	_look.modulate.a = 0.0
	create_tween().tween_property(_look, "modulate:a", 1.0, 0.4)
	_way = _path_to(_usual, FURTHER)  # (never straight across: there may be water between)
	if _way.is_empty():
		_be_there()
	elif _way.size() > 1:  # (not back to the middle of the doorstep first)
		_way.remove_at(0)


func _show(out: bool) -> void:
	indoors = not out
	_look.visible = out
	_shadow.visible = out
	_look.modulate.a = 1.0
	_shadow.modulate.a = 1.0


## A little walk: a stop or two near their usual spot, and back. Not while they're scared, have
## company at the party, or haven't met the ranger yet (who's been told where to find them).
func _stretch_legs() -> void:
	_stand = randf_range(STAND.x, STAND.y)
	if not People.has_met(data) or People.nervous(data) or People.party_place(data) != Vector2.INF or data.role == People.VISITOR:
		return
	if _stops <= 0 and global_position.distance_to(_usual) > 4.0:
		_way = _path_to(_usual, FURTHER)
		if _way.is_empty():
			_be_there()
		return
	if _stops <= 0 and randf() < WATER_CHANCE and _go_for_water():
		return
	if _stops <= 0 and randf() < RIDE_CHANCE and _go_for_a_ride():
		return
	_stops = randi_range(1, 2) if _stops <= 0 else _stops
	var from := Terrain.cell_of(_usual)
	for tries in 6:
		var cell := from + Vector2i(randi_range(-STROLL_TILES, STROLL_TILES), randi_range(-STROLL_TILES, STROLL_TILES))
		var way := _path_to(Terrain.centre_of(cell) + Vector2(0, 8))
		if way.size() >= 2 and way.size() <= STROLL_TILES * 2:
			_way = way
			break
	if _way.is_empty() and global_position.distance_to(_usual) < 4.0:  # (nowhere to go, like Bram's little islet: to the door and back)
		_way = PackedVector2Array([_door()])
	_stops -= 1
	_stand = randf_range(STOP.x, STOP.y)


## Off to the island's well, if it's mended, near enough to walk to and nobody else is there.
func _go_for_water() -> bool:
	for well: RepairSpot in get_tree().get_nodes_in_group("repairs"):
		if well.data.region != data.region or not well.is_mended():
			continue
		for at in well.data.fetch_from:
			if get_tree().get_nodes_in_group("people").any(func(p: Person) -> bool: return p != self and (p.global_position.distance_to(at) < 20.0 or p._well == well)):
				continue
			_way = _path_to(at, FURTHER)  # (Tom goes all the way round the lagoon)
			if not _way.is_empty():
				_well = well
				return true
	return false


## Off to the pontoon, if it's mended and stops near enough to walk to: once round and home again. Not
## with something to tell the ranger, who's on the way to them.
func _go_for_a_ride() -> bool:
	if People.has_news(data):
		return false
	for pontoon: Pontoon in get_tree().get_nodes_in_group("pontoons"):
		if pontoon.data.region != data.region or not pontoon.is_mended():
			continue
		var best := FURTHER * float(Terrain.TILE)
		for stop in pontoon.data.stops.size():
			var place := pontoon.landing(stop)
			if place.is_empty() or _usual.distance_to(place.land) >= best:
				continue
			var way := _path_to(place.land, FURTHER)
			if not way.is_empty():
				best = _usual.distance_to(place.land)
				_way = way
				_ride = pontoon
				_ride_stop = stop
				_landing = place.land
				_been_round = false
		return _ride != null
	return false


## Once a second while they're riding: wait for it, step on, go round, step off, walk home.
func _go_round() -> void:
	if not _way.is_empty():
		return
	if crossing:  # (they've stepped over)
		aboard = null if aboard else crossing
		crossing = null
		if not aboard:
			_ride = null
			_stops = 0
			_stand = 0.0  # (and home)
		return
	if not _ride.lies_at(_ride_stop):
		_been_round = aboard != null
		return
	var here: Vector2 = _ride.landing(_ride_stop).get("land", Vector2.INF)
	if not aboard and here == _landing:
		crossing = _ride
		_way = PackedVector2Array([_ride.place_aboard(self)])
	elif not aboard:  # (it lands somewhere else now)
		_ride = null
	elif _been_round:
		crossing = _ride
		_way = PackedVector2Array([here])


func _walk(delta: float) -> void:
	if indoors or _way.is_empty():
		if _look.position.y != 0.0:
			_look.stroll(Vector2.ZERO, delta)
		return
	if not _going_in and not crossing and _ranger_near():
		_look.stroll(Vector2.ZERO, delta)
		_look.set_view(Avatar.View.FRONT)
		return
	var before := global_position
	global_position = global_position.move_toward(_way[0], PACE * delta)
	_look.stroll(global_position - before, delta)
	if global_position.distance_to(_way[0]) > 0.5:
		return
	_way.remove_at(0)
	if not _way.is_empty():
		return
	_look.stroll(Vector2.ZERO, delta)
	if _going_in:
		_go_in()
	elif _well:  # (they turn to it and let the bucket down)
		_look.scale.x = -1.0 if _well.global_position.x < global_position.x else 1.0
		_look.set_view(Avatar.View.SIDE)
		_well.draw_water()
		_well = null
		_has_water = true
		_stand = DRAWING
	elif _ride:  # (at the water's edge, or on the boards: looking out)
		_look.set_view(Avatar.View.FRONT)
	elif global_position.distance_to(_usual) < 4.0:  # (home from the walk)
		_has_water = false
		_look.set_view(Avatar.View.FRONT)
		_stops = 0
		_stand = randf_range(STAND.x, STAND.y)


func _ranger_near() -> bool:
	var ranger := ControlledBody.active(get_tree())
	return ranger and ranger.global_position.distance_to(global_position) < WAIT_FOR_RANGER


## The way there on foot, round water, buildings, trees and people's places, going at most `room` tiles
## round (empty: none nearby).
func _path_to(to: Vector2, room := 3) -> PackedVector2Array:
	var from := Terrain.cell_of(global_position)
	var goal := Terrain.cell_of(to)
	var area := Rect2i(from, Vector2i.ONE).merge(Rect2i(goal, Vector2i.ONE)).grow(room)
	if area.size.x > 18 + 2 * room or area.size.y > 18 + 2 * room:
		return PackedVector2Array()
	var grid := AStarGrid2D.new()
	grid.region = area
	grid.cell_size = Vector2(Terrain.TILE, Terrain.TILE)
	grid.offset = Vector2(Terrain.TILE / 2.0, Terrain.TILE / 2.0 + 8.0)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			if not Terrain.walkable(get_tree(), Terrain.centre_of(Vector2i(x, y))):
				grid.set_point_solid(Vector2i(x, y))
	for building: Building in get_tree().get_nodes_in_group("buildings"):
		_block(grid, area, building.rect())
	for plant: Node2D in get_tree().get_nodes_in_group("plants"):
		_block(grid, area, Rect2i(Terrain.cell_of(plant.global_position), Vector2i.ONE))
	for someone: Person in get_tree().get_nodes_in_group("people"):
		if someone._place and someone._place.visible:  # (all of it: nobody walks over a tent's roof; but not a tile it only just reaches)
			var size := someone._place.texture.get_size() * someone._place.scale
			var top := Terrain.cell_of(someone._place.global_position + Vector2(14, 6))
			# (but not a last row where their feet, 24 px down a tile, come in front of it: Kai's hut fills the islet)
			_block(grid, area, Rect2i(top, Terrain.cell_of(someone._place.global_position + size - Vector2(14, 25)) - top + Vector2i.ONE))
	if goal != Terrain.cell_of(_usual) and grid.is_point_solid(goal):
		return PackedVector2Array()
	grid.set_point_solid(from, false)
	grid.set_point_solid(goal, false)
	var way := grid.get_point_path(from, goal)
	if not way.is_empty():
		way[-1] = to
	return way


func _block(grid: AStarGrid2D, area: Rect2i, cells_taken: Rect2i) -> void:
	var here := area.intersection(cells_taken)
	if here.has_area():
		grid.fill_solid_region(here)


## Where they go in: the door of the building they work in now, of their place, or of the person
## they're visiting.
func _door() -> Vector2:
	if is_instance_valid(_home):
		var rect := _home.rect()
		var wide := _home.data.texture.get_width() * _home.data.picture_scale
		var from_middle := 0.0 if _home.data.door < 0.0 else _home.data.door * _home.data.picture_scale - wide / 2.0
		return Vector2((rect.position.x + rect.size.x / 2.0) * Terrain.TILE + from_middle, rect.end.y * Terrain.TILE - 2.0)
	if _place:
		var size := _place.texture.get_size() * _place.scale
		return _place.global_position + Vector2(size.x / 2.0 if data.door < 0.0 else data.door * _place.scale.x, size.y - 1.0)
	return host._door() if is_instance_valid(host) else _usual


## Gone (a visitor whose day is over): fades if the ranger could see them.
func leave() -> void:
	remove_from_group("visitors")
	remove_from_group("interactables")
	if indoors or not can_process():
		queue_free()
		return
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.6)
	fade.tween_callback(queue_free)


## Their layered look, from the avatar parts (no ranger profile: their own colours). Also
## the Observatory's "Who you have met".
static func look_of(data: PersonData) -> Avatar:
	var look := Avatar.new()
	look.name = "Look"
	look.person = data
	return look


## Works out their usual spot: beside their building once it's built, else their own; the nearest
## free spot if something's been built there. True if it isn't where it was.
func _find_usual() -> bool:
	var at := data.spot
	_home = null
	if data.moves_to != &"":
		for building: Building in get_tree().get_nodes_in_group("buildings"):
			if building.data.id == data.moves_to and not building.is_queued_for_deletion() \
					and Regions.nearest(building.global_position).id == data.region:
				var rect := building.rect()
				var beside := Terrain.centre_of(Vector2i(rect.position.x - 1, rect.end.y - 1))
				if Terrain.walkable(get_tree(), _free_spot(beside)):
					at = beside  # (never out on the water: then they stay at their own place)
					_home = building
					if building.lights:
						building.lights.waits_for = self
				break
	if _place:
		_place.visible = at == data.spot
	if data.role != People.VISITOR and People.party_place(data) != Vector2.INF:
		at = People.party_place(data)
	at = _free_spot(at)
	var moved := at.distance_to(_usual) > 1.0
	_usual = at
	return moved


func _free_spot(at: Vector2) -> Vector2:
	var cell := Terrain.cell_of(at)
	for ring in FREE_RINGS + 1:
		for dx in range(-ring, ring + 1):
			for dy in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var next := cell + Vector2i(dx, dy)
				if _free(next):
					return at if ring == 0 else Terrain.centre_of(next) + Vector2(0, 8)
	return at


func _free(cell: Vector2i) -> bool:
	if not Terrain.walkable(get_tree(), Terrain.centre_of(cell)):
		return false
	for building: Building in get_tree().get_nodes_in_group("buildings"):
		if building.rect().has_point(cell):
			return false
	return true


## What's in the way when building here.
func blocker_name() -> String:
	return data.short_name


## The tiles they and their place take up (nothing can be built there).
func cells() -> Array[Vector2i]:
	var list: Array[Vector2i] = [Terrain.cell_of(_usual)]
	if not indoors and Terrain.cell_of(global_position) not in list:  # (out for a walk)
		list.append(Terrain.cell_of(global_position))
	if _place and _place.visible:  # the tiles along the bottom of their place
		var size := _place.texture.get_size() * _place.scale
		for x in range(int(_place.global_position.x + 4.0), int(_place.global_position.x + size.x - 3.0), Terrain.TILE / 2):
			var cell := Terrain.cell_of(Vector2(x, _place.global_position.y + size.y - 4.0))
			if cell not in list:
				list.append(cell)
	return list


func actions() -> Array:
	var ranger := ControlledBody.active(get_tree())
	if indoors or not ranger or ranger.global_position.distance_to(global_position) > TALK_RANGE:
		return []
	return [{"label": "Talk to %s" % data.short_name, "do": talk, "helps": People.has_news(data)}]


## At their door at night: the line above the buttons.
func info_line() -> String:
	var ranger := ControlledBody.active(get_tree())
	if not indoors or not ranger or ranger.global_position.distance_to(global_position) > TALK_RANGE:
		return ""
	return "%s is in for the night" % data.short_name


func talk() -> void:
	get_tree().call_group("talk_box", "open", data, People.talk(data))
