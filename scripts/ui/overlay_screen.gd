class_name OverlayScreen
extends CanvasLayer
## A full-screen menu page (Make, Journal, Map, Missions...): title, scrollable content, Close button.
## Pauses the game while open. Subclasses fill `_content` in `_fill()`, called on every open.
## They all look like the ranger's notebook (the owner: "text-based and blunt" before): cards on paper,
## pictures and bars before words, coloured paper tabs, the same pieces everywhere (below).

## The page, the cards on it, and the ink.
const PAPER := Color("e9dcbc")
const CARD := Color("f8f1de")
const EDGE := Color("c5b183")
const INK := Color("2a2a30")
const SOFT_INK := Color("6a5f4d")
const HEAD_INK := Color("1d4f63")
## Too little of something, and a job done.
const SHORT_INK := Color("b23a2a")
const DONE_INK := Color("2f7a3c")
const GO := Color("3f8a4a")
const SAIL := Color("2a78a8")

var _title: Label
## A picture before the title (what the page is about).
var _badge: TextureRect
## Title row, then the scrolling content (subclasses may add rows in between).
var _page: VBoxContainer
var _content: VBoxContainer
var _close: Button
## The page's coloured paper tabs, if it has any (_add_tabs): id -> its button.
var _tabs: HBoxContainer
var _tab_buttons := {}
## Held upright: one column, bigger words.
var _tall := false
var _font := 17


func _ready() -> void:
	layer = 8
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	var background := ColorRect.new()
	background.color = Color("1f3a4d")
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	SafeArea.apply(margin, 24.0)  # (clear of a phone's corners and home bar)
	_page = VBoxContainer.new()
	_page.add_theme_constant_override("separation", 0)
	margin.add_child(_page)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	_page.add_child(header)
	_badge = _picture(null, 2.6)
	_badge.visible = false
	header.add_child(_badge)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 28)
	_title.add_theme_color_override("font_color", Color.WHITE)  # (on the dark round the page)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	header.add_child(_title)
	_close = Button.new()
	_close.text = "Close"
	_close.custom_minimum_size = Vector2(96, 48)
	_close.pressed.connect(close)
	header.add_child(_close)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_widen_scroll_bar(scroll.get_v_scroll_bar())
	scroll.add_theme_constant_override("scrollbar_h_separation", 8)
	scroll.scroll_deadzone = 12  # (a tap with a trembling finger is still a tap)
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = PAPER
	sheet.set_corner_radius_all(10)
	sheet.set_content_margin_all(14)
	scroll.add_theme_stylebox_override("panel", sheet)
	_page.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 12)
	scroll.add_child(_content)
	_lay_out()
	get_viewport().size_changed.connect(func() -> void:
		SafeArea.apply(margin, 24.0)
		_lay_out()
		if visible:
			refresh.call_deferred())


## Fits the page to the screen (a phone on its side or upright): how big the words are, and where the tabs go:
## on its side they share the title's line, upright they're under it.
func _lay_out() -> void:
	var view := get_viewport().get_visible_rect().size
	_tall = view.y > view.x
	_font = 23 if _tall else 17
	_page.theme = _look()
	_title.add_theme_font_size_override("font_size", 28)
	_close.add_theme_font_size_override("font_size", _font)
	if not _tabs:
		return
	if _tabs.get_parent():
		_tabs.get_parent().remove_child(_tabs)
	if _tall:
		_page.add_child(_tabs)
		_page.move_child(_tabs, 1)  # under the title
	else:
		var header := _title.get_parent()
		header.add_child(_tabs)
		header.move_child(_tabs, _title.get_index() + 1)
	_tabs.size_flags_vertical = Control.SIZE_SHRINK_END
	for button: Button in _tab_buttons.values():
		button.custom_minimum_size.y = 56 if _tall else 46
		button.add_theme_font_size_override("font_size", _font + 1)


## Ink on paper cards, and buttons like chunky painted keys.
func _look() -> Theme:
	var look := Theme.new()
	look.default_font_size = _font
	look.set_color("font_color", "Label", INK)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		look.set_color(state, "CheckButton", Color.WHITE)
		look.set_color(state, "Button", Color.WHITE)
	look.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.75))
	var keys := key_styles(Color("3a7488"))
	for state: String in keys:
		look.set_stylebox(state, "Button", keys[state])
	var paper := StyleBoxFlat.new()
	paper.bg_color = CARD
	paper.border_color = EDGE
	paper.set_border_width_all(2)
	paper.set_corner_radius_all(6)
	paper.set_content_margin_all(12)
	look.set_stylebox("panel", "PanelContainer", paper)
	for state: String in ["normal", "focus"]:  # (somewhere to write)
		var line := paper.duplicate() as StyleBoxFlat
		line.bg_color = Color.WHITE
		line.border_color = EDGE if state == "normal" else SAIL
		look.set_stylebox(state, "LineEdit", line)
	look.set_color("font_color", "LineEdit", INK)
	look.set_color("font_placeholder_color", "LineEdit", Color(SOFT_INK, 0.8))
	look.set_color("caret_color", "LineEdit", INK)
	return look


## A button's looks, painted `colour`: a darker edge under it that goes in when it's pressed.
static func key_styles(colour: Color) -> Dictionary:
	var styles := {}
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(8)
		box.bg_color = {"normal": colour, "hover": colour.lightened(0.1), "pressed": colour.darkened(0.1), "disabled": Color("a89f8a"), "focus": Color.TRANSPARENT}[state]
		box.border_color = box.bg_color.darkened(0.3)
		box.border_width_bottom = 4
		box.content_margin_left = 14
		box.content_margin_right = 14
		box.content_margin_top = 6
		box.content_margin_bottom = 9
		if state == "pressed":
			box.border_width_bottom = 1
			box.content_margin_top = 9
			box.content_margin_bottom = 6
		elif state == "focus":
			box.draw_center = false
			box.border_color = Color(1, 1, 1, 0.55)
			box.set_border_width_all(2)
		styles[state] = box
	return styles


## Coloured paper tabs sticking out of the page: `names` (id -> what it says), `colours` (id -> its colour).
## `picked` is called with the tab's id.
func _add_tabs(names: Dictionary, colours: Dictionary, picked: Callable) -> void:
	_tabs = HBoxContainer.new()
	_tabs.name = "Tabs"
	_tabs.add_theme_constant_override("separation", 4)
	var group := ButtonGroup.new()
	for id: StringName in names:
		var button := Button.new()
		button.name = "Tab_" + id
		button.text = names[id]
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var flap := StyleBoxFlat.new()  # (the open one is part of the page)
			flap.bg_color = PAPER if "pressed" in state else (colours[id] as Color).lightened(0.12 if state == "hover" else 0.0)
			flap.corner_radius_top_left = 10
			flap.corner_radius_top_right = 10
			flap.content_margin_left = 14
			flap.content_margin_right = 14
			button.add_theme_stylebox_override(state, flap)
		for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
			button.add_theme_color_override(state, INK)
		button.pressed.connect(picked.bind(id))
		_tabs.add_child(button)
		_tab_buttons[id] = button
	_lay_out()


## What the page is about, before its title.
func _head(picture: Texture2D, title: String) -> void:
	_title.text = title
	_badge.texture = picture
	_badge.visible = picture != null
	_badge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if picture and picture.get_width() > 70 else CanvasItem.TEXTURE_FILTER_NEAREST


## A scroll bar wide enough to grab with a finger.
const SCROLL_BAR_WIDTH := 36


static func _widen_scroll_bar(bar: VScrollBar) -> void:
	bar.custom_minimum_size.x = SCROLL_BAR_WIDTH
	for state: String in ["scroll", "grabber", "grabber_highlight", "grabber_pressed"]:
		var strip := StyleBoxFlat.new()
		strip.bg_color = Color(0.35, 0.27, 0.14, 0.12 if state == "scroll" else (0.45 if state == "grabber" else 0.65))
		strip.set_corner_radius_all(SCROLL_BAR_WIDTH / 2)
		strip.content_margin_left = SCROLL_BAR_WIDTH / 2.0  # (the page makes room for the track's own width: without it the bar lay over the page)
		strip.content_margin_right = SCROLL_BAR_WIDTH / 2.0
		bar.add_theme_stylebox_override(state, strip)


func open() -> void:
	refresh()
	(_content.get_parent() as ScrollContainer).scroll_vertical = 0
	visible = true
	get_tree().paused = true
	Sound.play(&"open", -6.0)
	_close.grab_focus()


## Rebuilds the content.
func refresh() -> void:
	for child in _content.get_children():
		child.free()
	_fill()
	_let_slide(_content)


## A finger that starts on a card or a button slides the page too: they stop a touch unless told not to.
## (Not inside a part that handles touches itself, like the Clue Board: a tap on its + would go on to the
## cork under it, which zooms straight back out.)
static func _let_slide(under: Node) -> void:
	for part in under.get_children():
		if part is Control and part.mouse_filter == Control.MOUSE_FILTER_STOP:
			if part is PanelContainer or part is BaseButton:
				part.mouse_filter = Control.MOUSE_FILTER_PASS
			elif not part is Container:
				continue
		_let_slide(part)


func close() -> void:
	if visible:
		Sound.play(&"close", -6.0)
	visible = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _fill() -> void:
	pass


# --- Pieces of a page (sizes in letters: `_font`) ---

## Two columns side by side, or one twice (upright).
func _columns() -> Array[Container]:
	var row := _row(_content)
	row.add_theme_constant_override("separation", 12)
	var list: Array[Container] = []
	for i in 1 if _tall else 2:
		list.append(_stack(row))
		list[i].size_flags_vertical = Control.SIZE_FILL
		list[i].add_theme_constant_override("separation", 12)
	if _tall:
		list.append(list[0])
	return list


## A card on the page, with a heading; returns what goes in it.
func _section(into: Container, id: String, heading := "") -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.name = id
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	panel.add_child(box)
	if heading != "":
		box.add_child(_words(heading, 1.25, HEAD_INK))
	into.add_child(panel)
	return box


func _row(into: Container) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	into.add_child(row)
	return row


func _stack(into: Container) -> VBoxContainer:
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	into.add_child(stack)
	return stack


func _words(text: String, size := 1.0, colour := INK) -> Label:
	var label := Label.new()
	label.text = text.replace(" %", "\u00a0%")  # (never a % alone on the next line)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.add_theme_font_size_override("font_size", roundi(_font * size))
	label.add_theme_color_override("font_color", colour)
	return label


## `texture` in a square `letters` wide; `dark`: only its shape (not found yet).
func _picture(texture: Texture2D, letters: float, dark := false) -> TextureRect:
	var side := _font * letters
	var picture := TextureRect.new()
	picture.texture = texture
	picture.custom_minimum_size = Vector2(side, side)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# (big building pictures shrink smoothly; the small animals keep their pixels)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if texture and texture.get_width() > side * 1.6 else CanvasItem.TEXTURE_FILTER_NEAREST
	if dark:
		picture.modulate = Color(0, 0, 0, 0.5)
	return picture


## The picture of something in the game: "animals/<id>", "items/<id>"... (data/), or a file.
static func _picture_in(what: String) -> Texture2D:
	if what.begins_with("res://"):
		return DataFiles.res(what)
	var path := "res://data/%s.tres" % what
	if not ResourceLoader.exists(path):
		return null
	var data: Resource = DataFiles.res(path)
	if data is AnimalData:
		return (data as AnimalData).picture()
	for field: String in ["icon", "picture", "menu_texture", "texture"]:
		if data.get(field) is Texture2D:
			return data.get(field)
	return null


## A bar filled to `value` (0..1), red to green unless it has a colour of its own.
func _bar(value: float, letters: float, colour := Color.TRANSPARENT) -> Control:
	var full := clampf(value, 0.0, 1.0)
	var bar := Control.new()
	bar.custom_minimum_size.y = maxf(_font * letters, 6.0)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		var room := Rect2(Vector2.ZERO, bar.size)
		bar.draw_rect(room, Color("4a3f2c"))
		bar.draw_rect(room.grow(-2), Color("cdbf9c"))
		bar.draw_rect(Rect2(Vector2(2, 2), Vector2((bar.size.x - 4) * full, bar.size.y - 4)), colour if colour.a > 0.0 else HealthGauge.colour_at(full)))
	return bar


## A round tick box: green and ticked once it's done.
func _tick(done: bool) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2.ONE * _font * 1.5
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.draw.connect(func() -> void:
		var r := box.size.x / 2.0
		box.draw_circle(Vector2(r, r), r, Color("4a3f2c"))
		box.draw_circle(Vector2(r, r), r - 2.0, Color("58a85c") if done else Color("f3ead2"))
		if done:
			box.draw_polyline(PackedVector2Array([Vector2(r * 0.55, r), Vector2(r * 0.9, r * 1.4), Vector2(r * 1.5, r * 0.6)]), Color.WHITE, _font * 0.18))
	return box


func _dot(colour: Color) -> Control:
	var dot := Control.new()
	dot.custom_minimum_size = Vector2.ONE * _font * 0.6
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.draw.connect(func() -> void: dot.draw_circle(Vector2(_font * 0.3, _font * 0.75), _font * 0.24, colour))
	return dot


func _chip(text: String) -> Control:
	var chip := PanelContainer.new()
	var round := StyleBoxFlat.new()
	round.bg_color = Color("d3e3dd")
	round.set_corner_radius_all(12)
	round.content_margin_left = 10
	round.content_margin_right = 10
	round.content_margin_top = 3
	round.content_margin_bottom = 3
	chip.add_theme_stylebox_override("panel", round)
	var label := _words(text, 0.9)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	chip.add_child(label)
	return chip


## Calls `action` when `control` is tapped (not when the list is dragged to scroll).
func _tappable(control: Control, action: Callable) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_PASS
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var pressed_at := [Vector2.INF]
	control.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				pressed_at[0] = event.global_position
			elif pressed_at[0].distance_to(event.global_position) < 16.0:
				action.call())


## `child` on a light, rounded tile (so the pictures of dark animals show up).
static func light_tile(child: Control) -> PanelContainer:
	var tile := PanelContainer.new()
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color("dcebf0")
	style.set_corner_radius_all(8)
	style.set_content_margin_all(4)
	tile.add_theme_stylebox_override("panel", style)
	tile.add_child(child)
	return tile


## Tiles side by side: `across` of them on a phone on its side, `upright` when it's held upright.
func _grid(into: Container, across: int, upright: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = upright if _tall else across
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	into.add_child(grid)
	return grid


## Room in the last row of `grid`, so a short row's tiles are as wide as the others.
func _even_out(grid: GridContainer) -> void:
	while grid.get_child_count() % grid.columns != 0:
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE  # (a finger here still slides the page)
		grid.add_child(gap)


## A little picture and a number (or a few words) on a chip; `short`: there isn't enough of it.
func _picture_chip(picture: Texture2D, text: String, short := false) -> Control:
	var chip := _chip(text)
	if short:
		(chip.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color("f0cfc4")
		(chip.get_child(0) as Label).add_theme_color_override("font_color", SHORT_INK)
	if picture:
		var label := chip.get_child(0)
		chip.remove_child(label)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		row.add_child(_picture(picture, 1.3))
		row.add_child(label)
		chip.add_child(row)
	return chip


## What something costs, a chip each: red for what the ranger hasn't got enough of.
func _cost(funding: int, litter: int, items: Dictionary) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.name = "Cost"
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	if funding > 0:
		row.add_child(_picture_chip(null, "%d funding" % funding, Funding.balance < funding))
	if litter > 0:
		row.add_child(_picture_chip(_picture_in("items/plastic_bottle"), "%d litter" % litter, Inventory.total() < litter))
	for id: StringName in items:
		var item: ItemData = DataFiles.res("res://data/items/%s.tres" % id)
		row.add_child(_picture_chip(item.icon, "%d %s" % [items[id], item.display_name.to_lower()], Inventory.available(id) < items[id]))
	if row.get_child_count() == 0:
		row.add_child(_chip("Free"))
	return row


## A button that does something: `colour` (GO, SAIL...).
func _key(text: String, colour := GO) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(_font * 6.0, 48 if not _tall else 60)
	button.add_theme_font_size_override("font_size", _font + 2)
	var styles := key_styles(colour)
	for state: String in styles:
		button.add_theme_stylebox_override(state, styles[state])
	return button


## Someone saying something: their face and a speech bubble.
func _speech(into: Container, person: PersonData, text: String) -> void:
	var row := _row(into)
	var face := light_tile(TalkBox.face(person, _font * 4.0))
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(face)
	var bubble := PanelContainer.new()
	bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bubble.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var round := StyleBoxFlat.new()
	round.bg_color = Color.WHITE
	round.border_color = Color("3b3f47")
	round.set_border_width_all(2)
	round.set_corner_radius_all(12)
	round.set_content_margin_all(12)
	bubble.add_theme_stylebox_override("panel", round)
	bubble.add_child(_words(text, 1.05))
	row.add_child(bubble)


## The top of something's own page: a way back (`leave`, then the page is filled again), its picture, its name
## and what it does.
func _page_top(back_text: String, picture: Texture2D, title: String, role: String, leave: Callable) -> VBoxContainer:
	var back := _key("‹  " + back_text, SAIL)
	back.name = "Back"
	back.custom_minimum_size.x = _font * 9.0
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void:
		leave.call()
		refresh.call_deferred())  # (not while the button is still handling its press)
	_content.add_child(back)
	var head := _row(_content)
	head.add_child(light_tile(_picture(picture, 8.0)))
	var names := _stack(head)
	names.add_child(_words(title, 1.6, HEAD_INK))
	if role != "":
		names.add_child(_words(role))
	return names
