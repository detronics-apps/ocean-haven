class_name SeasonClock
extends Control
## The one clock, top middle of the screen. Its ring is the year: four coloured seasons, and a white
## arrow that goes round once in a year (GameClock.year_turn) from the top, the day the ranger landed.
## No numbers, and nothing else on it. In the last week before Ocean Day the arrow itself turns into a
## twinkling gold star (nobody ever explains it); on the day it's at the top, big, flashing and
## sparkling; once the party has been it's an arrow again (the owner). The clock's middle is the day: the sun comes up out of the sea
## on the left, is highest at midday and goes down on the right; then the moon does the same.

const DIAL := preload("res://assets/ui/season_clock/dial.png")
const STAR := preload("res://assets/ui/season_clock/star.png")
const SUN := preload("res://assets/ui/season_clock/sun.png")
const MOON := preload("res://assets/ui/season_clock/moon.png")
const MIDDLE := Vector2(44.5, 46.5)
## The open middle of dial.png, and where the season ring runs (tools/make_ocean_day_art.py).
const HOLE := 25.5
const RING := Vector2(25.0, 41.0)
const LINE := Color("18121a")
## Where the sea starts under the middle, and how far out and up the sun and moon go.
const HORIZON := 9.0
const ARC := Vector2(17.0, 21.0)
## The sun is up between these hours, the moon the rest of the day.
const SUNRISE := 6.0
const SUNSET := 18.5
## The sky (and the sea, a darker shade of it) through the day: hour -> colour.
const SKY := {0.0: Color("1d2b52"), 5.0: Color("1d2b52"), 6.2: Color("f2a65e"), 7.0: Color("f0d6a6"), 8.0: Color("7cc6e8"),
	16.5: Color("7cc6e8"), 17.5: Color("f0d6a6"), 18.3: Color("f2a65e"), 19.6: Color("1d2b52"), 24.0: Color("1d2b52")}
## The arrow is a star from this many days before Ocean Day.
const NEARLY := 7

var _drawn := -1.0


func _ready() -> void:
	custom_minimum_size = Vector2(89, 90)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Ocean Day itself (or it's due, waiting for the ranger to come home).
static func party() -> bool:
	return People.is_ocean_day() or People.days_to_party() <= 0


## Drawn again only once the sun or moon has moved a little (every few seconds), or the star
## twinkles (a few times a second).
func _process(_delta: float) -> void:
	var now := floorf(GameClock.now() * 200.0)
	if party() or People.days_to_party() <= NEARLY:
		now += floorf(Time.get_ticks_msec() / (100.0 if party() else 250.0)) * 1000.0
	if now != _drawn:
		_drawn = now
		queue_redraw()


func _draw() -> void:
	_draw_day(GameClock.time_of_day * 24.0)
	draw_texture(DIAL, MIDDLE - DIAL.get_size() / 2.0)
	if party():
		_draw_party(Time.get_ticks_msec() / 1000.0)
		return
	var out := Vector2.UP.rotated(GameClock.year_turn() * TAU)
	if People.days_to_party() <= NEARLY:
		var bright := 1.15 + 0.35 * sin(Time.get_ticks_msec() / 400.0)
		draw_texture(STAR, (MIDDLE + out * 34.0 - STAR.get_size() / 2.0).round(), Color(bright, bright, bright))
		return
	var side := out.orthogonal()
	draw_colored_polygon(PackedVector2Array([MIDDLE + out * (RING.x - 2.5), MIDDLE + out * (RING.y + 2.0) + side * 10.5, MIDDLE + out * (RING.y + 2.0) - side * 10.5]), LINE)
	draw_colored_polygon(PackedVector2Array([MIDDLE + out * (RING.x + 1.5), MIDDLE + out * RING.y + side * 7.5, MIDDLE + out * RING.y - side * 7.5]), Color.WHITE)


## The star has reached the top: twice the size, flashing, and sparkles popping up round the ring.
func _draw_party(time: float) -> void:
	var glow := 1.0 + 0.5 * absf(sin(time * 4.0))
	draw_texture_rect(STAR, Rect2(MIDDLE.x - 19.0, -2, 38, 38), false, Color(glow, glow, glow))
	for i in 7:
		var beat := time * 1.3 + i * 0.37
		var at := MIDDLE + Vector2.from_angle(i * 2.4 + floorf(beat) * 1.9) * (30.0 + (i * 5) % 13)
		var big := sin(fmod(beat, 1.0) * PI) * 4.0
		draw_rect(Rect2(at - Vector2(big, 0.75), Vector2(big * 2.0, 1.5)), Color("fff6c8"))
		draw_rect(Rect2(at - Vector2(0.75, big), Vector2(1.5, big * 2.0)), Color("fff6c8"))


func _draw_day(hour: float) -> void:
	var sky := sky_at(hour)
	draw_circle(MIDDLE, HOLE, sky)
	var up := sun_up(hour)
	if not up:
		for star in [Vector2(-9, -15), Vector2(12, -12), Vector2(-16, -4), Vector2(3, -19), Vector2(16, 0)]:
			draw_rect(Rect2((MIDDLE + star).floor(), Vector2(2, 2)), Color(1, 1, 0.9, clampf(1.2 - sky.get_luminance() * 4.0, 0.0, 0.9)))
	var picture := SUN if up else MOON
	draw_texture(picture, (MIDDLE + in_sky(hour) - picture.get_size() / 2.0).round())
	# The sea in front of them, with a line of light along it.
	var sea := PackedVector2Array()
	var side := asin(HORIZON / HOLE)
	for i in 13:
		sea.append(MIDDLE + Vector2.from_angle(lerpf(side, PI - side, i / 12.0)) * HOLE)
	draw_colored_polygon(sea, sky.lerp(Color("245a78"), 0.62).darkened(0.12))
	draw_line(sea[0], sea[12], sky.lightened(0.25), 1.0)


## Which one is up at `hour`.
static func sun_up(hour: float) -> bool:
	return hour >= SUNRISE and hour < SUNSET


## Where the sun or moon stands at `hour`, from the middle of the clock: up on the left, highest half
## way, down on the right.
static func in_sky(hour: float) -> Vector2:
	var way := (hour - SUNRISE) / (SUNSET - SUNRISE) if sun_up(hour) \
		else fposmod(hour - SUNSET, 24.0) / (24.0 - SUNSET + SUNRISE)
	return Vector2(-cos(way * PI) * ARC.x, HORIZON - sin(way * PI) * ARC.y)


static func sky_at(hour: float) -> Color:
	var before := 0.0
	for at: float in SKY:
		if hour <= at:
			return SKY[at] if at == before else (SKY[before] as Color).lerp(SKY[at], (hour - before) / (at - before))
		before = at
	return SKY[24.0]
