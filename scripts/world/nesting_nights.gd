class_name NestingNights
extends Node
## The nights on the ranger's island for species that nest ashore (AnimalData.nest_building: the
## green turtle). In the nesting season wild mothers come in from the sea at dusk as well
## (AnimalData.wild_mothers), lay beside the island's own, and swim off again. A night the ranger
## sleeps through still happens: whoever was due has nested, and the nests that were ready hatch at
## first light, so the ranger wakes to hatchlings racing for the sea, and the seabirds are still on
## their nests (Animal.night_passed).

## How far out the wild mothers are when they turn for the beach.
const COME_FROM := 260.0

## The night (GameClock.night) the wild mothers last came.
var _wild_came := -1


func _ready() -> void:
	name = "NestingNights"
	GameClock.dusk.connect(dusk)
	GameClock.slept.connect(night_passed)


## Darkness falls: in the nesting season the wild mothers turn for the ranger's island.
func dusk() -> void:
	for species in _nesting():
		for site in _wild_sites(species):
			var mother: Animal = DataFiles.res(Nest.ANIMAL_SCENE).instantiate()
			mother.data = species
			mother.visiting = true
			mother.name = "WildMother"
			var out: Vector2 = site.global_position + (site.global_position - _here().center).normalized() \
				.rotated(randf_range(-0.7, 0.7)) * COME_FROM
			mother.position = Terrain.nearest(get_tree(), out, ["water", ""])
			get_parent().add_child(mother, true)
			get_parent().move_child(mother, get_parent().get_node("Player").get_index())
			mother.come_ashore(site)


## The ranger slept till morning.
func night_passed() -> void:
	var here := _here()
	if not here:
		return
	var racing := 0
	for nest: Nest in get_tree().get_nodes_in_group("nests"):
		if nest.progress() >= 1.0 and not nest.is_queued_for_deletion() and Regions.nearest(nest.global_position) == here:
			racing += nest.hatch()
	for animal: Animal in get_tree().get_nodes_in_group("animals"):
		if Regions.nearest(animal.global_position) == here:
			animal.night_passed()
	for species in _nesting():  # (they never got the chance to be seen coming)
		for site in _wild_sites(species):
			Nest.lay(species, site, Nest.free_spot(site), null, float(GameClock.day))
	if racing > 0:
		get_tree().call_group("hud", "show_toast", "%d hatchlings are racing for the sea" % racing)


func _here() -> RegionData:
	var ranger := ControlledBody.active(get_tree())
	return Regions.nearest(ranger.global_position) if ranger else null


func _nesting() -> Array:
	return DataFiles.load_all("res://data/animals").filter(func(s: AnimalData) -> bool:
		return s.nest_building != &"" and s.wild_mothers > 0 and GameClock.season(GameClock.night()) == s.nest_season)


## The beach each of tonight's wild mothers picks on the ranger's island ([] = none, or they've been).
func _wild_sites(species: AnimalData) -> Array[Building]:
	var sites: Array[Building] = []
	var here := _here()
	if not here or _wild_came == GameClock.night():
		return sites
	var quiet := get_tree().get_nodes_in_group("buildings").filter(func(b: Building) -> bool:
		return b.data.id == species.nest_building and not b.too_busy() and not b.damaged \
			and Regions.nearest(b.global_position) == here)
	if quiet.is_empty():
		return sites
	_wild_came = GameClock.night()
	for i in species.wild_mothers:
		sites.append(quiet.pick_random())
	return sites
