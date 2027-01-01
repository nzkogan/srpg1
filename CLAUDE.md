# CLAUDE.md

Original-IP tactics RPG in Godot 4.3. One developer (Nick), who owns the story and lore; Claude builds code, tools and drafts.

## The rules that matter most

- **canon.xlsx is the source of truth.** Never hand-edit `game/data/*.json` or `canon.db`; they are generated. Change the
  workbook with a small script in `tools/canon_edits/` (openpyxl), then regenerate:
  `rm -f canon.db && python3 build_sqlite.py && python3 export_canon_json.py && python3 canon_validate.py canon.xlsx`.
  CI fails if `game/data` is stale or the validator reports a blocking finding.
- **Nick writes the lore, and Claude's job is to get him writing it** (Nick, 2026-12-18: historically more editor than
  writer). Don't draft canon story, names, dialogue or prose, even to fill a gap a build needs. Ask instead: one open
  question at a time (not a menu of options to pick from), with what canon already fixes and what the answer unlocks.
  If a build can't wait, leave an ugly placeholder (`TK: <the question>`) that can't pass for canon. Record Nick's
  answers in his words. Give editor's notes on what he writes, against what he values (lived-in places;
  historically marginalized civilizations made flesh; twists on the received reading of myths and legends; big,
  dramatic symbolism; adventure in the vein of Feist and Eddings), but don't rewrite his sentences. When he says
  "you decide" or "draft it", push back once. Existing `DRAFTED` material is provisional until he rewrites or
  confirms it. Canon should not read "like an obsessive accountant" (Nick, 2026-12-21): the clerk's desk is where the
  Avatar starts, so don't reach for ledgers, audits and debts as everyone's metaphor. `TRUTH.md` is his to answer; keep pressing for it, never answer it.
- **Plan here, build graphics in Antigravity.** Antigravity is Nick's collaborator for graphics and hands-on Godot
  work, and is better at it. Conceptualize and specify here; write execution briefs in `docs/briefs/` (see its
  README). When its work lands, read it as a teammate's: bring canon and docs into line with it and list questions
  for Nick. Its files are not off limits and its work is not something to correct.
- **Systems are frozen** (2026-11-17 review). Don't add new mechanics. Current priority is a playable, polished vertical
  slice: the prologue, Diadem chapters 1-3, one paralogue. See `PROJECT_HANDOFF.md`.
- **Ask before anything that touches outside systems** (Google Drive, GitHub settings, pushing to `main`).
- Pronouns: use they/them for anyone whose pronouns aren't stated. Generated game text avoids pronouns for units.

## Layout

- `canon.xlsx` workbook; `build_sqlite.py` -> `canon.db`; `export_canon_json.py` -> `game/data/*.json`;
  `canon_validate.py` (rules c01-c16; baseline 0 blocking / 13 warning / 13 info).
- `game/` the Godot project. Main scene `scenes/overworld.tscn`. Battle maps are `scenes/map_*.tscn` driven by
  `scripts/map_grid.gd` (the rules, the turn and input) and drawn by `scripts/map_view.gd` (every node, colour and
  pixel: tokens, tints, labels, forecast panel, action menu). The rules tell the view what changed and write
  `info_text` / `status_text`; they never make nodes. Graphics and UI work goes in the view. The ground
  is painted by `scripts/map_painter.gd` from the tiles and `maps.palette` (balkan / maghreb / cave). Template maps
  (`map_t_*`, `maps.template = yes`) are starting points, played from the overworld's map gallery (M) as try-outs
  that never touch the campaign; see `docs/design/MAP_TEMPLATES_DESIGN.md`.
- Autoloads (`game/project.godot`, in order): Canon, GameState, Supports, Equipment, Progression, Forge, Defections,
  Deputy, Epilogue, Provenance, Mounts, Huma, Almanac, Flashback, Scenes, Patrons, SaveGame.
- `game/tests/test_*.gd` headless tests; `game/tools/sweep.gd` loads every map; `game/tools/autoplay.gd` plays a map to
  the end with a plain player AI (`autoplay_run.gd -- map_d01 --seeds=10 [--without=u_dietmar]` prints win rate, turns,
  HP lost). `campaign_run.gd` plays a whole route with one company and prints its level at each chapter: retune
  `maps.party_level` and the enemies with it (`docs/design/LEVEL_CURVE_DESIGN.md`). Tune maps with them; `test_autoplay` holds the slice's difficulty floor. Before a refactor of the rules,
  `tools/trace_maps.gd -- --out=DIR` records a turn-by-turn trace of every map; run it again after and `diff -r` the
  two (identical means no rule changed). `test_mouse` pushes real clicks at the maps; extend it when input or anything drawn
  over the tiles changes. `tools/shoot_map.gd` saves a screenshot (under `xvfb-run`).
  Latest campaign sweep: `docs/playtest/`.
- `game/dialogue/<scene_id>.txt` scene scripts ("Name: line", "> narration", "@ walk Jost to 4,5" to act on a 3D stage: `docs/design/SCENE_ACTING_DESIGN.md`); `game/art/portraits|backdrops/` art slots
  (see `game/art/README.md`); placeholders stand in until files exist.
- `docs/characters/<id>.md` one sheet per character (canon facts, Nick's Look and review notes, a portrait prompt),
  written by `tools/make_character_sheets.py`, which keeps the Look and Review notes sections when it regenerates.
- `docs/story/LEDGER.md` Nick's answers verbatim and the open questions; read it before asking him anything.
  `LEDGER_ARCHIVE.md` is frozen research: search it by question number, don't read it whole. `CANON.md` is the readable
  canon, generated: edit `canon.template.md` and run `python3 tools/make_canon_doc.py` after any change to the ledger,
  chapters or units (CI checks it). Its voice is plain and about people and places.
- `docs/design/*_DESIGN.md` one doc per built system, each with "Drafted guesses to confirm" and "Not built".
  `WEAPON_PAIRS.md` (which weapon and class goes with each pair of weapon skills) is generated: `python3 tools/make_weapon_pairs.py`.
- `tools/` flipbook/timeline generators, `run_tests.sh`, and `canon_edits/` (every scripted workbook change, kept so it
  can be re-run or reversed). `blender/` scripts for the F0 block-out (the glb is in Git LFS).

## Running things

```
export GODOT=/path/to/Godot_v4.3-stable_linux.x86_64
$GODOT --headless --path game --import        # once per fresh checkout
tools/run_tests.sh                            # every test + the map sweep; or name tests: tools/run_tests.sh test_trial
$GODOT --headless --path game --export-release "Web" ../build/web/index.html   # needs the 4.3 web export templates
```

A cloud container may not have Godot: download `Godot_v4.3-stable_linux.x86_64.zip` from the godotengine GitHub
releases. Run `git lfs pull` if `game/assets/*.glb` is a text pointer.

## Godot gotchas seen here

- Headless `--script` tests extend SceneTree: reach autoloads with `root.get_node("Name")`, and `class_name` scripts
  are not registered, so `preload`/`load` them.
- `GameState.PERSISTED` holds saved state (type-checked through a JSON round trip); `TRANSIENT` must stay
  `["support_focus"]`. Transient hand-offs live on autoloads (e.g. `Scenes.queue`).
- Flashback maps (chapter act `prologue`/`flashback`) skip permadeath, forge, income, deputy ledger, suspend and patrons.
- Units block the other side's movement. Ask `unit_reach` / `enemy_reach` in `map_grid.gd` for where someone can go, not
  `_compute_reachable`, which only knows terrain unless told who is in the way (`docs/design/BLOCKING_DESIGN.md`).
- `autoplay_run.gd -- <map> --level=20` measures later maps with a levelled party; without it everyone is at starting stats.
- The web build uses the Compatibility renderer, single-threaded (no special server headers needed).

## Git

Work on the branch you are given; commit with the attribution trailers the session specifies; no PRs unless asked.
