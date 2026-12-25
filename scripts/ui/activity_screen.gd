class_name ActivityScreen
extends OverlayScreen
## A ranger activity's screen (ActivityData), pages like the other menus: the start page (who asks, a picture
## of it, how to play in three short steps), the levels with their personal bests, the play itself (a timer
## running, the whole screen), and the finish beside the board. Subclasses build the board (`_start_board`)
## and call `_complete()` when it's done. The game waits while it's open. Replays are only for fun: personal
## bests, nothing else.

var activity: ActivityData
var level := 0
## Seconds so far (with penalties).
var seconds := 0.0
var _playing := false
var _clock: Label
## While playing: the goal in one line. Afterwards (hidden): everything the finish page says.
var _info: Label
var _board: Control
## The board, with the finish page beside it (under it on a phone held upright).
var _split: BoxContainer
## The keys: at the bottom while playing (Ping, Mark), on the page otherwise (levels, Start, Again).
var _buttons: HFlowContainer
## The page showing: &"start", &"levels", &"play" or &"finish".
var _state := &"levels"
## What the finish page says: {"title", "lines", "record", "story"}.
var _result := {}


func _ready() -> void:
	super()
	layer = 9
	_page.add_theme_constant_override("separation", 8)
	_clock = Label.new()
	_clock.add_theme_font_size_override("font_size", 24)
	_clock.add_theme_color_override("font_color", Color.WHITE)
	_title.add_sibling(_clock)
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_info.add_theme_font_size_override("font_size", 17)
	_info.add_theme_color_override("font_color", Color.WHITE)
	_page.add_child(_info)
	_page.move_child(_info, 1)
	_split = BoxContainer.new()
	_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_split.add_theme_constant_override("separation", 12)
	_page.add_child(_split)
	_board = Control.new()
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_split.add_child(_board)
	var sheet := _content.get_parent() as Control
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.reparent(_split)
	_buttons = HFlowContainer.new()  # (level buttons wrap onto a second row on a narrow screen)
	_buttons.alignment = FlowContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("h_separation", 10)
	_buttons.add_theme_constant_override("v_separation", 10)
	_page.add_child(_buttons)


func _process(delta: float) -> void:
	if _playing:
		seconds += delta
	_clock.text = "%.1f s" % seconds if _state == &"play" else ""


## Opens `which`: the story play the first time, else the levels.
func open_activity(which: ActivityData) -> void:
	activity = which
	_title.text = activity.display_name
	level = 0
	_state = &"levels" if Activities.story_done(activity) else &"start"
	_clear()
	open()
	_close.release_focus()  # (or the space bar would close it mid-dive)


func close_screen() -> void:
	close()


func close() -> void:
	_playing = false
	super()


func refresh() -> void:
	# While playing on a phone on its side the keys go beside the board and the goal beside the title: the
	# board gets all the height there is.
	var beside := _state == &"play" and not _tall
	_put(_buttons, _split if beside else _page)
	_put(_info, _title.get_parent() as Container if beside else _page)
	if beside:
		_info.get_parent().move_child(_info, _title.get_index() + 1)
	else:
		_page.move_child(_info, 1)
	_title.size_flags_horizontal = Control.SIZE_FILL if beside else Control.SIZE_EXPAND_FILL
	_title.clip_text = not beside
	super()


func _put(part: Control, into: Container) -> void:
	if part.get_parent() != into:
		part.reparent(into)


## The page for `_state` (nothing while playing: that's the board).
func _fill() -> void:
	var playing := _state == &"play"
	_split.vertical = _tall
	(_content.get_parent() as Control).visible = not playing
	_board.visible = playing or _state == &"finish"
	_info.visible = playing
	if playing or not activity:
		return
	_clear_buttons()
	match _state:
		&"start":
			_about(func(into: Container) -> void: _speech(into, _person(), _said(activity.story_intro)))
			_add_button("Start", _begin, "Start")
		&"levels":
			_about(func(into: Container) -> void: into.add_child(_words(activity.practice_intro, 1.1, HEAD_INK)))
			for i in activity.levels.size():
				_level_tile(i)
		&"finish":
			_finish_page()
	_put(_buttons, _content)


## The top of the start and levels pages: a picture of it, what `say` puts there, and how to play.
func _about(say: Callable) -> void:
	var top := _row(_content)
	if activity.picture:
		var frame := PanelContainer.new()
		frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var picture := _picture(activity.picture, 1.0)
		picture.custom_minimum_size = Vector2(16, 10) * _font * (1.5 if _tall else 0.8)
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		frame.add_child(picture)
		top.add_child(frame)
	if _tall:
		top.alignment = BoxContainer.ALIGNMENT_CENTER
	var words := _stack(_content if _tall else top)
	words.add_theme_constant_override("separation", 10)
	say.call(words)
	var steps := _steps()
	for i in steps.size():
		var row := _row(words)
		row.add_child(_number(i + 1))
		row.add_child(_words(steps[i]))


## A number in a round dot (a step of how to play).
func _number(n: int) -> Control:
	var dot := Control.new()
	dot.custom_minimum_size = Vector2.ONE * _font * 1.6
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.draw.connect(func() -> void:
		var r := dot.size.x / 2.0
		dot.draw_circle(Vector2(r, r), r, SAIL)
		dot.draw_string(dot.get_theme_default_font(), Vector2(0, r + _font * 0.36), str(n), HORIZONTAL_ALIGNMENT_CENTER, dot.size.x, _font, Color.WHITE))
	return dot


## A level: a gold star once it's done, its record; a padlock until the one before is done.
func _level_tile(i: int) -> void:
	var open := i < Activities.open_levels(activity)
	var tile := _add_button("Level %d\n%s" % [i + 1, _level_note(i)] if open else "Level %d" % (i + 1), _show_start.bind(i, ""), "Level%d" % (i + 1))
	tile.disabled = not open
	tile.icon = DataFiles.res("res://assets/ui/menu/%s.png" % ("lock" if not open else ("star" if Activities.cleared(activity, i) else "star_empty")))
	tile.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.expand_icon = false
	tile.add_theme_constant_override("icon_max_width", roundi(_font * 2.2))
	tile.custom_minimum_size = Vector2(_font * 8.6, _font * 7.0)
	tile.add_theme_font_size_override("font_size", _font)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var paper := StyleBoxFlat.new()
		paper.bg_color = {"normal": CARD, "hover": Color.WHITE, "pressed": Color("efe4c8"), "disabled": Color("ddd0ae")}[state]
		paper.border_color = EDGE
		paper.set_border_width_all(2)
		paper.border_width_bottom = 5
		paper.set_corner_radius_all(8)
		paper.set_content_margin_all(8)
		tile.add_theme_stylebox_override(state, paper)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		tile.add_theme_color_override(state, HEAD_INK)
	tile.add_theme_color_override("font_disabled_color", SOFT_INK)


## How it went, beside the board: the time (or what was reached), the record, today's grant or what the one who
## asked for it says.
func _finish_page() -> void:
	var box := _section(_content, "Result")
	var top := _row(box)
	top.add_child(_picture(DataFiles.res("res://assets/ui/menu/%s.png" % ("star" if _result.done else "star_empty")), 3.0))
	top.add_child(_words(_result.title, 1.25, HEAD_INK))
	if _result.record:
		var ribbon := _chip("New personal best!")
		(ribbon.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color("f1cf62")
		box.add_child(ribbon)
	for line: String in _result.lines:
		box.add_child(_words(line, 0.95, SOFT_INK))
	if _result.story:
		_speech(_content, _person(), _said(activity.story_done))
	if not _result.story and level + 1 < activity.levels.size() and Activities.cleared(activity, level):
		_add_button("Next level", _show_start.bind(level + 1, ""), "Next")
	if not _result.story:
		_add_button("Again" if _result.done else "Try again", _show_start.bind(level, ""), "Again")
	_add_button("Done", close_screen, "Done")


func _person() -> PersonData:
	return DataFiles.res("res://data/people/%s.tres" % activity.person)


## `Maya: "Off we go."` -> `Off we go.` (their face says whose words they are).
static func _said(text: String) -> String:
	return text.get_slice(": \"", 1).trim_suffix("\"") if text.contains(": \"") else text


func _show_levels() -> void:
	_clear()
	_state = &"levels"
	refresh()


func _show_start(which: int, intro: String) -> void:
	level = which
	if intro == "":
		_begin()
		return
	_clear()
	_state = &"start"
	refresh()


func _begin() -> void:
	_clear()
	_state = &"play"
	refresh()
	seconds = 0.0
	_playing = true
	_info.text = _how_to_play()
	_start_board(activity.levels[clampi(level, 0, activity.levels.size() - 1)])


## Ends the play: the record, the story's reward, what next.
func _complete() -> void:
	var story := not Activities.story_done(activity)
	var record := Activities.finish(activity, level, seconds if not story or _story_sets_time() else INF)
	var lines: Array[String] = []
	if story:
		lines.append("Come back any time to play it again: the first one each day earns a research grant.")
	else:
		if not record:
			lines.append("Your best: %.1f s" % Activities.best(activity, level))
		lines.append(_grant_line())
	_finish(_finish_line(), lines, record and not story, story, true)


## Ends the play before it's done (e.g. the submarine needs repairs): what happened, and
## another go. Never a failure: `lines` say what was reached.
func _stop(lines: Array[String]) -> void:
	if Activities.story_done(activity):
		lines.append(_grant_line())
	_finish(lines[0], lines.slice(1), false, false, false)


func _finish(title: String, lines: Array[String], record: bool, story: bool, done: bool) -> void:
	_playing = false
	lines = lines.filter(func(line: String) -> bool: return line != "")
	_result = {"title": title, "lines": lines, "record": record, "story": story, "done": done}
	_info.text = title + "\n" + "\n".join(lines)
	_state = &"finish"
	refresh()


func _clear() -> void:
	for child in _board.get_children():
		child.hide()  # (or it draws once more, on the new board)
		child.queue_free()
	_clear_buttons()


func _clear_buttons() -> void:
	for child in _buttons.get_children():
		child.name = "Old"  # (gone at the end of the frame: its name is free for the next one)
		child.queue_free()


func _add_button(text: String, action: Callable, name: String) -> Button:
	var button := _key(text, GO if name != "Done" else Color("7a6a52"))
	button.name = name
	button.custom_minimum_size = Vector2(130, 60)
	button.pressed.connect(action)
	_buttons.add_child(button)
	return button


## Pays today's research grant for a replay (once a day, whatever the score) and says so.
func _grant_line() -> String:
	if Activities.granted_today(activity):
		return "Today's grant is in: come back tomorrow for another."
	var paid := Activities.research_grant(activity)
	return "Research grant: +%d funding" % paid if paid > 0 else ""


## The first line once it's done.
func _finish_line() -> String:
	return "Done in %.1f s!" % seconds


## Whether the story play's time counts as the level's best (Otter Dive's story collects
## fewer urchins than its first level, so it doesn't).
func _story_sets_time() -> bool:
	return true


## The record shown on a level's button: the best time (Echo Dive: the deepest dive until the
## sea floor is reached), or "New!". Subclasses can show their own.
func _level_note(i: int) -> String:
	var best := Activities.best(activity, i)
	var deepest := Activities.best_depth(activity, i)
	return "Best %.1f s" % best if best < INF else ("Deepest %d m" % roundi(deepest) if deepest > 0.0 else "New!")


## A heart (one more bump or tangle it can take), drawn on `canvas` at `at`.
static func draw_heart(canvas: CanvasItem, at: Vector2) -> void:
	var red := Color("ff5d6c")
	canvas.draw_circle(at + Vector2(-6, -3), 7.0, red)
	canvas.draw_circle(at + Vector2(6, -3), 7.0, red)
	canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-13, -1), at + Vector2(13, -1), at + Vector2(0, 13)]), red)
	canvas.draw_circle(at + Vector2(-7, -5), 2.0, Color(1, 1, 1, 0.7))


## Subclasses: build the board for (columns, rows, count).
func _start_board(_config: Vector3i) -> void:
	pass


## The goal in one short line, shown while playing.
func _how_to_play() -> String:
	return ""


## How to play, in three short steps (the start and levels pages).
func _steps() -> Array[String]:
	return []
