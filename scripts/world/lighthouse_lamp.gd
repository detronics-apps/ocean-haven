class_name LighthouseLamp
extends Node2D
## A lighthouse's lamp (Tom's and Bram's: PersonData.lamp): at dusk it comes on, a warm glow with two
## beams turning slowly over the sand and the sea, and at dawn it goes out. One light, so it stays
## cheap on a phone; it sleeps with its island (IslandSleep), and does nothing by day.

const COLOUR := Color(1.0, 0.86, 0.55)
## How far the beams reach, world pixels, and how long one turn takes, seconds.
const REACH := 260.0
const TURN_SECONDS := 9.0
## When it's fully on, as parts of the day (0 = midnight): from dusk to dawn, a little fade each side.
const DUSK := 0.76
const DAWN := 0.27
const FADE := 0.05
const BRIGHT := 1.5

## Always on, whatever the time (a story scene).
var always := false
var _light: PointLight2D
static var _picture: Texture2D


func _ready() -> void:
	_light = PointLight2D.new()
	_light.name = "Light"
	_light.texture = picture()
	_light.texture_scale = REACH / (_light.texture.get_width() / 2.0)
	_light.color = COLOUR
	_light.range_z_min = -100
	_light.range_z_max = 100
	_light.rotation = randf() * TAU
	add_child(_light)
	_shine()


func _process(delta: float) -> void:
	_shine()
	if _light.enabled:
		_light.rotation += TAU / TURN_SECONDS * delta


func _shine() -> void:
	var on := 1.0 if always else brightness(GameClock.time_of_day)
	_light.enabled = on > 0.0
	_light.energy = BRIGHT * on


## 0 (day) to 1 (night) at `time` of day.
static func brightness(time: float) -> float:
	return clampf(maxf((time - DUSK) / FADE, (DAWN - time) / FADE), 0.0, 1.0)


## A plain round glow reaching `reach` pixels (lanterns: OceanDayParty, the ranger's rowboat).
static func glow(reach: float) -> PointLight2D:
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.4, Color(1, 1, 1, 0.35))
	var round := GradientTexture2D.new()
	round.gradient = fade
	round.fill = GradientTexture2D.FILL_RADIAL
	round.fill_from = Vector2(0.5, 0.5)
	round.fill_to = Vector2(1.0, 0.5)
	round.width = 64
	round.height = 64
	var light := PointLight2D.new()
	light.texture = round
	light.texture_scale = reach / 32.0
	light.color = COLOUR
	light.range_z_min = -100
	light.range_z_max = 100
	return light


## The light's shape, made once: a round glow, and two soft beams opposite each other.
static func picture() -> Texture2D:
	if _picture:
		return _picture
	const SIZE := 256
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var middle := Vector2(SIZE, SIZE) / 2.0
	for y in SIZE:
		for x in SIZE:
			var from := (Vector2(x, y) + Vector2(0.5, 0.5) - middle) / (SIZE / 2.0)
			var far := from.length()
			var glow := clampf(1.0 - far / 0.24, 0.0, 1.0)
			var off := absf(wrapf(from.angle(), -PI / 2.0, PI / 2.0))  # (from the nearer beam's middle)
			var beam := clampf(1.0 - off / 0.2, 0.0, 1.0) * clampf(1.0 - far, 0.0, 1.0)
			var light := maxf(glow * glow, beam * 0.75)
			image.set_pixel(x, y, Color(light, light, light, light))
	_picture = ImageTexture.create_from_image(image)
	return _picture
