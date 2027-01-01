# Acting in scenes -- design and status

Status: **built, and used by no scene in the game yet** (2027-01-01). Nick's go-ahead: "Well do number 2", where number 2 was characters acting on the
map, the way older Fire Emblems do it. An exception to the systems freeze, for scenes only: no battle rule changes.

## Writing it

A scene's script (`game/dialogue/<scene_id>.txt`) can have lines that start with `@`. They're acted in the order they're written, and the next spoken line
waits for them. One line is one beat. `&` puts two things in the same beat. Tiles are `column,row`, counted from 0 at the top left.

| To | Write |
|---|---|
| Choose the ground | `@ stage plain 9x9` or `@ stage prologue` (the 3D Ur-Nashet) |
| Put someone on it | `@ place Jost at 2,4 facing east` |
| Walk, round corners too | `@ walk Jost to 4,4 4,6` |
| Turn | `@ turn Jost to Kest` (or to a tile, or `north`) |
| Strike | `@ strike Jost at Kest`. From two or more tiles away, something small flies across instead. |
| Fall | `@ fall Kest`, or `@ fall Kest to 6,4` to land on a tile |
| Wait | `@ pause 1.5` |
| Move the camera | `@ camera on Jost close`, `@ camera follow Jost far from west`. Sizes: close, middle, far. |
| Take someone off | `@ leave Kest` |
| Raise a pillar | `@ raise pillar at 4,4 height 4`. It lifts whoever stands there. |
| Bring it down | `@ crumble pillar`, or `@ crumble pillar onto Kest` to bury them |

Add `over 3` to the end of any of them to set how many seconds it takes.

## How it plays

- The words get out of the way while people act, and come back with the next line. Enter skips to the end of the acting. Escape skips the scene, but still
  stops at a choice.
- A script with no `@` lines plays as it always has, with its painted backdrop. A script with them shows the 3D stage instead of the backdrop.
- People wear their 3D model if `game/assets/chars/<name>.glb` exists. Only Sargath and the garrison guard have one on this branch. Everyone else is a plain
  robed figure in their portrait placeholder's colour.
- Those two models have idle and walk animations and nothing else. The strike and the fall are made in code, by swinging the arm and tipping the body over.
- The fallen are left out, as their lines are: any direction that names someone who has died is dropped.
- A direction that can't be read is skipped with a warning. `test_scene_acting` reads and plays every script in the game, so a typo fails the tests.

## The collapse

Nick, on the first version: "Essentially, the pillar crumbling may need a little work" (2027-01-01). Now the pillar cracks and shudders, leans toward whoever it will
bury, and breaks from the top down into uneven pieces that bounce and settle. A stump stays standing. The heap covers the body from feet to head, and the dust clears
before the next beat. With nobody to bury and nowhere to lean, it comes straight down. He didn't say what was wrong, so the changes are Claude's guess.

## The try-outs

`game/dialogue/tryouts/` holds scripts that nothing in the campaign plays. Run `scenes/acting_demo.tscn` by itself to watch one (it starts again when it ends);
its `try_script` setting says which.

- `pillar.txt`: Nick's "a pillar rises from the earth, Pintra falls from it, and then the pillar crumbles and buries him", in stand-in shapes.
- `moves.txt`: each everyday direction, on the 3D prologue.

`tools/film_scene.gd` films a script for a phone.

## Code

`stage_directions.gd` reads the lines. `scene_stage.gd` is the stage, with `stage_actor.gd` and `stage_pillar.gd`. `scenes.gd` hands each line its
directions as `stage`, and `scene_screen.gd` plays them. It runs on its own clock and a fixed seed, so a scene looks the same every time.

## Drafted guesses to confirm

- It's built on the 3D look, not on the 2D battle maps.
- Pintra is standing where the pillar rises, and it lifts him. He falls to one side, and the pillar comes down that way.
- All the timings and camera distances.

## Not built

- Any real scene using it. His Lake's map and story aren't finished.
- Stages made from the other battle maps: only the prologue has a 3D map.
- Anything acted during a battle. Scenes still play before and after.
- Sound.
