extends SceneTree
## Ocean Day (People.ocean_day): when the season clock's arrow is back at the top (day 61), the first
## morning the ranger is on the Starting Island. Nobody says what's coming, but people let things
## slip from spring on ("to_party" asides), and one new thing goes up a day in the last week
## (OceanDayParty). On the day everyone the ranger has met comes, a story scene plays, everyone has a
## one-year line (said once), every rescue is out, and the ranger gets a badge and a lantern for their
## rowboat. A save already past its first year has it the next time the arrow comes round.
## Run: godot --headless --path . --script res://tests/test_ocean_day.gd --quit-after 300000

var _failed := false


func _initialize() -> void:
	await process_frame
	var people := root.get_node("People")
	var fleet := root.get_node("Fleet")
	var clock := root.get_node("GameClock")
	var profile := root.get_node("RangerProfile")
	var rescues := root.get_node("Rescues")
	fleet.restore({})
	people.restore({})
	clock.day = 1
	clock.time_of_day = 0.4
	var world: Node = load("res://scenes/world/ocean_world.tscn").instantiate()
	root.add_child(world)
	for i in 3:
		await process_frame
	var player: Node2D = world.get_node("Player")
	player.global_position = Vector2(0, 40)  # (the Starting Island)
	for person: Resource in people.all():
		people._met[person.id] = true
	rescues.restore({"done": {"home_turtle": {"name": "Milo", "day": 50, "met": true, "where": "", "seen": []},
		"kelp_otter": {"name": "Pip", "day": 70, "met": true, "where": "", "seen": []}}})

	_expect(people.party_day() == 61, "a new game: when the arrow is back at the top, day 61 (%d)" % people.party_day())
	var tom: Resource = load("res://data/people/tom.tres")
	var party: Node = world.get_node("OceanDayParty")
	var slips := {}
	for day in [1, 10, 25, 50, 57, 60]:
		clock.day = day
		party.put_up()
		var next := func() -> Resource:
			var said: Resource = people._aside(tom)
			return said if said else people._aside(tom, true)
		var hint: Resource = next.call()
		while hint and not String(hint.id).begins_with("party"):
			people._told(tom, hint)
			hint = next.call()
		if hint:
			people._told(tom, hint)
		slips[day] = [String(hint.id) if hint else "", party.step]
	_expect(slips[1] == ["", 0], "at the start nobody says a word, and nothing's up")
	_expect(slips[10][0] == "" or slips[10][0] == "party_oil", "spring: at most Tom's lamp oil (%s)" % slips[10][0])
	_expect(slips[25][0] == "party_star" and slips[25][1] == 0, "summer: ask Tom what happens after a year and he changes the subject (%s)" % [slips[25]])
	_expect(slips[50][0] == "party_shed" and slips[50][1] == 0, "winter: nothing behind the lighthouse (%s)" % [slips[50]])
	_expect(slips[57] == ["party_rope", 4] and slips[60][1] == 7, "the last week: something new up every day (%s, %s)" % [slips[57], slips[60]])
	var all_text := ""
	for person: Resource in people.all():
		for topic: Resource in person.topics:
			if String(topic.id).begins_with("party") or String(topic.id).begins_with("far_"):
				all_text += " ".join(topic.lines) + " "
	for giveaway in ["Ocean Day", "Kelp Forest", "Mangrove", "Reef", "Deep Sea", "Polar", "six islands", "badge"]:
		_expect(not all_text.contains(giveaway), "nobody gives it away: '%s'" % giveaway)
	_expect(not people.ocean_day(), "not before the arrow is back at the top")
	clock.day = 63
	player.global_position = load("res://data/regions/kelp_forest.tres").center
	await process_frame
	_expect(not people.ocean_day(), "on another island: Ocean Day waits for the ranger")
	player.global_position = Vector2(0, 40)
	await process_frame
	var home: Array = [world.get_node("Person_maya"), world.get_node("Person_tom")]
	for host: Node in home:  # (first thing in the morning: everyone's still in)
		host._go_in(true)
	_expect(people.ocean_day() and fleet.has_flag(&"ocean_day"), "back on the Starting Island: Ocean Day")
	for host: Node in home:
		_expect(not host.indoors and host._way.is_empty() and host.global_position.distance_to(people.party_place(host.data)) < 1.0,
			"%s is at the table before anyone looks, not on the way there (%s)" % [host.data.short_name, host.global_position])
	_expect(party.step == 8, "everything is up")
	var story: Node = world.get_node("StoryScreen")
	_expect(story.is_open() and story.scene.id == &"ocean_day", "its story scene plays")
	story.skip()
	await process_frame
	var guests: Array = get_nodes_in_group("visitors")
	_expect(guests.size() == 11, "everyone the ranger has met from the other islands, and Maya's mum: %d" % guests.size())
	_on_land("at the party")
	var mum: Array = guests.filter(func(g: Node) -> bool: return g.data.id == &"mum")
	guests = guests.filter(func(g: Node) -> bool: return g.data.id != &"mum")
	_expect(mum.size() == 1 and not people.all().any(func(p: Resource) -> bool: return p.id == &"mum"), "Maya's mum comes for the day; she lives on none of the islands")
	var hers: Array = people.talk(mum[0].data).map(func(l: Dictionary) -> String: return l.text)
	_expect(hers.size() == 3 and hers[1].begins_with("Forty-one") and not "{" in " ".join(hers), "she counted these turtles first (%s)" % [hers])
	for one: Node in guests + mum:  # (nobody on top of anybody)
		_expect((guests + mum).all(func(o: Node) -> bool: return o == one or o.global_position.distance_to(one.global_position) > 12.0), "%s has a place of their own" % one.data.id)
	_expect(guests.all(func(g: Node) -> bool: return g.data.topics[0].lines[0] == people.all().filter(func(p: Resource) -> bool:
		return p.id == g.data.id)[0].year_line.replace("{island}", "Starting Island")), "the guests say their one-year lines")
	_expect(rescues.done[&"home_turtle"].where == "home_island" and rescues.done[&"kelp_otter"].where == "kelp_forest",
		"every rescue is out at once (at home, or here)")
	_expect(fleet.has_flag(&"boat_lantern"), "a lantern for the rowboat")
	_expect(profile.look["badge"] == 1 and profile.pick("badge") != null, "the ranger wears the Ocean Day badge")
	var maya: Resource = load("res://data/people/maya.tres")
	var said := " ".join(people.talk(maya).map(func(l: Dictionary) -> String: return l.text))
	_expect(said.contains("One year"), "Maya's one-year line (%s)" % said)
	said = " ".join(people.talk(maya).map(func(l: Dictionary) -> String: return l.text))
	_expect(not said.contains("One year"), "said once")
	_expect(not people.ocean_day(), "only once a game")
	var saved: Dictionary = people.to_dict()
	people.restore({})
	people.restore(saved)
	_expect(people.is_ocean_day(), "saved: still Ocean Day after loading")
	clock.day += 1
	_expect(not people.is_ocean_day(), "the next day it's over")
	for host: Resource in people.all():  # (an ordinary day's visitor, beside anybody)
		for old in get_nodes_in_group("visitors"):
			old.free()
		people.visit_by(maya if host.id != &"maya" else load("res://data/people/tom.tres"), host)
		_on_land("visiting %s" % host.short_name)
	party.put_up()
	_expect(party.step == 0 and people.days_to_party() > 1000, "and it's all been taken down")

	# --- The lantern hangs on the rowboat they sail, lit after dark ---
	var boat: Node2D = world.get_node("Boat")
	player.global_position = boat.global_position + Vector2(0, -20)
	boat._board()
	clock.time_of_day = 0.9
	await process_frame
	await process_frame
	_expect(boat.get_node("Look/Lantern").visible and boat._lantern_light.enabled, "at night the rowboat's lantern is lit")
	clock.time_of_day = 0.5
	await process_frame
	await process_frame
	_expect(not boat._lantern_light.enabled, "by day it's out")

	# --- A save already past its first year (even one that had the old, smaller party) ---
	fleet.restore({})
	fleet.mark(&"ocean_day")
	clock.day = 103
	people.restore({"met": ["maya", "tom"]})
	_expect(people.party_day() == 121 and people.days_to_party() == 18, "day 103 in an older save: the next time round, day 121 (%d)" % people.party_day())

	if _failed:
		quit(1)
		return
	print("PASS")
	quit()


## Nobody ever stands in the sea (the owner).
func _on_land(when: String) -> void:
	var terrain: GDScript = load("res://scripts/world/terrain.gd")
	var everyone := get_nodes_in_group("people")
	for guest in get_nodes_in_group("visitors"):
		if not guest in everyone:
			everyone.append(guest)
	var wet := everyone.filter(func(p: Node) -> bool: return p.visible and not terrain.at(self, p.global_position) in ["sand", "grass", "mud", "rock", "ice"])
	_expect(everyone.size() >= 12 and wet.is_empty(), "%s: all %d on dry land %s" % [when, everyone.size(), wet.map(func(p: Node) -> String: return "%s %s" % [p.data.id, p.global_position])])


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		push_error("FAIL: " + what)
	print(("ok   " if ok else "FAIL ") + what)
