# The level curve

Nick, 2026-12-31: "We need mechanics to level up beyond level 20, end game parties should generally be level 40-45, we should rebalance
everything accordingly". Asked whether levels reset at a class change: "New Fire Emblem, no reset". An exception to the systems freeze,
at Nick's request. **Every number and tile here is DRAFTED.**

## What was wrong

There was never a level cap. But a company that played the whole campaign finished at about **level 7**, because a map has a handful of
enemies, eight or nine people share them, and only whoever fights learns. The "level 20" in earlier playtests was a party raised by hand.

## Rules

- **Winning teaches the whole company.** Once a map, everyone who has joined earns 130 EXP, plus 60 for each level they are behind the map
  and less 60 for each level ahead (0 to 400; 100 EXP is a level). Those who sat it out earn 75%. So the company keeps pace without
  grinding, nobody on the bench is left behind, and there is still no cap: fights keep paying whoever wants to go past 45.
- **Every map has a level**, `maps.party_level`: what the company should be on arrival.
- **Enemies grow to the map.** `encounter_spawns.level` puts an enemy on a map at that level, grown by its own `growth_profile_id` plus
  `enemy_growth_bonus` (18 points on every stat), with no dice. **That bonus is the one dial for how hard the later maps are.** A boss is 2
  levels above the map, and an ending's boss 5. `encounter_spawns.weapon_id` arms them: iron to level 14, steel, then silver from 37.
- **Coming back.** Someone who returns after a defection is brought to within 3 levels of the company, as late joiners already were. A
  defector met as an enemy is at least the map's level.
- **Class changes stay at 15 and 30**, which now fall near the end of Act 1 and the start of Act 3.

| Price | Before | Now | Why |
|---|---|---|---|
| Winning a map | 200 | 200 + 40 a level of the map | Certifying, paragon and silver all come due in the second half |
| Certifying late | +100 a level | +50 a level | Levels pass about twice as fast |
| Paragon late | +150 a level | +75 a level | The same |
| A Sapper's mine | 12 | 12 + 0.4 a level past 5 | It would have stopped mattering |

Weapon numbers and forge prices didn't change.

## The road, chapter by chapter

`tools/campaign_run.gd`, 10 whole campaigns by the auto-player, main chapters only: the Diadem and Assembly roads, then the war ending.
"HP lost" and "falls" are what a plain, careless player loses; a person should lose less.

| Chapter | Map | Map's level | Company on arrival | Won first try | HP lost | Falls |
|---|---|---|---|---|---|---|
| 1 | The tally house | 3 | 5 | 10/10 | 11% | 0 |
| 2 | The weighbridge | 5 | 5 | 9/10 | 26% | 0.7 |
| 3 | The grain road | 6 | 6 | 10/10 | 14% | 0.2 |
| 5 | The grain fleet | 9 | 7 | 9/10 | 11% | 0.2 |
| 7 | The Stranded Harbour | 11 | 10 | 10/10 | 15% | 0.4 |
| 10 | Vashti Gate | 13 | 12 | 10/10 | 32% | 1.1 |
| 1 | The winter dole (Assembly) | 3 | 5 | 10/10 | 6% | 0 |
| 2 | The still night (Assembly) | 5 | 5 | 9/10 | 5% | 0.2 |
| 3 | The chapterhouse (Assembly) | 7 | 6 | 10/10 | 20% | 0.1 |
| 7 | The Upper Scar (Assembly) | 9 | 8 | 10/10 | 12% | 0 |
| 9 | The March Shrine (Assembly) | 11 | 10 | 10/10 | 15% | 0.2 |
| 10 | The King's Chapel (Assembly) | 13 | 12 | 10/10 | 14% | 0.2 |
| 11 | The Second Writ | 15 | 13 | 10/10 | 21% | 0.7 |
| 12 | The Unstained Seat | 17 | 16 | 10/10 | 12% | 0.3 |
| 13 | Re-Made Clean | 19 | 18 | 8/10 | 30% | 1.3 |
| 14 | The Vetch Reunion | 21 | 19 | 10/10 | 20% | 0.6 |
| 16 | The Drowned March (Assembly) | 17 | 16 | 10/10 | 3% | 0.1 |
| 17 | The Same Archive (Assembly) | 19 | 18 | 10/10 | 21% | 1.3 |
| 19 | The Cinder Track | 25 | 21 | 10/10 | 23% | 1.1 |
| 19 | The Throat Pass | 25 | 24 | 10/10 | 30% | 0.8 |
| 20 | The Reunion | 27 | 26 | 10/10 | 31% | 1.0 |
| 21 | Kaisareia, the Granary District | 30 | 28 | 10/10 | 46% | 2.8 |
| 22 | What Feeds the Colossus | 32 | 30 | 10/10 | 28% | 1.9 |
| 31 | The Capture | 35 | 32 | 10/10 | 51% | 3.5 |
| 33 | Subterfuge | 37 | 35 | 10/10 | 30% | 0.9 |
| 34 | The War: First Front | 39 | 37 | 10/10 | 72% | 4.4 |
| 35 | The War: Second Front | 41 | 39 | 10/10 | 68% | 4.4 |
| 36 | The War: Reckoning | 43 | 41 | 10/10 | 54% | 4.0 |
| 31 | The Ledger Comes Due | 35 | 32 | 10/10 | 58% | 3.7 |
| 36 | The Idol | 43 | 35 | 9/10 | 57% | 3.6 |
| 36 | Sanctification | 43 | 35 | 10/10 | 61% | 5.0 |

Chapters 31 (The Capture) to 36 (Reckoning) are from the Assembly road. The last row played the paralogues too. The company is 43 after
the Reckoning, most of it between 40 and 45. Playing every paralogue puts it one to three levels up through Act 2 and changes nothing by the end.

## The slice

Same maps, and the same enemies except the Karkadann (below). 30 plays each on the Diadem road; "level" is the company's middle level on arrival.

| Map | Level before | after | Won first try before | after | HP lost before | after |
|---|---|---|---|---|---|---|
| The tally house | 5 | 5 | 30/30 | 30/30 | 16% | 16% |
| The weighbridge | 5 | 5 | 29/30 | 27/30 | 25% | 23% |
| The grain road | 5 | 6 | 30/30 | 30/30 | 15% | 14% |
| The Dove Colony | 5 | 7 | 30/30 | 30/30 | 17% | 20% |

The prologue isn't touched.

**The Dove Colony: one change, the Karkadann is level 10 instead of 8.** HP 46 to 48, and one point more in strength, dexterity, speed,
luck, defense and resistance. It is still alone, with the same weapon, tile, ground, silkroot and way out. From the Assembly road, whose
company arrives at level 5, 29 of 30 were won first try and HP lost went from 16% to 22%.

## The paralogues

A beast stays alone and gets harder by itself; a human boss gets guards named by class. HP lost is over 10 campaigns, Diadem / Assembly road.

| Paralogue | What changed | HP lost before | after | Turns after |
|---|---|---|---|---|
| The Karkadann | Level 8 to 10 | 15 / 16% | 20 / 22% | 3.0 / 3.5 |
| The Simurgh | HP 61 to 80; rock around the nest, three ways in; level 14 to 12 | 17 / 27% | 17 / 24% | 1.9 / 2.0 |
| The Shadhavar | HP 56 to 86; water either side, so only two can stand beside it on foot | 14 / 10% | 22 / 24% | 2.9 / 3.7 |
| The Anzu | HP 65 to 127; magic at 1 to 2 tiles instead of a bow, so it answers anyone beside it; the flats stay bare | 2 / 0% | 20 / 24% | 2.0 / 2.2 |
| Poemen | A hardened veteran, a relic hunter and a privateer | 0 / 4% | 15 / 20% | 3.6 / 4.3 |
| Pambo (this battle was replaced on 2027-01-01: `HEADS_AND_DOOR_DESIGN.md`) | A hardened veteran on the ford, a conscript behind it, a relic hunter and a privateer by the boss | 2 / 4% | 18 / 17% | 4.1 / 3.9 |
| The Buried Works | A hardened veteran, a sniper and a warlock at the archive door | 5 / 6% | 20 / 23% | 2.5 / 3.2 |

The Simurgh kept level 14 and 96 HP in one trial and the Assembly road needed ten turns and lost half its HP, so it came down.

## Who is on the maps

Eleven more enemies named after their classes: Swordmaster, Paladin, Falcon knight, Wyvern lord, Sniper, Bow knight, Warlock, Bishop (heals its
own), Mage knight, and two with **Pass**, Grappler and Jaguar knight. They are on the map from the start. The reinforcement dens in chapters
31, 33 and 36 are gone; only the two maps about holding out (War, First and Second Front) keep one.

Four bare fields got ground to fight over: hedges, woods and a burnt farm (First Front); a river with a ford, a footbridge and a road
bridge (Second Front); a broken siege wall (The Capture); stacked stores (The Ledger Comes Due).

Eight bosses who stood beside their goal now stand on it, because the fastest unit could walk past them and win on turn 1: Unstained Seat, Vashti
Gate, King's Chapel, March Shrine, and the Poemen, Simurgh, Shadhavar and Anzu paralogues.

The civilians on the Drowned March are a little hardier (24 HP), and their pursuers stay at level 10 to 11.

## Known limits

- **The Enlightened One's road now ends at 43** (The Idol at 44): chapters 32 to 35 have maps since (`DEMONS_ARC_DESIGN.md`).
- **The Simurgh is no harder than before**, only sturdier, and falls in two turns. A little more and a low-level company stalls on it.
- The rock around the Simurgh's nest is drawn as brick wall, because the painter has no crag. One for Antigravity.
- The Huma's road (1% HP lost) has two looters and no boss. It is unchanged.
- The Granary District is still a little harder than its neighbours: 36 to 46% HP lost across four roads, from 46 to 62%, and 38 of 40 won first
  try, from 35. Its warlock is gone and everyone else there is three levels lower.
- Flat effects don't grow: hazard ground (1 to 2 HP), patron blessings and curses, and weapon effects that heal 5 or cost 3.
- Chapters 15 and 18 have levels (23 and 24) but wait for the shop. The company in the table skipped them.
- The auto-player earns fewer deeds than a person would, so it takes fewer paragon classes (2 to 6 of 9).

## Drafted guesses to confirm

- Everyone in the company learning from a win, including those who sat it out.
- Every map's level, every new enemy and its tile, the new ground, and the prices.
- Everything in the paralogue table, above all the Anzu fighting with magic rather than a bow.
- That a named creature must be beaten or captured to win its paralogue.

Data: `tools/canon_edits/level_curve.py`. Code: `Progression.victory_exp`, `award_victory`, `enemy_at_level`. Tests: `game/tests/test_level_curve.gd`,
`canon_validate.py` rule c07z. Measure again with
`godot --headless --path game --script res://tools/campaign_run.gd -- --route=diadem --end=war --runs=10 [--no-paralogues]`.
