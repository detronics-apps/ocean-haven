class_name IslandHealth
## Each island's health, 0..1 (its Ocean Impact): the weighted average of its
## RegionData.health factors — how clean its waters are and how many healthy animals
## live there (100 % = no litter in reach, no hurt or caught animals, fully populated). Islands without factors have no health yet (-1). Ground colours follow it
## (see tint), from muted when damaged to vibrant when healthy.

## Ground colour at 0 health (muted grey-blue); healthy ground shows its own colours.
const DAMAGED_TINT := Color(0.66, 0.7, 0.78)


## `region`'s health 0..1, or -1 if it has no health factors yet.
static func of(tree: SceneTree, region: RegionData, projected := {}) -> float:
	if region.health.is_empty():
		return -1.0
	var total := 0.0
	var weights := 0.0
	var scale := 1.0
	for factor: HealthFactor in region.health:
		if factor.scales_all:
			scale *= lerpf(factor.scale_floor, 1.0, score(tree, region, factor, projected))
			continue
		total += score(tree, region, factor, projected) * factor.weight
		weights += factor.weight
	return total / weights * scale * oil_scale(tree, region) if weights > 0.0 else -1.0


## Oil on an island's water hurts all of it (the owner: after a spill, 20-30 %, back up as it's
## cleaned): each patch takes OIL_EACH off, down to OIL_FLOOR of its health at most.
const OIL_EACH := 0.05
const OIL_FLOOR := 0.25


static func oil_scale(tree: SceneTree, region: RegionData) -> float:
	var oil := 0
	for d: Node2D in tree.get_nodes_in_group("debris"):
		if d.item.id == &"oil_patch" and not d.is_queued_for_deletion() and Regions.nearest(d.global_position) == region:
			oil += 1
	return maxf(OIL_FLOOR, 1.0 - OIL_EACH * oil)


## The factors holding `region`'s health back, the one costing most first (each costs at
## least 1 %).
static func weakest(tree: SceneTree, region: RegionData) -> Array[HealthFactor]:
	var weights := 0.0
	for factor: HealthFactor in region.health:
		if not factor.scales_all:
			weights += factor.weight
	var losses := {}
	for factor: HealthFactor in region.health:
		var value := score(tree, region, factor)
		var loss := (1.0 - lerpf(factor.scale_floor, 1.0, value)) if factor.scales_all \
			else (1.0 - value) * factor.weight / maxf(weights, 0.001)
		if loss > 0.01:
			losses[factor] = loss
	var list: Array[HealthFactor] = []
	list.assign(losses.keys())
	list.sort_custom(func(a: HealthFactor, b: HealthFactor) -> bool: return losses[a] > losses[b])
	return list


## Whether a building with this id exists anywhere.
static func built(tree: SceneTree, id: StringName) -> bool:
	return tree.get_nodes_in_group("buildings").any(func(b: Node) -> bool: return b.data.id == id)


## How far along one factor is, 0..1.
static func score(tree: SceneTree, region: RegionData, factor: HealthFactor, projected := {}) -> float:
	var amount := float(maxi(factor.amount, 1))
	match factor.kind:
		&"eco":  # the island's ecosystem scores it (e.g. the Mangrove Coast's water)
			var eco := ecosystem(tree, region)
			return eco.eco_score(factor, projected) if eco else 0.0
		&"clean":
			return clampf(1.0 - count(tree, region, factor) / amount, 0.0, 1.0)
		&"help", &"kelp":
			return clampf(count(tree, region, factor, projected) / amount, 0.0, 1.0)
		&"animals":
			var n := count(tree, region, factor, projected)
			if factor.too_many > 0 and n > factor.too_many:  # one species crowding out the rest
				return clampf(1.0 - float(n - factor.too_many) / factor.too_many, 0.0, 1.0)
			return clampf(n / amount, 0.0, 1.0)
		&"balance":
			var eco := ecosystem(tree, region)
			if not eco:
				return 0.0
			# In balance: up to `amount` urchins a bed (none at twice that), and at least a few
			# (a healthy forest keeps some).
			var beds: int = maxi(eco.beds().size(), 1)
			var urchins: float = projected.get("urchins", eco.urchin_amount())
			var not_too_many := clampf(2.0 - urchins / beds / amount, 0.0, 1.0)
			# Fewer than 0.2 a bed: each time they fall tenfold, the score falls to nothing.
			var some := clampf(1.0 + log(maxf(urchins / beds, 0.0001) / 0.2) / log(10.0), 0.0, 1.0)
			return minf(not_too_many, some)
	return 0.0


## The island's own ecosystem node (e.g. the Kelp Forest's), or null.
static func ecosystem(tree: SceneTree, region: RegionData) -> Node:
	for eco: Node in tree.get_nodes_in_group("ecosystems"):
		if eco.region_id == region.id:
			return eco
	return null


## The raw number behind a factor: litter pieces about, times helped, animals living there.
static func count(tree: SceneTree, region: RegionData, factor: HealthFactor, projected := {}) -> int:
	if factor.kind == &"kelp" and projected.has("kelp"):
		return projected.kelp
	if factor.kind == &"animals" and projected.has(factor.target):
		return projected[factor.target]
	match factor.kind:
		&"eco":
			var eco := ecosystem(tree, region)
			return roundi(eco.eco_count(factor.target, projected)) if eco else 0
		&"clean":
			# (plain loops, the quick checks first: every animal and piece of litter, for every
			# island, every couple of seconds)
			var litter := 0
			for d: Node2D in tree.get_nodes_in_group("debris"):
				# Only litter the rowboat can reach counts (drifting litter further out doesn't).
				if Regions.in_reach(region, d.global_position) and not d.is_queued_for_deletion() \
						and (d.item.id == factor.target if factor.target != &"" else d.item.is_litter) \
						and Regions.nearest(d.global_position) == region:
					litter += 1
			return litter
		&"help":
			return Journal.helped_count(factor.target)
		&"kelp":  # the kelp's condition, in percent
			var eco := ecosystem(tree, region)
			return roundi(eco.kelp_health() * 100.0) if eco else 0
		&"balance":  # urchins on the island
			var eco := ecosystem(tree, region)
			return eco.urchin_total() if eco else 0
		&"animals":
			var animals := 0
			for a: Node2D in tree.get_nodes_in_group("animals"):
				# Healthy residents only: hurt or caught ones count again once helped, and a
				# visiting dolphin (dolphin tracking) is only passing through.
				if a.data.id == factor.target and not a.leaving and not a.injured and not a.tangled \
						and not a.visiting and Regions.nearest(a.global_position) == region:
					animals += 1
			return animals
	return 0


## "Litter in the water: 4" / "Turtles living here: 3 / 6" / "Turtles living here: 18
## (6 for full health)" for the Journal: animals are counted in full, not capped.
static func describe(tree: SceneTree, region: RegionData, factor: HealthFactor) -> String:
	if factor.kind == &"eco":
		var eco := ecosystem(tree, region)
		return eco.eco_describe(factor) if eco else factor.text
	var n := count(tree, region, factor)
	if factor.kind == &"clean":
		return "%s: %s" % [factor.text, "none" if n == 0 else str(n)]
	if factor.kind == &"kelp":
		return "%s: %d%% (%d%% for full health)" % [factor.text, n, factor.amount]
	if factor.kind == &"balance":
		var eco := ecosystem(tree, region)
		var beds := maxi(eco.beds().size(), 1) if eco else 1
		var state := "too many" if float(n) / beds > factor.amount else ("almost none left" if n < beds * 0.1 else "in balance")
		return "%s: %d urchins, %s (up to %d a bed is healthy)" % [factor.text, n, state, factor.amount]
	if factor.kind == &"animals" and factor.too_many > 0 and n > factor.too_many:
		return "%s: %d (too many: more than %d crowd out the rest)" % [factor.text, n, factor.too_many]
	if factor.kind == &"animals" and n >= factor.amount:
		return "%s: %d (%d for full health)" % [factor.text, n, factor.amount]
	return "%s: %d / %d" % [factor.text, mini(n, factor.amount), factor.amount]


## Where `region`'s health is heading if the ranger leaves everything as it is: its
## ecosystem's settled state (islands without one: as it is now).
static func heading(tree: SceneTree, region: RegionData) -> float:
	var eco := ecosystem(tree, region)
	if eco and eco.has_method("project") and Regions.is_discovered(region):
		return of(tree, region, eco.project())
	return of(tree, region)


## Colours every island's ground and the trees on it by its health (`health_of`: region -> health, if already worked out).
static func tint(tree: SceneTree, health_of := {}) -> void:
	var colours := {}
	for ground: TileMapLayer in tree.get_nodes_in_group("ground"):
		var middle := ground.to_global(ground.map_to_local(ground.get_used_rect().get_center()))
		var region := Regions.nearest(middle)
		var health: float = health_of[region] if health_of.has(region) else of(tree, region)
		ground.modulate = Color.WHITE if health < 0.0 else DAMAGED_TINT.lerp(Color.WHITE, health)
		colours[region] = ground.modulate
	for plant: PalmTree in tree.get_nodes_in_group("trees"):  # (else they stand out bright on a damaged island)
		plant.get_node("Sprite2D").modulate = colours.get(Regions.nearest(plant.global_position), Color.WHITE)
