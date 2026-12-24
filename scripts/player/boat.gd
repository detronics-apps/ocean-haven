class_name Boat
extends ControlledBody
## The ranger's boat: board it from the shore, sail on water, go ashore next to land.
## Board / go ashore with the interact action or by tapping the boat. From a boat the ranger
## can also take another boat in tow (it follows behind) and let it go somewhere else.

@export var board_range := 64.0
## The hull's near side (seen from the side, at the bottom of the picture), drawn over the ranger
## sitting in the boat; the rest of the hull (its inside, seen from above) is under them.
@export var hull_front: Texture2D
## The hull's pictures are drawn at this size (the owner's 56-px rowboat drawn 32 px long: 2 m).
@export var hull_scale := 32.0 / 56.0  # (2 m)
## How close another boat must be to take it in tow, and how far behind it follows.
@export var tow_reach := 56.0
@export var tow_gap := 36.0

## The boat this one is towing (null = none).
var towing: Boat

## The lantern the ranger was given on Ocean Day (Fleet flag "boat_lantern"): it hangs on the
## rowboat they last sailed, and is lit after dark.
const LANTERN := preload("res://assets/environment/ocean_day/boat_lantern.png")
static var _lantern_on: Boat
var _lantern: Sprite2D
var _lantern_light: PointLight2D

var _player: Player
var _driver: Node2D
var _warned_far := false

@onready var _camera: Camera2D = $Camera2D


func _ready() -> void:
	add_to_group("boat")
	add_to_group("interactables")
	_player = get_tree().get_first_node_in_group("player")
	_layer()
	$Look/Hull.scale = Vector2.ONE * hull_scale
	if hull_front:
		var front := Sprite2D.new()
		front.name = "HullFront"
		front.texture = hull_front
		front.scale = Vector2.ONE * hull_scale
		$Look.add_child(front)
		$Look.move_child(front, $Look/Hull.get_index() + 1)
	RangerProfile.look_changed.connect(_apply_colour)
	_apply_colour()


## Gone back to the boatyard (an island's own rowboat, when a newer one replaced it): hidden
## and out of use for good (saved: SaveGame "retired_boats").
func retire() -> void:
	visible = false
	remove_from_group("boat")
	remove_from_group("interactables")
	add_to_group("retired_boats")
	process_mode = Node.PROCESS_MODE_DISABLED
	for child in get_children():
		if child is CollisionShape2D or child is CollisionPolygon2D:
			child.set_deferred("disabled", true)


func _process(_delta: float) -> void:
	var here := is_instance_valid(_lantern_on) and _lantern_on == self and Fleet.has_flag(People.PARTY_DONE)
	if here and not _lantern:
		_lantern = Sprite2D.new()
		_lantern.name = "Lantern"
		_lantern.texture = LANTERN
		_lantern.scale = Vector2(0.5, 0.5)
		_lantern.position = Vector2(12, -8)  # (on its hook at the bow)
		$Look.add_child(_lantern)
		_lantern_light = LighthouseLamp.glow(90.0)
		_lantern.add_child(_lantern_light)
		_lantern_light.scale = Vector2(2, 2)
	if _lantern:
		_lantern.visible = here
		var lit := LighthouseLamp.brightness(GameClock.time_of_day)
		_lantern_light.enabled = here and lit > 0.0
		_lantern_light.energy = lit * 1.1


func _apply_colour() -> void:
	$Look/Hull.modulate = RangerProfile.pick("boat")
	if has_node("Look/HullFront"):
		$Look/HullFront.modulate = $Look/Hull.modulate


func _unhandled_input(event: InputEvent) -> void:
	var tapped_boat := is_tap(event) and get_global_mouse_position().distance_to(global_position) < 20.0  # (the 2 m hull)
	if (tapped_boat or event.is_action_pressed("interact")) and _toggle():
		get_viewport().set_input_as_handled()
		return
	super(event)


## The rowboat is a small coastal boat: past its region's waters it turns back.
func _physics_process(delta: float) -> void:
	super(delta)
	if not controlled:
		return
	var region := Regions.nearest(global_position)
	var from_centre := global_position - region.center
	if from_centre.length() > region.waters_radius:
		global_position = region.center + from_centre.limit_length(region.waters_radius)
		stop()
		if not _warned_far:
			_warned_far = true
			get_tree().call_group("hud", "show_toast",
				"Too far for the rowboat")
	elif from_centre.length() < region.waters_radius - 150.0:
		_warned_far = false
	if is_instance_valid(towing):
		var behind := towing.global_position - global_position
		if behind.length() > tow_gap:
			towing.global_position = global_position + behind.normalized() * tow_gap


## What the ranger can do with the boat right now, for the action bar: [{label, do}].
func actions() -> Array:
	if controlled:
		var list := []
		if _shore_spot() != null:
			list.append({"label": "Go ashore", "do": _go_ashore})
		if is_instance_valid(towing):
			list.append({"label": "Let go", "do": let_go})
		else:
			var other := _boat_to_tow()
			if other:
				list.append({"label": "Tow boat", "do": tow.bind(other)})
		return list
	if not controlled and _player_in_range() and _nearest_boat():
		return [{"label": "Board", "do": _board}]
	return []


## The nearest other boat close enough to take in tow (null = none).
func _boat_to_tow() -> Boat:
	var best: Boat = null
	for boat: Boat in get_tree().get_nodes_in_group("boat"):
		var reach := boat.global_position.distance_to(global_position)
		if boat != self and not boat.controlled and reach <= tow_reach \
				and (not best or reach < best.global_position.distance_to(global_position)):
			best = boat
	return best


## Takes `other` in tow: it follows behind this boat until it's let go.
func tow(other: Boat) -> void:
	towing = other
	get_tree().call_group("hud", "show_toast", "The other boat is in tow. Sail to where you want it, then let it go.")


## Leaves the towed boat where it is now (it stays there, and is saved there).
func let_go() -> void:
	if is_instance_valid(towing):
		towing.stop()
		if not Terrain.at(get_tree(), towing.global_position) in ["water", ""]:
			towing.global_position = Terrain.nearest(get_tree(), towing.global_position, ["water", ""])
	towing = null


func _toggle() -> bool:
	return _go_ashore() if controlled else _board()


## Puts the ranger in the boat without the range check (loading a save).
func restore_aboard() -> void:
	if not controlled:
		_board(false)


func _board(check_range := true) -> bool:
	if check_range and (not _player_in_range() or not _nearest_boat()):
		return false
	_player.set_aboard(true)
	if check_range and not Fleet.has_flag(&"boat_used"):
		Fleet.mark(&"boat_used")  # (people stop asking as if the ranger had never been out in one)
	# Show the ranger (with their current look) sitting in the boat: over its inside, behind
	# its near side.
	_driver = _player.get_node("Look").duplicate()
	_driver.position = Vector2(-4, -1)  # (sitting on the seat, waist just behind the rim)
	(_driver as Avatar).set_view(Avatar.View.FRONT)
	(_driver as Avatar).sit()
	_look.add_child(_driver)
	_look.move_child(_driver, $Look/Hull.get_index() + 1)
	controlled = true
	_lantern_on = self
	_layer()
	ControlledBody.switch_camera(_camera)
	if check_range:
		Sound.play(&"splash", -4.0)
	return true


func _go_ashore() -> bool:
	var spot: Variant = _shore_spot()
	if spot == null:
		return false
	_player.global_position = spot  # (before its camera takes over, so the view doesn't jump)
	restore_ashore()
	Sound.play(&"splash", -8.0)
	return true


## Takes the ranger out of the boat right where it is (e.g. setting off on a voyage).
func restore_ashore() -> void:
	if not controlled:
		return
	let_go()
	stop()
	controlled = false
	_layer()
	_driver.queue_free()
	_player.set_aboard(false)


## Left in the water, a boat lies with the decks (-1): the ranger stepping out, and everyone on
## land, are always in front of it (the owner); with the ranger aboard, with everything else (0).
func _layer() -> void:
	z_index = 0 if controlled else -1


## With several boats in reach, the ranger boards the nearest one.
func _nearest_boat() -> bool:
	var mine := _player.global_position.distance_to(global_position)
	for boat: Boat in get_tree().get_nodes_in_group("boat"):
		if boat != self and not boat.controlled and boat._player_in_range() \
				and _player.global_position.distance_to(boat.global_position) < mine:
			return false
	return true


func _player_in_range() -> bool:
	return _player.visible and _player.global_position.distance_to(global_position) <= board_range


## Centre of the nearest walkable tile touching the boat, or null if none.
func _shore_spot() -> Variant:
	var best: Variant = null
	for ground: TileMapLayer in get_tree().get_nodes_in_group("ground"):
		var here := ground.local_to_map(ground.to_local(global_position))
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var cell := here + Vector2i(dx, dy)
				var data := ground.get_cell_tile_data(cell)
				if data and data.get_custom_data("walkable"):
					var pos := ground.to_global(ground.map_to_local(cell))
					if best == null or pos.distance_to(global_position) < (best as Vector2).distance_to(global_position):
						best = pos
	return best
