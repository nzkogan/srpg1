# Heads and a door

Nick, 2027-01-01 (story ledger, Q558): "Clearing enemies lets the character interact with a giant head that recites charges towards the saint in different
corners of the map. Completing all opens the door, and then you see the saint martyred anyway." Built the same day on his "Yes build all of it", as the one
approved exception to the systems freeze. Only His Lake (`map_p_pambo`) uses it. The story is in `HIS_LAKE_PLAN.md`.

## Rules

- A giant head stands in a wall tile. The gold-framed tile below it is where you stop to hear it. Anyone can, and it doesn't use up their action.
- Each head speaks once. The charges come in the same order whichever head is used first.
- A guard standing on the gold frame keeps everyone off it. Guards are bosses, because only bosses keep their post.
- When the last head has spoken the door opens, for both sides and for the rest of the battle. Reaching the saint then wins.
- Getting in some other way, on wings, doesn't win while the door is shut.
- A suspended battle remembers which heads have spoken.
- **Data:** `maps.heads` and `maps.door_tiles` ("row,col|..."), `maps.head_charges` (one a head, in order), `maps.captive` (the name on the saint's
  tile), on a `seize` map. `canon_validate.py` checks them. `scenes.depends_on_won` ("map_d07" or "map_d07=no") lets a scene know which road the company took.
- **Code:** `map_grid.gd` (`_hear_head`, `door_open`), `map_view.gd` (`build_shrine`, `mark_head_spoken`, `open_door`). The auto-player knows how to use
  heads. Tests: `game/tests/test_heads_and_door.gd`. Video: `game/tools/film_chapter.gd`.

## Falling in the trial

Whoever falls is back with the company after the battle, with their weapon and pack (Nick picked "They wake up on the island", 2027-01-01). The battle says so as they go
down. If the Avatar falls, the battle is still lost. Data: `maps.falls_final` = "no", only on this map; anywhere else, a fall is final once the map is won.

## How hard it is

Ten campaigns on each road with the auto-player, which plays carelessly:

| Road | Company on arrival | Won first try | Turns | HP lost | Falls |
|---|---|---|---|---|---|
| Diadem | 13 | 9/10 | 6.3 | 23% | 0.4 |
| Assembly | 12 | 10/10 | 7.8 | 37% | 0.8 |

Other paralogues near this level cost 14 to 29%, and Vashti Gate 32%. So the Diadem's road is in line and the Assembly's is on the hard side. The ghosts are a level under
the map's usual (11, and 13 for the guards). To move it, change `LOWER` in `tools/canon_edits/level_curve.py` and the levels in `his_lake.py`.

## Drafted guesses to confirm

- Seven heads with one charge each, three of them guarded, and where everything stands.
- The eight ghosts: a Sentinel, a Sniper and a Warlock on guard; a Swordmaster, a Falcon knight, a Billman, a Soldier and a Bishop who roam.
- The Silver Axe and Svyatogor's Grip, which the old battle dropped, are on the Sentinel now.
- Who goes: the Avatar, Hedron, Jost, Ricberta, Sigrun and Emmerich. As on other shared maps, the list is the same on both roads, so Jost, Sigrun and
  Emmerich also turn up on the Assembly's. The scenes there don't show them.

## Not built

- The heads' own words: `[TK: how does the head put this charge?]` shows after each charge.
- Ghostly looks, the shrine, the real heads, door and pillar: `docs/briefs/2027-01-01-his-lake-shrine.md`.
- Ghosts can still be talked to, bribed or captured like any enemy.
