# BlueHaven — Rules for building an island

Learned from the corrections made while building the Starting Island and the Kelp Forest.
Read this (with `CLAUDE.md` and `docs/MASTER_PLAN.md`) **before designing or coding a new
island**, so each island is right from the start instead of fixed afterwards.

**Every island is its own game.** Each has one lesson about the ocean and how people can
protect it, and a mechanic built around that lesson (Starting Island: human impact and
cleanup; Kelp Forest: a food web in balance; Mangrove Coast: water flow and connectivity).
Don't reskin the last island with new animals and plants. The rules below are the shared
foundations the mechanics sit on, not the mechanics themselves.

---

## 1. Process: design first, then build

1. **Write the island's design in MASTER_PLAN and check it with the user before coding.** It
   covers:
   - the lesson and the core loop;
   - every species' role (and which can run away);
   - buildings and their 3 levels;
   - missions, each as research → action;
   - the rare event, the objective and its discovery;
   - the health factors and their range;
   - the starting state;
   - the cross-island link.
2. **Simulate before shipping.** Write a throwaway headless script that plays several
   strategies for ~6 in-game days and prints health each day. At minimum:
   - do nothing;
   - the balanced way (at least two different balanced setups);
   - overbuilding;
   - one species running away;
   - litter left about.

   Check the numbers against section 4. Delete the script afterwards.
3. **Every new feature gets a test** in `tests/`, and every new piece of progress gets a
   save field and a check in `tests/test_save.gd`.
4. **Publish** once a batch of big changes lands (`tools/publish_pages.sh`), with the full git
   history (never a shallow clone: the revision number comes from the commit count). Tell the
   user the revision shown bottom-left.
5. When the user corrects something, **add the lesson here**.

## 2. Time and feedback

- **No in-game clock times anywhere.** Say real time ("back in 2 minutes", "2 more minutes").
  Days are fine ("for 2 days"; a day is 10 real minutes).
- **Mission durations are real minutes.** Their effects use real elapsed time, not "until
  midnight".
- **Consequences must be quick to see.** About 20 % of a change's effect happens instantly, 50 %
  within the first in-game day, and it has settled within 3–4 days. Then the player can tell
  what their choice did and fix it.
- **Something happens straight away when the player acts.** A building that invites animals
  gets its first one immediately. Taking something down makes its animals react right away.
- **Islands the ranger isn't on are paused**, so time spent on one island never costs
  progress on another (`Regions.ranger_on`):
  - no storm is warned there. Once warned (2 days ahead, while the ranger is on the island) a
    storm comes on its day whether they're there or not: there that day, it passes over 10 s
    after they arrive; the day after, they catch its last 5 s; later, only its aftermath. The
    time between storms (a random 30–60 days, never predictable) keeps counting while they're
    away, so one can come soon after they return;
  - no animals get caught, and patrol boats hurt none;
  - the ecosystem waits.

  Only litter builds up a little: a few pieces per day away wash in when the ranger gets
  back (`RegionData.away_litter_per_day`, capped). Growth keeps going (trees, hatchlings), so
  after 2 days away planted trees are full grown.
- **Show where things are heading.** The HUD health gauge shows two lines: health now, and
  where it will settle if everything stays as it is (`IslandHealth.heading`). Every
  ecosystem must provide a `project()` so the gauge works on its island.
- **Quiet actions still need feedback** (e.g. "Patrol boats: +3 litter"), but never a note for
  every single piece.

## 3. Ecosystems and animals

- **Buildings create conditions; animals respond.** A building never manufactures animals.
  Not every animal needs a building.
- **Animals do real jobs, not passive bonuses** (the Reef: parrotfish make sand, clams filter
  water, sharks find ghost gear, seahorses show the seagrass is working).
- **Solving a problem at its source ends it.** Once the player builds the alternative (reusable
  glass bottles), the game stops generating that pollution: restoration has an end state.
- **Learning has a cost, and it can be undone** (the Deep Sea): instruments that reveal things
  also disturb (light, noise, bait). Once an area is mapped the player can take them out again,
  so a careful, quiet setup and a fast, noisy one followed by tidying up both reach 100 %.
- **Seasons must be quick** (the Polar Ocean): a whole ice season is 3 game days, so the player
  sees the freeze and thaw, and the result of their planning, within a short session.
- **Capabilities aren't items.** Glass-making is unlocked at the Glassworks, not carried as glass;
  it unlocks later buildings. Keep new items to what the player really handles.
- **Every animal has a role** that changes a decision (needs help, helps others, or drives the
  island's mechanic). No background animals.
- **An animal the ranger cares for never dies, and no species ever disappears** from an island
  (a common fish caught to eat is food: 9d). Each keeps at least
  1; a declining species "moves away", except the last one. Injuries (storms, boats) are
  never bad and never get worse; a Rescue helps them.
- **When the player first arrives, every species is present but struggling**, at minimum
  numbers:
  - one (or two) that need help (e.g. caught in a net);
  - the island's runaway species just past a boom-and-bust;
  - a litter surge (`RegionData.arrival_litter`).

  Health starts close to 0 %.
- **Give each island one or two species that can run away** when the player helps unevenly
  (Kelp Forest: urchins when kelp recovers before otters; otters when habitats are
  overbuilt). Top predators and indicator species follow their food and are capped: they
  never take over (cormorants follow fish, capped by trees and a maximum).
- **Runaway species are animals, never people.** Tourists aren't seen in the game, so tourism is
  never a runaway or a balancing loop; funding buildings just earn more on a healthier island.
- **Nesting differs by island** where the biology does: turtles on protected sand, boobies and
  cormorants in full-grown trees, flamingos on mud-mound nests on the flats.
- **Helper animals can make placement a convenience, never a balance.** Sea otters carry floating
  litter near them ashore, so otter habitats on one side of the crescent keep that side's
  water clean for the ranger on foot.
- **Boom and bust:** a species that eats something follows its food as well as its predators.
- **Island-wide, not layout-based.** How many of something the player builds matters, never
  exactly where they put it on the island. A player must be able to keep all the wildlife on
  one side and people and boats on the other and still reach 100 %. Buildings that restore or
  watch things work island-wide (e.g. Restoration Sites restore the most damaged beds anywhere).
- **The balance must be forgiving.** Several different setups reach 100 % (Kelp Forest:
  2–4 habitats, or fewer habitats plus restoration). Only clearly lopsided play loses badly.
- **Grown young spread out** around their island's waters (near their habitat's food), away
  from busy boats. Hatchlings and pups grow bigger over a couple of days, then grow up.
- **Birds nest only in full-grown trees**, one nest per bird, and the nest shows in the tree.
  - A bird caught in litter flies back to its nest and waits there, so the ranger can find
    and free it.
  - A tree with a nest can't be cut down until the ranger moves the nest.
  - Perched birds switch to a standing picture, so they're easy to photograph.
- **Boats and wildlife share the water.** Boat-shy animals keep away from patrol areas. If
  patrol boats leave too little quiet water (measured as a share of the island's water, not
  by layout), boats start hurting animals.

## 4. Island health

- **100 % must be reachable**, in more than one way:
  - no litter within the rowboat's reach;
  - no hurt or caught animals;
  - the island fully populated;
  - its mechanic in balance.

  Never include things the player can't affect yet (oil only arrives mid-game, with the Deep
  Sea's equipment). Litter out of reach doesn't count and drifts in.
- **The range, as a target for the simulation:**

  | Situation | Health |
  |---|---|
  | first arrival | ≈ 0–10 % |
  | runaway species with litter left | ≈ 15–25 % |
  | balanced but littered | ≈ 50–60 % |
  | balanced and clean | 100 % |

- **The island's core balance scales the whole score** (`HealthFactor.scales_all`), so a broken
  mechanic pulls everything down. Too many of one species scores lower again (`too_many`).
- **Counts in the Journal are never capped** at the health target: show the real number
  ("Turtles: 18 (10 for full health)").
- Litter only washes in within the rowboat's reach, and floating litter drifts towards the
  island.

## 5. Buildings

- **Buildings with a proper function to improve get 3 levels.** Each level is visibly
  different (`tier_textures`) and improves what the building does:
  - capacity (turtle areas);
  - storage (Ranger Houses);
  - reach (patrol boats: 120 → 160 → 200 px);
  - output (recycling, visitors).

  Simple structures (docks, drawbridges) never get levels. Which buildings get levels, and
  what each level does, is worked out per island.
- **No levels just to have levels.** Each level must make something the building already does
  a bit better (one more turtle, a wider patrol, more fragments a morning). Instruments that are
  simply there or not (the Deep Sea's cameras and hydrophone buoys) get no levels at all.
- **Shared buildings stay modest**, so they don't make other choices pointless: a Ranger House
  stores 4 / 8 / 10 of each (by level), and there's one recycling centre per island.
- **Wood is shared; everything else is kept on the ship.** Ranger Houses store only wood and
  saplings, and what they hold can be used on every island, because some islands (the Reef)
  have no way to get wood. Every other item can only be carried until the Cargo Module opens the Exploration Ships' cargo hold (99 of everything, wood too: the house stays small). A store opens a
  menu listing what it keeps, never a long line of text above it.
- **Every building limit counts per island** (`max_count`, `unique`): e.g. 6 patrol boats on
  each island, not 6 in the whole game.
- **Hard limits are not targets** (`max_count`). Overbuilding is allowed and has consequences:
  - upkeep (`BuildingData.upkeep`);
  - an unbalanced island;
  - lost space.

  The game never says "you built too many" and never gives the optimal number.
- **Anything that can unbalance an island can be demolished or moved**, so mistakes can be fixed.
- **Nothing the player does can be permanent.** Every action can be undone and no resource the
  balance depends on can run out for good. Dug mud or sand is never destroyed: it's carried or
  stored and can be put back. Species never disappear. Taking down a building gives some
  materials back.
- **The Build menu only lists what can be built on the island the ranger is on** (`only_on`).
  Buildings for other islands don't appear, not even greyed out.
- **Exploring goes one island at a time:** a ship finds the next island that way not found yet,
  sailing on past found islands that have their own ship (so any ship can explore colder or
  warmer: the owner, colder from the Reef), but every step out needs that island's objective done
  and its own Exploration Ship: a found island without one stops the way.
  The fleet also finds only one more island than its level (Level 1: the 2nd island, Level 2:
  the 3rd...), so there's never more than one island that hasn't been helped yet.
- **Nothing moves on its own:** every island has its own rowboat; boats stay where the ranger
  left them and never sail along on voyages.
- **Buildings can be used from the rowboat as well as on foot** (e.g. moving an offshore buoy).
- Each island has **one signature facility** (research → action missions) and **funding
  facilities** whose income rises with island health. Money always comes from a healthy
  ocean.

## 6. Missions

- **Missions respond to what's happening on the island and always lead to an action**
  (detect → understand → intervene → observe again). Never a report that only says "you have
  a problem".
  - Each report says what was found and what the player can do next.
  - It stays readable at the facility afterwards.
- **Surveys mark what they find on the minimap.** Marks last until the next morning, or until
  what they mark is gone.
- **Chance-based missions use a pity guarantee** (e.g. the coastal survey has a 20 % chance
  and always succeeds by the 5th try).
- **Every mission has its own drawn icon** (`MissionData.icon`).
- **Rare events are warned only for the island they're heading for** and test that island's
  mechanic:
  - prepare → it strikes → survey → restore;
  - never "animals die" or "free population".

## 7. Plants and trees

- **Each island has its own land trees and saplings** (palm, coastal spruce, mangrove…).
  - Planted as a sapling, a tree grows one stage a day (3 stages).
  - It can be cut down and replanted.
  - A full-grown tree gives wood and saplings.
- **Plants are in the Journal's Plants tab**, found the first time the ranger comes close
  (`data/plants/`). Sea plants (kelp, seagrass, coral) are plants, never ground tiles or wood.

## 8. Journal, UI and touch

- **A species only goes into the Journal once the ranger has photographed it.** Spotting one
  says "take a photo to add it to your Journal". Every species must be photographable, even
  ones that aren't separate animals in the world (urchins, at their kelp beds).
- **Plants and habitat pieces the player didn't place can still be moved** where it makes sense
  (kelp beds are towed behind the boat to other shallow water).

- **The Journal has tabs:** This island / Animals / Plants, plus Clues once the Clue Board has something on it.
- **The Journal is pictures first** (the owner: "a lot of text, not planned out"): every line has a picture of the
  thing it's about, a bar instead of a sentence, and a page fits a phone. New Journal content is a card with a
  picture, never a paragraph. What's still to find is a dark shape: it can be seen that there's more, never what.
- **Every other menu is made the same way** (the owner: "very text-based and blunt"; "do it for all the other menus"):
  Make, Map, Explore, Missions, Recycle, Storage, the vet room, "What is this?", the six games' start and finish
  pages and the Observatory. A tile with the real thing's picture first; the long text is one tap further on, on the
  thing's own page with a Back. The words that stay are the ones a player acts on: a name, a cost, a button.
- **A part that handles its own touches keeps them** (the Clue Board, the vet room): making a page slide must never
  reach into it. The Clue Board's + once zoomed in and straight back out that way (tests/test_finger_scroll.gd).
- **A finger slides a page from anywhere**, a card or a button too, and a trembling tap is still a tap.
- **Touch comes first:**
  - a dead zone around action buttons, so near misses don't walk the ranger;
  - bottom UI kept clear of rounded phone corners in portrait;
  - no tooltips-only information (show problems as text).
- **Everything drawn in the world explains itself close up** (an action button when the ranger
  is beside it: flamingo nests, silting channels…). Nothing is only decoration the player has to
  guess about.
- **No emoji in game text** (the font can't draw them); use drawn pictures instead.
- **Notes are one short line, one at a time, and only about the island the ranger is on**
  (the owner: the big black box with long text, too often, overwhelmed play). Facts go in
  the Journal; a busy moment shows the first note and the newest, never a pile. A note is a
  hint ("be aware this happened"), not a conversation: no "You…!", no advice paragraphs.
- **Buttons use short names** (a data `short_name` per animal and building, unique on its
  island): "Photo flamingo", "Move station", never the full name or the island's name.

## 9. Story, people and activities (from the outside review, agreed by the owner)

Full design: `docs/GAME_OVERVIEW_FOR_REVIEW.md` sections 6–13.

- **The player discovers; the game doesn't lecture.** Let the player observe, choose, act and
  see the result before the Journal explains it.
- **The loop every feature serves:** meet → wonder → investigate → understand → act → watch →
  connect.
- **Objectives only come from people.**
  - People ask questions; they never hand out answers.
  - Everything they say is worked out from the current game state, never from past talks.
  - Objectives never block actions.
- **Every person is a way of understanding the ocean**, with a general job title so they're
  useful on every island.
- **Hint-givers give advice, never objectives.**
- **Every person has a want of their own** (PersonData.want), beyond their job: Tom hopes to
  see turtle tracks below his lighthouse again, Bram that his old crew's lost nets come out of
  the sea. They say it once; the ranger's work makes it come true, and they say what it means
  to them, once. A wish never becomes an objective.
- **Every island breaks the shared pattern once**, so the islands never feel like the same
  loop in new colours: the Kelp Forest's rescue comes first (Finn found the otter pup; the
  platform is its vet room), the Mangrove Coast's two people disagree about the gates (the
  ranger finds the balance between them), the Reef shows its beauty first (the last living
  patch by Leilani's dive spot, already fading), the Deep Sea rewards going quiet first (the
  sixgill pup only comes to quiet water), and on the Polar Ocean the bear comes first (the
  first visit's litter by the camp draws it in on day one). Never by breaking another rule
  (no storm in an island's first 15-25 days).
- **After the ending the world carries on and comes together:** people visit each other's
  islands for a day, and now and then every rescued animal is out the same morning, only where
  it belongs (a seal pup never in warm water).
- **Ranger activities (mini-games) are real work, done with a person.**
  - Only the first, story play gives something.
  - Afterwards the activity is at a permanent place, replayed only for fun and personal bests:
    no progress, items, money or daily effects.
  - Each must be understood in 10 seconds, built on 3 shared frameworks (Grid, Mover, Sort).
- **Rescue companions:** one per island, one at a time, named, 30 days of care, then released.
  - Its care bars can go down (hunger, then health and calm), never to death: see 9b
    ("Care can go bad, never to death"; this replaced the earlier "recovery only moves forward").
  - It's ready to go home after its days in care; its bars freeze then.
  - Never "adopt" or "pet": "you're helping one get home".
- **The ranger has a name, and people use it.** The ranger's replies are 2 options to pick from,
  never words put in their mouth.
- **Animals come back because of what the ranger did**, gradually (see 9b, "A limit is never
  filled at once": each parent breeds at its own pace), and arrivals need the ranger's own work
  (seabirds: enough trees, 8 a bird), not only what the island already had.
- **People sound like people** (`docs/STORY.md`): two short sentences a bubble, one real detail, a
  habit of speech of their own, and never the lesson, a menu or a percentage. When the ranger
  replies, they answer that reply. They can be wrong, argue and feel guilty.
- **Story scenes are pages of a picture book:** a few pages of one or two sentences, always
  skippable, kept in the Journal. A new island opens with its chapter page, whose title never gives
  away an answer or another island. The game waits; no fact is only said there.
- **An island's chapter closes too**, not only opens: once, after a talk there, when the island is well and its
  discovery is on the ships. Then and now side by side, one line from someone who lives there, no congratulations.
- **People notice the ranger changing**, once each, in something small they saw ("a crab walked right past your
  boots"), never as praise or a score.
- **The Make menu is short:** a picture, a name and the cost; what it does, its levels and the fact are on its own page.
- **No preaching.** Wonder carries the message; balance is the central concept. The greatest
  reward is seeing creation recover.
- **The Clue Board (`docs/CLUE_BOARD.md`) only says what the player saw or did.**
  - A gameplay mechanic is never evidence for a lesson: the litter-finding animals, parrotfish
    sand, clams' clean water, health %, `*_balanced` flags, health gates, fixes that work
    everywhere.
  - Ecological claims need observations; people's lines only back story facts (whose net it was).
  - A statement claims no more than its evidence. Where a lesson rests on the order things
    happened, it says "after", never "because". The board never decides anything in the game.
- **Never present an invented mechanic as a fact**, anywhere: seabirds don't really carry palm or
  pine seeds, so the people and the Observatory say a tree came up after the birds came, and
  wonder how.

## 9b. Learned from playing on the phone (owner's corrections)

- **Chasing only evens homes out.** An animal chased nearer another building of its kind moves
  in there only if that one has at least as much room as its own: the player can balance two
  habitats, never empty one into another. The young follow their parent, never chased away.

- **Never zero, and one means trouble.** Every species starts with at least one, and when
  there's only one it's not doing well and needs help (the Starting Island's lone booby is
  caught in fishing line). No species ever drops to none.
- **Nothing grows until the ranger acts.** No new animals arrive or settle on an island until
  the ranger has helped there (`Regions.helped`: 10 pieces of litter picked up there, or
  something built). Standing still never grows a population.
- **Hints never repeat to a stuck ranger.** Asked again, a hint-giver points at what's actually
  holding the island back now (`IslandHealth.weakest`, ecosystem `advice()`), a different
  thing each visit.
- **People stand on land.** Someone whose station is out at sea works from a shore place
  (Imani's Dive Control), never in the water.
- **A person's place stands on one ground** (the owner, Kai's tent and the Kelp Forest's huts):
  where it stands (the lower half of its picture) is all grass, all sand, all ice..., never across
  the sand and grass (or grass and mud) and never over the water; off the beach where the island
  has grass to stand on (rock with grass on top, as on the Deep Sea's hook, is fine).
- **People are found by exploring** (the owner: the reason there are two is to go and find
  them): neither stands where the ranger lands (300 px or more from RegionData.arrival) and the
  two stand well apart (400 px or more), each on one ground. On the Polar Ocean their places
  are still the camp (PolarEcosystem._camp): rubbish near either brings the bear.
- **Dense islands need room.** Where land is scarce (the Polar Ocean's rock) buildings may go on
  ice, and the ice under a building never melts.
- **Noise depends on where.** A disturbance near where the animals live counts fully; moved
  away (patrol boats near the shore) it counts little, so the ranger can fix it by moving
  things, not only by removing them.
- **Islands the ranger isn't on are paused**, including patrol boats (no notes from far away).
- **A limit is never filled at once.** What an island can hold says where it's heading (the
  gauge's estimate), not how fast: each parent breeds again only once its last young are a
  step on (eggs hatched, or out of the baby stage), several parents at once; a turtle nest
  hatches 4-6 in spring, 1-2 otherwise; drifters come at most 3 a day per species.
- **Tree-nesting birds need many trees**: 8 full-grown trees a bird to come, 4 a bird to stay.
- **Care can go bad, never to death.** Rescue care bars drop (hunger, then health and calm
  while it's hungry), so players see neglect matters, but health never goes below 20 %. Calm
  and health are separate: medicine and food mend health, only comfort calms; it won't eat
  until it's calm (80 %). A hatchling starts healthy and needs no plasters.
- **True to scale.** A tile is about 2 m: people are about one tile tall (two tiles made them
  4 m), a rowboat 2 m; a boat that dwarfs its ranger makes them look like a baby, and a boat
  must still fit one-tile channels and the drawbridge (2.5 m got stuck).
- **No control hints in the world.** No "E / tap boat" labels over things; how to play is
  explained once, in the Avatar Builder's Controls tab.
- **An objective shows how far along it is, and counts the moment it's done.** The owner had 5
  open gates and 76 % health on the Mangrove Coast and couldn't tell which pools counted, and the
  flag was only checked in the morning. Every part of a goal is visible: the goal line says
  just what is still missing, short enough for one line ("Pools 2/3"), so every gate opened,
  closed, built or taken away shows whether it went the right way. Never mark the counted things
  in the world from the start (the owner): the Mangrove pools are marked only after the water
  flow survey, for a day, and Samuel (the hint-giver: hints only ever come from hint-givers) says
  which are cut off. Check it every couple of seconds, never
  only on a new day.
- **Animals of a kind spread out.** Newcomers get their own spot round their home (clams on the
  facility's beds then round it, crabs on the mud round their habitat), never all on the one
  tile nearest it; older saves' piled-up ones are spread on the next settle.

- **A year is a clock, not a number (the owner).** No day or year counts on screen: the season
  clock's arrow coming back to the top is the year. Something special waits there; characters let it
  slip, never explain it, and it happens once, at the full year (no mid-year party).
- **Keep people curious about what's next.** Someone on each island has noticed something from an
  island not found yet, without naming it.
- **A night slept through still happens.** What should happen at night (nests, hatchings) is caught
  up on waking and left to be seen in the morning, or players who sleep at dusk never see it.

## 9c. Evenings and nights (the owner)

- **Everyone has one usual spot** where the ranger can count on finding them; little walks round it, and
  always back. A new island's person needs a door they can walk to (PersonData.door).
- **Nobody walks on water** (the owner). Wherever someone has to be, they get there on foot round the water
  (Person._path_to), or they're simply there already if there's no way or no time (the party table).
- **People go to bed.** At dusk they walk home with a lantern, go in, and *then* their light comes on; at
  night it's just the ranger. Anyone who wants to talk sleeps first. The goal line says so.
- **Lights only where someone would be:** windows, not whole doorways; a place nobody uses at night (the
  recycling centre, depots) stays dark with its door shut. A new building with windows gets its
  `_lit.png` (tools/make_night_lights.py).
- **Animals keep the hours they really keep** (AnimalData.active_at). Day animals settle down at night:
  birds sit on their nests (by day they're hardly ever on them), the rest keep to one place, slow and
  sleepy but never quite still. Night animals (crabs, crocodiles, sharks, young snappers) are out more
  after dark. Dolphins, whales and the like carry on round the clock. A new species says which it is.
- Late at night only the lighthouses shine; before dawn the houses come on again.
- **The day can be heard:** birds at dawn (only ones that live there), the tune by day, the sea at night.

## 9d. Fishing and food (the owner)

- **An animal you care for never dies; a fish you catch to eat is food.** Children shouldn't be oblivious
  to that, but should see how it's done well: eat what you need, put the rest back. Only common kinds people
  have always eaten, never a protected one.
- **It stays small and in the world**: no window, no button, no decoration round the pond. Walk up to the
  water and tap it; too early just puts the rod away.
- **It works from the first minute** (the owner tapped the water on their phone and nothing happened: the rod
  was still Tom's, and nothing said so). Something you can try by just touching the world is never locked away
  in silence; Tom only teaches it.
- **You see it happen**: bubbles come to the float, then it's pulled under; a fish let go drops in from the
  shore and swims off.
- **Food is a bonus, never a need**: fed is a bit faster, not fed is the usual pace. It shows as a plain
  bar that fills and empties, with a little fish on its corner; never pictures to count, never words.
- **Full means it goes back by itself**, so nobody can overfish: no rule, no count and no scolding about it.
- **Every island has its own fish** (common ones people eat, never what its animals live on), so
  fishing never upsets the balance the island is about.
- **Four tiers, likeliest first**: fish; rubbish to recycle (more on a damaged island, a few pieces a day);
  the island's one hint, which adds a line to a note on the Clue Board (extra, never needed for the story, in
  words a child knows: a road sign, not a diver's slate); and very rarely a little bag of coins, not only once.

## 9e. What's always on screen, and new art (the owner)

- **Pictures instead of words only for what's always on screen** (the clock, the coin, the four buttons).
  An amount that goes up and down is a plain bar with one small picture on its left corner: no words
  under it, no extra animation. People notice what it does for them. Menus and people keep their words; no icons or coins there.
- **New art looks like the characters, the animals and the ground**: one even near-black line, mostly from
  the front with a little of the top showing (not flat, not 45 degrees), no brighter than the ground, the
  same on every island. One batch, a preview, then wait for the owner.

## 9f. Things to mend (the owner: the ranger is a little helper)

- **One thing on every island needs the ranger's hands** once, for good. Five start out broken: the old jetty (Ines), the boardwalk by Rosa's boat (Samuel), the pontoon (Leilani), Bram's
  lamp, Erik's weather mast. The Starting Island's well (Tom) isn't broken but new: only the pond is there
  until the ranger builds it (the owner: never a broken well).
- **Never in the Make menu.** The island's hint-giver tells about it, the thing gets a "!", and next to
  it there's one Fix (or Build) button, once (a little wood and funding).
- **The button is always there until it's done** (the owner): whoever walks past, sees it's broken and wants to
  mend it can, before anybody has said a word. The line above it says what it takes, and so does the button
  without it. People still send the ranger there, and nobody has to: it stays optional. Whoever mended it
  first is thanked, not asked.
- **Being broken never holds anything back** (Otter Dive opens from the broken jetty too), and mending it
  does something you can see: walk on it, fish from it, a light at night, people fetching water.
- **Leave what's there alone**: the pond stays a pond, the well is only a wooden frame over its back
  half (posts, cross beam, little roof, a bucket on a pulley), no stone ring.
- **What's mended has a purpose** (the owner): the Reef's pontoon goes round the lagoon by itself and stops at
  every island, so a ranger without a boat or wood is never stuck; its people ride it too. Slower than a boat,
  so boats stay worth having; always on the water, never over the sand.

## 10. Code habits that avoided bugs

- New `class_name` scripts need `godot --headless --path . --import` before tests find them.
- Tests can't name autoloads or classes that use them; load scripts at runtime. Advance
  `GameClock` when a rule depends on time passing (e.g. homeless otters leave after a day).
- Anything spawned at runtime must be saved: give it a stable name, keep `born_at >= 0` for
  animals that belong to the island, and save its state (tangled, injured, nest tree…).
- Data defines content: a new animal, plant, building, mission or event is a `.tres` file;
  code only for a genuinely new mechanic.

## Still to work out

- **Levels for the functional buildings that don't have them yet** (Otter Habitat, Kelp
  Restoration Site, Kelp Discovery Centre, Kelp Research Platform, Dolphin Viewing Area,
  Marine Search & Rescue Station, tent/house), and a picture per level for the patrol buoy.
