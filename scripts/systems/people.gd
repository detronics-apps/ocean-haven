extends Node
## Autoload "People": the people of the islands (data/people/, PersonData) and what the ranger
## has talked about with them.
##
## Objectives only come from people: an objective-giver asks a question, and a moment after the
## talk it becomes the ranger's objective (the HUD goal line); once it's done the ranger goes
## back to them and they ask the next. Hint-givers give advice and stories, never objectives.
## What they say is worked out from the game as it is now, never from earlier talks, so a save
## from far into the game meets everyone where it is: questions the ranger has got past are
## skipped. Only who's been met and which questions were asked, thanked and told are saved.

## A question became an objective (DELAY seconds after the talk).
signal objective_given(person: PersonData, goal: ObjectiveGoal)
## The ranger talked to someone (something to save).
signal talked(person: PersonData)

## Seconds after the talk before the question turns into an objective.
const DELAY := 2.0
## Below this much funding, or wood (carried and stored), the people of an island point out
## how to get more (at most once a day each).
const LOW_FUNDING := 60
const LOW_WOOD := 3
## The wood tip is for getting started: once the fleet has its first upgrade (the Starting
## Island's story done) the ranger knows where wood comes from.
const WOOD_TIPS_UNTIL := 1
## News (something worth seeing that happened on an island) is told for this many days.
const NEWS_DAYS := 3.0
## Nests hatch nearly every night in spring: people bring it up once in this many days.
const HATCH_NEWS_DAYS := 6
## How many times in a game each observation is said at most.
const OBSERVATION_TIMES := 3
## After the ending: the chance each morning that someone from another island visits.
const VISIT_CHANCE := 0.35
## A visiting person's role (People.visit).
const VISITOR := &"visitor"

## Person id -> met.
var _met := {}
## "person/topic" -> asked (the objective is the ranger's).
var _given := {}
## "person/topic" -> thanked for (done, and the ranger came back).
var _thanked := {}
## "person/topic" -> told (stories told once).
var _heard := {}
## "person/topic" -> Time.get_ticks_msec() when the question shows as an objective (not saved:
## after loading, asked questions are objectives straight away).
var _reveal := {}
## "person/topic" -> the ranger's guess (predictions: TalkTopic.outcome).
var _guesses := {}
## "person/topic" -> what really happened has been told.
var _outcomes := {}
## The topic each person last talked about.
var _last := {}
## Person id -> how many times in a row they've had the same advice for the ranger.
var _repeats := {}
## "person/kind" -> the day they last reminded the ranger about it (funding, wood).
var _reminded := {}
## How often each observation ("person/id") has been said; the day each person last made one.
var _observed := {}
var _observed_day := {}
## What happened on the islands that the ranger may have missed: {"region", "day", "text"}
## (the newest is told once, by whoever the ranger talks to there next). Not saved.
var _news: Array[Dictionary] = []
var _hatch_told := -100
## The day each person last let something slip (TalkTopic.slip).
var _slip_day := {}
## Questions asked in the talk going on now: [person, topic].
var _pending: Array = []
## A story scene to play once the talk going on now is over (TalkTopic.scene).
var _scene := &""
## Who the ranger is talking to, or talked to last.
var _talking: PersonData
## Whether today's visitor has been talked to.
var _visit_heard := false
var _people: Array[PersonData] = []


func _ready() -> void:
	_listen.call_deferred()  # (Rescues is set up after People)


## Ocean Day: when the season clock's arrow is back at the top (GameClock: a full year, day 61), the
## first morning the ranger is on the Starting Island (it waits for them: never only if they wake up
## there). For weeks before, people have been keeping something quiet (their `aside` topics,
## "to_party"), and in the last week something new goes up each day (OceanDayParty). Everyone the
## ranger has met comes for the day, a story scene ("ocean_day") plays, everyone has a one-year line
## (PersonData.year_line, said once), every released rescue is out at once, and the ranger gets a badge
## (RangerProfile "badge") and a lantern for their rowboat (Boat). Once a game. A save already past
## its first year has it the next time the arrow comes round (party_day).
const OCEAN_DAY_ISLAND := &"home_island"
## The Fleet flag that it's been (and the lantern it leaves).
const PARTY_DONE := &"boat_lantern"
const PARTY_NEVER := 100000
var festival_day := -1
var _party_day := -1
var _festival_check := 0.0


func _process(delta: float) -> void:
	_festival_check -= delta
	if _festival_check <= 0.0:
		_festival_check = 2.0
		ocean_day()


## The day it falls on: the next time the arrow is at the top, fixed the first time it's asked.
func party_day() -> int:
	if _party_day < 0:
		_party_day = ((GameClock.day - 1) / GameClock.YEAR_DAYS + 1) * GameClock.YEAR_DAYS + 1
	return _party_day


## Days until it (0 or less: due, waiting for the ranger); PARTY_NEVER once it's been.
func days_to_party() -> int:
	return PARTY_NEVER if Fleet.has_flag(PARTY_DONE) else party_day() - GameClock.day


func ocean_day() -> bool:
	if days_to_party() > 0 or GameClock.is_night() or get_tree().paused:
		return false
	var ranger := ControlledBody.active(get_tree())
	if not ranger or Regions.nearest(ranger.global_position).id != OCEAN_DAY_ISLAND:
		return false
	var hosts := on(OCEAN_DAY_ISLAND)
	if hosts.is_empty():
		return false
	Fleet.mark(&"ocean_day")
	Fleet.mark(PARTY_DONE)
	festival_day = GameClock.day
	var party := get_tree().get_first_node_in_group("ocean_day_party") as OceanDayParty
	if party:
		party.put_up()
	for person: Person in get_tree().get_nodes_in_group("people"):  # (the island's own at the table before anyone looks)
		if person.data in hosts:
			person.settle()
	for old: Person in get_tree().get_nodes_in_group("visitors"):
		old.leave()
	var guests := all().filter(func(p: PersonData) -> bool: return p.region != OCEAN_DAY_ISLAND and has_met(p))
	for i in guests.size():
		visit_by(guests[i], hosts[i % hosts.size()], guests[i].year_line, i,
			party.place_for(hosts.size() + i) if party else Vector2.INF)
	visit_by(mum(), hosts[0], mum().year_line, 0, party.place_for(OceanDayParty.MUM) if party else Vector2.INF)
	Rescues.check_visits(true)  # (every rescue out at once)
	RangerProfile.set_choice("badge", 1)
	if party:  # (they've come to fetch the ranger)
		VoyageMap.arrive(get_tree(), _region(hosts[0]))
		(get_tree().get_first_node_in_group("player") as Node2D).global_position = party.ranger_place()
	var story := get_tree().get_first_node_in_group("story_screen") as StoryScreen
	if story:
		story.finished.connect(func(_id: StringName) -> void: _give_badge(), CONNECT_ONE_SHOT)
		story.tell(&"ocean_day")
	else:
		_give_badge()
	return true


## Maya's mum, who counted these turtles first: she comes for Ocean Day, and now and then after it. She
## doesn't live on any island (data/guests/, not data/people/).
func mum() -> PersonData:
	return DataFiles.res("res://data/guests/mum.tres")


func _give_badge() -> void:
	get_tree().call_group("hud", "show_card", "Happy Ocean Day, %s!" % RangerProfile.call_name(),
		"A whole year. The badge is yours to wear, and the lantern's on your rowboat.")


## Where one of the island's own people stands on Ocean Day (INF: where they always do).
func party_place(person: PersonData) -> Vector2:
	var party := get_tree().get_first_node_in_group("ocean_day_party") as OceanDayParty
	var place := on(OCEAN_DAY_ISLAND).find(person)
	return party.place_for(place) if is_ocean_day() and party and place >= 0 else Vector2.INF


## Whether today is Ocean Day (its one-year lines are said).
func is_ocean_day() -> bool:
	return festival_day == GameClock.day


func _listen() -> void:
	GameClock.new_day.connect(func(_day: int) -> void: visit())
	Rescues.sighted.connect(func(r: RescueData, animal_name: String, region: RegionData) -> void:
		add_news(region.id, "Did you see? %s, the %s you rescued, is about the island today! Look for the bright tag." % [
			animal_name, r.species.display_name.to_lower()]))
	Journal.hatched.connect(func(animal: AnimalData, count: int) -> void:
		var ranger := ControlledBody.active(get_tree())
		if ranger and GameClock.day - _hatch_told >= HATCH_NEWS_DAYS:
			_hatch_told = GameClock.day
			add_news(Regions.nearest(ranger.global_position).id, "Hatchlings! %d little %ss scrambled down the beach to the sea. Wonderful to see." % [
				count, animal.display_name.to_lower()]))


## Something worth seeing happened on `region_id`: whoever the ranger talks to there next
## (within NEWS_DAYS) tells them, so they don't miss it.
func add_news(region_id: StringName, text: String) -> void:
	_news.append({"region": region_id, "day": GameClock.now(), "text": text})


## The newest news from `person`'s island the ranger may have missed ("" = none), told once.
func _news_line(person: PersonData) -> String:
	for i in range(_news.size() - 1, -1, -1):
		var news: Dictionary = _news[i]
		if news.region == person.region and GameClock.now() - float(news.day) <= NEWS_DAYS:
			_news.remove_at(i)
			return news.text
	return ""


## Practical help: that the ranger can sail back, and (once a day each) what to do when funding or
## wood is running low.
func _reminders(person: PersonData) -> Array[String]:
	var lines: Array[String] = []
	if person.region != &"home_island" and not _heard.has("%s/travel" % person.id):
		_heard["%s/travel" % person.id] = true  # (the owner: say plainly they can sail back)
		return ["You know you can sail back to any island you've found, any time? Just tap Map. If you run short of wood here, fetch some from an island with trees and store it in a Ranger House."
			if Arrivals.grown_trees(get_tree(), _region(person)) == 0
			else "You know you can sail back to any island you've found, any time? Just tap Map."]
	var today := GameClock.day
	if Funding.balance < LOW_FUNDING and int(_reminded.get("%s/funding" % person.id, -1)) != today:
		_reminded["%s/funding" % person.id] = today
		lines.append(funding_tip(person))
	elif Inventory.available(&"wood") < LOW_WOOD and Fleet.level() < WOOD_TIPS_UNTIL and int(_reminded.get("%s/wood" % person.id, -1)) != today:
		_reminded["%s/wood" % person.id] = today
		lines.append(wood_tip(person))
	return lines


## Something `person` has noticed about the island's animals (PersonData.observations), at most
## once a day each, only while it's there to see, and each one only a few times a game (the
## least-said first). "" = nothing today.
func observation(person: PersonData) -> String:
	var today := GameClock.day
	if int(_observed_day.get(person.id, -1)) == today:
		return ""
	var best: Array[TalkTopic] = []
	var fewest := OBSERVATION_TIMES
	for topic: TalkTopic in person.observations:
		var said := int(_observed.get(_key(person, topic), 0))
		if said > fewest or not Array(topic.when).all(func(c: String) -> bool: return check(c, person)):
			continue
		if said < fewest:
			best.clear()
			fewest = said
		best.append(topic)
	if best.is_empty() or fewest >= OBSERVATION_TIMES:
		return ""
	var topic: TalkTopic = best.pick_random()
	_observed[_key(person, topic)] = fewest + 1
	_observed_day[person.id] = today
	return " ".join(topic.lines)


## What `person` hopes for (PersonData.want), said once after a talk once it can be; and once
## it's come true, what that means to them, said once. "" = nothing new.
func want_line(person: PersonData) -> String:
	var want := person.want
	if not want:
		return ""
	var key := "%s/want" % person.id
	if not _heard.has(key):
		if not Array(want.when).all(func(c: String) -> bool: return check(c, person)):
			return ""
		_heard[key] = true
		return "\n".join(want.lines)  # (a bubble each)
	if not _heard.has(key + "/done") and wish_came_true(person):
		_heard[key + "/done"] = true
		return want.outcome
	return ""


## Whether what `person` hopes for has come true.
func wish_came_true(person: PersonData) -> bool:
	return person.want != null and not person.want.outcome_when.is_empty() \
		and Array(person.want.outcome_when).all(func(c: String) -> bool: return check(c, person))


## After the ending (flag "observatory_opened"), someone the ranger has met on another island
## sometimes comes over for the day (VISIT_CHANCE each morning): they stand beside one of the
## ranger's island's people and say their PersonData.visit_line. Gone the next morning.
func visit() -> Node:
	for old: Person in get_tree().get_nodes_in_group("visitors"):
		old.leave()
	var ranger := ControlledBody.active(get_tree())
	if not Fleet.has_flag(&"observatory_opened") or not ranger or randf() >= VISIT_CHANCE:
		return null
	var here := Regions.nearest(ranger.global_position).id
	var hosts := on(here)
	var guests := all().filter(func(p: PersonData) -> bool: return p.region != here and has_met(p) and p.visit_line != "")
	if here == OCEAN_DAY_ISLAND and Fleet.has_flag(PARTY_DONE):
		guests.append(mum())
	if hosts.is_empty() or guests.is_empty():
		return null
	return visit_by(guests.pick_random(), hosts.pick_random())


## `guest` visits `host` today (see visit()).
func visit_by(guest: PersonData, host: PersonData, said := "", place := 0, at := Vector2.INF) -> Node:
	var world := get_tree().get_first_node_in_group("ocean_world")
	if not world:
		return null
	var data := guest.duplicate() as PersonData
	data.region = host.region
	data.role = VISITOR
	data.place = null
	data.moves_to = &""
	data.want = null
	data.scared_line = ""
	data.storm_worry = ""
	data.storm_after = ""
	data.observations = []
	data.spot = host.spot
	var by: Person = null
	for node: Person in get_tree().get_nodes_in_group("people"):
		if node.data == host:
			by = node
			data.spot = node.usual_spot()
	data.spot += Vector2(Terrain.TILE * (1 + place / 2), Terrain.TILE * (place % 2))  # (side by side on a busy day)
	if at != Vector2.INF:
		data.spot = at
	var line := TalkTopic.new()
	line.id = &"visit"
	var text := said if said != "" else guest.visit_line
	line.lines = text.replace("{island}", _region(host).display_name).replace("{host}", host.short_name).split("\n")
	var topics: Array[TalkTopic] = [line]
	data.topics = topics
	_visit_heard = false
	var someone := Person.new()
	someone.data = data
	someone.host = by
	someone.add_to_group("visitors")
	world.add_child(someone)
	return someone


## How to earn more funding on `person`'s island: its own funding facilities (visitors pay to see
## a healthy island) and its recycling centre.
func funding_tip(person: PersonData) -> String:
	var region := _region(person)
	var names: Array[String] = []
	for data: BuildingData in DataFiles.load_all("res://data/buildings"):
		if data.facility == &"funding" and (data.only_on == &"" or data.only_on == region.id):
			names.append("a " + data.display_name)
	var text := "You've run out of funding!" if Funding.balance <= 0 else "Funding's running low (%d)." % Funding.balance
	if not names.is_empty():
		text += " Visitors pay to see a healthy island: build %s. The healthier the island, the more they give." % (
			", ".join(names.slice(0, names.size() - 1)) + " or " + names.back() if names.size() > 1 else names[0])
	var centres := get_tree().get_nodes_in_group("buildings").filter(func(b: Node) -> bool:
		return b.data.recycle_value > 0 and not b.is_queued_for_deletion() and Regions.nearest(b.global_position) == region)
	if centres.any(func(b: Node) -> bool: return b.tier < b.data.max_tier):
		text += " And upgrade your recycling centre: every piece of litter then pays more."
	elif centres.is_empty():
		text += " A recycling centre turns the litter you pick up into funding, too."
	return text + " " + FUNDING_WAYS[GameClock.day % FUNDING_WAYS.size()]  # (the other ways, one a day)


## The ways to earn funding besides visitors and recycling (the owner: make them all explicit;
## the Journal's island page lists every one).
const FUNDING_WAYS := [
	"New photos pay a research grant: 50 for each species' first, 20 a day after that.",
	"Spare saplings can go to coastal replanting at a research station: 5 funding each.",
	"Playing a ranger activity again pays a research grant once a day.",
]


## Where to get wood on `person`'s island: cut grown trees (and replant, minding nests), or bring
## it from an island with trees (stored wood can be used on every island).
func wood_tip(person: PersonData) -> String:
	var region := _region(person)
	if Arrivals.grown_trees(get_tree(), region) > 0:
		return "Short of wood? A full-grown tree gives 2 or 3 when you cut it down. Plant a sapling for each one you cut, and check first that no bird is nesting in it."
	return "Short of wood? There are no trees to cut here. Wood kept in a Ranger House can be used on every island: cut some on an island with trees (and replant), store it, then build with it here."


func all() -> Array[PersonData]:
	if _people.is_empty():
		for person: PersonData in DataFiles.load_all("res://data/people"):
			_people.append(person)
	return _people


## The people of island `region_id`.
func on(region_id: StringName) -> Array[PersonData]:
	return all().filter(func(p: PersonData) -> bool: return p.region == region_id)


func has_people(region_id: StringName) -> bool:
	return not on(region_id).is_empty()


## "Maya" for the id "maya" ("Someone" if there's nobody by that id).
func name_of(id: StringName) -> String:
	for someone: PersonData in all():
		if someone.id == id:
			return someone.short_name
	return "Someone"


func has_met(person: PersonData) -> bool:
	return _met.has(person.id)


func _key(person: PersonData, topic: TalkTopic) -> String:
	return "%s/%s" % [person.id, topic.id]


func is_given(person: PersonData, topic: TalkTopic) -> bool:
	return _given.has(_key(person, topic))


## The questions an objective-giver asks, in order.
func questions(person: PersonData) -> Array[TalkTopic]:
	var list: Array[TalkTopic] = []
	for topic: TalkTopic in person.topics:
		if topic.objective:
			list.append(topic)
	return list


## The question they're on: the one after the last that's done (a question the ranger has got
## past is never asked), null when they've none left (or it can't be asked yet).
func current_question(person: PersonData) -> TalkTopic:
	var list := questions(person)
	var last_done := -1
	for i in list.size():
		# (one that can't be asked yet doesn't count: a later problem solved early, like
		# reusable bottles before the reef is restored, never skips the island's story)
		if Fleet.goal_met(list[i].objective) and _holds(list[i], person, false):
			last_done = i
	if last_done + 1 >= list.size():
		return null
	var next := list[last_done + 1]
	return next if _holds(next, person, false) else null


## A question they asked that's been done since, and they haven't thanked the ranger for yet.
func to_thank(person: PersonData) -> TalkTopic:
	var found: TalkTopic = null
	for topic: TalkTopic in questions(person):
		if is_given(person, topic) and not _thanked.has(_key(person, topic)) and Fleet.goal_met(topic.objective):
			found = topic
	return found


## Whether they've something new for the ranger (a question, or a thank-you): shown above them.
func has_news(person: PersonData) -> bool:
	if person.role == VISITOR:
		return not _visit_heard
	if not has_met(person) or nervous(person):
		return true
	if Rescues.is_calling(person):
		return true
	if person.role != &"objective":
		return false
	if to_thank(person):
		return true
	var question := current_question(person)
	return question != null and not is_given(person, question)


## Whether `person` is nervous: a polar bear is at camp on their island (rubbish drew it in),
## a storm is heading their way, or one has just been and they haven't talked about it yet.
func nervous(person: PersonData) -> bool:
	return (person.scared_line != "" and Fleet.has_flag(&"bear_at_camp")) or storm_line(person) != ""


## What they say about a storm on their island right now ("" = nothing).
func storm_line(person: PersonData) -> String:
	if RareEvents.shaken(person.id):
		return person.storm_after
	if RareEvents.is_coming_to(person.region) and RareEvents.days_until(person.region) >= 0:
		return person.storm_worry
	return ""


## Talks to `person`: the lines they say now, as [{"who": name, "text": line}]. Asking a
## question gives its objective a moment later.
func talk(person: PersonData) -> Array[Dictionary]:
	var first := not has_met(person)
	_met[person.id] = true
	_talking = person
	talked.emit(person)
	var said: Array[String] = []
	if person.scared_line != "" and Fleet.has_flag(&"bear_at_camp"):
		said.append(person.scared_line)
	if is_ocean_day() and person.year_line != "" and person.role != VISITOR and not _heard.has("%s/year" % person.id):
		_heard["%s/year" % person.id] = true
		said.append(person.year_line)
	var storm := storm_line(person)
	if storm != "":
		said.append(storm)
		RareEvents.calm_down(person.id)  # (after the storm: talked it over)
	var greeting := _chat(person, first, true)
	if greeting:
		said.append_array(spoken(greeting, person))
		_told(person, greeting)
	# News and low funding / wood come after whatever they had to say (not when first met).
	var extra: Array[String] = []
	if person.role == VISITOR:
		_visit_heard = true
	elif not first:
		var call_for_help := Rescues.call_from(person)  # (a young animal just brought in)
		if call_for_help != "":
			extra.append(call_for_help)
		var aside := _aside(person) if extra.is_empty() else null
		if aside:
			extra.append_array(spoken(aside, person))
			_told(person, aside)
		var fresh := _news_line(person) if extra.is_empty() else ""  # (one thing at a time, the owner)
		if fresh != "":
			extra.append(fresh)
		if extra.is_empty():  # (what they hope for comes early: a reason to care about them)
			var wish := want_line(person)
			if wish != "":
				extra.append_array(wish.split("\n"))
		if extra.is_empty():
			extra = _reminders(person)
		var let_slip := _aside(person, true) if extra.is_empty() else null
		if let_slip:
			extra.append_array(spoken(let_slip, person))
			_told(person, let_slip)
			_slip_day[person.id] = GameClock.day
		if extra.is_empty():
			var noticed := observation(person)
			if noticed != "":
				extra.append(noticed)
	if not first:
		for topic: TalkTopic in person.topics:
			if topic.every_time and _holds(topic, person, first):
				extra.append_array(spoken(topic, person))
	if person.role == &"objective":
		var done := to_thank(person)
		if done:
			said.append_array(done.thanks)
			for topic: TalkTopic in questions(person):
				if is_given(person, topic) and Fleet.goal_met(topic.objective):
					_thanked[_key(person, topic)] = true
		var question := current_question(person)
		var happened := _outcome_to_tell(person)
		if happened:
			said.append("You had a guess about this, remember? You said: \"%s\"" % _guesses[_key(person, happened)])
			said.append(happened.outcome)
			_outcomes[_key(person, happened)] = true
		var predict: TalkTopic = null
		var predict_from := 0
		var predict_to := 0
		if question and is_given(person, question):
			if not done:
				var stuck := not question.stuck.is_empty() and question.stuck_when.size() > 0 \
					and Array(question.stuck_when).all(func(c: String) -> bool: return check(c, person))
				said.append_array(question.stuck if stuck else question.reminder)
				predict = _prediction(person)
				if predict:
					predict_from = said.size()
					said.append_array(spoken(predict, person))
					predict_to = said.size()
		elif question:
			said.append_array(spoken(question, person))
			_give(person, question)
		if not said.is_empty():
			said.append_array(extra)
			var lines := _lines(person, said)
			if predict:
				for i in range(predict_from, predict_to):  # (not a reply in what comes after it)
					if lines[i].has("options"):
						lines[i].predict = _key(person, predict)
						_guesses[lines[i].predict] = lines[i].options[0]  # (until the ranger picks)
			return lines
	if not greeting:
		var topic := _chat(person, first, false)
		if topic:
			var again: bool = person.role == &"hint" and _last.get(person.id, &"") == topic.id and topic.id != &"ending"
			_repeats[person.id] = int(_repeats.get(person.id, 0)) + 1 if again else 0
			var clue := PackedStringArray()
			if again:  # stuck: turn by turn, what's holding this island back, and what's open elsewhere
				var turn := int(_repeats[person.id])
				clue = _pointer(person, turn / 2) if turn % 2 == 0 else _clue(person)
				if clue.is_empty():
					clue = _clue(person) if turn % 2 == 0 else _pointer(person, turn / 2)
			said.append_array(clue if not clue.is_empty() else spoken(topic, person))
			_told(person, topic)
	said.append_array(extra)
	return _lines(person, said)


## A ranger who keeps coming back to a hint-giver and hears the same advice is stuck: they say
## what's holding the island back most right now, and what to do about it (never the same
## story over and over).
func _clue(person: PersonData) -> PackedStringArray:
	var region := _region(person)
	var weakest := IslandHealth.weakest(get_tree(), region).slice(0, 3)
	if weakest.is_empty():
		return PackedStringArray()
	# Each visit the next of the (up to) three things holding the island back most.
	var factor: HealthFactor = weakest[(int(_repeats.get(person.id, 1)) - 1) % weakest.size()]
	var lines := PackedStringArray(["Let's see. What's holding this island back?",
		IslandHealth.describe(get_tree(), region, factor) + "."])
	var eco := IslandHealth.ecosystem(get_tree(), region)
	var advice := ""
	if eco and eco.has_method("advice"):
		advice = eco.advice(factor)
	if advice == "":
		match factor.kind:
			&"clean":
				advice = "Every piece of litter you pick up counts, in the water and on the shore."
			&"animals", &"help":
				var species: AnimalData = DataFiles.res("res://data/animals/%s.tres" % factor.target) if ResourceLoader.exists("res://data/animals/%s.tres" % factor.target) else null
				advice = "Free any that are caught. %s" % (species.help_fact if species else "")
			_:
				advice = "Ask %s what the research shows: the station's surveys can tell you more." % _giver_name(person)
	lines.append(advice.strip_edges())
	return lines


## Something still open in the game, for a stuck ranger (the `n`th, cycling): someone with a
## question or waiting on one, an animal waiting for care, islands left to find. Things on
## other islands first, so the ranger always knows where to go next.
func _pointer(person: PersonData, n: int) -> PackedStringArray:
	var list := open_things(person.region)
	if list.is_empty():
		return PackedStringArray()
	return PackedStringArray(["Have you heard? " + list[(n - 1) % list.size() if n > 0 else 0]])


## What's still open, as lines someone could say (things away from `here` first).
func open_things(here: StringName) -> Array[String]:
	var away: Array[String] = []
	var near: Array[String] = []
	for region: RegionData in Regions.all():
		if not Regions.is_discovered(region) or region.in_development:
			continue
		var into := near if region.id == here else away
		var on_island := "here" if region.id == here else "on the %s" % region.display_name
		for someone: PersonData in on(region.id):
			if someone.role != &"objective":
				continue
			var question := current_question(someone)
			if not has_met(someone):
				into.append("%s, the %s %s, would like to meet you." % [someone.short_name, someone.job.to_lower(), on_island])
			elif to_thank(someone) or (question and not is_given(someone, question)):
				into.append("%s %s has something to ask you. Go and see them %s." % [someone.short_name, on_island, where(someone)])
			elif question:
				into.append("%s %s is still waiting on you: %s." % [someone.short_name, on_island, question.objective.text.to_lower()])
	var caring := Rescues.in_care()
	if caring:
		var island: RegionData = DataFiles.res(caring.region_path())
		var who := Rescues.pet_name() if Rescues.is_named() else "a young %s" % caring.species.display_name.to_lower()
		(near if caring.region == here else away).append("%s is waiting for you on the vet table on the %s." % [who, island.display_name])
	else:
		for one: RescueData in Rescues.all():
			var island: RegionData = DataFiles.res(one.region_path())
			if not Rescues.done.has(one.id) and Regions.is_discovered(island):
				var building: BuildingData = DataFiles.res("res://data/buildings/%s.tres" % one.building)
				var built := get_tree().get_nodes_in_group("buildings").any(func(b: Building) -> bool:
					return b.data.id == one.building and Regions.nearest(b.global_position) == island)
				(near if one.region == here else away).append(("An animal on the %s needs looking after: go to the %s there." if built
					else "Once there's a %s on the %s, they could take in an animal that needs care.") % (
					[island.display_name, building.display_name] if built else [building.display_name, island.display_name]))
				break
	if Regions.can_find_more() and Regions.discovered_count() < Regions.all().size():
		away.append("There are still islands out there nobody's mapped. Try Explore at one of your Exploration Ships.")
	return away + near


func _giver_name(person: PersonData) -> String:
	for someone: PersonData in on(person.region):
		if someone.role == &"objective":
			return someone.short_name
	return "the researchers"


## The ranger picked reply `index` of talk line `line` (a prediction's guess is kept).
func chose(line: Dictionary, index: int) -> void:
	if line.has("predict") and index < (line.options as Array).size():
		_guesses[line.predict] = line.options[index]


## A prediction to ask now: its conditions hold, it isn't guessed yet, and what it predicts
## hasn't happened yet (a far-along save isn't asked about what it's already seen).
func _prediction(person: PersonData) -> TalkTopic:
	for topic: TalkTopic in person.topics:
		if topic.outcome == "" or _guesses.has(_key(person, topic)):
			continue
		if _holds(topic, person, false) and not _outcome_holds(topic, person):
			return topic
	return null


func _outcome_holds(topic: TalkTopic, person: PersonData) -> bool:
	return Array(topic.outcome_when).all(func(c: String) -> bool: return check(c, person))


## A guess whose outcome has happened and hasn't been told yet.
func _outcome_to_tell(person: PersonData) -> TalkTopic:
	for topic: TalkTopic in person.topics:
		var key := _key(person, topic)
		if topic.outcome != "" and _guesses.has(key) and not _outcomes.has(key) and _outcome_holds(topic, person):
			return topic
	return null


## The ranger's predictions on island `region_id`, for the Journal: [{"question", "guess",
## "outcome" ("" while still to see)}].
func predictions(region_id: StringName) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for person: PersonData in on(region_id):
		for topic: TalkTopic in person.topics:
			var key := _key(person, topic)
			if topic.outcome == "" or not _guesses.has(key):
				continue
			var question := ""
			for line in topic.lines:
				if line.begins_with("> "):
					break
				question = _fill(line, person)
			list.append({"person": person, "question": question, "guess": _guesses[key],
				"outcome": topic.outcome if _outcome_holds(topic, person) else ""})
	return list


## The first story, hint or reaction that fits now (`greeting`: only "first" topics, for
## meeting them), skipping stories already told.
func _chat(person: PersonData, first: bool, greeting: bool) -> TalkTopic:
	for topic: TalkTopic in person.topics:
		if topic.objective or topic.outcome != "" or topic.every_time or topic.aside or (topic.once and _heard.has(_key(person, topic))):
			continue
		if ("first" in topic.when) != greeting:
			continue
		if _holds(topic, person, first):
			return topic
	return null


## Whether someone has told the ranger story `id` (a topic with `once`).
func has_heard(id: StringName) -> bool:
	return _heard.keys().any(func(k: String) -> bool: return k.ends_with("/" + id))


## Something they can't keep to themselves any longer (TalkTopic.aside), not told yet.
func _aside(person: PersonData, slip := false) -> TalkTopic:
	if slip and _slip_day.get(person.id, -1) == GameClock.day:
		return null
	for topic: TalkTopic in person.topics:
		if topic.aside and topic.slip == slip and not _heard.has(_key(person, topic)) and _holds(topic, person, false):
			return topic
	return null


func _told(person: PersonData, topic: TalkTopic) -> void:
	if topic.scene != &"":
		_scene = topic.scene
	if topic.aside:
		_heard[_key(person, topic)] = true
		if topic.marks != &"":
			Fleet.mark(topic.marks)  # (Tom's rod)
		return  # (their usual advice isn't "said again" because of it)
	_last[person.id] = topic.id
	if topic.once:
		_heard[_key(person, topic)] = true
	if topic.marks != &"":
		Fleet.mark(topic.marks)


## Asked: it becomes the ranger's objective a moment after the talk ends (finish_talk).
func _give(person: PersonData, topic: TalkTopic) -> void:
	var key := _key(person, topic)
	_given[key] = true
	_reveal[key] = 1 << 62  # not until the talk is over
	if topic.marks != &"":
		Fleet.mark(topic.marks)  # (e.g. "bags_asked": the research it needs is offered now)
	_pending.append([person, topic])


## The talk is over: the questions just asked turn into objectives DELAY seconds later.
func finish_talk() -> void:
	if _scene != &"":  # (a story scene takes over from the talk: Bram's net)
		get_tree().call_group("story_screen", "tell", _scene)
		_scene = &""
	else:
		_close_chapter()
	# The first talk with Tom starts the turtle story: show the Clue Board once, so the ranger knows
	# it's there (Fleet flag "clue_board_shown").
	# (Not once the turtle's tag has opened it: that time says it won't open by itself again.)
	if _met.has(&"tom") and not Fleet.has_flag(&"clue_board_shown") and not Fleet.has_flag(&"board_opened_o2_net_tag"):
		Fleet.mark(&"clue_board_shown")
		Clues.check()
		get_tree().create_timer(0.4, false).timeout.connect(func() -> void:
			get_tree().call_group("journal_screen", "open_clues"))
	for asked: Array in _pending:
		var person: PersonData = asked[0]
		var topic: TalkTopic = asked[1]
		_reveal[_key(person, topic)] = Time.get_ticks_msec() + int(DELAY * 1000.0)
		get_tree().create_timer(DELAY, false).timeout.connect(func() -> void: objective_given.emit(person, topic.objective))
	_pending.clear()


## The last page of an island's chapter, after a talk there, once each (a Fleet flag with the scene's
## name; older saves get theirs too). The Starting Island's is Maya's: once she's told her mum the number,
## it goes on the empty line of the notebook ("next_line", which keeps the number). The others'
## ("healed_<region>") come once what was found there is fitted to the ships and the island is healthy:
## the ranger's own island, as they found it and as it is this minute (Journal.take_healed_picture).
func _close_chapter() -> void:
	var ranger := ControlledBody.active(get_tree())
	if not ranger:
		return
	var region := Regions.nearest(ranger.global_position)
	var scene := StringName("healed_%s" % region.id)
	if region.id == OCEAN_DAY_ISLAND:
		scene = &"next_line"
		if Fleet.has_flag(scene) or not _talking or _talking.id != &"maya" or not _heard.has("maya/want/done"):
			return
		Fleet.mark(scene)
		Fleet.add_count(scene, _animals(_talking, &"green_turtle"))
	else:
		if Fleet.has_flag(scene) or not StoryScreen.has(scene) or not Fleet.is_installed(region.discovery) \
				or IslandHealth.of(get_tree(), region) < Arrivals.HEALTHY:
			return
		Fleet.mark(scene)
		await Journal.take_healed_picture(region)
	get_tree().call_group("story_screen", "tell", scene)


func _lines(person: PersonData, said: Array[String]) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for line in said:
		var ranger := line.begins_with("> ")
		var entry := {"who": RangerProfile.call_name() if ranger else person.display_name,
			"job": "" if ranger else person.job, "text": _fill(line.trim_prefix("> ").trim_prefix("< "), person),
			"person": null if ranger else person}
		if line.begins_with("< "):  # what they say back to each reply (TalkBox.choose picks it)
			var answers: Array[String] = []
			for answer in entry.text.split("|"):
				answers.append(answer.strip_edges())
			entry.answers = answers
			entry.text = answers[0]
		if ranger:  # the ranger picks one of 2 replies ("> A rock? | Treasure!")
			var options: Array[String] = []
			for option in entry.text.split("|"):
				options.append(option.strip_edges())
			entry.options = options
			entry.text = options[0]
		list.append(entry)
	return list


## "{name}" -> the ranger's name; "{count:green_turtle}" -> how many live on their island now;
## "{advice:X}" -> the island ecosystem's next step for health factor X (e.g. giant_squid).
func _fill(line: String, person: PersonData) -> String:
	line = line.replace("{name}", RangerProfile.call_name())
	var picked := RegEx.create_from_string("\\{picked:([a-z_]+)\\}")
	for found in picked.search_all(line):
		line = line.replace(found.get_string(), str(Inventory.picked.get(StringName(found.get_string(1)), 0)))
	line = line.replace("{moments}", str(Journal.moments_caught())).replace("{moments_total}", str(Journal.moments_total()))
	var advice := RegEx.create_from_string("\\{advice:([a-z_]+)\\}")  # the island's own next step
	for found in advice.search_all(line):
		var eco := IslandHealth.ecosystem(get_tree(), _region(person))
		var factor: HealthFactor = null
		for f: HealthFactor in _region(person).health:
			if f.target == StringName(found.get_string(1)):
				factor = f
		line = line.replace(found.get_string(), eco.advice(factor) if eco and factor and eco.has_method("advice") else "")
	var regex := RegEx.create_from_string("\\{count:([a-z_]+)\\}")
	for found in regex.search_all(line):
		line = line.replace(found.get_string(), str(_animals(person, StringName(found.get_string(1)))))
	return line


## The HUD goal line on island `region_id` ("" = nothing to say): who to talk to, the
## objective they gave, or that it's done and they'd like to hear.
func goal_text(region_id: StringName) -> String:
	# No trees here and almost no wood: the next thing is to fetch some (the owner: players
	# didn't know they could go back to another island for it).
	var region: RegionData = DataFiles.res("res://data/regions/%s.tres" % region_id)
	if region and Inventory.available(&"wood") < LOW_WOOD and Arrivals.grown_trees(get_tree(), region) == 0:
		return "Short of wood: tap Map, sail to an island with trees, cut some and store it in a Ranger House"
	var here := _goal_on(region_id)
	if here != "":
		return here
	# Nothing left here: the next step elsewhere (the owner: always say who to talk to next,
	# especially near the end).
	for other: RegionData in Regions.all():
		if other.id == region_id or not Regions.is_discovered(other) or other.in_development:
			continue
		for person: PersonData in on(other.id):
			if person.role != &"objective":
				continue
			if not has_met(person):
				return "Next: meet %s on the %s (Map)" % [person.short_name, other.display_name]
			if to_thank(person):
				return "Next: go back to %s on the %s" % [person.short_name, other.display_name]
			var question := current_question(person)
			if question and not is_given(person, question):
				return "Next: %s on the %s has a question for you" % [person.short_name, other.display_name]
			if question:
				return "Next, on the %s: %s" % [other.display_name, question.objective.text]
	if Regions.can_find_more() and Regions.discovered_count() < Regions.all().size():
		return "Next: find a new island with Explore at an Exploration Ship"
	if ObservatoryScreen.is_open_to_ranger() and not ObservatoryScreen.final_chapter():
		return "Next: keep picking up litter: the islands' people will ask where each kind comes from"
	return ""


## The goal line from `region_id`'s own objective-giver ("" = nothing for now).
func _goal_on(region_id: StringName) -> String:
	for person: PersonData in on(region_id):
		if person.role != &"objective":
			continue
		if not has_met(person):
			return _in_the_morning(person) if Person.in_bed(person) else "Talk to %s (%s) %s" % [person.display_name, person.job, where(person)]
		if to_thank(person):
			return "Done! " + _in_the_morning(person) if Person.in_bed(person) else "Done! Go back to %s %s" % [person.short_name, where(person)]
		var question := current_question(person)
		if not question:
			continue
		if not is_given(person, question):
			return _in_the_morning(person) if Person.in_bed(person) else "%s has a question for you %s" % [person.short_name, where(person)]
		if Time.get_ticks_msec() < int(_reveal.get(_key(person, question), 0)):
			continue
		var goal := question.objective
		if goal.kind == &"built":  # (the goal line says where to find it, so nobody has to)
			return "Goal: %s (tap Make)" % goal.text
		var eco := IslandHealth.ecosystem(get_tree(), DataFiles.res("res://data/regions/%s.tres" % region_id))
		var progress: String = eco.goal_progress(goal.target) if eco and eco.has_method("goal_progress") else ""
		if progress != "":  # e.g. the Mangrove Coast: "Pools 2/3"
			return "Goal: " + progress
		if goal.amount > 1:
			return "Goal: %s: %d / %d" % [goal.text, mini(Fleet.progress(goal), goal.amount), goal.amount]
		return "Goal: " + goal.text
	return ""


## The goal line at night, when `person` is in: sleep, if there's a bed here.
func _in_the_morning(person: PersonData) -> String:
	var bed := get_tree().get_nodes_in_group("buildings").any(func(b: Building) -> bool:
		return b.data.action == &"sleep" and Regions.nearest(b.global_position).id == person.region)
	return ("Sleep first, then talk to %s" if bed else "Talk to %s in the morning") % person.short_name


## The objectives the ranger has from people and hasn't done ("Notebook"), as text lines.
func notebook() -> Array[String]:
	var list: Array[String] = []
	for person: PersonData in all():
		var question := current_question(person) if person.role == &"objective" else null
		if question and is_given(person, question):
			list.append("%s (from %s)" % [question.objective.text, person.short_name])
	return list


## "at her camp" / "by the research station".
func where(person: PersonData) -> String:
	if person.moves_to != &"" and _built(person, person.moves_to) > 0:
		return person.moved_where
	return person.where


# --- Conditions (TalkTopic.when) ---

func _holds(topic: TalkTopic, person: PersonData, first: bool) -> bool:
	for condition in topic.when:
		if not check(condition, person, first):
			return false
	return true


## Whether `condition` holds now for `person`'s island:
## - "first" (meeting them for the first time), "flag:X", "built:X", "installed:X", "met:X",
##   "heard:X" (a story told), "asked:X" (question X asked, not done yet), "season:X", "here" (the ranger is on their
##   island), "found:X" (island X discovered), "stopped:X" (litter X stopped at its source), "journal:X" (species X photographed),
##   "soon:X" (seasonal moment X on or within a week),
##   each with "!" in
##   front for "not";
## - numbers compared with >=, <=, >, <, =: "animals:X" (healthy residents of species X),
##   "nests" (nests on the island now), "nested:X" (nests ever), "litter" (in reach),
##   "tangled" (animals caught or hurt), "busy:X" (nesting areas too busy), "species"
##   (species photographed), "missing_moments" (photo moments still to catch), "picked:X" (litter X ever picked up), "young:X" (young of species X on the island now),
##   "installed" (discoveries in the fleet), "health", "quiet" (the Deep Sea's quiet water, 0..100);
##   "water_right" (the Mangrove Coast's water level suits the flamingos)
##   (percent), "built:X".
## What `topic` says now: its `instead` lines once the ranger has already done what it leads up to.
func spoken(topic: TalkTopic, person: PersonData) -> PackedStringArray:
	if not topic.instead.is_empty() and not topic.instead_when.is_empty() 			and Array(topic.instead_when).all(func(c: String) -> bool: return check(c, person)):
		return topic.instead
	return topic.lines


func check(condition: String, person: PersonData, first := false) -> bool:
	var negate := condition.begins_with("!")
	var text := condition.trim_prefix("!")
	var result := false
	for op: String in [">=", "<=", ">", "<", "="]:
		if op in text:
			var parts := text.split(op)
			var value := _number(parts[0].strip_edges(), person)
			var other := float(parts[1])
			match op:
				">=": result = value >= other
				"<=": result = value <= other
				">": result = value > other
				"<": result = value < other
				"=": result = is_equal_approx(value, other)
			return result != negate
	var kind := text.get_slice(":", 0)
	var arg := StringName(text.get_slice(":", 1)) if ":" in text else &""
	match kind:
		"first": result = first
		"flag": result = Fleet.has_flag(arg)
		"built": result = _built(person, arg) > 0
		"installed": result = Fleet.is_installed(arg)
		"met": result = _met.has(arg)
		"season": result = GameClock.season() == arg
		"found": result = Regions.is_discovered(DataFiles.res("res://data/regions/%s.tres" % arg))
		"stopped": result = Fleet.stopped(arg)
		"journal": result = Journal.has(arg)  # photographed (in the Journal)
		"helped": result = Journal.helped_count(arg) >= 1  # one freed or helped (e.g. the first turtle)
		"soon":  # seasonal moment `arg` is on, or starts within a week
			var event := SeasonEvent.find(arg)
			result = event != null and event.days_until() <= 7
		"here":  # the ranger is on their island
			var ranger := ControlledBody.active(get_tree())
			result = ranger != null and Regions.nearest(ranger.global_position).id == person.region
		"asked":  # someone asked question `arg` and it isn't done yet
			for someone: PersonData in all():
				for topic: TalkTopic in questions(someone):
					if topic.id == arg and is_given(someone, topic) and not Fleet.goal_met(topic.objective):
						result = true
		"heard": result = has_heard(arg)
		"water_right":  # the Mangrove Coast's water level suits the flamingos
			var eco := IslandHealth.ecosystem(get_tree(), _region(person))
			result = eco != null and eco.has_method("level_right") and eco.level_right()
		_: push_warning("People: unknown condition '%s'" % condition)
	return result != negate


func _number(name: String, person: PersonData) -> float:
	var kind := name.get_slice(":", 0)
	var arg := StringName(name.get_slice(":", 1)) if ":" in name else &""
	var region := _region(person)
	match kind:
		"quiet":  # how quiet the Deep Sea's water is, 0..100
			var eco := IslandHealth.ecosystem(get_tree(), _region(person))
			return eco.quiet() * 100.0 if eco and eco.has_method("quiet") else 0.0
		"animals": return _animals(person, arg)
		"nests":
			return get_tree().get_nodes_in_group("nests").filter(func(n: Node2D) -> bool:
				return Regions.nearest(n.global_position) == region).size()
		"nested": return Journal.nests(arg)
		"litter":
			return get_tree().get_nodes_in_group("debris").filter(func(d: Node2D) -> bool:
				return (not d.is_queued_for_deletion() and d.item.is_litter
					and Regions.nearest(d.global_position) == region and Regions.in_reach(region, d.global_position))).size()
		"tangled":
			return get_tree().get_nodes_in_group("animals").filter(func(a: Node2D) -> bool:
				return (a.tangled or a.injured) and Regions.nearest(a.global_position) == region).size()
		"busy":
			return get_tree().get_nodes_in_group("buildings").filter(func(b: Building) -> bool:
				return b.data.id == arg and b.too_busy() != null and Regions.nearest(b.global_position) == region).size()
		"to_party": return days_to_party()
		"species": return Journal.photographed_species()
		"wishes":  # people whose own wish came true and who have said so
			return _heard.keys().filter(func(k: String) -> bool: return k.ends_with("/want/done")).size()
		"missing_moments": return Journal.moments_total() - Journal.moments_caught()
		"picked": return Inventory.picked.get(arg, 0)
		"young":  # young ones of species `arg` on their island now (born, not grown yet)
			return get_tree().get_nodes_in_group("animals").filter(func(a: Node2D) -> bool:
				return a.data.id == arg and a.young and not a.unborn and not a.leaving and Regions.nearest(a.global_position) == region).size()
		"installed": return Fleet.level()
		"health": return IslandHealth.of(get_tree(), region) * 100.0
		"built": return _built(person, arg)
	push_warning("People: unknown number '%s'" % name)
	return 0.0


func _region(person: PersonData) -> RegionData:
	if person == null:  # (conditions about the whole game: met, wishes...)
		return null
	return DataFiles.res("res://data/regions/%s.tres" % person.region)


## Healthy residents of species `id` on their island.
func _animals(person: PersonData, id: StringName) -> int:
	var region := _region(person)
	return get_tree().get_nodes_in_group("animals").filter(func(a: Node2D) -> bool:
		return (a.data.id == id and not a.leaving and not a.injured and not a.tangled and not a.visiting
			and Regions.nearest(a.global_position) == region)).size()


func _built(person: PersonData, id: StringName) -> int:
	var region := _region(person)
	return get_tree().get_nodes_in_group("buildings").filter(func(b: Building) -> bool:
		return b.data.id == id and not b.is_queued_for_deletion() and Regions.nearest(b.global_position) == region).size()


# --- Saving ---

func to_dict() -> Dictionary:
	return {"met": _met.keys(), "given": _given.keys(), "thanked": _thanked.keys(), "heard": _heard.keys(),
		"guesses": _guesses.duplicate(), "outcomes": _outcomes.keys(), "observed": _observed.duplicate(),
		"festival_day": festival_day, "party_day": party_day()}


func restore(saved: Dictionary) -> void:
	for into: Dictionary in [_met, _given, _thanked, _heard, _reveal, _last, _guesses, _outcomes, _observed, _observed_day, _slip_day]:
		into.clear()
	festival_day = int(saved.get("festival_day", -1))
	_party_day = int(saved.get("party_day", -1))  # (older saves: the next time the arrow comes round)
	var observed: Dictionary = saved.get("observed", {})
	for key in observed:
		_observed[String(key)] = int(observed[key])
	for id in saved.get("met", []):
		_met[StringName(id)] = true
	for key in saved.get("given", []):
		_given[String(key)] = true
	for key in saved.get("thanked", []):
		_thanked[String(key)] = true
	for key in saved.get("heard", []):
		_heard[String(key)] = true
	var guesses: Dictionary = saved.get("guesses", {})
	for key in guesses:
		_guesses[String(key)] = String(guesses[key])
	for key in saved.get("outcomes", []):
		_outcomes[String(key)] = true
