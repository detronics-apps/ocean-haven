class_name SeasonClock
extends Control
## The year as a clock: four coloured seasons and a hand that goes round once in a year
## (GameClock.year_turn). The top is the day the ranger landed, marked with a small gold star.
## No numbers, and nobody ever explains the star. It twinkles once the year is nearly round.

const DIAL := preload("res://assets/ui/season_clock/dial.png")
const STAR := preload("res://assets/ui/season_clock/star.png")
const MIDDLE := Vector2(23.5, 27.5)  # (the star stands a little above the dial)
const HAND := 14.0
const LINE := Color("18121a")
## The star twinkles for this last part of the year.
const NEARLY := 1.0 - 7.0 / GameClock.YEAR_DAYS

var _drawn := -1.0


func _ready() -> void:
	custom_minimum_size = Vector2(47, 51)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Drawn again only when the hand has moved a little (or the star twinkles: a few times a second).
func _process(_delta: float) -> void:
	var now := GameClock.year_turn()
	if now >= NEARLY:
		now += floorf(Time.get_ticks_msec() / 250.0)
	if absf(now - _drawn) > 0.0005:
		_drawn = now
		queue_redraw()


func _draw() -> void:
	draw_texture(DIAL, MIDDLE - DIAL.get_size() / 2.0)
	var tip := MIDDLE + Vector2.UP.rotated(GameClock.year_turn() * TAU) * HAND
	draw_line(MIDDLE, tip, LINE, 5.0)
	draw_line(MIDDLE, tip, Color("fff6e0"), 2.0)
	draw_circle(MIDDLE, 3.5, LINE)
	draw_circle(MIDDLE, 2.0, Color("ffd254"))
	var bright := 1.0
	if GameClock.year_turn() >= NEARLY:
		bright = 1.15 + 0.35 * sin(Time.get_ticks_msec() / 400.0)
	draw_texture(STAR, Vector2(MIDDLE.x - 6.5, 0), Color(bright, bright, bright))
