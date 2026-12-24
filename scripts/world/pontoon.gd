class_name Pontoon
extends RepairSpot
## A pontoon that goes round by itself once it's mended (RepairData.stops: Leilani's, in the Reef's
## lagoon; the owner's idea): it drifts slowly from one sand island to the next, lies there a few
## seconds and goes on, round and round. The ranger walks on and off and is carried along, so nobody is
## ever stuck on an island without a boat; the island's people ride it now and then too (Person).
## Always on the water, never over the sand: where it lands and the way there are worked out from the
## ground as it is now, so new sand, docks or buildings in the lagoon only send it round.

## The boards, from its position; its floats show this far below their front edge.
const DECK := Rect2(-32, -21, 64, 21)
const FLOATS := 10.0
## How far round a stop it looks for a place to land, tiles.
const LOOK_ROUND := 5
## Finding the way round something: points this far apart, and this much room round the straight way.
const STEP := 16.0
const ROOM := 6 * Terrain.TILE
## A boat being sailed (or a patrol boat) this close ahead: it waits. Empty ones it nudges aside.
const GIVE_WAY := 18.0
## Boats can't sail over it (their own collision layer: animals swim underneath).
const SOLID := 32
## Going past a corner of land it may brush it by this much, pixels.
const BRUSH := 2.0
## Nowhere to go: it tries again after this long, seconds.
const TRY_AGAIN := 5.0

## The stop it's on its way to (or will leave for).
var _next := 0
## The way there, and seconds left lying where it is.
var _route := PackedVector2Array()
var _wait := 0.0
var _gone := 0.0
var _cells := Rect2i()
var _look := 0.0
var _under: Array[Debris] = []
## Water cells looked up for the way being worked out (true: free).
var _known := {}


func _ready() -> void:
	super()
	add_to_group("pontoons")
	var solid := StaticBody2D.new()
	solid.collision_layer = SOLID
	solid.collision_mask = 0
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	(shape.shape as RectangleShape2D).size = DECK.size + Vector2(0, FLOATS)
	shape.position = DECK.get_center() + Vector2(0, FLOATS / 2.0)
	solid.add_child(shape)
	add_child(solid)
	_wait = data.waits


## The one the ranger could step onto from `point`, or is on (null: none near).
static func near(tree: SceneTree, point: Vector2, within := 48.0) -> Pontoon:
	for one: Pontoon in tree.get_nodes_in_group("pontoons"):
		if one.is_mended() and DECK.grow(within).has_point(point - one.global_position):
			return one
	return null


## Whether `point` is on its boards (or on its float's edge, stepping over to the sand in front).
func holds(point: Vector2) -> bool:
	var at := point - global_position
	return DECK.grow(1.0).has_point(at) or (absf(at.x) <= DECK.end.x and at.y > 0.0 and at.y <= FLOATS + 3.0
		and Terrain.walkable(get_tree(), Vector2(point.x, global_position.y + FLOATS + 3.0)))


func cells() -> Array[Vector2i]:
	if not is_mended():
		return data.takes
	var list: Array[Vector2i] = []
	var covered := _covers(global_position)
	for x in range(covered.position.x, covered.end.x):
		for y in range(covered.position.y, covered.end.y):
			list.append(Vector2i(x, y))
	return list


# --- Going round ---

func _physics_process(delta: float) -> void:
	if not is_mended():
		return
	_look -= delta
	if _look <= 0.0:
		_look = 0.25
		_slide_under()
	if _wait > 0.0:
		_wait -= delta
		return
	if _route.is_empty():
		if not _someone_crossing():
			_set_off()
		return
	var way := (_route[0] - global_position).normalized()
	if _boat_ahead(way, delta):
		return
	var left := global_position.distance_to(_route[-1])  # (gently off, gently in)
	var to := global_position.move_toward(_route[0], minf(data.speed, 8.0 + 1.5 * minf(_gone, left)) * delta)
	if _covers(to, BRUSH) != _cells:
		_known.clear()
		if not _fits(to, BRUSH):  # (something's come up in the way: another way, or another island)
			_route.clear()
			_wait = 1.0
			return
		_cells = _covers(to, BRUSH)
	_gone += to.distance_to(global_position)
	_carry(to - global_position)
	if global_position.distance_to(_route[0]) < 0.1:
		global_position = _route[0]
		_route.remove_at(0)
		if _route.is_empty():
			_next = (_next + 1) % data.stops.size()
			_wait = data.waits


## Off to the next island it can get to.
func _set_off() -> void:
	_known.clear()
	for i in data.stops.size():
		var stop := (_next + i) % data.stops.size()
		var place := landing(stop)
		if place.is_empty() or global_position.distance_to(place.at) < 1.0:
			continue
		var way := _way_to(place.at)
		if way.is_empty():
			continue
		_next = stop
		_route = way
		_gone = 0.0
		_cells = _covers(global_position, BRUSH)
		return
	_wait = TRY_AGAIN


## With everyone and everything on it.
func _carry(by: Vector2) -> void:
	var ranger := ControlledBody.active(get_tree()) as Player
	if ranger and holds(ranger.global_position) and not Terrain.walkable(get_tree(), ranger.global_position):
		var at := ranger.global_position - global_position
		ranger.global_position += by + Vector2(0, minf(DECK.end.y - 1.0 - at.y, 0.0))  # (off the float's edge, onto the boards)
		get_tree().call_group("fishing", "carried", by)
	for someone: Person in get_tree().get_nodes_in_group("people"):
		if someone.aboard == self:
			someone.global_position += by
	global_position += by


## Somebody getting on or off: it waits for them.
func _someone_crossing() -> bool:
	return get_tree().get_nodes_in_group("people").any(func(p: Person) -> bool: return p.crossing == self)


func _boat_ahead(way: Vector2, delta: float) -> bool:
	var room := Rect2(DECK.position, DECK.size + Vector2(0, FLOATS)).grow(GIVE_WAY)
	for boat: Boat in get_tree().get_nodes_in_group("boat"):
		var from := boat.global_position - global_position
		if not room.has_point(from):
			continue
		if not boat.controlled:
			var side := way.orthogonal() * (1.0 if way.orthogonal().dot(from) >= 0.0 else -1.0)
			boat.move_and_collide((from.normalized() + side).normalized() * data.speed * 1.2 * delta)
		elif way.dot(from) > 0.0:
			return true
	return get_tree().get_nodes_in_group("busy_boats").any(func(b: PatrolBoat) -> bool:
		var from := b.hull_position() - global_position
		return room.has_point(from) and way.dot(from) > 0.0)


## Floating litter goes under it, as the animals do (a few times a second: it's a lot of litter).
func _slide_under() -> void:
	for piece in _under:
		if is_instance_valid(piece):
			piece.z_index = 0
	_under.clear()
	var over := Rect2(DECK.position, DECK.size + Vector2(0, FLOATS)).grow(10.0)
	for piece: Debris in get_tree().get_nodes_in_group("debris"):
		if piece.floating and over.has_point(piece.global_position - global_position):
			piece.z_index = Animal.SWIMMING_Z
			_under.append(piece)


# --- Where it can lie, and the way there ---

## Where it lies at a stop: {"at": its place, "land": the middle of the tile people step onto}, the
## nearest to the stop's spot with water under all of it and land along one side (empty: none).
func landing(stop: int) -> Dictionary:
	var hint := data.stops[stop]
	var middle := Terrain.cell_of(hint)
	var best := {}
	var best_d := INF
	for x in range(-LOOK_ROUND, LOOK_ROUND + 1):
		for y in range(-LOOK_ROUND, LOOK_ROUND + 1):
			var land := Terrain.centre_of(middle + Vector2i(x, y))
			if not Terrain.walkable(get_tree(), land):
				continue
			for at: Vector2 in [land + Vector2(16, -16 - FLOATS), land + Vector2(-16, -16 - FLOATS),  # (land in front, behind, and at either end)
					land + Vector2(16, 16 - DECK.position.y), land + Vector2(-16, 16 - DECK.position.y),
					land + Vector2(16 + DECK.end.x, 10), land + Vector2(-16 - DECK.end.x, 10)]:
				var d := at.distance_to(hint)
				if d < best_d and _fits(at):
					best_d = d
					best = {"at": at, "land": land}
	return best


## Whether it lies at stop `stop` now, long enough to get on or off.
func lies_at(stop: int) -> bool:
	return is_mended() and _route.is_empty() and _wait > 2.0 and (_next + data.stops.size() - 1) % data.stops.size() == stop


## A place on the boards for one of the island's people, out of the ranger's way (world).
func place_aboard(who: Person) -> Vector2:
	var taken := get_tree().get_nodes_in_group("people").any(func(p: Person) -> bool:
		return p != who and p.aboard == self and p.global_position.x < global_position.x)
	return global_position + Vector2(20.0 if taken else -20.0, -8.0)


func _way_to(to: Vector2) -> PackedVector2Array:
	if _clear(global_position, to):
		return PackedVector2Array([to])
	var area := Rect2(global_position, Vector2.ZERO).expand(to).grow(ROOM)
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, Vector2i((area.size / STEP).ceil()))
	grid.cell_size = Vector2(STEP, STEP)
	grid.offset = area.position
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var ends := [Vector2i(-1, -1), Vector2i(-1, -1)]  # (the nearest free points it can reach from both ends)
	var far := [INF, INF]
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var id := Vector2i(x, y)
			var at := grid.get_point_position(id)
			if not _fits(at):
				grid.set_point_solid(id)
				continue
			for i in 2:
				var d: float = at.distance_to([global_position, to][i])
				if d < far[i] and d < STEP * 3.0 and _clear(at, [global_position, to][i]):
					far[i] = d
					ends[i] = id
	if ends[0].x < 0 or ends[1].x < 0:
		return PackedVector2Array()
	var points := grid.get_point_path(ends[0], ends[1])
	if points.is_empty():
		return points
	points.append(to)
	var way := PackedVector2Array()  # (as straight as it goes)
	var from := global_position
	var i := 0
	while i < points.size():
		var on := i
		while on + 1 < points.size() and _clear(from, points[on + 1]):
			on += 1
		way.append(points[on])
		from = points[on]
		i = on + 1
	return way


func _clear(from: Vector2, to: Vector2) -> bool:
	var parts := maxi(ceili(from.distance_to(to) / 2.0), 1)
	for i in range(1, parts + 1):
		if not _fits(from.lerp(to, float(i) / parts)):
			return false
	return true


## The tiles under it when it's `at`.
func _covers(at: Vector2, but := 0.5) -> Rect2i:
	var from := Terrain.cell_of(at + DECK.position + Vector2(but, but))
	return Rect2i(from, Terrain.cell_of(at + DECK.end + Vector2(-but, FLOATS - but)) - from + Vector2i.ONE)


func _fits(at: Vector2, but := 0.5) -> bool:
	var covered := _covers(at, but)
	for x in range(covered.position.x, covered.end.x):
		for y in range(covered.position.y, covered.end.y):
			var cell := Vector2i(x, y)
			if not _known.has(cell):
				_known[cell] = _open(cell)
			if not _known[cell]:
				return false
	return true


## Water with nothing on it.
func _open(cell: Vector2i) -> bool:
	var at := Terrain.centre_of(cell)
	return Terrain.at(get_tree(), at) == "water" and not Terrain.walkable(get_tree(), at) \
		and not get_tree().get_nodes_in_group("buildings").any(func(b: Building) -> bool: return b.visible and b.rect().has_point(cell))


# --- Saved ---

func to_dict() -> Dictionary:
	return {"at": [global_position.x, global_position.y], "next": _next, "wait": maxf(_wait, 0.0)}


func restore(saved: Dictionary) -> void:
	_route.clear()
	_wait = float(saved.get("wait", data.waits))
	_next = clampi(int(saved.get("next", 0)), 0, data.stops.size() - 1)
	var at: Array = saved.get("at", [])
	global_position = Vector2(at[0], at[1]) if is_mended() and at.size() == 2 else data.spot
