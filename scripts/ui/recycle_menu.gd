class_name RecycleMenu
extends OverlayScreen
## A recycling centre's screen (opened from the building): how much of the litter the ranger
## carries to recycle into funding (25 / 50 / 75 / 100 %), so they can keep some for building
## (tents, Ranger Houses and recycling centres cost litter). Under that, every kind of litter:
## how much the ranger has picked up and carries, and whether it has been stopped at its source
## (no more of it drifts in on any island: Fleet.stopped_by), or still washes in.

const SHARES := [25, 50, 75, 100]
## Every kind of litter, and the microfibres (in the water, never picked up).
const KINDS: Array[StringName] = [&"plastic_bottle", &"plastic_bag", &"six_pack_rings", &"foam_box", &"fishing_line", &"ghost_net"]

var _centre: Building


func _enter_tree() -> void:
	add_to_group("recycle_menu")


func _ready() -> void:
	super()
	_title.text = "Recycling"


## Opens for `centre`.
func open_for(centre: Building) -> void:
	_centre = centre
	open()


## How many pieces `percent` of the carried litter is (at least 1 while there is any).
static func pieces_for(percent: int) -> int:
	var carried := Inventory.total()
	return mini(carried, maxi(ceili(carried * percent / 100.0), 1)) if carried > 0 else 0


func _fill() -> void:
	if not is_instance_valid(_centre):
		return
	_head(_centre.data.tier_textures[clampi(_centre.tier, 1, _centre.data.tier_textures.size()) - 1], _centre.data.display_name)
	var worth := _centre.recycle_value()
	var carried := Inventory.total()
	var bag := _section(_content, "Bag", "In your bag: %d" % carried)
	var pieces := HFlowContainer.new()
	pieces.add_theme_constant_override("h_separation", 8)
	pieces.add_theme_constant_override("v_separation", 8)
	bag.add_child(pieces)
	for id: StringName in KINDS:
		if Inventory.count(id) > 0:
			pieces.add_child(_picture_chip(_picture_in("items/%s" % id), "x %d" % Inventory.count(id)))
	var note := _words("Each piece makes %d funding. Keep 6 to build with: a Ranger House needs them." % worth if carried > 0 else "Nothing to recycle yet. Pick up some litter first.", 0.95, SOFT_INK)
	note.name = "Status"
	bag.add_child(note)
	var shares := _grid(bag, 4, 2)
	for percent: int in SHARES:
		var n := pieces_for(percent)
		var button := _key("%d %%\n%d  →  +%d" % [percent, n, n * worth])
		button.name = "Recycle%d" % percent
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = _font * 4.4
		button.disabled = n <= 0
		button.pressed.connect(_recycle.bind(percent))
		shares.add_child(button)
	_add_stats()


## Every kind of litter: its picture, how many were ever picked up, and whether it's stopped where it starts
## (by what) or still washing in.
func _add_stats() -> void:
	var stopped := KINDS.filter(func(id: StringName) -> bool: return Fleet.stopped(id)).size() + (1 if Fleet.stopped(&"microfibres") else 0)
	var heading := _row(_content)
	heading.name = "StatsHeading"
	heading.add_child(_words("%d picked up so far" % Inventory.litter_collected, 1.25, HEAD_INK))
	var summary := _words("Stopped where it starts: %d of %d" % [stopped, KINDS.size() + 1], 0.95, DONE_INK if stopped > 0 else SOFT_INK)
	summary.name = "StatsSummary"
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	heading.add_child(summary)
	var table := _grid(_content, 3, 1)
	table.name = "Stats"
	for id: StringName in KINDS:
		var item: ItemData = DataFiles.res("res://data/items/%s.tres" % id)
		table.add_child(_kind(id, item.icon, item.display_name, "%d picked up" % int(Inventory.picked.get(id, 0))))
	# The microfibres: not litter you can pick up, but stopped at their source too.
	table.add_child(_kind(&"microfibres", null, "Microfibres", "too small to pick up"))
	_even_out(table)


func _kind(id: StringName, picture: Texture2D, title: String, count: String) -> Control:
	var by := Fleet.stopped_by(id)
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	tile.add_child(row)
	row.add_child(light_tile(_picture(picture, 2.6) if picture else _fibres()))
	var lines := _stack(row)
	lines.add_theme_constant_override("separation", 1)
	lines.add_child(_words(title, 1.0, HEAD_INK))
	var many := _words(count, 0.85, SOFT_INK)
	many.name = "Count_%s" % id
	lines.add_child(many)
	var status := _words("Stopped by %s" % by if by != "" else "Still washing in", 0.85, DONE_INK if by != "" else SHORT_INK)
	status.name = "Status_%s" % id
	lines.add_child(status)
	row.add_child(_tick(by != ""))
	return tile


## Microfibres have no picture of their own: a few coloured threads.
func _fibres() -> Control:
	var threads := Control.new()
	threads.custom_minimum_size = Vector2.ONE * _font * 2.6
	threads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	threads.draw.connect(func() -> void:
		var side := threads.size.x
		for i in 5:
			var from := Vector2(0.15 + i * 0.16, 0.2 + (i * 7 % 5) * 0.12) * side
			threads.draw_arc(from + Vector2(0, side * 0.12), side * 0.16, i * 1.3, i * 1.3 + 2.4, 10, [Color("d9574a"), Color("3f86a3"), Color("e0b13e")][i % 3], 2.0))
	return threads


func _recycle(percent: int) -> void:
	_centre.recycle(pieces_for(percent))
	close()
