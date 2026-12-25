class_name SupplyBar
extends Control
## Something that keeps the ranger quick, as a plain bar under the island's health bar: fish eaten
## (ControlledBody.food_level) or the clean water stored at home (water_level). It fills and empties;
## a little picture on its left corner says which it is, no words (the owner). Hidden until it's
## unlocked: food with the first throw of the fishing rod, water with the Tropical Reef's Marine Water Treatment Facility.

const BAR := Rect2(12, 5, 208, 8)
const REFRESH := 0.5

var picture: Texture2D
var colour: Color
## Asked with the tree: how full it is, 0..1.
var read: Callable
## The Fleet flag that brings it in.
var unlock: StringName
var level := 0.0
var _wait := 0.0


static func make(bar_name: String, bar_picture: Texture2D, bar_colour: Color, reads: Callable, unlocked_by: StringName) -> SupplyBar:
	var bar := SupplyBar.new()
	bar.name = bar_name
	bar.picture = bar_picture
	bar.colour = bar_colour
	bar.read = reads
	bar.unlock = unlocked_by
	bar.size_flags_horizontal = Control.SIZE_SHRINK_END
	return bar


func _ready() -> void:
	custom_minimum_size = Vector2(BAR.end.x, 18)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = REFRESH
	level = read.call(get_tree())
	visible = Fleet.has_flag(unlock) or level > 0.0
	queue_redraw()


func _draw() -> void:
	draw_rect(BAR.grow(2), Color(0, 0, 0, 0.55))
	draw_rect(BAR, Color(0.16, 0.24, 0.34))
	draw_rect(Rect2(BAR.position, Vector2(BAR.size.x * level, BAR.size.y)), colour)
	draw_texture(picture, Vector2(BAR.position.x, BAR.get_center().y).round() - (picture.get_size() / 2.0).round())
