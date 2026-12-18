# Briefs

A brief is a piece of work conceptualized here and built in Antigravity (graphics, scenes, anything hands-on in
Godot). One file per brief: `docs/briefs/<yyyy-mm-dd>-<short-name>.md`. Nick hands the file to Antigravity. Once the
work lands, the brief gets a short "Landed" note at the bottom: what was built, what changed from the plan, and any
questions it raised.

A brief carries story only once Nick has written or confirmed it. Where the story isn't settled yet, the brief says
`TK: <the question>` and the build works around it.

## Template

```
# <Name>

## Goal
What the player sees and feels, in a paragraph. The one image it has to land.

## Canon it rests on
The canon.xlsx tabs and rows, TRUTH.md answers and character sheets it draws on (links, not copies).

## Build
What to make: scenes, scripts, models, shaders. For a battle map's look, the view is `game/scripts/map_view.gd`;
the rules in `map_grid.gd` stay as they are unless this brief says otherwise.

## Done when
What can be seen or played, plus: `tools/run_tests.sh` passes; if the rules were touched, `tools/trace_maps.gd` gives
the same trace before and after.

## Leave alone
`canon.xlsx` is the source of truth, and `game/data/*.json` and `canon.db` are generated from it. Anything else this
piece shouldn't touch.

## Open for Nick
Story questions this work raises. These are for Nick to answer, not for the build to decide.
```
