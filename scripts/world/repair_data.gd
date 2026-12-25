class_name RepairData
extends Resource
## Something on an island that's broken when the ranger gets there and can be mended once, for good,
## or that's missing and can be built once (new_thing: the well)
## (data/repairs/; the owner's idea: the ranger is a little helper). Never in the Make menu: the
## island's hint-giver tells about it (a topic that `marks` asked_flag()), then the thing itself offers
## one "Fix" (or "Build") button (RepairSpot), also before anybody has told the ranger. Being broken never holds anything back.

@export var id: StringName
@export var region: StringName
## Who tells the ranger about it (a PersonData id).
@export var person: StringName
## "Old well" (the line above the buttons) and "well" (the button: "Fix well").
@export var display_name: String
@export var short_name: String
@export var wood := 2
@export var funding := 20
## Where it is, world pixels: what's further down the screen is in front.
@export var spot: Vector2
## Not broken but missing: nothing's there at all until the ranger builds it, once (the well: the owner).
@export var new_thing := false
## Its pictures, on the same canvas (tools/draw_buildings.py, twice the pixels), its top left this far
## from `spot` (a new_thing has no broken one). Both empty: something of a person's place (PersonData.mended_by: Bram's lamp).
@export var broken: Texture2D
@export var mended: Array[Texture2D] = []
@export var offset: Vector2
## Mended pictures one after another, this many a second (the weather mast's cups).
@export var turns_a_second := 5.0
## A walkway lies flat: under whoever walks on it (-1).
@export var layer := 0
## Nothing can be built on these tiles, dug or filled.
@export var takes: Array[Vector2i] = []
## Water tiles the ranger can walk on once it's mended.
@export var deck: Array[Vector2i] = []
## No boat may be in here while it's mended: it would be shut in behind the deck.
@export var keep_clear: Rect2i
## A well: its bucket and where it hangs, from the picture's top left; and where the island's people
## stand to fetch water (Person).
@export var bucket: Texture2D
@export var bucket_at: Vector2
@export var fetch_from: Array[Vector2] = []
## It goes round once it's mended (Pontoon): about where it stops, one island after another, world
## pixels (it looks for the nearest place to lie there), how fast, pixels a second, and how long it
## lies at each, seconds.
@export var stops: Array[Vector2] = []
@export var speed := 50.0
@export var waits := 7.0


func asked_flag() -> StringName:
	return StringName("asked_%s" % id)


func mended_flag() -> StringName:
	return StringName("mended_%s" % id)


static func all() -> Array[Resource]:
	return DataFiles.load_all("res://data/repairs")
