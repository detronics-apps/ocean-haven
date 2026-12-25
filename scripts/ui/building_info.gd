class_name BuildingInfo
extends OverlayScreen
## "What is this?" on any building: its picture, what it's for (BuildingData.description), how
## it's doing (Building.stats) and a real-life fact. Opened from the building's actions.

var _building: Building


func _enter_tree() -> void:
	add_to_group("building_info")


func open_for(building: Building) -> void:
	_building = building
	open()


func _fill() -> void:
	if not is_instance_valid(_building):
		_title.text = "Building"
		return
	var data := _building.data
	_title.text = data.display_name
	var top := _row(_content)
	var picture: Texture2D = data.tier_textures[clampi(_building.tier, 1, data.tier_textures.size()) - 1] if not data.tier_textures.is_empty() else data.texture
	top.add_child(light_tile(_picture(picture, 8.0)))
	var about := _section(_stack(top), "About")
	about.add_child(_words(data.description))
	var stats := _building.stats()
	if stats != "":
		var chips := HFlowContainer.new()
		chips.add_theme_constant_override("h_separation", 6)
		chips.add_theme_constant_override("v_separation", 6)
		for line in stats.split("\n"):
			chips.add_child(_chip(line))
		about.add_child(chips)
	if data.fact != "":
		_section(_content, "Facts", "In real life").add_child(_words(data.fact, 0.95))
