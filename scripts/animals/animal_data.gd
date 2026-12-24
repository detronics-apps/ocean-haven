class_name AnimalData
extends Resource
## One species. Each is a .tres file in data/animals/; adding an animal = adding a file.

@export var id: StringName
## The island it belongs to (the Journal lists each island's animals together).
@export var island: StringName
@export var display_name: String
## Its name on buttons, short ("Flamingo", "Station"); "" = display_name.
@export var short_name := ""
## Top-down sprite, facing right (rotated to the swim direction).
@export var sprite: Texture2D
## The owner's pictures carry more pixels than the game's grid (twice as many: the owner, so
## nothing is squeezed out of them); drawn at this scale they take their usual space.
@export var picture_scale := 1.0
## The picture for the Journal and cards ("" = `sprite`): flying birds use their standing side
## view, which looks more like the bird than its top view in flight.
@export var icon: Texture2D

@export_group("Journal")
@export var habitat: String
@export var diet: String
## What it does in the game, in one short line (the Journal's list).
@export var role: String
## Short, accurate fact shown on discovery.
@export_multiline var fact: String
## Shown with the first photo of this species.
@export_multiline var photo_fact: String
## Shown after freeing one that was tangled.
@export_multiline var help_fact: String
## Note shown when it helps you (finds or digs up litter), e.g. "dug up buried litter!".
@export_multiline var gift_text: String

@export_group("Behaviour")
## Ground it lives on (tile terrain; "" = open ocean). Sea animals: ["", "water"]; crabs: ["sand"].
@export var habitat_terrain: PackedStringArray = ["", "water"]
## Swimmers turn to face where they're going; crabs scuttle sideways (just flip).
@export var faces_movement := true
## Swims with a sway as its flippers stroke, and now and then dips a little under the surface
## (fainter and bluer), then up again (turtles; the owner liked it).
@export var sways := false
## Walkers' other pictures (optional): standing still, and flying off when startled.
@export var resting_sprite: Texture2D
## Animals of land and water (seals): the picture on land or ice (side view, never turned),
## and how fast they go there compared with swimming.
@export var land_sprite: Texture2D
## Flying birds resting on the water (side view, no legs showing); on land they use
## `resting_sprite` (standing).
@export var floating_sprite: Texture2D
@export var land_speed := 1.0
@export var flying_sprite: Texture2D
@export var swim_speed := 40.0
## Seconds spent resting between swims (random in this range).
@export var rest_min := 2.0
@export var rest_max := 5.0
## Swims away if the ranger comes closer than this while moving fast.
@export var shy_distance := 56.0
## Counts as discovered when the ranger comes closer than this.
@export var discover_distance := 120.0
## Ranger speeds (px/s) above this count as rushing.
@export var calm_speed := 40.0
## Seconds the ranger must stay calm nearby before it relaxes.
@export var calm_time := 1.5
## Swims a little closer to a calm ranger.
@export var curious := true
## How close the ranger must be to observe, photograph or help it.
@export var interact_distance := 80.0
## Seconds of quiet watching (while relaxed) to count as observed.
@export var observe_time := 4.0

## Surfaces to breathe, then dives (fades to a shadow underwater) — dolphins.
@export var dives := false
## Seconds at the surface, then underwater (random in each range).
@export var surface_seconds := Vector2(3.0, 5.0)
@export var dive_seconds := Vector2(4.0, 8.0)

## When it's up and about. "day": it settles down for the night (Animal.settled): birds go to their
## nest, the rest keep to one place, rest far longer and move slowly, never quite still. "night":
## out and about more after dark (Animal.lively), by day as usual. "always": no difference (those that
## feed or hunt round the clock, and those that hardly move).
@export_enum("day", "night", "always") var active_at := "day"

@export_group("Helping")
## Once it trusts the ranger, leads them to floating litter within guide_range (dolphins).
@export var guides_to_litter := false
@export var guide_range := 400.0
## Floating litter within carry_range of it is carried to the nearest shore and left on
## land, where the ranger can pick it up on foot (sea otters). One piece at a time, with a
## rest of carry_rest seconds after each.
@export var carries_litter_ashore := false
@export var carry_range := 160.0
@export var carry_rest := 12.0
## Sometimes digs up buried beach litter while the ranger watches (crabs).
@export var digs_up_litter := false
## Chance of digging something up each time it finishes a rest.
@export var dig_chance := 0.08
## Most litter all animals of this kind dig up in one day, together.
@export var digs_per_day := 2

## Keeps this far from busy boats (patrol boats): swims off, and won't settle near their
## waters (0 = doesn't mind). Keep patrol areas away from the dolphins' waters.
@export var boat_shy_distance := 0.0
## Flies (seabirds): goes over land and sea alike, above everything.
@export var flies := false
## Nests in a full-grown tree (one tree each, shown with a nest) and spends time standing
## on it (`perched_sprite`): flies for `fly_seconds`, then perches for `perch_seconds`. By day it's
## hardly ever on its nest, at night (`settled`) it hardly ever leaves it (the owner).
@export var nests_in_trees := false
## Flies about, then lands on its nest on the ground (its `lives_at` area, or the nearest rock
## to its home) and sits on it (`perched_sprite`), like tree nesters do in their tree.
@export var nests_on_ground := false
@export var perched_sprite: Texture2D
@export var fly_seconds := Vector2(60.0, 120.0)
@export var perch_seconds := Vector2(5.0, 10.0)
@export var night_fly_seconds := Vector2(5.0, 10.0)
@export var night_perch_seconds := Vector2(60.0, 150.0)
## Circles over floating litter this close to its home, showing the ranger where it is.
@export var circles_litter := false
@export var circle_range := 420.0
## Can get caught in litter left about (items that entangle): the ranger frees it again.
@export var can_tangle := false

@export_group("Food web")
## Buildings of this id are homes it can settle at (e.g. Otter Habitats); "" = none.
@export var lives_at: StringName
## Grown up, it settles near a member of this group (e.g. "kelp_beds"), not just anywhere.
@export var settles_near: StringName
## Sea urchins it eats a day, from the kelp beds within forage_range of where it lives.
@export var urchins_per_day := 0.0
@export var forage_range := 260.0
## Food it needs around its home to stay (urchins there + kelp_food per healthy bed).
@export var food_needed := 4.0
@export var kelp_food := 3.0

@export_group("Nesting")
## Adults come ashore at night to lay eggs in this kind of building ("" = never nest).
@export var nest_building: StringName
## Days between nests for one animal (in its nesting season, if it has one).
@export var nest_interval_days := 2
## Its nesting season (GameClock.season: "spring"...; "" = all year). Outside it, it nests only
## every `off_season_interval_days` (0 = not at all).
@export var nest_season: StringName
@export var off_season_interval_days := 0
## The same while its island's nesting areas still have room for young: then it nests more often.
@export var room_interval_days := 1
@export var off_season_room_interval_days := 1
## Wild ones that also come ashore to nest each night of its nesting season (NestingNights).
@export var wild_mothers := 0
## Young that hatched here only nest from the next nesting season after they hatched
## (real turtles take many years to start nesting).
@export var nests_from_next_season := false
## Hatchlings from each nest that stay on the island (0 = all that have room); the rest swim
## off into the open ocean, as most real hatchlings do. A storm-hit nest's one hatchling goes too.
@export var stay_per_nest := 0
## In-game days before eggs hatch (they hatch at night). Real green turtle eggs take about two months.
@export var incubation_days := 1.0
## Young that hatch from one nest (a game-sized stand-in for the real clutch): from
## `hatchlings` to `hatchlings_max` (0 = always `hatchlings`).
@export var hatchlings := 3
@export var hatchlings_max := 0
## The same for a nest laid outside its nesting season (0 = no different).
@export var off_season_hatchlings := 0
@export var off_season_hatchlings_max := 0
## Lays eggs (turtles, crocodiles, birds, crabs): a parent can have young again once its last
## eggs have hatched (`incubation_days` after the last young). Otherwise born live: once its
## last baby has grown into the young (teen) stage (half of grow_days). See Births.
@export var lays_eggs := false
## In-game days for a hatchling to grow up (it gets bigger meanwhile; 0 = never). Grown,
## it moves out to its own spot in the island's waters (away from busy boats and other
## adults) and nests itself. Real green turtles take decades; this is game-sized.
@export var grow_days := 2.0
## How far a grown-up wanders around its own spot.
@export var adult_home_radius := 200.0
## Its young's own pictures while growing up: [baby, young] (empty = a smaller picture of the
## grown one). Each stage lasts half of grow_days: fast growers (grow_days 2) are grown on
## their 3rd day, medium (4) on the 5th, slow (6) on the 7th.
@export var young_sprites: Array[Texture2D] = []
## Birds: the young ones flying (from above) and sitting (on the nest) too, [baby, young], drawn
## by tools/make_young_birds.py from the grown bird's own pictures (empty = the young picture).
@export var young_flying_sprites: Array[Texture2D] = []
@export var young_sitting_sprites: Array[Texture2D] = []
## New ones drift in from beyond the island's edge instead of being born there (fish, clams,
## squid: their eggs and larvae drift in the open sea before they settle).
@export var drifts_in := false
@export_multiline var nest_fact: String
## Special situations to photograph it in (the Journal keeps the first photo of each).
@export var moments: Array[PhotoMoment] = []
@export_multiline var hatch_fact: String


## The picture to show it by in the Journal and on cards.
func picture() -> Texture2D:
	return icon if icon else sprite


## Wanders all round its island's waters (drifting a little way at a time), coming back to its
## home area now and then, so the island is alive all round rather than one crowd per area.
## Off for animals that keep to their zone (crocodiles, polar bears) or stay put (clams, seahorses).
@export var roams := false
## How often a roamer heads off somewhere new rather than back towards home (0..1).
@export var roam_share := 0.7

## Wading birds whose legs show the water level (flamingos): ankle-deep and feeding when it's
## right, belly-deep when too high, dry feet when too low (MangroveEcosystem.water_reading).
@export var shows_water_level := false

@export_group("Travel")
## Visits other islands (Travellers): from its home island, spreading one island further along the
## chain every Travellers.DAYS_PER_STEP days, only to these islands (where it really lives), on
## a morning with this chance when both islands are fully healthy (none below 70 %, rising from
## there: Travellers.chance); the first time on an island, its people say they saw it
## (`travel_news`, "{from}" = its home island).
@export var travel_home: StringName
@export var travels_to: PackedStringArray = []
@export var travel_chance := 0.0
@export_multiline var travel_news: String

@export_group("Seeds")
## Brings seeds of a tree from one island to another (Travellers.spread_seeds): while it's on
## `seeds_to` and `seeds_from` is healthy (70 %), a morning may see a young `seeds_tree` sprout
## there (with `seeds_chance`), up to `seeds_max` of them; the first time, the island's people
## say so (`seeds_news`).
@export var seeds_tree: BuildingData
@export var seeds_from: StringName
@export var seeds_to: StringName
@export var seeds_max := 6
@export var seeds_chance := 0.4
@export_multiline var seeds_news: String


## Its name on buttons: short_name, or display_name.
func button_name() -> String:
	return short_name if short_name != "" else display_name
