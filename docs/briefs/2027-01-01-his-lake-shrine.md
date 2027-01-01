# His Lake: the shrine

## Goal
The company wakes in a soul trial: an old shrine of pale stone, open to the sky, still, with clear water across it and green growing through it. Giant stone heads
stand around it and a saint is locked behind a door at the back. The one image to land: the last head speaks, the door opens, and he dies anyway.

Nick wants "something like the vibe of Shirley's Shrine in Legend of Dragoon as a setting" (Q557). That is the mood only: none of its people, layout, traps or puzzles.

## Canon it rests on
- `docs/design/HIS_LAKE_PLAN.md` (story), `docs/design/HEADS_AND_DOOR_DESIGN.md` (rules), `game/data/maps/map_p_pambo.txt` (the ground).
- Nick's words: "Ghost soldiers of varying classes" (Q568); "a pillar rises from the earth, Pintra falls from it, and then the pillar crumbles and buries him" (Q561).
- A video of how it plays with stand-ins comes from `game/tools/film_chapter.gd`.

## Build
1. **The shrine's palette** in `game/scripts/map_painter.gd`: white stone, moss, clear water. It uses `balkan` now. A new palette name also goes in `maps.palette` and the
   list in `canon_validate.py`; ask for that change here. Keep it apart from chapter 7, which is dark and under the sea.
2. **The giant heads**, in place of the plain faces `map_view.gd` draws in `build_shrine`. Each fills the wall tile above its gold frame. They need a silent look and a
   spoken one (`mark_head_spoken`).
3. **The door**, two tiles wide, shut and opening (`open_door`). It should be in sight from the start, and the saint visible behind it.
4. **Ghosts.** The eight enemies here should look dead at a glance and still show their class.
5. **The pillar and rubble**, and Pintra's model: already in `2027-01-01-scene-acting.md`. Here it needs this shrine as its ground (a new stage set in
   `game/scripts/scene_stage.gd`, beside `plain` and `prologue`).
6. **Pambo's island and Pelagos** as stages for the talks: an island in a lake, "seemingly tropical" (Q440); a fishing village at evening.
7. **Cats around Pambo** (drafted, not Nick's). The stand-ins are in `stage_actor.gd`. Nobody in the scene may notice them, because a villager brings them up later.

## Done when
- The chapter plays from the talk to the last villager with the new art, and `tools/run_tests.sh` passes.
- On a phone screen you can tell which heads are still silent and whether the door is open.

## Leave alone
The words in any scene and the rules in `map_grid.gd`. `canon.xlsx` is the source of truth; `game/data/*.json` and `canon.db` are generated from it.
Don't show or hint at what raises the pillar: "It's supernatural, it doesn't need explaining" (Q562). Pambo keeps long sleeves over his wrists and throat (Q440), and
nothing in the picture may suggest a wound, or that he knows Pintra.

## Open for Nick
- What does Pintra look like?
- Whose faces are on the giant heads?
