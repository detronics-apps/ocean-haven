class_name MissionMenu
extends OverlayScreen
## A signature facility's screen (opened from the building): how the island is doing, the
## mission that's out, what the last one found, and the missions it can send for funding (see
## Missions), a tile each.

## "How it works" is folded away until it's tapped.
var _guide_open := false


func _enter_tree() -> void:
	add_to_group("mission_menu")


func _ready() -> void:
	super()
	_title.text = "Missions"


func open() -> void:
	_guide_open = false
	super()


func _fill() -> void:
	var station := _station()
	var region := Regions.nearest(station.global_position) if station else Regions.all()[0]
	if station:
		_head(station.data.texture, station.data.display_name)
	var health := maxf(IslandHealth.of(get_tree(), region), 0.0)
	var top := _row(_section(_content, "Island"))
	top.add_child(_picture(region.map_icon, 2.6))
	var lines := _stack(top)
	var status := _words("%s health: %d %%" % [region.display_name, roundi(health * 100.0)], 1.05, HEAD_INK)
	status.name = "Status"
	lines.add_child(status)
	lines.add_child(_bar(health, 0.7))
	var purse := _picture_chip(null, "%d funding" % Funding.balance)
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(purse)
	if Missions.active:
		_on_its_way()
	for effect: StringName in [&"boat_patrol", &"dolphin_tracking"]:
		if Missions.is_on(effect):
			var row := _row(_content)
			row.add_child(_chip("%s: %s more" % ["Boat patrol" if effect == &"boat_patrol" else "Visiting dolphin",
				Missions.real_time((Missions._until[effect] - GameClock.now()) * GameClock.DAY_LENGTH)]))
	if Missions.last_report != "" and not Missions.active:
		_section(_content, "LastReport", "What we found").add_child(_words(Missions.last_report, 0.95))
	if not station:
		return
	var tiles := _grid(_content, 2, 1)
	for mission: MissionData in Missions.offered_by(station.data.id):
		tiles.add_child(_entry(mission, region))
	_even_out(tiles)
	if station.data.guide != "":
		var guide := _section(_content, "Guide", "How it works")
		if _guide_open:
			for sentence in station.data.guide.replace(". ", ".|").split("|"):
				var row := _row(guide)
				row.add_child(_dot(SAIL))
				row.add_child(_words(sentence, 0.95))
		else:
			guide.add_child(_words("Tap to read.", 0.9, SOFT_INK))
			_tappable(guide.get_parent(), func() -> void:
				_guide_open = true
				refresh.call_deferred())


## The mission that's out, and how far along it is.
func _on_its_way() -> void:
	var row := _row(_section(_content, "Out"))
	row.add_child(_picture(Missions.active.icon, 3.0))
	var lines := _stack(row)
	lines.add_child(_words("%s: on its way" % Missions.active.display_name, 1.05, HEAD_INK))
	lines.add_child(_bar(Missions.progress(), 0.7, Color("4aa3df")))
	lines.add_child(_words("Back in %s" % Missions.time_left(), 0.9, SOFT_INK))


func _entry(mission: MissionData, region: RegionData) -> Control:
	var problem := Missions.problem(mission)
	var entry := PanelContainer.new()
	entry.name = "Mission_" + mission.id
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	entry.add_child(box)
	var row := _row(box)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_picture(mission.icon, 3.4))
	var lines := _stack(row)
	lines.add_child(_words(mission.display_name, 1.1, HEAD_INK))
	lines.add_child(_words(mission.description, 0.9, SOFT_INK))
	if problem != "" and not Missions.active and Funding.balance >= mission.cost:
		lines.add_child(_words(problem, 0.9, SHORT_INK))  # (no tooltips on a phone)
	var bottom := _row(box)
	var chips := HFlowContainer.new()
	chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chips.add_theme_constant_override("h_separation", 5)
	chips.add_theme_constant_override("v_separation", 5)
	chips.add_child(_picture_chip(null, "%d funding" % mission.cost, Funding.balance < mission.cost))
	chips.add_child(_chip(Missions.real_time(mission.minutes * 60.0)))
	chips.add_child(_chip(_times_text(Missions.times_done(mission, region))))
	bottom.add_child(chips)
	var send := _key("Send")
	send.name = "Send"
	send.disabled = problem != ""
	send.custom_minimum_size.x = _font * 4.6
	send.size_flags_vertical = Control.SIZE_SHRINK_END
	send.pressed.connect(_send.bind(mission, region))
	bottom.add_child(send)
	return entry


static func _times_text(times: int) -> String:
	match times:
		0:
			return "Not run yet"
		1:
			return "Run once"
	return "Run %d times" % times


func _send(mission: MissionData, region: RegionData) -> void:
	if Missions.send(mission, region):
		close()


## The signature facility the ranger is at (the nearest one that sends missions).
func _station() -> Building:
	var ranger := ControlledBody.active(get_tree())
	var best: Building = null
	for building: Building in get_tree().get_nodes_in_group("buildings"):
		if building.data.action == &"missions" and (not best or not ranger
				or building.global_position.distance_to(ranger.global_position)
				< best.global_position.distance_to(ranger.global_position)):
			best = building
	return best
