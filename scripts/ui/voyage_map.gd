class_name VoyageMap
extends OverlayScreen
## The Map: the islands you've discovered. You can sail to any of them (the voyage fades out
## and in, and brings the ranger and their rowboat ashore there). Undiscovered islands aren't on
## it at all, not even how many there are (the owner: each one is a surprise when the
## Exploration Ship finds it: see ExploreMenu). Each island shows whether it has an Exploration
## Ship (a little ship in its corner). They're listed coldest first (the Polar Ocean at the top, the Tropical Reef
## at the bottom).
## Everything else (levels, upgrades) belongs in the ship's own screen.


func _enter_tree() -> void:
	add_to_group("voyage_map")


func _ready() -> void:
	super()
	_head(DataFiles.res("res://assets/ui/menu/map.png"), "Map")


func _fill() -> void:
	if ObservatoryScreen.is_open_to_ranger():  # the whole ocean, once the fleet has all six
		var observatory := _key("Global Ocean Observatory", SAIL)
		observatory.name = "Observatory"
		observatory.icon = DataFiles.res("res://assets/ui/globe/globe.png")
		observatory.add_theme_constant_override("icon_max_width", _font * 2)
		observatory.pressed.connect(func() -> void:
			close()
			get_tree().call_group("observatory", "open"))
		_content.add_child(observatory)
	var here := Regions.nearest(_ranger_position())
	var found := Regions.coldest_first().filter(func(region: RegionData) -> bool: return Regions.is_discovered(region))  # (not on the Map until found)
	var islands := _grid(_content, 3, 2)
	islands.name = "Islands"
	for region: RegionData in found:
		islands.add_child(_island(region, region == here))
	_even_out(islands)


## An island on its bit of sea, the same water as on its little map.
func _island(region: RegionData, here: bool) -> Control:
	var tile := PanelContainer.new()
	tile.name = "Entry_" + region.id
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	tile.add_child(box)
	var sea := PanelContainer.new()
	var water := StyleBoxFlat.new()
	water.bg_color = Color("2b4a5e")
	water.set_corner_radius_all(8)
	water.set_content_margin_all(6)
	sea.add_theme_stylebox_override("panel", water)
	box.add_child(sea)
	var icon := _picture(region.map_icon, 6.4)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sea.add_child(icon)
	if here:  # the ranger, on their island
		var face := TalkBox.face(null, _font * 2.6)
		face.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		sea.add_child(face)
	if Regions.exploration_ready(get_tree(), region):  # a ship of its own
		var ship := _picture((DataFiles.res("res://data/buildings/expedition_boat.tres") as BuildingData).texture, 2.6)
		ship.name = "Ship"
		ship.size_flags_horizontal = Control.SIZE_SHRINK_END
		ship.size_flags_vertical = Control.SIZE_SHRINK_END
		sea.add_child(ship)
	var name := _words(region.display_name, 1.15, HEAD_INK)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name)
	if not region.health.is_empty():
		box.add_child(_bar(IslandHealth.of(get_tree(), region), 0.55))
	if here or region.in_development:
		var note := _words("You are here" if here else "Still under development", 1.0, SOFT_INK)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.custom_minimum_size.y = 48 if not _tall else 60
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(note)
	else:
		var sail := _key("Set sail", SAIL)
		sail.name = "Sail"
		sail.pressed.connect(sail_to.bind(region))
		box.add_child(sail)
	return tile


## Sails to `region`: a fade, then the ranger steps ashore there (its own rowboat is moored nearby).
func sail_to(region: RegionData) -> void:
	close()
	get_tree().call_group("hud", "voyage", region)


## Moves the ranger to `region` straight away (the HUD calls this mid-fade).
static func arrive(tree: SceneTree, region: RegionData) -> void:
	var player: Player = tree.get_first_node_in_group("player")
	# Nothing sails along: every island has its own rowboat(s), which stay where they were left.
	for any: Boat in tree.get_nodes_in_group("boat"):
		if any.controlled:
			any.restore_ashore()
			any.stop()
	player.global_position = region.arrival
	player.stop()
	# The first visit: the island has had nobody looking after it, so litter is everywhere.
	var first_visit := StringName("arrived_%s" % region.id)
	if region.direction != &"" and region.arrival_litter > 0 and not Fleet.has_flag(first_visit):
		Fleet.mark(first_visit)
		for spawner: LitterSpawner in tree.get_nodes_in_group("litter_spawner"):
			if Regions.nearest(spawner.area.get_center()) == region:
				spawner.fill(region.arrival_litter)
				for person: PersonData in People.on(region.id):
					for i in region.camp_litter:
						spawner.wash_up_near(person.spot)
					break  # (by the first person's camp)
		# Say what this island is about and what to do here (the objective line keeps the pointer).
		tree.call_group("hud", "show_toast", "First visit: %s" % region.display_name)


func _ranger_position() -> Vector2:
	var ranger := ControlledBody.active(get_tree())
	return ranger.global_position if ranger else Vector2.ZERO
