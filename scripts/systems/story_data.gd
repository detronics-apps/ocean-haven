class_name StoryData
extends Resource
## A story scene (data/story/): a few pages of a picture book (StoryScreen shows them, StoryStage
## paints them). They hold the game for well under a minute, can always be skipped, and can be read again
## from the Journal. Scenes tell the story of the people; facts stay in the Journal.

@export var id: StringName
## In the Journal's "The story so far".
@export var title: String
@export var pages: Array[StoryPage] = []
