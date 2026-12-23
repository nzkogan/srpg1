# Support talks between chapters

## Goal
After a chapter is won, the player gets a short, quiet moment with the company: two talks to spend on pairs of
companions. Choosing who talks is the point. It should feel like an evening in camp after the fighting, picking who
sits with whom, not like a stats screen. When a talk opens a new support rank, the player should want to read that
scene right away.

## Canon it rests on
- Nick's decision, 2026-12-19 (`docs/story/LEDGER.md`, the answer to Round 2q): "a post chapter menu option to let
  finite character interactions happen if people want to enhance supports".
- The `supports` tab in `canon.xlsx`: 153 chains, each with C/B/A scenes and S on the romance-eligible ones. Every
  scene is still DRAFTED.
- `supports.head_start_points`: Ricberta and Sigrun start 3 points ahead (ledger Q235 to Q237).

## Build
The rule is built and tested. This brief is the look and the flow.
- **The rule, already in `game/scripts/supports.gd`:**
  - `Supports.talks_left()` gives the talks left.
  - `Supports.can_talk(chain_id)` returns `{ok, reason}`; `reason` is player-facing.
  - `Supports.talk(chain_id)` returns `{ok, reason, rank}`; `rank` is the rank just reached, or "".
  - `TALKS_PER_CHAPTER` is 2 and `TALK_POINTS` is 2.
  - Each campaign map won sets the talks to 2. They don't carry over, and flashback maps don't grant them.
  - A pair may talk only if both are alive and they've fought side by side at least once.
- **What exists now:** a plain version in the support viewer (`game/scripts/support_viewer.gd`, S on the overworld).
  T spends a talk on the selected pair, the footer shows the talks left and the last result, and a new rank is
  tagged NEW.
- **What to make:**
  - A screen or panel the player can reach right after a chapter's win (and from the overworld while talks are
    left), showing the company and who can talk.
  - Pairs that can talk are easy to find. Pairs that can't show the reason from `can_talk`, and romance-eligible
    pairs are marked.
  - Spending a talk is a deliberate act, with a confirm, since talks are scarce.
  - When a talk opens a rank, the player can go straight to that scene. The viewer's `focus_chain` already does
    this.
  - Portraits if they exist (`game/art/portraits/`), placeholders if not.
- Keep the T key in the viewer working, or replace it and update `test_support_viewer`.

## Done when
- After winning d01 in a fresh campaign, the player can spend two talks and read any scene they open.
- `tools/run_tests.sh` passes.
- The rules (`map_grid.gd`, `supports.gd`) are untouched, or `tools/trace_maps.gd` gives the same trace before and
  after.

## Leave alone
- `canon.xlsx` is the source of truth; `game/data/*.json` and `canon.db` are generated from it.
- The talk rule in `supports.gd` (counts, points, gates). If a number feels wrong in play, note it for Nick rather
  than changing it.
- Support scene text. It's all DRAFTED and Nick's to rewrite.

## Open for Nick
- TK: Is a talk a scene of its own (a few lines between the pair), or only the act of choosing them? If it's a
  scene, the words are Nick's.
- TK: Should the screen open by itself after every win, or wait for the player to ask?
