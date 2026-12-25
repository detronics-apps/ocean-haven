# The storybook: how BlueHaven tells its story

The plan the owner chose (version B, "The storybook"). Rules for anyone writing a line or a scene.

## How people talk

- **Two short sentences a bubble.** One thought. A seven-year-old reads it out loud.
- **One real detail** beats any adjective: "He used to bring us soup", not "he was always kind".
- **Nobody says the lesson.** No "everything is connected", no "every animal matters". The player
  works it out, or doesn't.
- **Nobody knows they're in a game.** No menus, buttons or percentages in anyone's mouth (the goal
  line may say "tap Make").
- **They answer what you said.** `"> A rock? | Treasure!"` is followed by `"< answer to the first |
  answer to the second"`. `tests/test_story.gd` fails if an answer is missing.
- **They have lives.** They're wrong sometimes, they argue (Rosa and Samuel), they feel guilty (Bram).
- Hints only come from hint-givers; objective-givers ask, and may send the ranger to them.

| Who | How they sound |
|---|---|
| Maya | Thinks out loud, counts everything, corrects herself |
| Tom | Dry, short, never excited. Changes the subject when it gets personal |
| Finn | Talks fast, runs on, goes quiet when it matters. Sold urchins the boom year and never asked why |
| Ines | Feeds you first. Bossy and kind; everything is a kitchen |
| Rosa | Blunt and proud, no compliments, softer than she lets on. Argues with Samuel |
| Samuel | Slow. Starts with a saying, then spoils it. Teases Rosa |
| Kai | A tinkerer with half-finished inventions, who admits what broke |
| Leilani | Whispers and points, as if she's under water |
| Imani | A calm pilot with a checklist, then suddenly delighted |
| Bram | Few words. Leaves the hard part out, until the net |
| Sanna | Exact, says what she doesn't know, drier than she looks |
| Erik | Reads from his notebook; a weather report for everything |

## The threads

- **The empty line.** Maya and her mum counted turtles: 41, 36, 22, 9, 3. The game is the next number: once Maya has
  told her mum, the ranger's own count goes on the line under her 3 (`next_line`).
- **Maya's mum.** Heard about from the first minute, seen once: she comes for Ocean Day (and stays "one night", then
  turns up again now and then). Tom lent Maya his spare bed weeks before; Maya won't say who for.
- **What's changed in the ranger.** Each of the twelve notices one small thing about them, once (`changed` topics):
  something they saw, never praise.
- **The lantern.** Once six turtles are back, Tom lets slip that he watched a woman and a little
  girl with a lantern on his beach, years ago (`tom/lantern`). Then Maya can tell the rest
  (`maya/lantern_back`: "He used to bring us soup").
- **Bram's net.** The net round the first turtle was his. When he's told, his scene plays. The opening
  shows that night without saying whose boat it was (the owner: suspense, and later empathy: the crew
  had to get home, nobody could have gone back). Nobody is seen on board; the hook on the bow and on the
  net's tag is there for whoever looks. Never name Bram or the Hook before he does.
- **Everyone's want** comes true because of something the ranger did (`PersonData.want`).

- **What they're all keeping quiet.** Ocean Day, when the season clock has gone all the way round. Nobody
  explains it. From spring they let things slip (`party_...` topics, `aside` + `slip`: after any news or
  tip, one a day each), in winter it gets harder to hide, and things go up on the beach. Never say
  "Ocean Day", "party" or "badge" before the day (`tests/test_ocean_day.gd` checks).
- **Somewhere further on.** Each hint-giver has noticed something from an island not found yet (Ines:
  a light on the cold side; later, Bram's lighthouse, dark until the ranger mends its lamp). Never its name, never how many there are.

A secret that can't wait is a topic with `aside` + `once`: said after whatever else they had to say,
as soon as its `when` holds.

## The scenes

`data/story/*.tres` (StoryData, its pages StoryPage), shown by StoryScreen, painted by StoryStage. Under
a minute each, one or two sentences a page, always skippable, all of them in the Journal afterwards
as a strip of film ("The story so far": the ones to come blacked out, no name). Never a gameplay fact that
isn't said elsewhere. An island's closing page comes right after its opening one on the strip, with the ranger's own picture.

| Scene | When | Pages |
|---|---|---|
| `opening` | A new game, before the ranger is made | A film (`StoryPage.film`, 18 seconds, no words, plays by itself): a black sea and a lighthouse, its beam coming past · lightning, thunder and rain all at once · across to the boat, its net tearing loose · the net going down into the dark · (jump cut, `StoryPage.cut`) from there on pages to read, how Maya got the ranger here: the beach by lantern, Maya and her mum counting turtles · the notebook · the beach now · her letter |
| `arrival` | After the ranger is made | A film (11 seconds, no words): the ranger the player just made rows in from the open sea at first light, past the litter, to the lighthouse · Chapter One, The empty page |
| `chapter_<island>` | The first time an island is found | One page: chapter number (the order found), title, a line from someone there |
| `healed_<island>` | After a talk there, once the island is at 70 % and its discovery is on the ships (People._close_chapter; Fleet flag of the same name; not the Starting Island) | "The end of Chapter Two": how it looked when the ranger came, fading into the ranger's own picture of it now (Journal.take_healed_picture), and what someone there says about it |
| `next_line` | After Maya has told the ranger what the ten turtles mean to her (her wish come true) | The notebook's empty line, filled in with the ranger's own number of turtles under her 3 · counting them again by lantern, and Tom with soup |
| `ocean_day` | The full year, on the Starting Island | Friends coming ashore · Maya's mum · the lanterns · Tom's speech · the lantern for the boat |
| `bram_net` | After Bram hears about the tag (`TalkTopic.scene`) | The storm · the net in the dark · its way across the chart · the turtle freed |

A new page: a picture is a function `_name()` in `scripts/ui/story_stage.gd` (480 x 300, the game's own
sprites at twice their size), then a StoryPage with `picture = &"name"`. A chapter picture
(`chapter:<island>`) needs nothing: it looks slowly over the island's start picture (`look` sets where).

Every new scene needs its frame for that strip: a line in `tools/make_scene_stills.gd` if the default moment isn't its
best, then run it. The frame must not give the scene away (the last one is a lantern on a boat at night: no flags, no party).

**Nobody stands in the sea, and no boat lies on the sand** (the owner), in a scene or in the game. A picture
that puts people on a photographed beach (`_beach`, `Backdrop`) looks up where its sand is;
`tests/test_story.gd` checks every page second by second with everyone invited, `tests/test_ocean_day.gd`
the real party and every visitor.

**The art is a placeholder**, made to be replaced by the owner's own at the same size, in
`assets/ui/story/`:

| Picture | Size | Made by |
|---|---|---|
| `beach`, `arrival`, `arrival_wide` | 480 x 300, the wide one 960 x 540 (the view travels over it) | `tools/make_story_pictures.gd` (the real island, photographed at a fixed spot; run it with a window) |
| `trawler` | 230 x 170 | `tools/make_story_art.py` |
| `net` (with its tag) | 130 x 104 | same |
| `desk`, `chart` | 480 x 300 | same |
| `notebook` | 400 x 272 | same (the words and tallies are written by the game) |
| `letter` | 270 x 284 | same (the game writes the words) |
| `pencil` | 90 x 14 | same |

Not built (offered, not picked): a night scene for the first nest, postcards home, the Reef's and
the Polar Ocean's two people disagreeing more (the owner: leave it out).
