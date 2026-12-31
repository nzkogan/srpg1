# Blocking, Pass and zone of control

Nick, 2026-12-31. Asked whether everyone should block the square they stand on, with armor also controlling the squares around
it: "The former". On armor: "I think heavy armored units get zone of control as a special passive skill, balances my natural
bias for dodge tanks". On Pass: "I am ok with some advanced enemy classes having pass though". An exception to the systems
freeze, at Nick's request.

## Rules

- **Blocking.** Every unit blocks its tile to the other side, for both armies. Wagons and civilians block too. You still
  walk through your own side, and nobody can stop on a taken tile.
- **Pass.** Grappler, Cestus, Monk, Ash Ascetic, Toa, Thief, Assassin, Trickster and Jaguar knight walk through enemies and
  ignore zones. War monk, Guardian and Kyudoka don't have it.
- **Zone of control.** Entering one of the four tiles beside an opposing armored unit stops the walk there, for both armies. The
  turn goes on: whoever is stopped can still attack or act. Nick, 2026-12-31: "I don’t think it should end the turn, just
  prevent further movement." Starting beside one, you may walk away freely.
- **Data:** `classes.movement_skill` = `pass` or `zone` (`tools/canon_edits/movement_skills.py`; `canon_validate.py` checks it). It goes
  by class, not by movement type, because wagons move as armor too. A defector who comes back as a lieutenant keeps the
  skill of the class they left with.
- **Code:** `map_grid.gd`. `has_pass(row)` and `has_zone(row)` take a roster row or an enemy's archetype. `unit_reach(unit)` and
  `enemy_reach(inst, budget, moved)` answer without changing the battle; `moved` ({punit_id: tile}) asks "what if this unit
  stood there?", which the battle UI's arcs need. Tests: `game/tests/test_blocking.gd`.
- Difficulty before and after: `docs/playtest/BLOCKING_2026-12-31.md`.

## Drafted guesses to confirm

- That Pass ignores zones.
- The armored classes: Sentinel, General, Housecarl, Pavisier, War monk, Baron, Great shield, Immortal.
- Fliers are blocked and stopped like anyone else.
- A bribed enemy blocks nobody. Someone waiting to be talked round (Jost) still blocks.
- Enemies who flee or run for it are blocked too, so they can be boxed in.
- Being pushed or pulled ignores zones.

## Not built

- Any mark on the map for Pass or zones (Antigravity's, in the battle UI brief).
- Any mark for Pass matters more now: two enemies have it, the Grappler and the Jaguar knight (`LEVEL_CURVE_DESIGN.md`). An enemy gets either skill from `enemy_archetypes.movement_skill`; the armored ones have zones (`HEAVY_ARMOR_DESIGN.md`).
- The 3D prologue, which has its own movement (`f00_board.gd`).
- The auto-player doesn't hold a choke point or use armor as a wall on purpose.
