extends OverlayScreen
## The Make menu: what can be built on the island the ranger is on (data/buildings/; a
## building `only_on` another island isn't listed), a tile each: its picture, what it does in one
## short line and what it costs, red for what's still missing. Tap a tile for its own page (all it
## does, what its levels look like and cost, a fact). Choosing one starts placing it.

const TAB_NAMES := {&"all": "All", &"buildings": "Buildings", &"land": "Land", &"sea": "Sea"}  # (BuildingData.category)
const TAB_COLOURS := {&"all": Color("c4694f"), &"buildings": Color("a87d38"), &"land": Color("5f8f4c"), &"sea": Color("3f86a3")}
## Island facilities stand out: funding facilities earn (gold), the signature facility spends (violet).
const FACILITY_COLOURS := {&"funding": Color("d9a326"), &"signature": Color("8d63c9")}

var _tab := &"all"
## The building whose page is open (null = the tiles).
var _page_of: BuildingData = null


func _enter_tree() -> void:
	add_to_group("build_menu")


func _ready() -> void:
	super()
	_head(DataFiles.res("res://assets/ui/menu/make.png"), "Make")
	_add_tabs(TAB_NAMES, TAB_COLOURS, show_tab)


func show_tab(id: StringName) -> void:
	_tab = id
	_page_of = null
	(_content.get_parent() as ScrollContainer).scroll_vertical = 0
	refresh()


func open() -> void:
	_page_of = null
	super()


func _fill() -> void:
	Fleet.mark(&"build_menu_opened")  # (Maya then sends a ranger who hasn't built yet to Tom)
	(_tab_buttons[_tab] as Button).set_pressed_no_signal(true)
	if _page_of:
		_building_page(_page_of)
		return
	# What you have, once, at the top (wood and saplings include what's stored).
	var have := HFlowContainer.new()
	have.name = "Have"
	have.add_theme_constant_override("h_separation", 8)
	have.add_theme_constant_override("v_separation", 8)
	have.add_child(_picture_chip(null, "%d funding" % Funding.balance))
	have.add_child(_picture_chip(_picture_in("items/plastic_bottle"), "%d litter" % Inventory.total()))
	have.add_child(_picture_chip(_picture_in("items/wood"), "%d wood" % Inventory.available(&"wood")))
	have.add_child(_picture_chip(_picture_in("items/sapling"), "%d saplings" % Inventory.available(&"sapling")))
	_content.add_child(have)
	var tiles := _grid(_content, 3, 2)
	var all := DataFiles.load_all("res://data/buildings")
	all.sort_custom(func(a: BuildingData, b: BuildingData) -> bool: return a.order < b.order)
	var island := _island()
	for data: BuildingData in all:
		if data.only_on != &"" and data.only_on != island.id:
			continue  # belongs to another island
		if not data.in_make_menu:
			continue  # (grows by itself)
		if data.needs_flag != &"" and not Fleet.has_flag(data.needs_flag):
			continue  # not worked out yet
		if _tab == &"all" or data.category == _tab:
			tiles.add_child(_entry(data))
	_even_out(tiles)


## Why it can't be built here now ("" = nothing's in the way but what it costs).
func _in_the_way(data: BuildingData) -> String:
	if data.locked:
		return "Coming later: " + data.unlock_hint
	if data.tool:
		return ""
	if data.unique and _on_island(data.id):
		return "Already built here."
	if get_tree().get_first_node_in_group("build_mode").at_limit(data):
		return "This island has as many as you can build (%d)." % data.max_count
	if data.one_per_island and _on_island(data.id):
		return "This island already has one."
	if data.needs_objective and Fleet.ship_problem(_island()) != "":
		return "Not yet: first help this island."
	if data.requires and not _exists(data.requires):
		return "Build a %s first." % data.requires
	return ""


func _entry(data: BuildingData) -> Control:
	var tile := PanelContainer.new()
	tile.name = "Entry_" + data.id
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if FACILITY_COLOURS.has(data.facility):
		var frame := (_page.theme.get_stylebox("panel", "PanelContainer") as StyleBoxFlat).duplicate() as StyleBoxFlat
		frame.border_color = FACILITY_COLOURS[data.facility]
		frame.set_border_width_all(3)
		tile.add_theme_stylebox_override("panel", frame)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	tile.add_child(box)
	var top := _row(box)
	top.add_theme_constant_override("separation", 10)
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var picture := light_tile(_picture(data.menu_texture if data.menu_texture else data.texture, 4.2, data.locked))
	picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(picture)
	var words := _stack(top)
	words.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	words.add_child(_words(data.display_name, 1.05, HEAD_INK))
	words.add_child(_words(data.summary if data.summary != "" else data.description, 0.85, SOFT_INK))
	var problem := _in_the_way(data)
	if problem != "":
		box.add_child(_words(problem, 0.85, SOFT_INK))
		tile.self_modulate = Color(1, 1, 1, 0.6)
	else:
		var bottom := _row(box)
		var cost := _what_it_costs(data)
		cost.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bottom.add_child(cost)
		_add_build(bottom, data)
	_tappable(tile, show_building.bind(data).call_deferred)
	return tile


func _what_it_costs(data: BuildingData) -> HFlowContainer:
	var cost := _cost(data.funding_cost(), data.cost_litter, data.cost_items)
	if data.tool:
		cost.get_child(0).queue_free()
		cost.add_child(_chip("A tool"))
	if data.upkeep > 0:
		cost.add_child(_chip("%d funding a day" % data.upkeep))
	return cost


## The Build button, when the ranger can pay.
func _add_build(into: Container, data: BuildingData) -> void:
	if not data.tool and not get_tree().get_first_node_in_group("build_mode").can_afford(data):
		return
	var build := _key("Pick up" if data.tool else data.build_verb)
	build.name = "Build"
	build.custom_minimum_size.x = _font * 4.6
	build.size_flags_vertical = Control.SIZE_SHRINK_END
	build.pressed.connect(_choose.bind(data))
	into.add_child(build)


## Opens a building's own page.
func show_building(data: BuildingData) -> void:
	_page_of = data
	(_content.get_parent() as ScrollContainer).scroll_vertical = 0
	refresh()


func _building_page(data: BuildingData) -> void:
	var names := _page_top("Back", data.menu_texture if data.menu_texture else data.texture, data.display_name, data.summary, func() -> void: _page_of = null)
	var problem := _in_the_way(data)
	if problem != "":
		names.add_child(_words(problem, 0.95, SOFT_INK))
	else:
		var bottom := _row(names)
		var cost := _what_it_costs(data)
		cost.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bottom.add_child(cost)
		_add_build(bottom, data)
	var sides := _columns()
	_section(sides[0], "About", "What it does").add_child(_words(data.description))
	if data.max_tier > 1:
		var levels := _section(sides[1], "Levels", "Its levels")
		for tier in range(2, data.max_tier + 1):
			var row := _row(levels)
			if not data.tier_textures.is_empty():
				row.add_child(light_tile(_picture(data.tier_textures[mini(tier, data.tier_textures.size()) - 1], 3.4)))
			var lines := _stack(row)
			lines.add_child(_words("Level %d" % tier, 1.05, HEAD_INK))
			lines.add_child(_cost(data.upgrade_funding_at(tier - 1), data.upgrade_litter, data.upgrade_items))
	if data.fact != "":
		_section(sides[1], "Facts", "In real life").add_child(_words(data.fact, 0.95))


func _choose(data: BuildingData) -> void:
	close()
	if data.tool == &"shovel":
		get_tree().call_group("sand_shovel", "start")
	else:
		get_tree().call_group("build_mode", "start", data)


## The island the ranger is on.
func _island() -> RegionData:
	var ranger := ControlledBody.active(get_tree())
	return Regions.nearest(ranger.global_position if ranger else Vector2.ZERO)


func _on_island(id: StringName) -> bool:
	for building: Building in get_tree().get_nodes_in_group("buildings"):
		if building.data.id == id and Regions.nearest(building.global_position) == _island():
			return true
	return false


func _exists(id: StringName) -> bool:
	for building: Building in get_tree().get_nodes_in_group("buildings"):
		if building.data.id == id:
			return true
	return false
