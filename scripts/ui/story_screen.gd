class_name StoryScreen
extends CanvasLayer
## The story scenes (data/story/, StoryData), like the pages of a picture book: a living picture
## (StoryStage) and a few words under it, or beside it on a wide screen. A tap turns the page, Back goes
## back one, Skip leaves. The game waits meanwhile. A film (StoryPage.film) fills the screen instead and
## plays by itself: no words, only Skip, which goes on to the first page to read. Played by:
## - ocean_world on a new game: "opening" before the ranger is made (the letter is for them),
##   "arrival" after;
## - the HUD when an island is discovered: its "chapter_<region>";
## - People.finish_talk when an island's chapter closes: its "healed_<region>" (the Starting Island's:
##   "next_line");
## - People.finish_talk when a topic has a scene (TalkTopic.scene): Bram's "bram_net";
## - the Journal's "The story so far", to read any of them again.

signal finished(id: StringName)
signal _tapped

const PATH := "res://data/story/%s.tres"
const NUMBERS := ["", "One", "Two", "Three", "Four", "Five", "Six"]
const NIGHT := Color("0d1f2d")
const PAPER := Color("f7f2e0")
const PAPER_INK := Color("23262c")
const FADE_SECONDS := 0.45

var scene: StoryData
var page := 0
var _stage: StoryStage
var _picture: TextureRect
var _frame: Panel
var _paper: Panel
var _words: VBoxContainer
var _number: Label
var _title: Label
var _text: Label
var _who: Label
var _count: Label
var _back: Button
var _skip: Button
## The frame it opened or turned on (the press that did it doesn't turn another page).
var _turned_at := -1
var _fade: Tween
var _night: ColorRect
## The film playing now, if any: turns the page when it's over.
var _reel: Tween
var _waiting := false


func _enter_tree() -> void:
	add_to_group("story_screen")


func _ready() -> void:
	layer = 15  # (over the HUD and its black fade, under the end credits)
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	var night := ColorRect.new()
	night.color = NIGHT
	night.set_anchors_preset(Control.PRESET_FULL_RECT)
	night.gui_input.connect(_on_input)
	add_child(night)
	_night = night
	_stage = StoryStage.new()
	add_child(_stage)
	_frame = Panel.new()  # (the picture's mount)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_theme_stylebox_override("panel", page_box(Color("e9dfc2"), 6))
	add_child(_frame)
	_picture = TextureRect.new()
	_picture.name = "Picture"
	_picture.texture = _stage.get_texture()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	_paper = Panel.new()
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.add_theme_stylebox_override("panel", page_box(PAPER, 10))
	add_child(_paper)
	_words = VBoxContainer.new()
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.alignment = BoxContainer.ALIGNMENT_CENTER
	_words.add_theme_constant_override("separation", 6)
	add_child(_words)
	_number = _label(18, Color("8a5a1c"))
	_title = _label(32, Color("1d4f63"))
	_text = _label(25, PAPER_INK)
	_who = _label(18, Color("8a5a1c"))
	_count = _label(15, Color("5f6670"))
	_back = _button("Back", back)
	_skip = _button("Skip", skip)
	get_viewport().size_changed.connect(_lay_out)


func _label(size: int, colour: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_meta("size", size)
	label.add_theme_color_override("font_color", colour)
	_words.add_child(label)
	return label


func _button(text: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.name = text
	button.text = text
	button.custom_minimum_size = Vector2(96, 48)
	button.add_theme_font_size_override("font_size", 18)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(pressed)
	add_child(button)
	return button


## A page of the book: paper `colour`.
static func page_box(colour: Color, corner: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(corner)
	return box


## Plays scene `id` (nothing if there's no such scene: `finished` still comes).
func tell(id: StringName) -> void:
	if not ResourceLoader.exists(PATH % id):
		finished.emit.call_deferred(id)
		return
	scene = DataFiles.res(PATH % id)
	page = 0
	visible = true
	get_tree().paused = true
	_show_page()


## Waits for a tap on a dark screen first: a browser plays no sound before the first one, and the
## opening film starts with thunder.
func tell_after_tap(id: StringName) -> void:
	visible = true
	get_tree().paused = true
	_night.color = Color.BLACK
	for part: CanvasItem in [_frame, _picture, _paper, _words, _back, _skip]:
		part.hide()
	var ask := Label.new()
	ask.text = "Tap to start"
	ask.add_theme_font_size_override("font_size", 24)
	ask.add_theme_color_override("font_color", Color("9fb4c4"))
	ask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ask.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ask)
	_waiting = true
	await _tapped
	_waiting = false
	ask.queue_free()
	for part: CanvasItem in [_frame, _picture, _paper, _words, _back, _skip]:
		part.show()
	tell(id)


func is_open() -> bool:
	return visible


## Whether scene `id` is there to play.
static func has(id: StringName) -> bool:
	return ResourceLoader.exists(PATH % id)


func next() -> void:
	if not visible:
		return
	page += 1
	if page >= scene.pages.size():
		skip()
	else:
		_show_page()


func back() -> void:
	if visible and _can_go_back():
		page -= 1
		_show_page()


## A page to read before this one (a film isn't gone back to).
func _can_go_back() -> bool:
	return page > 0 and scene.pages[page - 1].film <= 0.0


## Leaves the scene (at its end, or before); out of a film, goes on to the first page to read.
func skip() -> void:
	if not visible or _waiting:
		return
	if page < scene.pages.size() and scene.pages[page].film > 0.0:
		for i in range(page + 1, scene.pages.size()):
			if scene.pages[i].film <= 0.0:
				page = i
				_show_page()
				return
	visible = false
	if _reel:
		_reel.kill()
	Sound.film = false
	_stage.show_picture(&"")
	get_tree().paused = false
	finished.emit(scene.id)


func _show_page() -> void:
	_turned_at = Engine.get_process_frames()
	var here := scene.pages[page]
	var film := here.film > 0.0
	if _reel:
		_reel.kill()
	if film:
		_reel = create_tween()
		_reel.tween_interval(here.film)
		_reel.tween_callback(next)
	else:
		Sound.play(here.sound)
	if Sound.film != film:
		Sound.film = film
	_night.color = Color.BLACK if film else NIGHT
	for part: CanvasItem in [_frame, _paper, _words]:
		part.visible = not film
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if film else TextureRect.STRETCH_SCALE
	_skip.modulate.a = 0.55 if film else 1.0
	_stage.show_picture(here.picture, here.look)
	var chapter := String(here.picture).get_slice(":", 1) if ":" in String(here.picture) else ""
	_number.text = ("The end of Chapter %s" if String(here.picture).begins_with("healed:") else "Chapter %s") % (
		NUMBERS[clampi(Journal.chapter_number(StringName(chapter)), 1, 6)]) if chapter != "" else ""
	_number.visible = chapter != ""
	_title.text = here.title
	_title.visible = here.title != ""
	_text.text = here.text.replace("{name}", RangerProfile.call_name())
	_who.text = People.name_of(here.who) if here.who != &"" else ""
	_who.visible = here.who != &""
	_count.text = "Tap to turn the page" if page < scene.pages.size() - 1 else "Tap to go on"
	_back.visible = not film and _can_go_back()
	_lay_out()
	_lay_out.call_deferred()  # (wrapped words only know how tall they are once they've had their width)
	if not get_tree().process_frame.is_connected(_lay_out):
		get_tree().process_frame.connect(_lay_out, CONNECT_ONE_SHOT)
	if _fade:
		_fade.kill()
	_fade = create_tween()  # (the page comes up out of the dark, then its words)
	_picture.modulate = Color.WHITE if here.cut or film else Color(0.05, 0.08, 0.12)
	_words.modulate.a = 0.0
	_fade.tween_property(_picture, "modulate", Color.WHITE, FADE_SECONDS)
	_fade.parallel().tween_property(_words, "modulate:a", 1.0, FADE_SECONDS).set_delay(0.2)


## The picture over the words on a tall screen, beside them on a wide one; clear of a phone's
## corners, notch and home bar.
func _lay_out() -> void:
	if not visible:
		return
	var view := get_viewport().get_visible_rect().size
	var m := SafeArea.margins(get_viewport(), 16.0)
	var room := Rect2(m.x, m.y, view.x - m.x - m.z, view.y - m.y - m.w)
	if scene.pages[page].film > 0.0:  # (the whole screen; held upright, a square across the middle)
		var tall := minf(view.y, maxf(view.x, view.x * StoryStage.SIZE.y / StoryStage.SIZE.x))
		_picture.position = Vector2(0, (view.y - tall) / 2.0)
		_picture.size = Vector2(view.x, tall)
		_skip.position = Vector2(view.x - m.z, view.y - m.w) - _skip.custom_minimum_size
		return
	var shape := float(StoryStage.SIZE.x) / StoryStage.SIZE.y
	var tall_screen := view.x <= view.y * 1.2
	const BUTTONS := 60.0  # (Back and Skip, at the foot of the paper)
	var picture: Rect2
	var paper: Rect2
	if not tall_screen:
		var wide := minf(room.size.x * 0.64, room.size.y * shape)
		var tall := wide / shape
		var y := room.position.y + maxf(room.size.y - tall, 0.0) / 2.0
		picture = Rect2(room.position.x + 6, y + 6, wide - 12, tall - 12)
		paper = Rect2(room.position.x + wide + 12, y, room.size.x - wide - 12, tall)
	else:
		var wide := room.size.x
		var tall := minf(wide / shape, room.size.y * 0.55)
		wide = tall * shape
		var words := clampf(room.size.y - tall - 12, 250.0, 460.0)
		var y := room.position.y + maxf(room.size.y - tall - 12 - words, 0.0) / 2.0
		picture = Rect2(room.position.x + (room.size.x - wide) / 2.0 + 6, y + 6, wide - 12, tall - 12)
		paper = Rect2(room.position.x, y + tall + 12, room.size.x, words)
	_picture.position = picture.position
	_picture.size = picture.size
	_frame.position = picture.position - Vector2(6, 6)
	_frame.size = picture.size + Vector2(12, 12)
	_paper.position = paper.position
	_paper.size = paper.size
	var column := paper.size - Vector2(40, 16 + BUTTONS)
	var bigger := 1.3 if tall_screen else 1.0  # (a phone held upright has the room for bigger words)
	while bigger > 0.6 and _words_height(column.x, bigger) > column.y:
		bigger -= 0.05
	for label: Label in _words.get_children():
		label.add_theme_font_size_override("font_size", int(label.get_meta("size") * bigger))
		label.custom_minimum_size.x = column.x
	_words.position = paper.position + Vector2(20, 12)
	_words.size = column
	_back.position = Vector2(paper.position.x + 10, paper.end.y - BUTTONS)
	_skip.position = Vector2(paper.end.x - _skip.custom_minimum_size.x - 10, paper.end.y - BUTTONS)


## How tall this page's words are, `wide` across, at `bigger` times their size.
func _words_height(wide: float, bigger: float) -> float:
	var tall := 0.0
	for label: Label in _words.get_children():
		if label.visible:
			tall += label.get_theme_font("font").get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, wide, int(label.get_meta("size") * bigger)).y + 9.0
	return tall


func _on_input(event: InputEvent) -> void:
	# (a tap on a phone arrives as a mouse click, like everywhere else in the game)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and Engine.get_process_frames() != _turned_at:
		get_viewport().set_input_as_handled()
		_tap()


func _tap() -> void:
	if _waiting:
		_tapped.emit()
	elif scene.pages[page].film <= 0.0:  # (a film plays by itself)
		next()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or Engine.get_process_frames() == _turned_at:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		_tap()
	elif _waiting:
		return
	elif event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		back()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		skip()
