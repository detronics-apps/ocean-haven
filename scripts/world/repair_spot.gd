class_name RepairSpot
extends Node2D
## Something broken the ranger can mend once (RepairData): there from the start, a "!" over it once
## somebody has told them about it, then one button, "Fix", while they can pay. Mended, it stays
## mended (a Fleet flag, saved) and does what it's for: a walkway is walked on, the well's bucket goes
## up and down for whoever fetches water, the weather mast turns. A new_thing (the well) isn't broken:
## there's nothing to see until the ranger builds it, the same way.

const RANGE := 64.0
## The bucket goes this far down, pixels, and hangs on a rope this long.
const DOWN := 11.0
const ROPE := 6.0

@export var data: RepairData

var _picture: Sprite2D
var _news: Label
var _bucket: Sprite2D
var _rope: Line2D
var _check := 0.0
var _turn := 0.0


func _enter_tree() -> void:
	add_to_group("repairs")
	add_to_group("interactables")
	add_to_group("occupies")


func _ready() -> void:
	name = "Repair_%s" % data.id
	position = data.spot
	if data.broken or data.mended:
		_picture = Sprite2D.new()
		_picture.centered = false
		_picture.scale = Vector2.ONE * 0.5
		_picture.position = data.offset
		_picture.z_index = data.layer
		add_child(_picture)
		if data.layer == 0 and not data.bucket:  # (on the ground: the mast)
			Shadow.under(self, null, 20.0, Vector2(0, -3))
	if data.bucket:
		_rope = Line2D.new()
		_rope.width = 1.0
		_rope.default_color = Color("a08c6a")
		add_child(_rope)
		_bucket = Sprite2D.new()
		_bucket.texture = data.bucket
		_bucket.scale = Vector2.ONE * 0.5
		add_child(_bucket)
		_hang(0.0)
	_news = Label.new()
	_news.text = "!"
	_news.add_theme_font_size_override("font_size", 28)
	_news.add_theme_constant_override("outline_size", 8)
	_news.add_theme_color_override("font_color", Color("f6d36b"))
	_news.add_theme_color_override("font_outline_color", Color.BLACK)
	_news.scale = Vector2(0.5, 0.5)
	_news.position = Vector2(-4, (-30.0 if data.new_thing else minf(data.offset.y, -30.0)) - 16.0)
	_news.z_index = 100
	add_child(_news)
	show_state()


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 1.0
		_news.visible = is_asked() and not is_mended()
	if data.mended.size() > 1 and is_mended():
		_turn += delta * data.turns_a_second
		_picture.texture = data.mended[int(_turn) % data.mended.size()]


func is_asked() -> bool:
	return Fleet.has_flag(data.asked_flag())


func is_mended() -> bool:
	return Fleet.has_flag(data.mended_flag())


## Broken or mended, as it is now (also when a save has been loaded).
func show_state() -> void:
	var done := is_mended()
	if _picture:
		_picture.texture = data.mended[0] if done else data.broken
	if _bucket:
		_bucket.visible = done
		_rope.visible = done
	_news.visible = is_asked() and not done
	if not done:
		return
	for cell in data.deck:  # (as a dock's planks do: Building._lay_deck)
		var ground := Terrain.ground_near(get_tree(), Terrain.centre_of(cell))
		if ground:
			ground.set_cell(ground.local_to_map(ground.to_local(Terrain.centre_of(cell))), 0, Building.WATER_TILE, Building.DECK_ALTERNATIVE)


# --- Mending it ---

func _near() -> bool:
	var ranger := ControlledBody.active(get_tree())
	return ranger != null and ranger.global_position.distance_to(global_position) <= RANGE


func _can_pay() -> bool:
	return Inventory.available(&"wood") >= data.wood and Funding.balance >= data.funding


## A boat where the deck will lie, or behind it.
func _boat_in_the_way() -> bool:
	for boat: Node2D in get_tree().get_nodes_in_group("boat") + get_tree().get_nodes_in_group("busy_boats"):
		var cell := Terrain.cell_of(boat.global_position)
		if cell in data.deck or data.keep_clear.has_point(cell):
			return true
	return false


func actions() -> Array:
	if is_mended() or not is_asked() or not _near() or not _can_pay() or _boat_in_the_way():
		return []
	return [{"label": "%s %s" % ["Build" if data.new_thing else "Fix", data.short_name], "helps": true, "do": mend}]


func info_line() -> String:
	if is_mended() or not _near():
		return ""
	if not is_asked():
		if data.new_thing:
			return ""  # (just the place)
		for someone in People.on(data.region):
			if someone.id == data.person:
				return "%s. %s might know about it" % [data.display_name, someone.short_name]
		return data.display_name
	if _boat_in_the_way():
		return "%s: a boat is in the way" % data.display_name
	return "%s: %s%d wood + %d funding" % [data.display_name, "" if _can_pay() else "needs ", data.wood, data.funding]


func mend() -> void:
	if is_mended() or not _can_pay():
		return
	Inventory.use(&"wood", data.wood)
	Funding.spend(data.funding)
	Fleet.mark(data.mended_flag())
	show_state()
	Sound.play(&"build")
	Sound.play(&"sparkle", -4.0)
	get_tree().call_group("hud", "show_toast", "%s %s" % [data.display_name, "built" if data.new_thing else "mended"], true)
	if _picture:  # (it settles into place)
		var top := _picture.position
		_picture.position = top - Vector2(0, 5)
		create_tween().tween_property(_picture, "position", top, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	SaveGame.request_save()


# --- The well ---

## Down into the water and up again, for someone fetching some.
func draw_water() -> void:
	if not _bucket or not _bucket.visible:
		return
	var haul := create_tween()
	haul.tween_method(_hang, 0.0, DOWN, 1.4)
	haul.tween_callback(func() -> void:
		var ranger := ControlledBody.active(get_tree())
		if ranger and ranger.global_position.distance_to(global_position) < 220.0:
			Sound.play(&"plop", -10.0))
	haul.tween_interval(0.7)
	haul.tween_method(_hang, DOWN, 0.0, 2.2)


func _hang(down: float) -> void:
	var pulley := data.offset + data.bucket_at
	_rope.points = PackedVector2Array([pulley, pulley + Vector2(0, ROPE + down)])
	_bucket.position = (pulley + Vector2(0, ROPE + down + data.bucket.get_height() * 0.25 - 1.0)).round()


# --- Its tiles ---

func cells() -> Array[Vector2i]:
	return data.takes


func blocker_name() -> String:
	return "The %s" % data.display_name.to_lower()
