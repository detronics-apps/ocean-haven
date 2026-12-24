class_name CatchData
extends Resource
## Something that can come up on Tom's rod (data/fishing/): a fish to eat or let go, or an old thing
## found once in the little pond (Fishing; listed in the Journal). Only common fish that people
## have always eaten: never a protected kind.

@export var id: StringName
@export var display_name: String
@export_enum("fish", "treasure") var kind := "fish"
@export var picture: Texture2D
## Said as it comes up out of the water.
@export_multiline var note: String
## The Journal's short, accurate fact.
@export_multiline var fact: String
## It can only come up once all of these hold (People.check).
@export var when: PackedStringArray = []


## The Fleet flag that says it has been found.
func flag() -> StringName:
	return StringName("caught_%s" % id)
