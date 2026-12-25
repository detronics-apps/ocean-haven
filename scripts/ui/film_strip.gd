class_name FilmStrip
extends ScrollContainer
## The story so far as a strip of film (the Journal, This island): a frame for every scene, in the order
## this ranger's story goes. Slide it left and right with a finger; tap a frame to play it again. A scene
## still to come is there too, blacked out so only its shapes show, with no name (the owner): the strip
## says there's more, never what.
## The frames' pictures are stills (tools/make_scene_stills.gd): cheap to show on a phone.

signal picked(id: StringName)

const STILLS := "res://assets/ui/story/stills/%s.png"
const FILM := Color("17161b")
const HOLE := Color("cfc6ab")
## A hole every so many pixels along both edges, and how big it is.
const PITCH := 20.0
const HOLE_SIZE := Vector2(9, 7)
const EDGE := 17.0
const TITLE := 26.0
## A scene still to come.
const DARK := Color(0.34, 0.34, 0.42)

var _row: HBoxContainer


func _init() -> void:
	name = "FilmStrip"
	vertical_scroll_mode = SCROLL_MODE_DISABLED
	horizontal_scroll_mode = SCROLL_MODE_SHOW_NEVER
	mouse_filter = MOUSE_FILTER_PASS  # (up and down still scrolls the page)
	scroll_deadzone = 12
	follow_focus = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 0)
	add_child(_row)


## Every scene there is, in order: the beginning, the chapters as this ranger found them (then the ones
## to come), Bram's net and the last one.
static func scenes() -> Array[StringName]:
	var list: Array[StringName] = [&"opening", &"arrival"]
	var islands := Journal.chapters()
	for region: RegionData in Regions.all():
		if not region.id in islands:
			islands.append(region.id)
	for region_id in islands:  # (how it was found, how it was left)
		list.append_array([StringName("chapter_%s" % region_id), StringName("healed_%s" % region_id)])
	list.append_array([&"bram_net", &"next_line", &"ocean_day"])
	return list.filter(func(id: StringName) -> bool: return StoryScreen.has(id))


## Whether the ranger has seen scene `id`.
static func seen(id: StringName) -> bool:
	match id:
		&"opening", &"arrival":
			return true
		&"bram_net":
			return People.has_heard(&"hook_tag")
		&"ocean_day":
			return Fleet.has_flag(People.PARTY_DONE)
		&"next_line":
			return Fleet.has_flag(id)
	if String(id).begins_with("healed_"):
		return Fleet.has_flag(id)
	return StringName(String(id).trim_prefix("chapter_")) in Journal.chapters()


## Fills the strip; `picture`: how big a frame's picture is.
func show_scenes(picture: Vector2, font_size: int) -> void:
	var last: Control = null
	for id in scenes():
		var frame := _frame(id, picture, font_size)
		_row.add_child(frame)
		if seen(id):
			last = frame
	if last:  # (opens at the newest scene, the next dark one peeping in)
		_show_frame.call_deferred(last)


func _show_frame(frame: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(frame):
		scroll_horizontal = int(frame.position.x + frame.size.x * 1.5 - size.x)


func _frame(id: StringName, picture: Vector2, font_size: int) -> Control:
	var is_seen := seen(id)
	var frame := Button.new()
	frame.name = ("Scene_" if is_seen else "Missing_") + String(id)
	frame.mouse_filter = MOUSE_FILTER_PASS  # (a slide that starts on a frame slides the strip)
	frame.disabled = not is_seen
	frame.focus_mode = FOCUS_ALL if is_seen else FOCUS_NONE
	var wide := ceilf((picture.x + 16.0) / PITCH) * PITCH  # (a whole number of holes: the strip runs on)
	frame.custom_minimum_size = Vector2(wide, picture.y + EDGE * 2.0 + TITLE)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		frame.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	frame.draw.connect(_draw_film.bind(frame, picture, is_seen))
	var still := TextureRect.new()
	still.texture = DataFiles.res(STILLS % id)
	if is_seen and String(id).begins_with("healed_"):  # (the ranger's own island)
		var own := Journal.healed_picture(StringName(String(id).trim_prefix("healed_")))
		still.texture = own if own else still.texture
	still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	still.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	still.position = Vector2((wide - picture.x) / 2.0, EDGE)
	still.size = picture
	still.mouse_filter = MOUSE_FILTER_IGNORE
	still.show_behind_parent = true
	still.modulate = Color.WHITE if is_seen else DARK
	frame.add_child(still)
	var title := Label.new()
	title.text = (DataFiles.res(StoryScreen.PATH % id) as StoryData).title if is_seen else "?"
	title.add_theme_font_size_override("font_size", font_size)
	title.add_theme_color_override("font_color", Color("f3ead2") if is_seen else Color("6d6a70"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.clip_text = true
	title.position = Vector2(4, EDGE + picture.y)
	title.size = Vector2(wide - 8.0, TITLE)
	title.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_child(title)
	if is_seen:
		frame.pressed.connect(picked.emit.bind(id))
	return frame


## One frame's piece of film: the black round its picture, the holes, and a play sign on a seen one.
func _draw_film(frame: Button, picture: Vector2, is_seen: bool) -> void:
	var size_now := frame.size
	var left := (size_now.x - picture.x) / 2.0
	for part: Rect2 in [Rect2(0, 0, size_now.x, EDGE), Rect2(0, EDGE + picture.y, size_now.x, size_now.y - EDGE - picture.y),
			Rect2(0, EDGE, left, picture.y), Rect2(left + picture.x, EDGE, size_now.x - left - picture.x, picture.y)]:
		frame.draw_rect(part, FILM)
	var x := (PITCH - HOLE_SIZE.x) / 2.0
	while x < size_now.x:
		for y: float in [5.0, size_now.y - 5.0 - HOLE_SIZE.y]:
			frame.draw_rect(Rect2(Vector2(x, y), HOLE_SIZE), HOLE)
		x += PITCH
	if not is_seen:
		return
	var middle := Vector2(left + picture.x - 22.0, EDGE + picture.y - 22.0)
	var lit := frame.is_hovered() or frame.has_focus() or frame.button_pressed
	frame.draw_circle(middle, 15.0, Color(0.05, 0.05, 0.08, 0.7 if not lit else 0.95))
	frame.draw_colored_polygon(PackedVector2Array([middle + Vector2(-5, -8), middle + Vector2(9, 0), middle + Vector2(-5, 8)]), Color("f7f2e0"))
	if lit:
		frame.draw_rect(Rect2(Vector2(left, EDGE), picture), Color("f6d36b"), false, 3.0)
