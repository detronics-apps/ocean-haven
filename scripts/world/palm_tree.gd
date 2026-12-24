class_name PalmTree
extends StaticBody2D
## A land tree: the Starting Island's palms, the Kelp Forest's coastal trees (a scene each,
## with its own picture and `sapling`). The ranger can cut it down (action bar); new ones are
## planted from the Build menu (a "palm_tree" / "coastal_tree" / "mangrove_tree" building that holds one). A planted palm
## grows a stage a day: small -> medium -> full grown; the island's own are full grown.
## A full-grown palm can hold one seabird's nest (shown in its crown): a tree with a nest
## can't be cut down until the ranger moves the nest to another full-grown palm.

const CUT_RANGE := 44.0
const SMALL := 0
const MEDIUM := 1
const GROWN := 2
## How big it's drawn at each stage.
const STAGE_SIZE: Array[float] = [0.4, 0.7, 1.0]
## Where a nest sits in a full-grown palm's crown (a bird perches just above it).
const CROWN := Vector2(2, -42)
const NEST_TEXTURE := preload("res://assets/animals/seabird/tree_nest.svg")

## The seabird nesting in it (null = none).
var nest_of: Node2D:
	set(value):
		nest_of = value
		if _nest:
			_nest.visible = has_nest()
var _nest: Sprite2D

## The sapling it grows from and gives back (each island's land trees have their own).
@export var sapling: ItemData
## Its own pictures while it grows: [sapling, young] (drawn on the grown tree's canvas, trunk
## base in the same place). Empty: the grown picture, drawn smaller.
@export var stage_textures: Array[Texture2D] = []
## false: too small to cut (the polar willow): no buttons, it just grows.
@export var cuttable := true
## What it is, for the Journal's Plants tab (found the first time the ranger comes close).
@export var plant: PlantData
const SPOT_RANGE := 90.0

var _wood: ItemData = DataFiles.res("res://data/items/wood.tres")
@onready var _sapling: ItemData = sapling if sapling else DataFiles.res("res://data/items/sapling.tres")


func _enter_tree() -> void:
	add_to_group("interactables")
	add_to_group("trees")


func _ready() -> void:
	Shadow.under(self, $Sprite2D).share = 0.45  # (round the trunk)
	_nest = Sprite2D.new()
	_nest.name = "Nest"
	_nest.texture = NEST_TEXTURE
	_nest.position = CROWN
	_nest.z_index = 1
	_nest.visible = has_nest()
	add_child(_nest)


func has_nest() -> bool:
	return is_instance_valid(nest_of) and not nest_of.is_queued_for_deletion()


## Where a nesting bird stands.
func perch_point() -> Vector2:
	return global_position + CROWN + Vector2(0, -7)


## The nearest full-grown palm on the same island as `point` without a nest (not `except`), or null.
static func free_grown_near(tree: SceneTree, point: Vector2, except: Node = null) -> PalmTree:
	var region := Regions.nearest(point)
	var best: PalmTree = null
	for palm: Node in tree.get_nodes_in_group("plants"):
		if not palm is PalmTree or palm == except or palm.is_queued_for_deletion():
			continue
		if palm.stage() != GROWN or palm.has_nest() or Regions.nearest(palm.global_position) != region:
			continue
		if not best or palm.global_position.distance_to(point) < best.global_position.distance_to(point):
			best = palm
	return best


## Moves its nest to the nearest other full-grown palm, so this one can be cut down.
func move_nest() -> void:
	if not has_nest():
		return
	var other := free_grown_near(get_tree(), global_position, self)
	if not other:
		get_tree().call_group("hud", "show_toast",
			"There's no other full-grown palm for the nest.\nPlant more palms and let them grow first.")
		return
	var bird := nest_of
	bird.set_nest_tree(other)
	get_tree().call_group("hud", "show_toast",
		"Nest moved")


## What the ranger can do with it right now, for the action bar: [{label, do}].
func actions() -> Array:
	var ranger := ControlledBody.active(get_tree())
	if not cuttable or not ranger is Player or ranger.global_position.distance_to(global_position) > CUT_RANGE:
		return []
	if stage() == SMALL:
		return [{"label": "Dig up", "do": cut_down}]
	if has_nest():
		return [{"label": "Move nest", "do": move_nest}]
	if Inventory.room_for(_wood) <= 0:
		return []  # (arms full: the line above the buttons says so)
	return [{"label": "Cut down", "do": cut_down}]


func info_line() -> String:
	var ranger := ControlledBody.active(get_tree())
	if not ranger is Player or ranger.global_position.distance_to(global_position) > CUT_RANGE:
		return ""
	if stage() != SMALL and not has_nest() and Inventory.room_for(_wood) <= 0:
		return "Arms full: %d wood. Build or store it" % _wood.carry_limit
	return ""


## Small: the sapling back. Medium: 1-2 wood + 1 sapling. Full grown: 2-3 wood + 1-2 saplings.
func cut_down() -> void:
	if has_nest():
		return  # move the nest first
	Sound.play(&"chop")
	match stage():
		SMALL:
			Inventory.add(_sapling, 1)
		MEDIUM:
			Inventory.add(_wood, randi_range(1, 2))
			Inventory.add(_sapling, 1)
		GROWN:
			Inventory.add(_wood, randi_range(2, 3))
			Inventory.add(_sapling, randi_range(1, 2))
	var planted := get_parent() as Building
	if planted:
		planted.remove_from_group("buildings")  # gone for saving and overlap checks right away
		planted.queue_free()
	else:
		SaveGame.mark_cut(self)
		queue_free()


func stage() -> int:
	var planted := get_parent() as Building
	return clampi(GameClock.day - planted.built_day, SMALL, GROWN) if planted else GROWN


## Snow on its branches on an island with a snowy season (PolarEcosystem.snow_cover), at most
## this many pixel rows deep.
const SNOW_ROWS := 3.0
const SNOW := preload("res://assets/effects/snow/snow_cap.gdshader")
var _snow_from: Node
var _snow_looked := false


var _grown_texture: Texture2D
var _shown_stage := -1
var _plant_kind: PlantData
var _look_again := 0.0


func _process(delta: float) -> void:
	var sprite: Sprite2D = $Sprite2D
	if not _grown_texture:
		_grown_texture = sprite.texture
	var now := stage()
	if now != _shown_stage:  # (only when it grows: setting the picture every frame cost time)
		_shown_stage = now
		if stage_textures.size() >= 2:
			sprite.texture = stage_textures[now] if now < GROWN else _grown_texture
			sprite.scale = Vector2.ONE
		else:
			sprite.scale = Vector2.ONE * STAGE_SIZE[now]
	if not _snow_looked:
		_snow_looked = true
		var island := Regions.nearest(global_position)
		for eco: Node in get_tree().get_nodes_in_group("ecosystems"):
			if eco.has_method("snow_cover") and eco.region() == island:
				_snow_from = eco
				var snow := ShaderMaterial.new()
				snow.shader = SNOW
				$Sprite2D.material = snow
	if _snow_from:
		($Sprite2D.material as ShaderMaterial).set_shader_parameter("depth", _snow_from.snow_cover() * SNOW_ROWS)
	# Found for the Journal the first time the ranger comes close (looked at twice a second).
	_look_again -= delta
	if _look_again > 0.0:
		return
	_look_again = 0.5
	if not _plant_kind:
		_plant_kind = plant if plant else DataFiles.res("res://data/plants/coconut_palm.tres")
	if Journal.has_plant(_plant_kind.id):
		set_process(_snow_from != null or get_parent() is Building)  # nothing left to do for an old, found tree
		return
	var ranger := ControlledBody.active(get_tree())
	if ranger and ranger.global_position.distance_to(global_position) <= SPOT_RANGE:
		Journal.discover_plant(_plant_kind)
