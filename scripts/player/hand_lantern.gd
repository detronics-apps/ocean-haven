class_name HandLantern
extends Sprite2D
## The lantern the ranger and the islands' people carry on foot after dark, so it's plain to see that
## it's night. Lit from dusk to dawn (LighthouseLamp.brightness). Not in the boat: that has its own
## once the ranger's been given one (Boat).

const PICTURE := preload("res://assets/items/hand_lantern.png")
const REACH := 92.0
const BRIGHT := 0.7
## Out once there's at least this much daylight again.
const FROM := 0.35

var _carrier: Avatar
var _light: PointLight2D


## Gives `body` (whose look is `carrier`) a lantern to hold.
static func give(body: Node2D, carrier: Avatar) -> HandLantern:
	var lantern := HandLantern.new()
	lantern.name = "Lantern"
	lantern._carrier = carrier
	body.add_child(lantern)
	return lantern


func _ready() -> void:
	texture = PICTURE
	scale = Vector2.ONE * 0.5
	_light = LighthouseLamp.glow(REACH)
	_light.scale = Vector2(2, 2)  # (the picture is drawn at half size)
	add_child(_light)
	_process(0.0)


func _process(_delta: float) -> void:
	var dark := LighthouseLamp.brightness(GameClock.time_of_day)
	visible = dark >= FROM and _carrier.visible
	if not visible:
		return
	modulate.a = _carrier.modulate.a
	_light.energy = BRIGHT * dark * _carrier.modulate.a
	var side := _carrier.scale.x
	var hand := Vector2(8, -8)
	match _carrier.view:
		Avatar.View.SIDE, Avatar.View.STEP: hand = Vector2(7 * signf(side), -8)
		Avatar.View.BACK: hand = Vector2(-8, -8)
	position = hand + Vector2(0, roundf(_carrier.position.y))
