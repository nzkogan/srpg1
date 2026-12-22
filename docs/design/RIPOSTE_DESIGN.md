# Chi Riposte

Nick, 2026-12-22 (story ledger, Q294): "Chi Riposte is another combat skill for the avatar, let's them take a defensive
stance where they take 10% more damage in order to deliver 20% more damage in response". The old monk taught it to them
long before the game starts (Q293).

## Rules

- **Who.** The Avatar only, on both routes, from the first map. It takes no ability slot.
- **How.** [K], or Chi Riposte in the action menu. It takes the action for the turn; the Avatar may still move first.
- **What.** Until your next turn, each blow that lands on the Avatar does 10% more damage, and each blow the Avatar
  answers with does 20% more. Crits count. Damage is rounded, so a very small blow may not change.
- It only helps against an enemy the Avatar's weapon can reach. An archer two tiles away takes no answer.
- Enemies see the stance: their choice of target counts the extra damage both ways.
- If Edda refreshes the Avatar, the stance ends. A suspended battle keeps it.
- **Code:** `combat.gd` (`damage`: `take_pct`, `deal_pct`), `map_grid.gd` (`can_riposte`, `take_riposte`). Numbers:
  `prm_riposte_take_pct`, `prm_riposte_deal_pct` (`tools/canon_edits/chi_riposte.py`). Tests: `game/tests/test_riposte.gd`.

## Drafted guesses to confirm

- That it costs the action, lasts one enemy phase, and can be used every turn.
- That it is there from the start.

## Not built

- Any look for the stance on the map (a job for Antigravity, in `map_view.gd`). The rules only write text.
- The auto-player never uses it.
- Soul Induction, the lesson built on it (`KINDRA_DESIGN.md`).
