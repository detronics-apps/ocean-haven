class_name TalkTopic
extends Resource
## One thing a person can talk about (PersonData.topics). Which topic they bring up is worked
## out from the game as it is now (`when`), never from earlier talks, so a save from far into
## the game meets everyone where it is.
##
## A topic with an `objective` is a question: asking it gives the ranger that objective (a
## moment after the talk). Objective-givers ask their questions in order; one the ranger has
## got past (it, or a later one, is done) is skipped.

@export var id: StringName
## Conditions that must all hold (People.check), e.g. "!built:turtle_protection_area",
## "animals:green_turtle>=3", "flag:wreck_found", "nests>=1".
@export var when: PackedStringArray = []
## What they say. A line starting with "> " is the ranger's reply: 2 options to pick from,
## split by "|" ("> A rock? | Treasure!"). The line after it, starting with "< ", is their answer
## to each ("< That's what I said. | I was hoping you'd say that."); the rest fits either.
## "{name}" is the ranger's name, "{count:green_turtle}" how many there are on the island now.
@export var lines: PackedStringArray = []
## Said instead of `lines` when these conditions all hold: the ranger has already done what the
## talk leads up to (been out in a boat, cleared the litter...), so nobody asks as if they hadn't.
@export var instead_when: PackedStringArray = []
@export var instead: PackedStringArray = []
## The question's objective (null = just a talk: a hint, a story, a reaction).
@export var objective: ObjectiveGoal
## Said when the ranger comes back with the objective done.
@export var thanks: PackedStringArray = []
## Said while it isn't done yet.
@export var reminder: PackedStringArray = []
## Said instead of the reminder when these conditions hold (e.g. the ranger looked in the Build
## menu but hasn't built it: they're sent to someone who can help).
@export var stuck_when: PackedStringArray = []
@export var stuck: PackedStringArray = []
## Only ever told once (a story).
@export var once := false
## Said after whatever else they had to say, as soon as `when` holds, once (with `once`): things
## that shouldn't wait for a quiet moment (Tom and the woman with the lantern).
@export var aside := false
## An aside that can wait: said after any news, wish or tip, one a day each (what people let slip
## about Ocean Day, and what they've heard of islands not found yet).
@export var slip := false
## A story scene (data/story/) that plays when the talk ends (Bram's net).
@export var scene: StringName
## Said at the end of every talk while `when` holds, after what they had to say (Bram's next step
## to see the giant squid: the owner wanted to go back again and again for it).
@export var every_time := false
## A Fleet flag marked once it's been told or asked (e.g. "tracks_noticed": the ranger now sees
## tracks; "bags_asked": the research it needs is offered now).
@export var marks: StringName
## A prediction ("predict, then watch"): the ranger's reply to its question is kept as their
## guess, and once these conditions hold the person tells what really happened (`outcome`),
## next to the guess in the Journal. No score: it's about watching.
@export var outcome_when: PackedStringArray = []
@export var outcome: String
