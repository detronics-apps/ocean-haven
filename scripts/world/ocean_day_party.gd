class_name OceanDayParty
extends Node2D
## What goes up on the Starting Island for Ocean Day (People.ocean_day): in the last week before
## the season clock's arrow is back at the top, one new thing a day near Maya and Tom, and nobody
## says what it's for. On the day everyone stands round it, and after dark the lanterns (bottles the
## ranger picked up) are lit. Pictures only: it never blocks the ranger or a building (it moves over
## if something's built there), and it's gone the morning after.

const ART := "res://assets/environment/ocean_day/%s.png"
const DAYS := 7
## The ground it needs, tiles: the string of lanterns along the back, the table in the middle.
const ROOM := Vector2i(7, 4)
## What's up from which day on: [day (1..DAYS, DAYS + 1 = the day itself), last day, picture,
## where its foot is (tiles from the top-left corner)]. The rope and what hangs on it share a place.
const PIECES := [
	[1, 8, "poles", Vector2(3.5, 1.0)],
	[2, 8, "flags", Vector2(3.5, 1.0)],
	[3, 6, "table", Vector2(3.5, 2.9)],
	[4, 8, "bench", Vector2(1.0, 2.9)],
	[4, 8, "bench", Vector2(6.0, 2.9)],
	[5, 8, "jars", Vector2(3.5, 1.0)],
	[6, 7, "sheet", Vector2(6.3, 1.9)],
	[7, 8, "table_laid", Vector2(3.5, 2.9)],
	[8, 8, "big_lantern", Vector2(6.3, 1.9)],
]
## Where people stand on the day, tiles: Maya and Tom behind the table, then the guests.
const PLACES: Array[Vector2] = [Vector2(2.5, 1.8), Vector2(4.5, 1.8), Vector2(1.5, 1.8), Vector2(5.5, 1.8), Vector2(0.5, 1.8),
	Vector2(1.5, 3.8), Vector2(5.5, 3.8), Vector2(2.5, 3.8), Vector2(4.5, 3.8), Vector2(0.5, 3.8), Vector2(6.5, 3.8), Vector2(6.8, 2.7), Vector2(3.5, 1.8)]
## Maya's mum's: between Maya and Tom.
const MUM := 12
const RANGER := Vector2(3.5, 3.9)

## How much is up (0 = nothing).
var step := 0
var _corner := Vector2i.ZERO
var _check := 0.0
var _jars: Sprite2D
var _lights: Array[PointLight2D] = []


func _enter_tree() -> void:
	add_to_group("ocean_day_party")


func _ready() -> void:
	name = &"OceanDayParty"
	y_sort_enabled = true


func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0:
		return
	_check = 2.0
	put_up()


## Puts up what belongs up today.
func put_up() -> void:
	var now := step_now()
	if now != step or (now > 0 and not _free(_corner)):
		step = now
		_build()
	if _jars:
		var lit := LighthouseLamp.brightness(GameClock.time_of_day)
		_jars.texture = DataFiles.res(ART % ("jars_lit" if lit > 0.0 else "jars"))
		for light in _lights:
			light.enabled = lit > 0.0
			light.energy = lit


## 1 to DAYS in the last week (and DAYS while the party waits for the ranger), DAYS + 1 on the day.
static func step_now() -> int:
	return DAYS + 1 if People.is_ocean_day() else clampi(DAYS + 1 - People.days_to_party(), 0, DAYS)


## Where someone stands on the day (`place`: PLACES).
func place_for(place: int) -> Vector2:
	return _at(PLACES[place % PLACES.size()])


func ranger_place() -> Vector2:
	return _at(RANGER)


func _at(tiles: Vector2) -> Vector2:
	return Terrain.centre_of(_corner) + (tiles - Vector2(0.5, 0.5)) * Terrain.TILE


func _build() -> void:
	for child in get_children():
		child.queue_free()
	_jars = null
	_lights.clear()
	if step <= 0:
		return
	_corner = _find_room()
	for piece: Array in PIECES:
		if step < piece[0] or step > piece[1]:
			continue
		var one := Sprite2D.new()
		one.texture = DataFiles.res(ART % piece[2])
		one.scale = Vector2.ONE * 0.5
		one.offset = Vector2(0, -one.texture.get_height() / 2.0)  # (its foot on the ground: y-sorted)
		one.position = _at(piece[3])
		add_child(one)
		if piece[2] == "jars":
			_jars = one
			for x in [-60.0, 60.0]:
				var light := LighthouseLamp.glow(110.0)
				light.position = Vector2(x, -36) * 2.0  # (in the picture's own pixels)
				light.scale = Vector2(2, 2)
				one.add_child(light)
				_lights.append(light)
	Shadow.under(self, null, 90.0, _at(Vector2(3.5, 2.9)))


## Free ground for it, as near the first of the island's people (Maya) as there is.
func _find_room() -> Vector2i:
	var by := Terrain.cell_of((People.on(People.OCEAN_DAY_ISLAND)[0] as PersonData).spot) - ROOM / 2
	for ring in 26:
		for dx in range(-ring, ring + 1):
			for dy in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) == ring and _free(by + Vector2i(dx, dy)):
					return by + Vector2i(dx, dy)
	return by


## Whether its ground at `corner` is land with nothing on it (people are fine: they only stand there).
func _free(corner: Vector2i) -> bool:
	var ground := Rect2i(corner, ROOM)
	for x in ROOM.x:
		for y in ROOM.y:
			if not Terrain.at(get_tree(), Terrain.centre_of(corner + Vector2i(x, y))) in ["sand", "grass"]:
				return false
	for plant: Node2D in get_tree().get_nodes_in_group("plants"):
		if ground.has_point(Terrain.cell_of(plant.global_position)):
			return false
	for building: Building in get_tree().get_nodes_in_group("buildings"):
		if building.rect().intersects(ground):
			return false
	return true
