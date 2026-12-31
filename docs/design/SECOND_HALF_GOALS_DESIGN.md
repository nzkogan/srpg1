# Goals for the second half maps

**Later the same day** the enemies on these maps changed (`LEVEL_CURVE_DESIGN.md`). The goals are the same; the results below are out of date.

2026-12-31. Five maps couldn't be won by anyone, and three fell on turn 1. **Every goal here is DRAFTED**: Nick hasn't chosen them. No new
mechanics and no story; each uses a way to win the game already had.

| Map | Before | How it is won now | Turns at level 20 |
|---|---|---|---|
| The Throat Pass (`map_tp19`) | Turn 1 | The captain stands on the checkpoint, inside the held pass. The company starts in the corner below it. | 2 to 3 |
| The Reunion (`map_rf20`) | Turn 1 | Four of the company reach the other column's camp. Two Sentinels guard it. The captain in mid-field can be left alone, or fought for the drops. | 4 |
| What Feeds the Colossus (`map_k22`) | Turn 1 | Same goal, but the company starts across the rubble. Nobody stands on the goal; a War monk leaves one way in. | 3 |
| The Capture (`map_h31`) | Can't be won | Bring down the General at the far end of the siege road while two captains come at you. It can't be waited out. | 3 to 4 |
| Subterfuge (`map_h33_mercy`) | Can't be won | Reach the foot of the hidden image, inside a narrow street riders and armor can't enter. A captain blocks half of it. | 3 |
| The War: Reckoning (`map_h34_war3`) | Can't be won | The warlord stands on the goal, on high ground nobody can ride up to. | 3 to 5 |
| The Idol (`map_e32_perverse`) | Can't be won | He stands on the goal behind the Idol. Come round one side or the other, past a bow. | 3 to 5 |
| Sanctification (`map_e32_sanctified`) | Can't be won | Changed later the same day: beat all nine kings (Nick; `DEMONS_ARC_DESIGN.md`). It was "hold until turn 10". | 9 |

At level 20 the auto-player wins all eight, 20 of 20. At starting stats: Throat Pass 5, Reunion 8, Colossus 20, Capture 0, Subterfuge 1, Reckoning
0, Idol 2, Sanctification 10.

The battle's status line now says how a map is won ("Goal: ..."), which nothing on the battle screen did. The validator now fails a map
with no goal, so this can't come back unnoticed.

## For Nick (canon doesn't settle these)

- TK: where is the Hierophant in The Capture, and who takes him alive? Today the battle ends when a nameless General falls.
- TK: is the boss of The Idol the Enlightened One himself? Canon says "the party fights HIM directly"; the game has a generic Warlord there.
- TK: is the warlord at the Reckoning somebody?
- Settled: Sanctification ends when all nine kings are beaten.

## Known limits

- The Reunion can't be won with fewer than four people left.
- The two "buy something" maps (chapters 15 and 18) still can't be won. They wait for the shop.

Data: `tools/canon_edits/goals_second_half.py`, the four map files and two scenes. Tests: `game/tests/test_blocking.gd`; `canon_validate.py` rule c07y.
