class_name StoryStage
extends SubViewport
## The living pictures of the story scenes (StoryPage.picture): a small stage of 480 x 300 pixels
## with its own light, played with the game's own art (the real beach, turtles, avatars, the ranger
## as the player made them) and a few pictures drawn for it (assets/ui/story/,
## tools/make_story_art.py). The game's sprites stand on it at twice their size.

const SIZE := Vector2i(480, 300)
const ART := "res://assets/ui/story/%s.png"
const INK := Color("34486e")
## Maya's mum, and Maya at six (they only live in the story): Maya's own look, changed.
const MUM := {"hair": 1, "shirt": Color("a8553a"), "trousers": Color("54616b"), "glasses": 0}
const LITTLE_MAYA := {"glasses": 0, "shirt": Color("e0b13e"), "trousers": Color("7d4b5a")}
## The turtles Mum counted, spring by spring, and how old Maya was.
const COUNTS := [[6, 41], [7, 36], [8, 22], [9, 9], [10, 3]]
const LETTER := ["Dear ranger,", "", "I can count what's missing.", "I can't bring it back", "on my own.", "", "Come if you can.", "Bring boots.", "", "Maya"]

var _tint: CanvasModulate
var _root: Node2D
var _time := 0.0
## A soft round glow.
var _soft: Texture2D
## How far a film's view has moved to the side, pixels (the waves, the clouds and the rain go by).
var _across := 0.0
## What moves in this picture: func(time, delta).
var _moves: Array[Callable] = []


func _init() -> void:
	size = SIZE
	world_2d = World2D.new()
	transparent_bg = false
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	process_mode = Node.PROCESS_MODE_ALWAYS


## Puts picture `id` on the stage ("" clears it); `look`: StoryPage.look.
func show_picture(id: StringName, look: PackedVector2Array = []) -> void:
	for child in get_children():
		child.queue_free()
	_moves.clear()
	_time = 0.0
	_across = 0.0
	_tint = CanvasModulate.new()
	add_child(_tint)
	_root = Node2D.new()
	add_child(_root)
	render_target_update_mode = SubViewport.UPDATE_DISABLED if id == &"" else SubViewport.UPDATE_ALWAYS
	if id == &"":
		return
	var kind := String(id).get_slice(":", 0)
	if kind in ["chapter", "healed"]:
		_chapter(StringName(String(id).get_slice(":", 1)), look, kind == "healed")
	elif has_method("_" + kind):
		call("_" + kind)
	else:
		push_warning("StoryStage: no picture '%s'" % id)
	for move in _moves:  # (everything where it starts, from the very first frame: the net showed mid-screen for one)
		move.call(0.0, 0.0)


func _process(delta: float) -> void:
	if _moves.is_empty():
		return
	_time += delta
	for move in _moves:
		move.call(_time, delta)


# --- The paintings ---

## Maya at six and her mum, counting turtles by lantern light under Tom's lighthouse.
func _beach_then() -> void:
	_counting()
	_someone(MUM, Vector2(252, 190), 2.0)
	var small := _someone(LITTLE_MAYA, Vector2(210, 196), 1.45)
	_moves.append(func(t: float, _d: float) -> void:
		# She can't stand still: she hops, and turns to see who else is coming.
		small.position.y = 196.0 - absf(sin(t * 4.2)) * (5.0 if fmod(t, 3.2) < 1.5 else 0.0)
		small.set_view(Avatar.View.SIDE if fmod(t, 3.2) > 2.0 else Avatar.View.FRONT)
		small.scale.x = -1.45 if fmod(t, 3.2) > 2.0 else 1.45)


## The same beach, the same lantern, all those years later: Maya has the notebook now, the ranger has the
## lantern, and Tom has soup.
func _beach_again() -> void:
	_counting()
	_person(DataFiles.res("res://data/people/maya.tres"), Vector2(252, 190), 2.0)
	var ranger := _person(null, Vector2(210, 196), 2.0)
	var tom := _person(DataFiles.res("res://data/people/tom.tres"), Vector2(330, 330), 2.0)
	var soup := _paint(func(on: Node2D) -> void:
		on.draw_rect(Rect2(-8, -7, 16, 9), Color("2a2430"))
		on.draw_rect(Rect2(-7, -6, 14, 7), Color("8a939c"))
		on.draw_rect(Rect2(-6, -6, 12, 2), Color("d08a3c"))
		for i in 3:
			var up := fmod(_time * 7.0 + i * 5.0, 15.0)
			on.draw_rect(Rect2(-5 + i * 4 + roundf(sin(_time * 2.0 + i)), -9 - up, 2, 2), Color(1, 1, 1, 0.5 * (1.0 - up / 15.0))))
	soup.z_index = 6
	soup.scale = Vector2(1.5, 1.5)
	_moves.append(func(t: float, _d: float) -> void:
		var along := clampf((t - 1.0) / 3.0, 0.0, 1.0)
		tom.position = (Vector2(324, 330).lerp(Vector2(318, 214), along)
			- Vector2(0, absf(sin(t * 8.0)) * 2.0 if along > 0.0 and along < 1.0 else 0.0))
		soup.position = tom.position + Vector2(0, -20)
		ranger.set_view(Avatar.View.SIDE if fmod(t, 5.0) > 3.2 else Avatar.View.FRONT)
		ranger.scale.x = -2.0 if fmod(t, 5.0) > 3.2 else 2.0
		soup.queue_redraw())


## The beach at night with the turtles coming up it, a lantern, and a notebook where whoever writes stands.
func _counting() -> void:
	_backdrop("beach")
	_tint.color = Color(0.36, 0.42, 0.72)
	_glints(14, Color(0.75, 0.85, 1.0, 0.5))
	for one: Array in [[Vector2(96, 112), -24.0], [Vector2(150, 176), -32.0], [Vector2(118, 40), 196.0], [Vector2(184, 104), 188.0],
			[Vector2(176, 240), -52.0], [Vector2(292, 236), -64.0]]:
		_turtle(one[0], one[1])
	var book := _paint(func(on: Node2D) -> void:
		on.draw_rect(Rect2(-7, -5, 14, 9), Color("4a2c22"))
		on.draw_rect(Rect2(-6, -4, 12, 7), Color("f0e8d0"))
		on.draw_line(Vector2(0, -4), Vector2(0, 3), Color("b0a080")))
	book.position = Vector2(252, 172)
	book.z_index = 6
	var lantern := _paint(func(on: Node2D) -> void:
		on.draw_rect(Rect2(-5, -12, 10, 12), Color("2a2430"))
		on.draw_rect(Rect2(-3, -10, 6, 8), Color(1.0, 0.86, 0.5))
		on.draw_arc(Vector2(0, -12), 4.0, PI, TAU, 8, Color("2a2430"), 1.0))
	lantern.position = Vector2(231, 202)
	lantern.z_index = 6
	var glow := _light(Vector2(231, 190), 160.0, Color(1.0, 0.78, 0.42), 1.1)
	_lamp(Vector2(378, 138))
	_moves.append(func(t: float, _d: float) -> void:
		glow.energy = 1.05 + 0.08 * sin(t * 7.0) + 0.06 * sin(t * 17.3)
		book.position.y = 172.0 + roundf(sin(t * 5.0)) * 0.5)


## The same beach by day, years later: litter, no turtles, and Maya where she stood as a child.
func _beach_now() -> void:
	_backdrop("beach")
	_tint.color = Color(0.70, 0.72, 0.80)
	_glints(10, Color(0.85, 0.92, 1.0, 0.4))
	for one: Array in [["plastic_bottle", Vector2(104, 112), 0.2], ["ghost_net", Vector2(166, 206), 0.3], ["foam_box", Vector2(292, 238), 0.0],
			["fishing_line", Vector2(148, 48), 0.0], ["six_pack_rings", Vector2(196, 246), 0.5], ["plastic_bottle", Vector2(330, 178), 1.4]]:
		_item(one[0], one[1], one[2])
	var bag := _item("plastic_bag", Vector2(58, 76), 0.0)
	var maya := _someone({}, Vector2(210, 194), 2.0)
	var gull := _paint(func(on: Node2D) -> void:  # (only its shadow: there's nobody much about)
		on.draw_circle(Vector2.ZERO, 4.0, Color(0, 0, 0, 0.22))
		on.draw_line(Vector2(-16, -3), Vector2(16, -3), Color(0, 0, 0, 0.2), 4.0))
	_moves.append(func(t: float, _d: float) -> void:
		bag.position = Vector2(58 + 6.0 * sin(t * 0.9), 76 - absf(sin(t * 1.7)) * 4.0)
		bag.rotation = 0.25 * sin(t * 1.3)
		var look := fmod(t, 6.4)
		maya.set_view(Avatar.View.FRONT if look < 1.6 or look > 5.0 else Avatar.View.SIDE)
		maya.scale.x = -2.0 if look >= 1.6 and look < 3.4 else 2.0
		gull.position = Vector2(-60.0 + fmod(t * 46.0, 700.0), 250.0 - fmod(t * 46.0, 700.0) * 0.32))


## Mum's notebook by lamplight: the turtles of five springs, in fives, fewer every time.
func _notebook() -> void:
	_tallies(COUNTS.map(func(one: Array) -> Array: return ["Maya is %d" % one[0], one[1]]), 0)


## The line under the last one, empty since she was ten: the ranger's turtles go on it.
func _next_line() -> void:
	var lines := COUNTS.map(func(one: Array) -> Array: return ["Maya is %d" % one[0], one[1]])
	lines.append(["With %s" % RangerProfile.call_name(), maxi(Fleet.count_of(&"next_line"), 10)])
	_tallies(lines, COUNTS.size())


## The notebook with `lines` [whose, how many], the first `written` there already.
func _tallies(lines: Array, written: int) -> void:
	var from := 1.6 if written else 0.5  # (the empty line is there to see first)
	var gap := 176.0 / (lines.size() - 1)
	_backdrop("desk")
	_picture("notebook", Vector2(240, 152))
	_tint.color = Color(0.70, 0.66, 0.72)
	var glow := _light(Vector2(60, 40), 420.0, Color(1.0, 0.82, 0.55), 0.45)
	var pencil := _picture("pencil", Vector2(330, 250))
	pencil.z_index = 5
	var words := _paint(func(on: Node2D) -> void:
		var font := ThemeDB.fallback_font
		_write(on, font, Vector2(94, 50), "Turtles, by Mum and Maya", 11, INK)
		for i in lines.size():
			var done := clampf((_time - from - (i - written) * 0.8) / 0.7, 0.0, 1.0)
			if done <= 0.0:
				break
			var y := 60.0 + i * gap
			_write(on, font, Vector2(96, y + 12), lines[i][0], 13, INK)
			if done >= 1.0:
				var past := 108.0 + font.get_string_size(lines[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
				_write(on, font, Vector2(maxf(196.0, past), y + 14), str(lines[i][1]), 19, Color("b8432f") if i < COUNTS.size() else Color("3c7a48"))
			on.draw_set_transform(Vector2.ZERO)
			for n in int(lines[i][1] * done):
				var x := 92.0 + floorf(n / 5.0) * 15.0 + (n % 5) * 3.0
				if n % 5 == 4:
					on.draw_line(Vector2(x - 13.5, y + 32), Vector2(x - 1.0, y + 21), INK, 1.0)
				else:
					on.draw_line(Vector2(x, y + 21), Vector2(x, y + 32), INK, 1.0))
	words.z_index = 4
	_moves.append(func(t: float, _d: float) -> void:
		glow.energy = 0.45 + 0.02 * sin(t * 6.0) + 0.02 * sin(t * 15.0)
		var row := clampf(written + floorf((t - from) / 0.8), written, lines.size() - 1.0)
		if t < from + (lines.size() - written) * 0.8 + 0.2:
			pencil.position = Vector2(118.0 + fmod(maxf(t - from, 0.0), 0.8) * 140.0, 90.0 + row * gap + (2.0 * sin(t * 30.0) if t > from else 0.0))
			pencil.rotation = -0.9
		else:  # put down
			pencil.position = pencil.position.lerp(Vector2(330, 262), 0.12)
			pencil.rotation = lerpf(pencil.rotation, 0.12, 0.12)
		words.queue_redraw())


## Maya's letter, written as you watch.
func _letter() -> void:
	_backdrop("desk")
	_tint.color = Color(0.70, 0.66, 0.72)
	_picture("letter", Vector2(236, 150))
	var glow := _light(Vector2(60, 40), 420.0, Color(1.0, 0.82, 0.55), 0.45)
	var pencil := _picture("pencil", Vector2.ZERO)
	pencil.z_index = 5
	pencil.rotation = -0.9
	var total := 0
	for line in LETTER:
		total += (line as String).length()
	var at_pencil := [Vector2(130, 40)]
	var words := _paint(func(on: Node2D) -> void:
		var font := ThemeDB.fallback_font
		var left := int(_time * 24.0)
		for i in LETTER.size():
			var line: String = LETTER[i]
			var part := line.left(left)
			var from := Vector2(128 + (96 if i == LETTER.size() - 1 else 0), 42 + i * 21)
			_write(on, font, from, part, 15, INK)
			if part.length() > 0:
				at_pencil[0] = from + Vector2(font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, 0)
			left -= line.length()
			if left <= 0:
				break)
	words.z_index = 4
	_moves.append(func(t: float, _d: float) -> void:
		glow.energy = 0.45 + 0.02 * sin(t * 6.0) + 0.02 * sin(t * 15.0)
		if t * 24.0 < total + 4:
			pencil.position = at_pencil[0] + Vector2(28, -34) + Vector2(0, sin(t * 32.0) * 1.5)
		else:
			pencil.position = pencil.position.lerp(Vector2(412, 214), 0.1)
			pencil.rotation = lerpf(pencil.rotation, 1.2, 0.1)
		words.queue_redraw())


## The film after the ranger is made: them, as the player made them, rowing in out of the dark. The view
## goes with the boat along the island's coast as the sun comes up, until Tom's lighthouse is there and
## the bow touches the sand.
const ROWING := 9.5
const ROW_IN := [Vector2(1010, 470), Vector2(640, 372), Vector2(340, 330), Vector2(256, 236)]


func _rowing_in() -> void:
	_backdrop("arrival_wide")
	_glints(46, Color(1.0, 0.93, 0.75, 0.75))
	var lamp := _lamp(Vector2(138, 82))
	for one: Array in [["plastic_bottle", Vector2(700, 330), 0.4], ["six_pack_rings", Vector2(470, 300), 0.2], ["plastic_bag", Vector2(360, 236), -0.3]]:
		var piece := _item(one[0], one[1], one[2])
		_moves.append(func(t: float, _d: float) -> void: piece.position.y = one[1].y + 2.0 * sin(t * 1.7 + one[1].x))
	var way := Curve2D.new()
	way.add_point(ROW_IN[0], Vector2.ZERO, Vector2(-140, -40))
	way.add_point(ROW_IN[1], Vector2(120, 20), Vector2(-120, -20))
	way.add_point(ROW_IN[2], Vector2(90, 6), Vector2(-50, -4))
	way.add_point(ROW_IN[3], Vector2(20, 50))
	var wake := _wake()
	var boat := _rowboat()
	boat.scale.x = -1.0  # (bow first)
	var ranger: Avatar = boat.get_node("Ranger")
	var gulls: Array[Sprite2D] = []
	for i in 2:
		var gull := _sprite("res://assets/animals/seabird/red_footed_booby.svg", Vector2.ZERO, 1.6)
		gull.z_index = 9
		gulls.append(gull)
	Sound.film_loop(&"surf", -8.0, 1.5)
	var heard := [0]  # (strokes)
	_moves.append(func(t: float, _d: float) -> void:
		var along := 1.0 - pow(1.0 - clampf(t / ROWING, 0.0, 1.0), 1.7)
		var at := way.sample_baked(along * way.get_baked_length())
		boat.position = at + Vector2(0, sin(t * 2.2) * 1.5)
		boat.rotation = 0.03 * sin(t * 2.2 + 0.6)
		ranger.set_view(Avatar.View.SIDE if t < ROWING - 0.4 else Avatar.View.FRONT)
		wake.position = boat.position + Vector2(16, 6)
		wake.modulate.a = 1.0 - along
		# (the boat a little right of the middle, then lower down: the whole lighthouse comes into view)
		_root.position = -(at - Vector2(300, lerpf(160.0, 236.0, smoothstep(0.55, 1.0, along)))).clamp(Vector2.ZERO, Vector2(480, 240)).round()
		var day := smoothstep(0.0, ROWING * 0.8, t)
		_tint.color = Color(0.42, 0.44, 0.68).lerp(Color(1.0, 0.89, 0.78), day)
		lamp.modulate.a = 1.0 - 0.6 * day
		if t < ROWING - 1.5 and int(t / 1.4) > heard[0]:
			heard[0] = int(t / 1.4)
			Sound.play(&"splash", -20.0)
		if t >= ROWING and heard[0] < 100:
			heard[0] = 100
			Sound.play(&"arrive", -4.0)
		for i in gulls.size():
			var go := t * (74.0 + i * 9.0)
			gulls[i].position = Vector2(900.0 + i * 70.0 - go, 210.0 + i * 34.0 - go * 0.1)
			gulls[i].rotation = PI - 0.12  # (flying left)
			gulls[i].scale = Vector2(1.6, 1.6 * (0.8 + 0.2 * sin(t * 9.0 + i))))


## An island as the ranger finds it (its start picture), looked over slowly: from where they land
## to where one of its people lives. `healed`: the same look over it when its chapter closes, turning into
## the ranger's own island as it was that day (Journal.healed_picture).
func _chapter(region_id: StringName, look: PackedVector2Array, healed := false) -> void:
	var path := "res://assets/ui/islands/%s_start.png" % region_id
	var region: RegionData = DataFiles.res("res://data/regions/%s.tres" % region_id)
	if not region or not ResourceLoader.exists(path):
		return
	var island := Sprite2D.new()
	island.texture = DataFiles.res(path)
	island.centered = false
	_root.add_child(island)
	var room := island.texture.get_size() - Vector2(SIZE)
	var per_pixel := island.texture.get_size() / region.start_frame.size
	var spots := look.duplicate()
	if spots.is_empty():
		spots.append(region.arrival)
		for person: PersonData in People.on(region_id):
			spots.append(person.spot)
	var from: Vector2 = ((spots[0] - region.start_frame.position) * per_pixel - Vector2(SIZE) / 2.0).clamp(Vector2.ZERO, room)
	var to: Vector2 = ((spots[-1] - region.start_frame.position) * per_pixel - Vector2(SIZE) / 2.0).clamp(Vector2.ZERO, room)
	_moves.append(func(t: float, _d: float) -> void:
		var along := smoothstep(0.0, 1.0, clampf(t / 9.0, 0.0, 1.0))
		island.position = -from.lerp(to, along).round())
	if healed:
		var now := Sprite2D.new()
		now.texture = Journal.healed_picture(region_id)
		now.centered = false
		if not now.texture:  # (no picture of theirs here: the same one, out of the grey)
			now.texture = island.texture
			now.self_modulate = Color(1.3, 1.28, 1.16)
		now.scale = island.texture.get_size() / now.texture.get_size()
		island.add_child(now)
		_moves.append(func(t: float, _d: float) -> void: now.modulate.a = smoothstep(1.4, 4.2, t))


## The night the net went: the Hook in a storm.
func _storm() -> void:
	_rough_sea(false)


## The film a new game starts with: the sea at night, black and quiet, a lighthouse far off, its beam
## coming round and past. Then the lightning, the thunder and the rain, all at once. The view moves across to the boat; its net
## tears loose, slides off the stern and goes under, and the view goes down after it.
func _storm_film() -> void:
	_rough_sea(true)


## When it happens in the film, seconds: each strike of lightning (never closer than two seconds: one
## soft flash each, no flicker), the view moving to the boat, the net tearing loose, the view going under.
const STRIKES := [3.1, 5.8, 9.0]
const ACROSS := Vector2(6.2, 8.6)
const TEARS := 9.3
const UNDER := Vector2(12.0, 13.4)
## Where the lighthouse stands (the boat's running home to it), how high its lamp is, how long its
## light takes to come round, and when it first shines straight at us.
const LIGHTHOUSE := Vector2(368, 174)
const LAMP := Vector2(0, -52)
const LAMP_TURN := 5.0
const LAMP_PASSES := 1.7
## How far off to the side the boat is at first, pixels.
const FAR_OFF := 430.0


func _rough_sea(film: bool) -> void:
	var rain := [0.0 if film else 0.5]  # (how much of it is coming down)
	var sky := _paint(func(on: Node2D) -> void:
		for i in 20:
			on.draw_rect(Rect2(-8, i * 10 - 8, 496, 18), Color("141a2c").lerp(Color("39455c"), i / 20.0))
		for i in 26:  # clouds, rolling
			var x := fposmod(i * 73.0 + _time * (10.0 + i % 4 * 5.0) - _across * 0.35, 600.0) - 60.0
			on.draw_circle(Vector2(x, 14 + (i * 37) % 62), 20.0 + (i * 13) % 22, Color(0.10, 0.12, 0.19, 0.55)))
	var strike := [0, 0.0]  # (which one, and how much of it is left to see)
	var bolt := _paint(func(on: Node2D) -> void:
		if strike[1] > 0.0:
			_lightning(on, strike[0], strike[1]))
	var flash := ColorRect.new()
	flash.position = Vector2(-8, -8)
	flash.size = SIZE + Vector2i(16, 16)
	flash.color = Color(0.8, 0.86, 1.0, 0.0)
	_root.add_child(flash)
	var far := _paint(func(on: Node2D) -> void:
		if film:
			_far_lighthouse(on))
	far.position = LIGHTHOUSE
	var back := _waves(168.0, 9.0, 0.032, 1.1, Color("26384e"), Color("52687e"))
	var beams := _paint(func(on: Node2D) -> void:
		if film:
			_far_beams(on))
	beams.material = CanvasItemMaterial.new()  # (light: the dark doesn't dim it)
	beams.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	beams.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beams.position = LIGHTHOUSE + LAMP
	beams.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var lamp := _light(Vector2(300, 100), 130.0, Color(1.0, 0.85, 0.55), 0.8)  # (the boat's own)
	_soft = lamp.texture
	var boat := Node2D.new()
	_root.add_child(boat)
	var hull := _picture("trawler", Vector2.ZERO, boat)
	hull.offset = Vector2(0, -44)
	var net := _picture("net", Vector2.ZERO)
	net.scale = Vector2(0.9, 0.9)
	var front := _waves(214.0, 12.0, 0.026, 1.6, Color("1b2c40"), Color("6d8496"))
	var falling := _paint(func(on: Node2D) -> void:
		for i in int((330 if film else 180) * rain[0]):
			var y := fposmod(i * 61.0 + _time * (520.0 + i % 5 * 40.0), 340.0) - 20.0
			var x := fposmod(i * 97.0 - _time * 130.0 - _across * 0.7, 520.0) - 10.0
			on.draw_line(Vector2(x, y), Vector2(x - 4, y + 15) if not film else Vector2(x - 6, y + 22), Color(0.72, 0.8, 0.92, 0.35), 1.0))
	var done := {}
	var once := func(what: String, t: float, at: float, then: Callable) -> void:
		if t >= at and not done.has(what):
			done[what] = true
			then.call()
	if film:
		_tint.color = Color(0.34, 0.38, 0.5)
		Sound.film_loop(&"wind", -16.0, 1.0)
	_moves.append(func(t: float, _d: float) -> void:
		var tears := TEARS if film else 1.8
		var side := 0.0
		var beat := 9.0  # (seconds since the last strike)
		if film:
			side = 1.0 - smoothstep(ACROSS.x, ACROSS.y, t)
			_across = FAR_OFF * (1.0 - side) - 46.0 * smoothstep(TEARS + 0.4, TEARS + 2.2, t)
			for i in STRIKES.size():
				if t >= STRIKES[i]:
					beat = t - STRIKES[i]
					strike[0] = [1, 2, 5][i]
				once.call("strike%d" % i, t, STRIKES[i], func() -> void: Sound.play(&"thunder_crack", [0.0, -7.0, -1.0][i], 0.02))
			once.call("rain", t, STRIKES[0] + 0.15, func() -> void:
				Sound.film_loop(&"rain", -5.0, 0.5)
				Sound.film_loop(&"wind", -9.0, 0.5))
			once.call("tear", t, TEARS, func() -> void: Sound.play(&"whoosh", -2.0))
			once.call("splash", t, TEARS + 1.4, func() -> void: Sound.play(&"splash", -1.0))
			once.call("under", t, UNDER.x + 0.5, func() -> void:
				Sound.play(&"plop", 0.0)
				Sound.film_loop(&"rain", -60.0, 0.7)
				Sound.film_loop(&"wind", -60.0, 0.7)
				Sound.film_loop(&"deep", -4.0, 0.8))
			rain[0] = smoothstep(STRIKES[0] + 0.1, STRIKES[0] + 0.9, t)
			strike[1] = clampf(1.0 - beat / 0.8, 0.0, 1.0)
			# (black at first; each strike lights up everything, and it stays a stormy grey)
			_tint.color = Color(0.34, 0.38, 0.5).lerp(Color(0.8, 0.84, 0.92), smoothstep(STRIKES[0], STRIKES[0] + 0.1, t)).lerp(Color.WHITE, strike[1])
			var shake := 3.0 * clampf(1.0 - beat / 0.5, 0.0, 1.0)
			_root.position = Vector2(sin(t * 71.0), cos(t * 57.0)) * shake - Vector2(0, 330.0 * smoothstep(UNDER.x, UNDER.y, t))
		else:
			beat = fmod(t + 3.6, 7.0)  # (one soft flash, never a flicker)
			strike[0] = int((t + 3.6) / 7.0)
			strike[1] = clampf(1.0 - beat / 0.8, 0.0, 1.0) if strike[0] > 0 else 0.0
		flash.color.a = (0.4 if film else 0.3) * strike[1]
		# (it takes the seas hard)
		boat.position = Vector2(262.0 + 6.0 * sin(t * 0.7) + (FAR_OFF - _across if film else 0.0), 206.0 + 12.0 * sin(t * 1.6))
		boat.rotation = 0.17 * sin(t * 1.6 + 0.8)
		boat.visible = side < 0.98
		lamp.position = boat.position + Vector2(30, -120).rotated(boat.rotation)
		# the net slides off the stern, floats a moment, and goes
		var stern := boat.position + Vector2(-92, -70).rotated(boat.rotation)
		var go := clampf((t - tears) / (1.5 if film else 2.6), 0.0, 1.0)
		var away := clampf((t - tears - (2.2 if film else 2.6)) / (1.6 if film else 4.0), 0.0, 1.0)
		var afloat := Vector2(168.0 + FAR_OFF - 46.0 - _across, 230.0) if film else Vector2(108, 226)
		net.position = stern.lerp(afloat, go * go) + Vector2((-14.0 if film else -70.0) * away, 46.0 * away + 4.0 * sin(t * 2.0) * go)
		net.rotation = -0.5 * go + 0.12 * sin(t * 1.8)
		net.visible = boat.visible
		net.modulate.a = 1.0 - away
		for one: Node2D in [sky, bolt, back, beams, front, falling]:
			one.queue_redraw())


## A lighthouse on its headland, a long way off (its foot at 0, 0).
func _far_lighthouse(on: Node2D) -> void:
	on.draw_colored_polygon(PackedVector2Array([Vector2(-46, 14), Vector2(-34, 3), Vector2(-14, -4), Vector2(16, -5), Vector2(34, 2), Vector2(56, 14)]), Color("1d2635"))
	on.draw_polyline(PackedVector2Array([Vector2(-34, 3), Vector2(-14, -4), Vector2(16, -5), Vector2(34, 2)]), Color("3c4a5e"), 1.0)
	var line := Color("0d1119")
	for y in range(-46, -3):
		var half := roundi(remap(y, -46, -4, 4, 7))
		var colour := Color("a5453f") if int((y + 46) / 11.0) % 2 else Color("ccd1d8")
		on.draw_rect(Rect2(-half - 1, y, half * 2 + 2, 1), line)
		on.draw_rect(Rect2(-half, y, half * 2, 1), colour)
		on.draw_rect(Rect2(half - 3, y, 3, 1), colour.darkened(0.25))
	on.draw_rect(Rect2(-7, -49, 14, 3), line)  # the gallery, the lamp, the cap
	on.draw_rect(Rect2(-5, -56, 10, 7), line)
	on.draw_rect(Rect2(-4, -55, 8, 6), Color("ffd98a"))
	on.draw_rect(Rect2(-6, -59, 12, 3), line)
	on.draw_rect(Rect2(-4, -62, 8, 3), line)
	on.draw_rect(Rect2(-5, -58, 10, 2), Color("a5453f"))
	on.draw_rect(Rect2(-3, -61, 6, 3), Color("a5453f"))


## Its light turning: two beams, thin when they point away, wide as one comes round, and a flare right
## over us as it goes past. Soft, and once in LAMP_TURN seconds.
func _far_beams(on: Node2D) -> void:
	var warm := Color(1.0, 0.86, 0.55)
	for i in 2:
		var turned := TAU * (_time - LAMP_PASSES) / LAMP_TURN + PI * i
		var near := cos(turned)  # (1: straight at us, -1: straight away)
		var to := Vector2(sin(turned) * 460.0, 46.0 * near if near > 0.0 else 8.0 * near)
		var wide := 7.0 + 90.0 * maxf(near, 0.0) ** 2
		var flare := maxf(near, 0.0) ** 14
		var strong := (0.16 + 0.3 * maxf(near, 0.0)) * (1.0 - flare)
		on.draw_polygon(PackedVector2Array([Vector2(0, -2), to - Vector2(0, wide), to + Vector2(0, wide), Vector2(0, 2)]),
				PackedColorArray([Color(warm, strong), Color(warm, 0.0), Color(warm, 0.0), Color(warm, strong)]))
		for wide_glow: float in [300.0, 90.0]:
			on.draw_texture_rect(_soft, Rect2(-Vector2.ONE * wide_glow, Vector2.ONE * wide_glow * 2.0), false, Color(warm, 0.75 * flare))
	on.draw_texture_rect(_soft, Rect2(-16, -16, 32, 32), false, Color(warm, 0.9))  # (the lamp itself)


## A fork of lightning down to the sea, a different one each time.
func _lightning(on: Node2D, nth: int, bright: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = nth * 7919 + 5
	var at := Vector2(dice.randf_range(120, 210) if nth % 2 else dice.randf_range(300, 380), -8)
	var glow := Color(0.72, 0.8, 1.0, 0.35 * bright)
	var core := Color(0.97, 0.98, 1.0, bright)
	while at.y < 176.0:
		var next := (at + Vector2(dice.randf_range(-15, 15), dice.randf_range(12, 24))).round()
		on.draw_line(at, next, glow, 7.0)
		on.draw_line(at, next, core, 2.0)
		if dice.randf() < 0.4:  # (a side branch)
			var side := (next + Vector2(dice.randf_range(10, 24) * (1 if dice.randf() < 0.5 else -1), dice.randf_range(12, 26))).round()
			on.draw_line(next, side, Color(core, bright * 0.7), 1.0)
		at = next


## The net by itself, a long way down in the dark, still open.
func _net_dark() -> void:
	_deep_net(false)


## The same net on its way down, just gone over the side: the light goes out above it.
func _net_sinks() -> void:
	_deep_net(true)


func _deep_net(sinking: bool) -> void:
	var sea := _paint(func(on: Node2D) -> void:
		for i in 30:
			on.draw_rect(Rect2(0, i * 10, 480, 10), Color("1f5a78").lerp(Color("050b18"), pow(i / 29.0, 0.7)))
		for i in 4:  # the last of the light
			var x := 60.0 + i * 120.0 + 16.0 * sin(_time * 0.3 + i)
			var bright := Color(0.55, 0.82, 0.92, 0.16)
			on.draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 26, 0), Vector2(x + 110, 280), Vector2(x + 16, 280)]),
				PackedColorArray([bright, bright, Color(bright, 0.0), Color(bright, 0.0)])))
	var whale := _sprite("res://assets/animals/whale/sperm_whale.png", Vector2.ZERO, 3.2)
	whale.modulate = Color(0.03, 0.08, 0.15, 0.5)
	whale.visible = not sinking
	var fish: Array[Sprite2D] = []
	for i in 7:
		var one := _sprite("res://assets/animals/rockfish/blue_rockfish.svg", Vector2.ZERO, 0.8)
		one.modulate = Color(0.25, 0.45, 0.6, 0.6)
		one.visible = not sinking
		fish.append(one)
	var net := _picture("net", Vector2(240, 150))
	net.scale = Vector2(1.5, 1.5)
	var snow := _paint(func(on: Node2D) -> void:
		for i in 60:
			var y := fmod(i * 47.0 + _time * (6.0 + i % 4 * 3.0), 310.0) - 5.0
			on.draw_rect(Rect2(fmod(i * 83.0 + 8.0 * sin(_time * 0.6 + i), 480.0), y, 1.0 + i % 2, 1.0 + i % 2), Color(0.75, 0.88, 0.95, 0.35)))
	_moves.append(func(t: float, _d: float) -> void:
		net.position = Vector2(236 + 16.0 * sin(t * 0.4), 146 + 10.0 * sin(t * 0.7))
		net.rotation = 0.16 * sin(t * 0.5)
		if sinking:
			var down := 1.0 - exp(-t * 0.6)
			net.position.y = lerpf(-90.0, 172.0, down) + 26.0 * maxf(t - 2.5, 0.0)
			net.scale = Vector2.ONE * (1.5 - 0.16 * t)  # (further and further off)
			_tint.color = Color(0.86, 0.9, 0.95).lerp(Color.BLACK, smoothstep(1.2, 4.8, t))
		whale.position = Vector2(-90.0 + t * 38.0, 78.0 + 8.0 * sin(t * 0.4))
		for i in fish.size():  # they come close, and turn away just in time
			var turn := clampf((t - 2.5 - i * 0.12) / 2.0, 0.0, 1.0)
			fish[i].position = Vector2(500.0 - minf(t, 3.4) * 38.0 + turn * 170.0, 196.0 + (i * 23) % 60 + turn * 40.0 + 3.0 * sin(t * 3.0 + i)) + Vector2((i * 31) % 70, 0)
			fish[i].flip_h = turn < 0.4
		sea.queue_redraw()
		snow.queue_redraw())


## Its way across the chart, from the Deep Sea to the ranger's beach, summers and winters going by.
func _net_travels() -> void:
	_backdrop("chart")
	var stops := {&"deep_sea": Vector2(84, 92), &"kelp_forest": Vector2(236, 196), &"home_island": Vector2(388, 100)}
	for id: StringName in stops:
		var region: RegionData = DataFiles.res("res://data/regions/%s.tres" % id)
		var icon := Sprite2D.new()
		icon.texture = region.map_icon
		icon.position = stops[id]
		icon.modulate = Color(0.94, 0.9, 0.8)
		_root.add_child(icon)
		_paint(func(on: Node2D) -> void:
			on.draw_string(ThemeDB.fallback_font, stops[id] + Vector2(-60, 62), region.display_name, HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color("50483c")))
	var way := Curve2D.new()  # (nobody drifts in a straight line)
	way.add_point(Vector2(96, 116), Vector2.ZERO, Vector2(-10, 90))
	way.add_point(Vector2(196, 224), Vector2(-60, 40), Vector2(40, 34))
	way.add_point(Vector2(300, 170), Vector2(-10, 50), Vector2(10, -80))
	way.add_point(Vector2(372, 134), Vector2(-50, -30), Vector2.ZERO)
	var line := way.tessellate_even_length(5, 6.0)
	var trail := _paint(func(on: Node2D) -> void:
		var gone := int(line.size() * clampf(_time / 8.0, 0.0, 1.0))
		for i in range(0, gone, 2):
			on.draw_line(line[i], line[mini(i + 1, line.size() - 1)], Color("a8402e"), 2.0))
	var net := _picture("net", line[0])
	net.scale = Vector2(0.42, 0.42)
	_moves.append(func(t: float, _d: float) -> void:
		var along := clampf(t / 8.0, 0.0, 1.0)
		net.position = line[mini(int(along * (line.size() - 1)), line.size() - 1)] + Vector2(0, -12)
		net.rotation = 0.2 * sin(t * 2.4)
		var season := 0.5 + 0.5 * cos(t * 2.4) if along < 1.0 else 1.0  # light and dark, light and dark
		_tint.color = Color(0.62, 0.66, 0.86).lerp(Color.WHITE, season)
		trail.queue_redraw())


## The ranger's beach: the first turtle comes out of the net.
func _turtle_freed() -> void:
	_backdrop("arrival")
	_glints(16, Color(0.95, 1.0, 1.0, 0.5))
	var wake := _wake()
	var turtle := _sprite("res://assets/animals/turtle/green_turtle.svg", Vector2(292, 214), 2.0)
	var boat := _rowboat()
	boat.position = Vector2(340, 196)
	boat.scale.x = -1.0
	var net := _picture("net", Vector2(292, 210))
	net.scale = Vector2(0.62, 0.62)
	net.z_index = 6
	_moves.append(func(t: float, _d: float) -> void:
		boat.position.y = 196.0 + sin(t * 2.0) * 1.2
		var lift := smoothstep(0.0, 1.0, clampf((t - 1.4) / 1.6, 0.0, 1.0))
		net.position = Vector2(292, 210).lerp(Vector2(346, 186), lift) - Vector2(0, 26.0 * sin(lift * PI))
		net.scale = Vector2.ONE * lerpf(0.62, 0.34, lift)
		var swim := maxf(t - 3.2, 0.0)
		var struggling := 1.0 - lift
		turtle.position = Vector2(292.0 + sin(t * 14.0) * 1.2 * struggling, 214.0) + Vector2(-swim * 17.0, 4.0 * sin(swim * 1.3) + swim * 10.0)  # (round the point, not over it)
		turtle.rotation = 0.1 * sin(t * (9.0 if struggling > 0.5 else 2.6))
		turtle.flip_h = true
		wake.position = turtle.position + Vector2(30, 4)
		wake.modulate.a = clampf(swim, 0.0, 0.7))


## Ocean Day: friends coming ashore at dusk, by the string of flags.
func _party_dusk() -> void:
	_backdrop("beach")
	_tint.color = Color(0.94, 0.72, 0.70)
	_glints(14, Color(1.0, 0.85, 0.7, 0.6))
	_lamp(Vector2(378, 138)).modulate.a = 0.6
	_party(false)
	var friends := _friends()
	var coming: Array[Avatar] = []
	for i in friends.size():
		var one := _person(friends[i], Vector2(-30, 0), 1.7)
		coming.append(one)
	_moves.append(func(t: float, _d: float) -> void:
		for i in coming.size():  # (one after the other, up from the boats)
			var walk := clampf((t - i * 0.7) / 3.4, 0.0, 1.0)
			var to := Vector2(156 + (i % 5) * 38, 212 + (i / 5) * 38 + (i % 2) * 6)
			var on_sand := Vector2(300, 234)  # (round the corner of the beach, not through the water)
			coming[i].position = (Vector2(300, 350).lerp(on_sand, walk / 0.45) if walk < 0.45 else on_sand.lerp(to, (walk - 0.45) / 0.55)) - Vector2(0, absf(sin(t * 9.0 + i)) * 3.0 if walk > 0.0 and walk < 1.0 else 0.0)
			coming[i].visible = walk > 0.0
			coming[i].set_view(Avatar.View.SIDE if walk < 1.0 else Avatar.View.FRONT))


## One more off the last boat: Maya's mum, and Maya's there before she's up the beach.
func _party_mum() -> void:
	_backdrop("beach")
	_tint.color = Color(0.80, 0.62, 0.70)
	_glints(14, Color(1.0, 0.85, 0.7, 0.6))
	_lamp(Vector2(378, 138)).modulate.a = 0.8
	_party(false)
	var maya := _person(DataFiles.res("res://data/people/maya.tres"), Vector2(236, 214), 2.0)
	var mum := _person(People.mum(), Vector2(300, 350), 2.0)
	_moves.append(func(t: float, _d: float) -> void:
		var walk := clampf((t - 0.3) / 3.2, 0.0, 1.0)
		var run := clampf((t - 2.6) / 0.8, 0.0, 1.0)
		mum.position = Vector2(300, 350).lerp(Vector2(292, 224), walk) - Vector2(0, absf(sin(t * 8.0)) * 2.0 if walk > 0.0 and walk < 1.0 else 0.0)
		mum.set_view(Avatar.View.SIDE if walk >= 1.0 else Avatar.View.FRONT)
		mum.scale.x = -2.0 if walk >= 1.0 else 2.0
		maya.position = Vector2(236, 214).lerp(Vector2(268, 222), run) - Vector2(0, absf(sin(t * 9.0)) * 4.0 if t > 1.2 and run < 1.0 else 0.0)
		maya.set_view(Avatar.View.SIDE if t > 1.2 else Avatar.View.FRONT))


## The lanterns are lit: everyone looks up.
func _party_lanterns() -> void:
	_backdrop("beach")
	_tint.color = Color(0.40, 0.44, 0.72)
	_glints(16, Color(0.8, 0.88, 1.0, 0.5))
	_lamp(Vector2(378, 138))
	var string := _party(true)
	_stand_about(string, false)


## Tom on his feet, everyone waiting for the speech.
func _party_table() -> void:
	_backdrop("beach")
	_tint.color = Color(0.40, 0.44, 0.72)
	_glints(16, Color(0.8, 0.88, 1.0, 0.5))
	_lamp(Vector2(378, 138))
	var string := _party(true)
	_stand_about(string, true)


## The last lantern, on the bow of the ranger's boat.
func _party_boat() -> void:
	_backdrop("arrival")
	_tint.color = Color(0.34, 0.40, 0.70)
	_glints(20, Color(0.85, 0.9, 1.0, 0.5))
	_lamp(Vector2(138, 42))
	var boat := _rowboat()
	boat.position = Vector2(300, 206)
	boat.scale.x = -1.0
	var lantern := _sprite("res://assets/environment/ocean_day/boat_lantern.png", Vector2(26, -18), 1.0, boat)
	var glow := _light(Vector2(274, 190), 150.0, Color(1.0, 0.82, 0.48), 0.0)
	var tom := _person(DataFiles.res("res://data/people/tom.tres"), Vector2(194, 176), 2.0)
	_person(DataFiles.res("res://data/people/maya.tres"), Vector2(158, 214), 2.0)
	_moves.append(func(t: float, _d: float) -> void:
		boat.position.y = 206.0 + sin(t * 1.8) * 1.5
		var lit := smoothstep(0.0, 1.0, clampf((t - 1.2) / 1.0, 0.0, 1.0))
		lantern.modulate = Color(0.6, 0.6, 0.7).lerp(Color.WHITE, lit)
		glow.energy = lit * (1.15 + 0.06 * sin(t * 7.0))
		tom.position.y = 176.0 - (2.0 if fmod(t, 3.0) < 0.2 else 0.0))


## The string of flags and lanterns across the beach; returns its lights.
func _party(lit: bool) -> Array[PointLight2D]:
	const PARTY := "res://assets/environment/ocean_day/%s.png"
	var lights: Array[PointLight2D] = []
	for part: String in ["poles", "flags", "jars_lit" if lit else "jars"]:
		_sprite(PARTY % part, Vector2(211, 164), 0.62)
	if lit:
		for x in [126, 211, 296]:
			lights.append(_light(Vector2(x, 156), 100.0, Color(1.0, 0.82, 0.5), 0.9))
	return lights


## Maya and Tom at the table under the lanterns, the ranger and their friends round it.
func _stand_about(lights: Array[PointLight2D], speech: bool) -> void:
	var maya := _person(DataFiles.res("res://data/people/maya.tres"), Vector2(248, 214), 1.8)
	var tom := _person(DataFiles.res("res://data/people/tom.tres"), Vector2(198, 214), 1.8)
	maya.z_index = 1
	tom.z_index = 1
	var table := _sprite("res://assets/environment/ocean_day/table_laid.png", Vector2(225, 228), 0.75)
	table.z_index = 2
	var all: Array[Avatar] = []
	var friends := _friends()
	for i in friends.size():
		var place: Vector2 = [Vector2(146, 200), Vector2(312, 214), Vector2(154, 262), Vector2(306, 276), Vector2(108, 194), Vector2(344, 284),
			Vector2(386, 282), Vector2(432, 262), Vector2(172, 138), Vector2(434, 220)][i % 10]
		var one := _person(friends[i], place, 1.7)
		all.append(one)
	all.append(_person(People.mum(), Vector2(277, 206), 1.8))
	all[-1].z_index = 1
	var ranger := Avatar.new()  # (as the player made them, from behind)
	ranger.scale = Vector2.ONE * 1.8
	ranger.position = Vector2(225, 266)
	ranger.z_index = 6
	_root.add_child(ranger)
	ranger.set_view(Avatar.View.BACK)
	_moves.append(func(t: float, _d: float) -> void:
		for i in lights.size():
			lights[i].energy = clampf((t - 0.4 - i * 0.7) / 0.5, 0.0, 1.0) * (0.95 + 0.05 * sin(t * 6.0 + i)) if not speech else 0.95 + 0.05 * sin(t * 6.0 + i)
		if speech:
			tom.position.y = lerpf(222.0, 212.0, clampf((t - 0.6) / 0.4, 0.0, 1.0)) if t < 4.2 else lerpf(212.0, 222.0, clampf((t - 4.2) / 0.4, 0.0, 1.0))
		for i in all.size():
			all[i].position.y += (sin(t * 5.0 + i * 1.7) - sin((t - 0.016) * 5.0 + i * 1.7)) * (1.5 if not speech else 0.4))


## Everyone the ranger has met from the other islands (all of them, read again in the Journal).
func _friends() -> Array:
	return People.all().filter(func(p: PersonData) -> bool:
		return p.region != People.OCEAN_DAY_ISLAND and People.has_met(p))


## `who` with their feet at `at` (null: the ranger, as the player made them).
func _person(who: PersonData, at: Vector2, scale: float) -> Avatar:
	var one := Avatar.new()
	one.person = who
	one.position = at
	one.scale = Vector2.ONE * scale
	one.z_index = 4
	_root.add_child(one)
	return one


# --- Props ---

## A line of handwriting: `text` leaning a little, starting at `at`.
func _write(on: Node2D, font: Font, at: Vector2, text: String, size_px: int, colour: Color) -> void:
	on.draw_set_transform_matrix(Transform2D(Vector2(1, -0.02), Vector2(-0.2, 1), at))
	on.draw_string(font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, colour)


func _backdrop(name: String) -> void:
	var back := Sprite2D.new()
	back.name = "Backdrop"
	back.texture = DataFiles.res(ART % name)
	back.centered = false
	_root.add_child(back)


func _picture(name: String, at: Vector2, on: Node2D = null) -> Sprite2D:
	return _sprite(ART % name, at, 1.0, on)


func _sprite(path: String, at: Vector2, scale: float, on: Node2D = null) -> Sprite2D:
	var one := Sprite2D.new()
	one.texture = DataFiles.res(path)
	one.position = at
	one.scale = Vector2.ONE * scale
	(on if on else _root).add_child(one)
	return one


func _item(id: String, at: Vector2, turned: float) -> Sprite2D:
	var one := _sprite("res://assets/items/%s.svg" % id, at, 2.0)
	one.rotation = turned
	return one


## A node that draws itself with `with` (func(node)).
func _paint(with: Callable) -> Node2D:
	var one := Node2D.new()
	one.draw.connect(with.bind(one))
	_root.add_child(one)
	return one


## Maya's look with `changes`, their feet at `at`.
func _someone(changes: Dictionary, at: Vector2, scale: float) -> Avatar:
	var data: PersonData = (DataFiles.res("res://data/people/maya.tres") as PersonData).duplicate()
	for key: String in changes:
		data.set(key, changes[key])
	var one := Avatar.new()
	one.person = data
	one.position = at
	one.scale = Vector2.ONE * scale
	one.z_index = 5
	_root.add_child(one)
	return one


## The rowboat with the ranger in it, as the player made them. At 1 it's twice the game's size.
func _rowboat() -> Node2D:
	const HULL := 32.0 / 56.0 * 2.0
	var boat := Node2D.new()
	boat.name = "Rowboat"
	boat.z_index = 5
	_root.add_child(boat)
	_sprite("res://assets/boats/rowboat.png", Vector2.ZERO, HULL, boat)
	var ranger := Avatar.new()
	ranger.name = "Ranger"
	ranger.position = Vector2(-8, -2)
	ranger.scale = Vector2.ONE * 2.0
	boat.add_child(ranger)
	ranger.set_view(Avatar.View.FRONT)
	ranger.sit()
	_sprite("res://assets/boats/rowboat_front.png", Vector2.ZERO, HULL, boat)
	return boat


## A turtle hauling herself up the sand at `degrees`, her trail behind her.
func _turtle(at: Vector2, degrees: float) -> void:
	var way := Vector2.RIGHT.rotated(deg_to_rad(degrees))
	var side := Vector2(-way.y, way.x)
	var start := at - way * 16.0
	var trail := _paint(func(on: Node2D) -> void:
		var here := start + way * minf(_time * 3.0, 32.0)
		for i in 15:
			var p := here - way * (20.0 + i * 8.0) + side * (8.0 if i % 2 == 0 else -8.0)
			on.draw_line(p - side * 3.0, p + side * 3.0, Color(0.32, 0.23, 0.13, 0.5 * (1.0 - i / 18.0)), 2.0))
	var turtle := _sprite("res://assets/animals/turtle/green_turtle.svg", start, 2.0)
	turtle.flip_h = way.x < 0.0
	turtle.z_index = 3
	var beat := randf() * TAU
	_moves.append(func(t: float, _d: float) -> void:
		turtle.position = start + way * minf(t * 3.0, 32.0)
		turtle.rotation = 0.07 * sin(t * 3.0 + beat)
		trail.queue_redraw())


func _light(at: Vector2, radius: float, colour: Color, energy: float) -> PointLight2D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	var round_light := GradientTexture2D.new()
	round_light.gradient = fade
	round_light.fill = GradientTexture2D.FILL_RADIAL
	round_light.fill_from = Vector2(0.5, 0.5)
	round_light.fill_to = Vector2(1.0, 0.5)
	round_light.width = 128
	round_light.height = 128
	var light := PointLight2D.new()
	light.texture = round_light
	light.texture_scale = radius / 64.0
	light.color = colour
	light.energy = energy
	light.position = at
	_root.add_child(light)
	return light


## The lighthouse's own lamp, as in the game.
func _lamp(at: Vector2) -> LighthouseLamp:
	var lamp := LighthouseLamp.new()
	lamp.always = true
	lamp.position = at
	lamp.scale = Vector2.ONE * 1.6
	_root.add_child(lamp)
	return lamp


## Little waves coming and going on the water of the backdrop.
func _glints(count: int, colour: Color) -> void:
	var sea := (_root.get_node("Backdrop") as Sprite2D).texture.get_image()
	if sea.is_compressed():
		sea.decompress()
	var room := sea.get_size()
	var spots: Array[Vector2] = []
	for i in 400:
		var at := Vector2i(randi_range(8, room.x - 24), randi_range(4, room.y - 6))
		var wet := true
		for corner: Vector2i in [Vector2i(-6, 0), Vector2i(20, 0), Vector2i(6, 4)]:
			var c := sea.get_pixelv((at + corner).clamp(Vector2i.ZERO, room - Vector2i.ONE))
			wet = wet and c.b > c.r + 0.08
		if wet:
			spots.append(Vector2(at))
		if spots.size() >= count:
			break
	var crests := _paint(func(on: Node2D) -> void:
		for i in spots.size():
			var beat := fmod(_time * 0.45 + i * 0.37, 1.0)
			var shown := sin(beat * PI)
			var from := spots[i] + Vector2(beat * 8.0, 0)
			on.draw_polyline(PackedVector2Array([from, from + Vector2(4, -2), from + Vector2(9, -2), from + Vector2(13, 0)]), Color(colour, colour.a * shown), 1.0))
	_moves.append(func(_t: float, _d: float) -> void: crests.queue_redraw())


## Ripples spreading behind something that swims or rows (put it where the something is).
func _wake() -> Node2D:
	var wake := _paint(func(on: Node2D) -> void:
		for i in 4:
			var far := fmod(_time * 16.0 + i * 14.0, 56.0)
			var fade := 1.0 - far / 56.0
			on.draw_line(Vector2(far, -2 - far * 0.18), Vector2(far + 9, -3 - far * 0.2), Color(1, 1, 1, 0.55 * fade), 1.0)
			on.draw_line(Vector2(far, 5 + far * 0.18), Vector2(far + 9, 6 + far * 0.2), Color(1, 1, 1, 0.55 * fade), 1.0))
	_moves.append(func(_t: float, _d: float) -> void: wake.queue_redraw())
	return wake


## A band of rolling sea from `y` down.
func _waves(y: float, high: float, tight: float, fast: float, water: Color, foam: Color) -> Node2D:
	return _paint(func(on: Node2D) -> void:
		var top := PackedVector2Array()
		for x in range(-6, SIZE.x + 12, 6):
			var at := x + _across
			top.append(Vector2(x, roundf(y + high * sin(at * tight + _time * fast) + high * 0.45 * sin(at * tight * 2.7 - _time * fast * 1.4))))
		var shape := top.duplicate()
		shape.append(Vector2(SIZE.x + 12, SIZE.y * 2.4))  # (a long way down: a film's view goes under)
		shape.append(Vector2(-6, SIZE.y * 2.4))
		on.draw_colored_polygon(shape, water)
		for step in 3:
			var lower := PackedVector2Array()
			for p in top:
				lower.append(p + Vector2(0, 2 + step * 14))
			on.draw_polyline(lower, Color(foam, 0.75 - step * 0.25), 2.0 if step == 0 else 1.0))
