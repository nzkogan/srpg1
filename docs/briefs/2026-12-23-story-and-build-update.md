# Story and build update, 2026-12-18 to 2026-12-23

A catch-up for Antigravity: what changed, where it lives, and where graphics work would help. This is a summary, not a
build order. Nick decides what gets built next.

**Where:** `main` in `nzkogan/srpg1`, merged 2026-12-23.

**Read first:** `docs/story/CANON.md`, the whole story in plain words. Every line in “curly quotes” there is Nick's.
Nick's answers in full are in `docs/story/LEDGER.md`, by question number (Q301 and so on).

## The story now

**The Avatar** is a broke young clerk, an orphan raised by monks who make a liqueur called jardineur and learned to fight
to protect it. They fight bare-handed, in gauntlets, in a style like drunken monkey. They descend from Sargath, which gives
them no powers. (Q154, Q168, Q246 to Q250)

**Chapter 1 opens** with the Avatar about to clock out. Somebody mentions trouble at the granary but can't be bothered to
go. Night is falling when the Avatar gets there and finds several men loading sacks onto a cart, and asks who signed off on
this. A fight follows, and Sigrun and Dietmar run in to help. (Q249, Q328 to Q330)

**Brandt, Tyra and Orion.** Brandt's son Orion is ten and has never met him. In The Drowned March, Brandt fights to save him
and his mother, Tyra. Afterwards, at a refugee camp, Orion learns who he is, beats on his chest, and is held. In the
morning Tyra gives Brandt her mother's amulet. (Q259 to Q270, Q297 to Q304)

**Kindra**, a town below a dam, on the Assembly route. A tired gargoyle has held the dam for 500 years, with a sunstone in
his chest. Breaking the stone frees him, and frees Solveig from a prophecy. The town votes around a fire, standing up one by
one, then carries its elders out in elaborate wagons. The oldest is Bijou's grandmother Anjuli, in her good boots.
(Q271 to Q286, Q296, Q305 to Q312)

**The old monk.** The monks take Kindra in. The Avatar tries the town's herb and sees the night their parents died: zealots
with runes on their faces, a ringing bell, and a winged bull that drives them off. A toddler holds a flower up to it. The
bull is Haagenti, a demon the old monk had secretly made a pact with, and called to save the village. The Avatar forgives
him. He teaches one last lesson, and Haagenti takes him. (Q251 to Q257, Q287 to Q295, Q313 to Q322)

**Haagenti** was one of the gods Sargath bound in his book, and wants to be freed. That is for an ending or a sequel.
Don't build it. (Q323 to Q327)

**Also new:**
- Kheldar is now called Hedron (`u_hedron`), and the desert city Kesh is Esselt (`set_esselt`). Pull before editing
  anything that uses the old ids. (Q337)
- Ricberta and Sigrun fall for each other. If the war parts them, Ricberta becomes a holy knight. (Q234 to Q238)
- The Enlightened One's road is now six chapters. (Q241 to Q244)
- Several endings are valid, and none is the "true" one. (Q222)
- The Venerated is alive, and the game keeps that back until late. (Q230)

## What is in the game now

| What | Where |
| --- | --- |
| Nick's scenes: before the battle, the reunion, the goodbye | `game/dialogue/sc_m21_pre.txt`, `sc_m21_reunion.txt`, `sc_m21_goodbye.txt` |
| The Drowned March: Brandt, Tyra and Orion start cut off on the causeway | `game/scenes/map_m21.tscn`, `game/scripts/map_grid.gd` (`_apply_start_tiles`) |
| Healing, next to an ally and from afar | `docs/design/HEAL_DESIGN.md`, `game/tests/test_heal.gd` |
| Chi Riposte: the Avatar takes 10% more damage and deals 20% more back | `docs/design/RIPOSTE_DESIGN.md`, `game/tests/test_riposte.gd` |
| The Avatar's gauntlets and Drunken Monkey (+15 avoid); the Avatar's death ends the game | `game/scripts/map_grid.gd`, `game/scripts/progression.gd`, `game/tests/test_avatar_fall.gd` |
| New classes: Vitez, Exarch, Templar | `docs/design/PROMOTION_DESIGN.md` |
| Two support talks after each chapter won | `game/scripts/supports.gd`, `game/scripts/support_viewer.gd` |

Planned but not built: the Kindra chapter (`docs/design/KINDRA_DESIGN.md`, with Nick's scenes for it word for word).
Chapter 1's opening is now written, in Nick's words: `game/dialogue/sc_d01_pre.txt` and
`game/dialogue/sc_d01_post.txt`.

## Where graphics would help

- **The support talks screen.** It has its own brief: `docs/briefs/2026-12-19-support-talks.md`.
- **Healing and Chi Riposte have no look on the map.** The rules only write a line of text. The view is
  `game/scripts/map_view.gd`.
- **The family's door in chapter 2 is a plain gold frame** (`add_visit` in `game/scripts/map_view.gd`; see
  `docs/design/VISITS_DESIGN.md`). The company now fights the soldiers there, not the family's steward.
- **The reunion has no art.** Portraits go in `game/art/portraits/` as `u_brandt.png`, `u_avatar.png`, `npc_tyra.png` and
  `npc_orion.png`. The backdrop is `game/art/backdrops/ch_m21.png`; one image covers all three scenes. Neither folder
  exists yet. Sizes are in `game/art/README.md`, and character sheets are in `docs/characters/` (none for Tyra or Orion).
- **The battle message line.** It was under the controls and fell off the window on maps 14 tiles tall, so nobody could read
  it. It is now right of the map, bottom aligned (`build_hud` in `map_view.gd`). Still rough: a long enemy report can touch
  the fine print of the forecast panel when both are open.

## Leave alone

- `canon.xlsx` is the source of truth. `canon.db`, `game/data/*.json` and `docs/story/CANON.md` are generated from it and
  from `docs/story/canon.template.md`.
- Nick's words in the `sc_m21_*` scripts.

## Open for Nick

- The Tigers, the southern river cities' spies, want to starve the capital, and their cities mean to invade Anbar. They
  smuggle rare metals for weapons, and coffee, over the mountains.
- Bandits hired by the Tigers wait on the grain road in chapter 3. Jost joins
  there, because they never paid his gang. The Avatar talks Jost round mid-battle.
- Since then (2026-12-24): twelve new classes and 18 combination weapons are named, with no art; `docs/design/WEAPON_PAIRS.md`.
  Ricberta's hammer, as a Templar, was her father's.
- What is the Arcane Knight's weapon called? (Q382)
- Whose relic is in the hilt of the Exarch's Reliquary Sword? (Q386)
- What does the family at the weighbridge in chapter 2 give whoever reaches them? (Q354; a Steel Lance stands in)
- TK: what do Tyra, Orion, Bijou, Anjuli and the old monk look like?
- Is chapter 1's building on the map the tally house, or the granary?
