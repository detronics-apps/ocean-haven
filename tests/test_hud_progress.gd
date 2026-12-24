extends SceneTree
## The HUD grows with the game: the minimap comes with the Salvaged Sonar Core, the island
## health bar with a research station on the second island, the water bar once clean water
## can be made; the objective line always says the island's next goal and how to go about it.
## Run: godot --headless --path . --script res://tests/test_hud_progress.gd --quit-after 300000

var _failed := false


func _initialize() -> void:
	await process_frame
	var world: Node = load("res://scenes/world/ocean_world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var fleet := root.get_node("Fleet")
	fleet.restore({})
	var hud: Node = world.get_node("HUD")
	var minimap: Control = hud.get_node("Minimap")
	var gauge: Control = hud.get_node("StatusColumn/HealthGauge")
	var water: Control = hud.get_node("StatusColumn/WaterGauge")
	for i in 3:
		await process_frame
	hud.call("_check_unlocks")
	gauge.set("_wait", 0.0)
	water.set("_wait", 0.0)
	await process_frame
	_expect(not minimap.visible and not gauge.visible and not water.visible, "a new game: no minimap, health bar or water bar yet")
	# Objectives come from the island's people; no Tip button (the hint-givers give the advice).
	var text: String = hud.objective_text()
	_expect(text.begins_with("Talk to Dr. Maya"), "the Starting Island: talk to Maya first (%s)" % text)
	_expect(not hud.has_node("StatusColumn/TipButton"), "no Tip button")
	var otters: Resource = load("res://data/regions/kelp_forest.tres")
	load("res://scripts/world/regions.gd").discover(otters)
	world.get_node("Player").global_position = otters.arrival
	text = hud.objective_text()
	_expect(text.begins_with("Talk to Finn Larsen (Diver)"), "the Kelp Forest: talk to Finn (%s)" % text)
	world.get_node("Player").global_position = Vector2.ZERO

	# The Sonar Core brings the minimap.
	fleet.restore({"found": ["salvaged_sonar_core"], "installed": ["salvaged_sonar_core"]})
	hud.call("_check_unlocks")
	_expect(minimap.visible, "the Salvaged Sonar Core installed: the minimap appears")

	# A research station on the second island brings the health bar.
	var kelp: Resource = load("res://data/regions/kelp_forest.tres")
	world.get_node("BuildMode").add_building(load("res://data/buildings/kelp_research_platform.tres"),
		load("res://scripts/world/terrain.gd").cell_of(kelp.arrival))
	hud.call("_check_unlocks")
	gauge.set("_wait", 0.0)
	await process_frame
	_expect(fleet.has_flag(&"health_gauge") and gauge.visible, "a research station on the 2nd island: the health bar appears")

	# Clean water made: the water bar.
	fleet.mark(&"clean_water_made")
	water.set("_wait", 0.0)
	await process_frame
	_expect(water.visible, "clean water can be made: the water bar appears")

	# The buttons that are always there: a picture and a small word; Look is the ranger's own face.
	for button in ["BuildButton", "JournalButton", "MapButton", "LookButton"]:
		var one: Button = hud.find_child(button, true, false)
		_expect(one.text != "" and (one.get_node("Picture") as TextureRect).texture != null and one.size.y < 60.0, "%s: a picture and a word" % button)
	var face: Node = (hud.find_child("LookButton", true, false) as Node).get_node("Picture").get_child(0)
	var ranger_look := root.get_node("RangerProfile")
	ranger_look.set_choice("skin", ranger_look.look.skin + 2)
	_expect((face.get_node("Skin") as Sprite2D).self_modulate == ranger_look.pick("skin") or (face.get_node("Skin") as Sprite2D).modulate == ranger_look.pick("skin"),
		"change the ranger, and the face on the Look button changes too")

	if not _failed:
		print("PASS")
	quit(1 if _failed else 0)


func _expect(ok: bool, what: String) -> void:
	print("%s: %s" % [what, "ok" if ok else "FAILED"])
	_failed = _failed or not ok
