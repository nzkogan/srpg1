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
- If you win without talking to Jost, and Jost is still alive, Jost joins afterwards anyway.
- Where Jost stands: by the west road, near the wagon that used to be lost in most battles. Measured 2026-12-24 with
  `autoplay_run` (20 battles): it was lost once, and all 20 were won. Without Dietmar, 5 of 20 were won (none before).

## Not built

- A talk scene with portraits. The words show in the message line.
- The boss getting away. Jost says he will ("flank him or he'll get away", Q372), but the captain has no rule for running
  yet; it waits on Q373 and on Nick, because systems are frozen.
