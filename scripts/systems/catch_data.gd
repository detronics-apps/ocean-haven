class_name CatchData
extends Resource
## Something that can come up while fishing (data/fishing/; Fishing): a fish to eat or let go, a hint
## found once that adds a line to a note on the Clue Board (that note's `evidence` asks for its flag),
## or a little bag of coins. Only common fish that people have always eaten: never a protected kind, nor one the
## islands' own animals live on.

@export var id: StringName
@export var display_name: String
@export_enum("fish", "clue", "coins") var kind := "fish"
@export var picture: Texture2D
## A fish: the Journal's short, accurate fact. A hint: what it says, held up (one short line).
@export_multiline var fact: String
## The islands (region ids) it comes up on.
@export var islands: Array[StringName] = []
## It can only come up once all of these hold (People.check).
@export var when: PackedStringArray = []


## The Fleet flag that says it has been found.
func flag() -> StringName:
	return StringName("caught_%s" % id)
