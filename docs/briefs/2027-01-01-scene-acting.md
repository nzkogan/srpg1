# Acting in scenes: the real art

## Goal
People now walk, turn, strike and fall in scenes, before and after battles. It works, but with plain shapes and poses made in code. This replaces those
with real models, movement and stone. The one image it has to land is Nick's, for Pintra: "a pillar rises from the earth, Pintra falls from it, and then
the pillar crumbles and buries him" (Q561). "It's supernatural, it doesn't need explaining" (Q562), so don't show or hint at a cause.

## Canon it rests on
- `docs/design/HIS_LAKE_PLAN.md`: who Pintra is, and the lake's setting (pale, still, open to the sky).
- `docs/design/SCENE_ACTING_DESIGN.md`: how directions are written and played.
- Videos of what exists: `game/tools/film_scene.gd` makes them from `game/dialogue/tryouts/pillar.txt` and `moves.txt`.

## Build
1. **Strike and fall animations** for each character model, named like the ones they have: `sargath_strike`, `sargath_fall`. Today the files hold only `_idle`
   and `_walk`. Strike should land its blow at 0.62 seconds; fall should end flat on the back within 0.7. Then have `game/scripts/stage_actor.gd` play them
   when they exist and keep its coded poses when they don't.
2. **The other character models.** Nick's PC has more than this branch does (GitHub branch `backup/nick-pc-2026-12-28`, `game/assets/chars/`). Ask Nick before
   bringing them in. A file is picked up by name alone: `jost.glb` is worn by `u_jost`.
3. **The pillar**, in place of `game/scripts/stage_pillar.gd`'s drums and blocks: carved stone, breaking ground, rubble, dust. Keep `setup`, `prepare_crumble`,
   `crumble_at`, `shake_at` and `covered_at`, because the stage runs them on its own clock. Keep the order too: cracks and a shudder, a lean, a break from the top
   down, a heavy landing in dust, then quiet over the heap.
4. **A model for Pintra.** TK: what does Pintra look like?
5. **The ground it happens on.** TK: this waits for the lake's map.

## Done when
- Both try-outs play in `scenes/acting_demo.tscn` with the new art, and the pillar still ends with Pintra fully covered.
- `tools/run_tests.sh` passes.

## Leave alone
The words in any scene, the battle rules, and the direction words themselves (`walk`, `fall`, `raise`), because scripts depend on them. `canon.xlsx` is the
source of truth; `game/data/*.json` and `canon.db` are generated from it.

## Open for Nick
- What does Pintra look like?
