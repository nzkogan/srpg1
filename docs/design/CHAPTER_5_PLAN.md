# Chapter 5, the supplies by boat: a plan

**Not built.** The battle map exists (`map_d05`: hold three lashed ships for 10 turns) and doesn't change. It has no scenes yet.

## What Nick has settled

- Filus sends them (ledger Q522), for 10,000: "2000 up front, 8000 upon successful delivery" (Q525). Gold or crowns is still open.
- "They are delivering supplies by boat." (Q526) They are for "Filus's standing army" (Q527).
- The army is on the southern border (Q480): "They are recruiting locally, Filus is the only one with money and he wants more security" (Q528)
- The Assembly sends the privateers (Q529).
- The night before the fight: "On a stormy night they talk to the captain, he admits it's ironic seeing his countrymen starve while piloting a ship that could feed his town for a month. Then the fight occurs?" (Q530) Nick was told yes, the fight follows the talk.
- The captain's first line: “Ay this lady's strapped to the gills. Food, weapons,  wood. Filus isn't hosting a tea party is he?” (Q531) So the cargo is food, weapons and wood.
- Ricberta answers: “You're very casual captain. Are you so used to war? I know my people could desperately use this.” (Q532)
- The captain: “Hah, you're counting before the dice have fallen. All the towns are starving, mine too. And if you think a captain has an interest in stopping or starting wars, then you don't have your sea legs. If people in the north or south eat this hardtack it's no business of mine. My worries stay the wind, the sea, and those who'd steer me off course.” (Q533)
- Then the privateers: "Kill a crew man with an arrow and drop a ladder bridge down onto the vessel" (Q534)

## Reading, to confirm

- The captain is he, and has no name yet. He is from the Diadem, like the hungry people he calls his countrymen.
- The storm is scenery. It changes no rule on the map.

## The chapter, in order

1. Scene before the battle: a stormy night on deck, and the talk with the captain. It opens with his line (Q531)
   and Ricberta's answer (Q532). Then his reply (Q533), read as the end of the talk.
   TK, optional: the ship that could feed his town for a month (Q530), if Nick still wants it. Then two beats (Q534): an arrow kills a crewman, and a ladder bridge drops onto the ship.
   Jost and Kest react first (Q535). Jost: “On it”. Kest: “Not if I beat you to it”. (The order is Claude's reading.)
   Lochlan, coming aboard, has the last line: “We've landed ourselves a big one today boys! Let's treat her real tenderly.” (Q536)
   If Ricberta has died, a second script plays (`<scene_id>.without_u_ricberta.txt`). TK: who answers the captain then, and what do they say?
2. The battle: privateers board. As it is today.
3. Scene after the battle: "They find assembly badges on their corpses" (Q537) "Waldrada generally finds it. Hedron recognizes it if she's dead." (Q538) So it has two versions:
   - Waldrada finds the badge: “Ugh, these are no buccaneers. And this explains their hardiness too. These were members of the Naval Second Division. We went through the same basic training.” She takes the badge and briefly holds it close. (Q538)
   - If she's dead (`<scene_id>.without_u_waldrada.txt`), Hedron recognizes it: “Interesting accoutrements for our seafaring friends here. The Assembly is either less interested in peace than we thought or someone has a vested interest in making it appear that way.” (Q538)
     That someone else set it up is only his suspicion: the Assembly did send them (Q529). He never dies (Q522), so he's always there.
4. The cargo: "They deliver it successfully" (Q539). That closes the chapter. TK: whether the delivery is shown or only told.

## How the attack fits the map as it is (checked 2027-01-01, nothing changed)

- Three ships side by side, each six tiles wide, joined by a gangway in the middle. The company starts spread across all three.
- Privateers keep boarding from both outer corners, far left and far right, every two turns until their lines are cut. Two more start already
  aboard, on the middle and right-hand ships.
- All of them carry swords. Nobody has a bow, so the killing arrow has no archer behind it unless one is added.
- The ladder bridge fits where the grapple lines are now, at the far left or far right. It could be the same object under a new name:
  cut it and they stop coming.

## The battle Nick wants (not built)

"Jost and Kest are quickest, they are placed inconveniently on the next map. Reinforcements are fine, should be a penalty for not defeating the boss. They can have bows. FE always does Pegasus spam on boat levels, could be an homage" (Q535)

Read, not confirmed: Jost and Kest rush the bridge and start in exposed spots. Reinforcements keep coming until the boss is beaten, in place of the
"cut the lines" rule. Some privateers carry bows, and some fly.

| Part | Today | For this battle |
|---|---|---|
| Jost and Kest in bad spots | `maps.start_tiles` does this, but only if the first person named is there: without Jost, Kest would start in line | One small fix, so each is placed if present |
| Fliers | The game has enemy Falcon knights (pegasus, lance) and Wyvern lords (axe). Spawns can set their level, so they can be level 9. Water is open to fliers only | Enough. They come over the water, where nobody can block them |
| The Assembly has pegasi | Yes: Solveig, from the Assembly, rides one. Waldrada is an Assembly flier too | Fits |
| Bows | No privateer has one. The nearest is the relic hunter | A privateer with a bow, as a new enemy row. No rule |
| A boss | None on this map | A new enemy, Lochlan (Q536). He (Q536). His look, weapon and stats are open |
| Reinforcements stop when the boss falls | No: they stop when their line is cut, or after a set number | The boss falling wins the map, which ends them. The goal line has to say so |

If Jost died in chapter 3, or Kest has died, the other one reacts alone. If both are gone: TK, who reacts?

"Either beating the boss or lasting ten turns wins the map." (Q535) The boss half needs a small rule: a hold-for-turns map that a boss's fall also wins.
Since that ends the battle, reinforcements need no rule of their own for stopping.

"Bows should hit pegasi harder." (Q535) Built 2027-01-01 for every bow and every flier, both armies (`docs/design/NEW_WEAPONS_DESIGN.md`).

Nick has said he dislikes reinforcement spam, so few per wave, and fliers only from one side.

## What it still needs from Nick before it can be built

1. The title. "The grain fleet" can stay if the food is grain, though the boats carry weapons and wood too.
2. Where the boats sail from and to. The old draft sails from Thessala. The chapter's pin on the world map is an inland river crossing.
3. Who answers the captain if Ricberta has died, and who reacts if Jost and Kest are both gone.
4. Whether Hedron also says his second sentence over the badge when Waldrada is there.
5. Whether the delivery is a scene. If it is: who takes the cargo, and does Filus pay there?
6. Whether the 8,000 is gold or crowns (Q525).

Claude can draft the rest: Lochlan's weapon and stats, the archer, the fliers and how many.

## Open, but it can be built without these

- Whether Lochlan's people were serving sailors in disguise or former ones. The draft canon gives the Assembly no fleet of its own.
- Why hired privateers would carry Assembly badges: careless, or planted.
- Who made the weapons.
- The captain's name and his town, and whether he says that the ship could feed it for a month (Q530).
