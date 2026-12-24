class_name MailBoat
extends Node2D
## The mail boat: in the morning it brings part of what visitors left on the ranger's other islands
## (Funding.mail, MAIL_SHARE), so nobody has to sail round for every coin. It comes in as far as
## the water goes towards where the ranger lands, puts the post ashore, and sails off again.
## Hidden, and doing nothing, when there's no post.

const PICTURE := preload("res://assets/boats/mail_boat.png")
const SPEED := 90.0
const COMES_FROM := 460.0
const STAYS := 3.0

enum State { AWAY, IN, MOORED, OUT }

var state := State.AWAY
var _region: RegionData
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _wait := 0.0
var _hull: Sprite2D


func _ready() -> void:
	name = &"MailBoat"
	visible = false
	_hull = Sprite2D.new()
	_hull.texture = PICTURE
	_hull.scale = Vector2.ONE * 0.5
	_hull.offset = Vector2(0, -20)
	add_child(_hull)


func _process(delta: float) -> void:
	_wait -= delta
	if state != State.AWAY and state != State.MOORED:
		_sail(delta)
		return
	if _wait > 0.0:
		return
	_wait = 1.0
	if state == State.MOORED:
		state = State.OUT
	elif Funding.mail > 0 and not GameClock.is_night():
		var ranger := ControlledBody.active(get_tree())
		if ranger:
			set_out(Regions.nearest(ranger.global_position))


## Comes in to `region`: the way in that gets nearest to where the ranger lands.
func set_out(region: RegionData) -> void:
	_region = region
	var best := INF
	for i in 24:
		var way := Vector2.from_angle(i * TAU / 24.0)
		var at := region.arrival + way * COMES_FROM
		if not _fits(at):
			continue
		while at.distance_to(region.arrival) > 12.0 and _fits(at - way * 8.0):
			at -= way * 8.0
		if at.distance_to(region.arrival) < best:
			best = at.distance_to(region.arrival)
			_from = region.arrival + way * COMES_FROM
			_to = at
	if best == INF:  # (no way in: the post is simply there)
		Funding.deliver_mail()
		return
	global_position = _from
	state = State.IN
	visible = true


func _sail(delta: float) -> void:
	var ranger := ControlledBody.active(get_tree())
	if not ranger or Regions.nearest(ranger.global_position) != _region:  # (the ranger sailed off: so does it)
		state = State.AWAY
		visible = false
		return
	var goal := _to if state == State.IN else _from
	_hull.flip_h = goal.x < global_position.x
	_hull.position.y = sin(Time.get_ticks_msec() / 350.0)
	global_position = global_position.move_toward(goal, SPEED * delta)
	if global_position.distance_to(goal) > 1.0:
		return
	if state == State.IN:
		state = State.MOORED
		_wait = STAYS
		Funding.deliver_mail()
	else:
		state = State.AWAY
		visible = false


## Room for the whole boat (46 px long, its deck above the waterline), not just its middle.
func _fits(at: Vector2) -> bool:
	for off: Vector2 in [Vector2(-26, 4), Vector2(0, 4), Vector2(26, 4), Vector2(-26, -14), Vector2(26, -14)]:
		if not _open_water(at + off):
			return false
	return true


func _open_water(at: Vector2) -> bool:
	if not Terrain.at(get_tree(), at) in ["water", ""]:
		return false
	var cell := Terrain.cell_of(at)
	return not get_tree().get_nodes_in_group("buildings").any(func(b: Building) -> bool: return b.rect().grow(1).has_point(cell))
