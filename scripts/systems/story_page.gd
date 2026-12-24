class_name StoryPage
extends Resource
## One page of a story scene (StoryData): a living picture and a few words.

## The picture: a StoryStage painting ("beach_then", "storm"...), or "chapter:kelp_forest" for a slow
## look over that island as it is when the ranger first gets there.
@export var picture: StringName
## A chapter's look over the island goes from the first of these places to the second (positions in
## the world). Empty: from where the ranger lands to one of its people.
@export var look: PackedVector2Array = []
## A chapter's title, over the words ("" = none).
@export var title: String
## The words: short, a page is read by a seven-year-old. "{name}" is the ranger's name.
@export_multiline var text: String
## Who says them (PersonData id), or empty: the storyteller.
@export var who: StringName
## A film: it plays by itself for this many seconds, filling the screen: no words, nothing to tap but
## Skip (0: a page to read).
@export var film := 0.0
## Comes up at once, bright, not out of the dark: a jump cut (from the net going down to the letter).
@export var cut := false
## A sound as the page turns (Sound), e.g. "thunder".
@export var sound: StringName = &"page"
