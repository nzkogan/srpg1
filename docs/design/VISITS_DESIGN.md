# Visits

Nick, 2026-12-24 (story ledger, Q351): "you can get a helpful item if you reach the family in FE GBA style". So far only
the weighbridge (`map_d02`) has one.

## Rules

- A family's door is a tile with a gold frame. Any unit of yours that stops there is given what the family has. It goes
  into the convoy.
- It doesn't use up the unit's action. Each door gives once a playthrough, even if you replay the map.
- **Data:** `maps.visits`, "row,col:weapon_id", more than one split with "|". `canon_validate.py` checks the tile and the item.
- **Code:** `map_grid.gd` (`_open_visits`, `_visit`), `map_view.gd` (`add_visit`, `remove_visit`). Tests:
  `game/tests/test_visits.gd`.

The family gives Throwing Knives: "1-2 range throwing knives usable by sword weilders" (Q354).

## Drafted guesses to confirm

- The knives' numbers: might 4, hit 80, crit 5, weight 3, 20 uses. Forges don't make them (`weapons.not_forged`).
- Where the house is: the far corner from the captain, so reaching it is a detour.
- Losing the map after a visit doesn't take the item back.

## Not built

- Words at the door. The game only says who was given what.
- Soldiers don't threaten the house, so there is no hurry to reach it.
- The auto-player ignores doors.
