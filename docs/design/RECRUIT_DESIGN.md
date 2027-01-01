# Recruits

Nick, 2026-12-24 (story ledger, Q368): "Avatar talks to him mid-battle, Fire Emblem style". So far only Jost, on the
grain road (`map_d03`).

## Rules

- A recruit starts the battle on the other side, under their own name. They
  hesitate ("you there, you hesitate", Q369): they don't move or start a fight, but they strike back if struck. The enemy
  turn says so ("Jost hesitates."), which is the hint to go and talk.
- One person in the company can talk them round: for Jost, the Avatar. Stand beside them and Talk. It always works, and
  takes the speaker's action. Anyone else is told who to send, at no cost.
- They change sides on the spot, keep the HP they had left, and can move and act that same turn.
- They can't be captured or bribed.
- **Data:** `encounter_spawns.recruit_unit_id` (who joins) and `recruit_by_id` (who can talk to them). What is said is the
  archetype's `talk_line`; the answer is `recruit_reply`. `canon_validate.py` checks both ids.
- **Code:** `map_grid.gd` (`_recruit`, `_recruit_waits`, `_note_recruit_falls`), `map_view.gd` (`add_unit_token`). The
  auto-player leaves recruits alone and sends the right person to talk. Tests: `game/tests/test_recruit.gd`.

## Drafted guesses to confirm

- If you kill Jost, Jost is dead for good.
- (Confirmed, Nick, 2027-01-01, Q499: if you win without talking to Jost, and he is still alive, he "just volunteers at the campground
  afterwards". `flag_d03_jost` = `talked`, `volunteers` or `fell`; `sc_d03_camp` plays on `volunteers`.)
- Where Jost stands: by the west road, near the wagon that used to be lost in most battles. Measured 2026-12-24 with
  `autoplay_run` (20 battles): it was lost once, and all 20 were won. Without Dietmar, 5 of 20 were won (none before).

## Not built

- A talk scene with portraits. The words show in the message line.

## The boss who runs

Nick, 2026-12-24 (Q373): "the boss does try to escape, he drops a member card to a secret shop later in the game. If he gets
away there are more enemies in a later map". Built because Nick decided it, though systems are otherwise frozen.

- Nick, 2027-01-01 (Q495), wants him harder to catch. DRAFTED: he starts three tiles nearer his way out, a few steps east of the bridge.
- The boss stands his ground until anyone in the company is within 4 tiles, or until hurt. Then he stops fighting and runs,
  a full move a turn, for the north-east corner. That takes him past the ford, so "flank him" (Q372) is good advice.
- Caught: the member card drops. Reaching the corner, or still being on the field when the map is won, counts as away.
- `flag_d03_boss` is set to `caught` or `escaped` when the map is won, never before.
- **Data:** `encounter_spawns.runs_within`, `run_to_row`, `run_to_col`, `keepsake`, `outcome_flag`. **Code:** `map_grid.gd`
  (`_loses_nerve`, `_enemy_run_to`, `_settle_outcomes`). Tests: `game/tests/test_boss_runs.gd`.
- **Drafted guesses to confirm:** the 4 tiles, the corner, and that an unbeaten boss counts as away.
- **If he got away** he is "at the Stranded Harbour, he's working for the Tigers now" (Q374): on `map_d07`'s seize tile, with
  two men. `encounter_spawns.only_if` (`flag_id=value`) puts a row on the map only then; `arrival_line` shows as it opens.
  Drafted: the two men, where they stand, the same stats as before, and that he doesn't run a second time or drop the card.
- **Not built:** the secret shop the card opens; see `SHOP_DESIGN.md`. Until then the card does nothing.
