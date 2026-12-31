# Retrieve

Nick, 2026-12-27 (story ledger, Q434): "the map ends once they get the root and the Avatar and Ricberta escape or the monster is
slain". Built 2026-12-28 with his approval, as an exception to the systems freeze. The Dove Colony (`map_p_karkadann`) and
chapter 34 (`map_e34`) use it.

## Rules

- The prize is a tile with a gold frame. Any unit that stops there takes it.
- After that the way out opens. The map is won once everyone who must escape has got out. Someone who never came, or has
  fallen, isn't waited for. The Avatar's death still loses the map.
- Bringing down the guardian (the boss) also wins, with or without the prize. So does capturing it, which was already
  possible for the great beasts. `maps.guardian_wins = no` turns this off: in chapter 34 only the rune stone wins (Q455).
- **Data:** `maps.objective_verb = retrieve`, `retrieve_tile` ("row,col"), `retrieve_item`, `must_escape_ids`. The way out is the
  map's `E` tile. `canon_validate.py` checks them.
- **Code:** `map_grid.gd` (`_retrieve_step`, `_check_retrieved`, `_boss_resolved`). Tests: `game/tests/test_retrieve.gd`.
  `autoplay_run.gd -- map_p_karkadann --sneak` plays for the root instead of the beast.

## Drafted guesses to confirm

- The silkroot grows right behind the Karkadann, and the way out is the bottom right corner.
- The Karkadann keeps its post until the root is taken, then gives chase.
- The Avatar now deploys here; the old roster left the Avatar out.

## Not built

- A scene for a captured beast. Slain, the doves become one bird (`sc_p_karkadann_bird`, ledger Q435); otherwise the old draft
  (`sc_p_karkadann`) plays. `scenes.depends_on_named` ("nmd_karkadann=slain" or "=alive") picks between them.
