class_name ExploreMenu
extends OverlayScreen
## The Exploration Ship's screen (only opened from the ship itself, never from the Map):
## the fleet's equipment (install island discoveries to upgrade every ship), and explore
## warmer or colder. Each finds the next island that way not found yet, past found islands with
## a ship of their own (Regions.frontier), once the fleet has the upgrade it needs
## (RegionData.requires); it's then discovered for good (the Map can sail there from then on).
## To explore on beyond it, establish an Exploration Ship on it.


func _enter_tree() -> void:
	add_to_group("explore_menu")


func _ready() -> void:
	super()
	_title.text = "Exploration Ship"


func _fill() -> void:
	# With all six discoveries fitted, every Exploration Ship is an Ocean Research Vessel.
	_title.text = "Ocean Research Vessel" if ObservatoryScreen.is_open_to_ranger() else "Exploration Ship"
	_equipment()
	_content.add_child(_words("Where shall we explore?", 1.25, HEAD_INK))
	var ways := _grid(_content, 2, 1)
	for direction in [Regions.COLDER, Regions.WARMER]:  # (colder on the left, as on the Map)
		ways.add_child(_way(direction))


## The waters one way: what they look like, and whether the ship can go there yet.
func _way(direction: StringName) -> Control:
	var next := next_island(direction)
	var found := next != null and Regions.is_discovered(next)
	var needs := Fleet.missing_for(next) if next and not found else null
	var help_first := next != null and not found and needs == null and not Regions.can_find_more()
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	tile.add_child(box)
	var button := _key("Explore %s" % direction, SAIL if direction == Regions.COLDER else Color("c9772e"))
	button.name = "Explore" + direction.capitalize()
	button.disabled = next == null or found or needs != null or help_first or next.in_development
	button.pressed.connect(explore.bind(direction))
	box.add_child(_waters(direction, button.disabled))
	var hint := ""
	if not next:
		hint = "No more islands this way."
	elif found:
		hint = "The %s lies that way. To go further, it needs a ship of its own." % next.display_name
	elif help_first:
		hint = "First help the islands you've already found."
	elif next.in_development:
		hint = "The next island this way is still under development."
	elif needs:
		hint = "The ship needs %s first. Help the islands you've found to get it." % needs.upgrade_name
	else:
		hint = "Something's out there."
	var said := _words(hint, 0.95, SOFT_INK)
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(said)
	box.add_child(button)
	return tile


## The ship on its way into colder or warmer waters.
func _waters(direction: StringName, asleep: bool) -> Control:
	var cold := direction == Regions.COLDER
	var ship: Texture2D = (DataFiles.res("res://data/buildings/expedition_boat.tres") as BuildingData).texture
	var view := Control.new()
	view.custom_minimum_size.y = _font * (6.5 if _tall else 4.6)
	view.clip_contents = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if asleep:
		view.modulate = Color(0.8, 0.8, 0.8, 0.6)
	view.draw.connect(func() -> void:
		var sea_top := view.size.y * 0.55
		var sky := [Color("8fb2c9"), Color("cfdfe6")] if cold else [Color("e5a96a"), Color("f4dcaa")]
		for i in 6:  # (bands, not a smooth fade: pixel art)
			view.draw_rect(Rect2(0, sea_top * i / 6.0, view.size.x, sea_top / 6.0 + 1.0), (sky[0] as Color).lerp(sky[1], i / 5.0))
		if cold:
			for i in 26:
				view.draw_rect(Rect2(Vector2(fmod(i * 73.0, view.size.x), fmod(i * 41.0, sea_top)), Vector2(3, 3)), Color(1, 1, 1, 0.85))
		else:
			view.draw_circle(Vector2(view.size.x * 0.8, sea_top), sea_top * 0.42, Color("f6e3a0"))
		view.draw_rect(Rect2(0, sea_top, view.size.x, view.size.y - sea_top), Color("2f6584") if cold else Color("2b8a93"))
		if cold:
			for floe: Array in [[0.12, 0.7, 70.0], [0.84, 0.62, 48.0], [0.72, 0.86, 90.0]]:
				var at := Vector2(view.size.x * floe[0], view.size.y * floe[1])
				view.draw_rect(Rect2(at, Vector2(floe[2], 9)), Color("e6eff2"))
				view.draw_rect(Rect2(at + Vector2(0, 9), Vector2(floe[2], 4)), Color("a9c4d1"))
		for i in 14:
			view.draw_rect(Rect2(Vector2(fmod(i * 97.0, view.size.x), sea_top + 10.0 + fmod(i * 29.0, view.size.y - sea_top - 14.0)), Vector2(16, 2)), Color(1, 1, 1, 0.3))
		var high := view.size.y * 0.72
		var wide := high * ship.get_width() / ship.get_height()
		view.draw_texture_rect(ship, Rect2(view.size.x * 0.42 - wide / 2.0, view.size.y * 0.84 - high, wide, high), false))
	return view


## The ship: its level, what's been fitted (a picture each), and the next discovery (with an Upgrade button once
## it's been found).
func _equipment() -> void:
	var level := Fleet.level()
	var ship: BuildingData = DataFiles.res("res://data/buildings/expedition_boat.tres")
	var row := _row(_section(_content, "Equipment"))
	row.add_child(light_tile(_picture(ship.fleet_textures[mini(level, ship.fleet_textures.size()) - 1] if level > 0 else ship.texture, 6.0 if _tall else 4.6)))
	var lines := _stack(row)
	lines.add_child(_words("Level %d" % level, 1.4, HEAD_INK))
	var fitted := HFlowContainer.new()
	fitted.name = "Fitted"
	fitted.add_theme_constant_override("h_separation", 8)
	fitted.add_theme_constant_override("v_separation", 8)
	for discovery in Fleet.installed():
		fitted.add_child(_picture_chip(discovery.icon, discovery.upgrade_name))
	if level > 0:
		lines.add_child(fitted)
	else:
		fitted.free()
	var next: DiscoveryData = Fleet.ready_to_install().front() if Fleet.ready_to_install() else null
	if next:
		var found := _row(lines)
		found.add_child(_picture(next.icon, 3.0))
		var about := _stack(found)
		about.add_child(_words("%s found!" % next.display_name, 1.05, HEAD_INK))
		about.add_child(_words("Fit it, and every ship can %s." % next.capability, 0.9, SOFT_INK))
		var upgrade := _key("Upgrade")
		upgrade.name = "Upgrade"
		upgrade.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		upgrade.pressed.connect(install.bind(next))
		found.add_child(upgrade)
	elif not ObservatoryScreen.is_open_to_ranger():
		lines.add_child(_words("Finish what an island asks of you: there's something to fit at the end of it.", 0.9, SOFT_INK))


## Installs `discovery`: every ship is upgraded.
func install(discovery: DiscoveryData) -> void:
	Fleet.install(discovery.id)
	refresh.call_deferred()  # not while its own Upgrade button is still being pressed
	get_tree().call_group("hud", "show_toast", "Fleet upgraded to Level %d: %s!\nEvery ship can now %s." % [
		Fleet.level(), discovery.upgrade_name, discovery.capability])
	if ObservatoryScreen.is_open_to_ranger():
		get_tree().call_group("hud", "show_toast", "All six discoveries! Every Exploration Ship is an Ocean Research Vessel now, and the Map opens the Global Ocean Observatory: the whole ocean at once.")
		if not Fleet.has_flag(&"observatory_toured"):  # (the first time it opens by itself, with a tour)
			close.call_deferred()
			get_tree().call_group.call_deferred("observatory", "open_with_tour")


## The island this ship (on the ranger's island) finds in `direction` (Regions.frontier).
func next_island(direction: StringName) -> RegionData:
	var ranger := ControlledBody.active(get_tree())
	return Regions.frontier(get_tree(), Regions.nearest(ranger.global_position if ranger else Vector2.ZERO), direction)


## Discovers the island next to this one in `direction` and sails there.
func explore(direction: StringName) -> void:
	var region := next_island(direction)
	if not region or Regions.is_discovered(region) or Fleet.missing_for(region) or region.in_development \
			or not Regions.can_find_more():
		return
	close()
	Regions.discover(region)
	Journal.note_arrival(region)
	get_tree().call_group("hud", "voyage", region, true)
