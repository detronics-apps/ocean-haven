class_name HouseLights
extends Sprite2D
## The warm light in a building's windows after dark, and a soft pool of it on the ground in front:
## on one by one in the evening, out one by one towards midnight, on again before dawn, out once it's
## light. Someone's home waits for them: its light comes on when they've gone in (Person). Painted
## over the picture (<picture>_lit.png, tools/make_night_lights.py), not real lights: they cost a
## phone next to nothing. A picture without one stays dark (docks, gates, places for animals, the
## recycling centre: nobody's there at night). Some doors are shut for the night (<picture>_shut.png).

## Hours. Each house is up to SPREAD later than the first, always by the same.
const EVENING := 18.5
const LATE := 23.0
const BEFORE_DAWN := 4.8
const DAYLIGHT := 6.5
const SPREAD := 0.9
## Seconds to come on or go out, how often it looks at the time, and the light on the ground.
const FADE := 1.2
const LOOK_EVERY := 0.4
const POOL := Color(1.0, 0.74, 0.38, 0.30)

## Whose home it is (in the evening it's dark until they're in).
var waits_for: Person
## A lighthouse's lamp: on from dusk to dawn (LighthouseLamp).
var lamp := false
var _of: Sprite2D
var _drawn: Texture2D
var _late := 0.0
var _look := 0.0
var _goal := 0.0
var _pool: Sprite2D
var _door: Sprite2D

static var _bright: CanvasItemMaterial
static var _adds: CanvasItemMaterial
static var _round: GradientTexture2D


## The lights for `of`'s picture (null if it has none).
static func on(of: Sprite2D) -> HouseLights:
	if not of.texture or not (ResourceLoader.exists(_path(of.texture)) or ResourceLoader.exists(_path(of.texture, "_shut"))):
		return null
	var door := Sprite2D.new()
	door.name = "Door"
	door.centered = of.centered
	door.offset = of.offset
	door.visible = false
	of.add_child(door)
	var lights := HouseLights.new()
	lights.name = "Lights"
	lights._of = of
	lights._door = door
	of.add_child(lights)
	return lights


static func _path(picture: Texture2D, what := "_lit") -> String:
	return picture.resource_path.get_basename() + what + ".png"


func _ready() -> void:
	if not _bright:  # (as bright at night as they're painted: the night's tint leaves them alone)
		_bright = CanvasItemMaterial.new()
		_bright.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_adds = _bright.duplicate()
		_adds.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		var fade := Gradient.new()
		fade.set_color(0, Color.WHITE)
		fade.set_color(1, Color(1, 1, 1, 0))
		_round = GradientTexture2D.new()
		_round.gradient = fade
		_round.fill = GradientTexture2D.FILL_RADIAL
		_round.fill_from = Vector2(0.5, 0.5)
		_round.fill_to = Vector2(1.0, 0.5)
	material = _bright
	centered = _of.centered
	offset = _of.offset
	_late = float(hash(Vector2i(_of.global_position)) % 100) / 100.0
	_pool = Sprite2D.new()
	_pool.texture = _round
	_pool.material = _adds
	_pool.modulate = POOL
	_pool.show_behind_parent = true
	add_child(_pool)
	_fit()
	_goal = _wanted()
	_door.visible = _is_shut()
	_shine(_goal)


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = LOOK_EVERY
		_goal = _wanted()
		_door.visible = _is_shut()
		if _of.texture != _drawn:
			_fit()
	if modulate.a != _goal:
		_shine(move_toward(modulate.a, _goal, delta / FADE))


## Whether the windows are lit (or coming on).
func is_lit() -> bool:
	return _goal > 0.0


func _shine(how_much: float) -> void:
	modulate.a = how_much
	visible = how_much > 0.0


## Doors: shut once whoever lives there is in, or for the night.
func _is_shut() -> bool:
	if is_instance_valid(waits_for):
		return waits_for.indoors
	var hour := GameClock.time_of_day * 24.0
	return hour >= EVENING + _late * SPREAD or hour < DAYLIGHT + _late * 0.5


func _wanted() -> float:
	if not texture:
		return 0.0
	if lamp:
		return LighthouseLamp.brightness(GameClock.time_of_day)
	var building := _of.get_parent() as Building
	if building and building.damaged:
		return 0.0
	var hour := GameClock.time_of_day * 24.0
	var late := _late * SPREAD
	if hour >= BEFORE_DAWN + late and hour < DAYLIGHT + late * 0.5:
		return 1.0
	if hour < 12.0 or hour >= LATE + late:
		return 0.0
	if is_instance_valid(waits_for):
		return 1.0 if waits_for.indoors else 0.0
	return 1.0 if hour >= EVENING + late else 0.0


## The lit picture that goes with the building's (an upgrade changes it), and its pool of light.
func _fit() -> void:
	_drawn = _of.texture
	texture = DataFiles.res(_path(_drawn)) if ResourceLoader.exists(_path(_drawn)) else null
	_door.texture = DataFiles.res(_path(_drawn, "_shut")) if ResourceLoader.exists(_path(_drawn, "_shut")) else null
	var size := _drawn.get_size()
	_pool.visible = not lamp
	_pool.position = Vector2(0.0, size.y * 0.42) if centered else Vector2(size.x * 0.5, size.y * 0.93)
	_pool.scale = Vector2(size.x * 1.25, size.x * 0.55) / 64.0
