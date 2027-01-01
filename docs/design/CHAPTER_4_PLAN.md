# Chapter 4, the ambush at the capital: a plan

**Not built.** Nick, 2027-01-01: "Are we sure this shouldn't just be chapter 4? Do we have something better?" Nothing better exists: the slot has been
empty since 2026-11-17, when the old chapter 4 (Thessala Harbour, drafted, no story) was cut. Read as: make the ambush chapter 4. He hasn't said yes
in so many words. The title is his to give.

## What Nick has settled

- Hedron's raven goes to his liaison in the capital: "Tigers far from jungle. Bait the hook" (ledger Q510). The company doesn't know.
- The bait: "The grain destination intel; informing the known double agent will lead to an ambush" (Q511).
- The double agent: "A Tiger named Eldos" (Q512). They, until Nick says.
- The battle: "The company is present but split in two; one group has to stay alive, the second group can either try to re-join or take out Eldos
  themselves, should be roughly equivalent difficulty. We see the Tigers take out a few city guardsmen pretty easily." (Q513)

## Reading, to confirm

- The first group loses the battle if it falls. The second wins it by reaching the first, or by defeating Eldos.
- The guards fall in the scene before the battle.

## What the game can do already

| Part | Today | For this battle |
|---|---|---|
| A split start | Yes: `maps.start_tiles` puts named people anywhere (The Drowned March) | Enough, if Nick names who is in each group. Letting the player choose is new |
| One group has to stay alive | Partly: `maps.must_live_ids` loses the battle if a named person dies | Enough for one or two named people. "Lost if the whole group falls" is new, and small |
| Defeat Eldos to win | Yes, on `defend` and `retrieve` maps | Enough |
| Reach the others to win | Partly: reaching a fixed tile works. Reaching a person doesn't | A marked meeting place would do; reaching a person is new |
| Either of two goals wins | Partly: the Dove Colony has the herb or the Karkadann | This pair, reach or defeat, is new, and small |
| The Tigers cut down the guards | In a scene, as words: yes. As fighters on the map: no, there is no third side | The scene |

Systems are frozen, so the new parts need Nick's yes.

## What it would take

- A chapter and a map on the Diadem route only, at level 7 or 8. Chapter 5 would open after it. The Dove Colony stays open after chapter 3.
- Suggested ground: the chapter 1 docks, reworked, because the Avatar was a clerk there. DRAFTED idea.
- Tiger fighters: none exist. Their weapon does ("the go-to weapon of the Tigers", the Tiger Shuriken, Q380).
- Both ways to win tuned to be about as hard, measured with `autoplay_run.gd`.

## Open

- What splits the company in two (Q514), who is in each group, and why the first can't simply walk away.
- Whether the player chooses the groups.
- On the map, the grain road is farther from the capital than Minix is. Swapping the two would fix it. Waiting for Nick's yes.
