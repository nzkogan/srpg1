# Heavy armor and the rapier

**Later the same day** the enemies here grew to each map's level (`LEVEL_CURVE_DESIGN.md`), so the results below are out of date.

Nick, 2026-12-31: "We need to assign probably at least one heavy armor unit on every second half map; we probably also need a
rapier type weapon so swordwielders can do something against armored units; rapiers are frequently OP in vanilla Fire Emblem, we
should weaken it a little". On who they are: "Indicates their class mostly, we don’t need to overexplain enemy army composition,
we want diverse, compelling levels above all".

## The enemies

One enemy for each armored class, named after it, all with zone of control: General (lance), Sentinel (sword), Housecarl (axe),
Pavisier (bow), War monk (gauntlets), Baron (tome), Great shield (rites, heals its own) and Immortal (lance, stronger). They are on
the map from the start and never come in waves.

| Map | Armor | What it does there |
|---|---|---|
| The Cinder Track (`map_ct19`) | Pavisier | Holds the far bank: the straight road stops you in the miasma, under its bow. Go around by the edges. |
| The Throat Pass (`map_tp19`) | General, Housecarl | Two hold the pass shut between the cliffs. One has to fall before anyone gets through. |
| The Reunion (`map_rf20`) | Sentinel x2 | Two guard the other column's camp, which the company has to reach. |
| Kaisareia, the Granary District (`map_k21`) | Great shield | Stands by the captain and heals. Cut it off first or hit the captain hard. |
| What Feeds the Colossus (`map_k22`) | War monk | Holds the foot of the colossus, so one tile is left to reach the goal from. |
| The Ledger Comes Due (`map_e31`) | Baron | Armor that casts, walking at your line. Your own armor is the wrong answer. |
| Sanctification (`map_e32_sanctified`) | Bael, Zagan, Purson | Since replaced: three of the nine kings are armored, one in each court (`DEMONS_ARC_DESIGN.md`). |
| The Idol (`map_e32_perverse`) | Pavisier x2 | One bow on each side of the idol, so either way around it stops you in range. |
| The Capture (`map_h31`) | General | Waits at the far end of the siege road. The battle ends when it falls. |
| Subterfuge (`map_h33_mercy`) | Housecarl | Hunts the west side, but armor cannot enter the narrow street. The street is your shelter. |
| The War: First Front (`map_h34_war1`) | General, Housecarl | Two come at different parts of your line, one lance and one axe. |
| The War: Second Front (`map_h34_war2`) | Pavisier, Baron | Bow and tome behind the captains: armor that hurts you from two tiles. |
| The War: Reckoning (`map_h34_war3`) | Immortal x2 | Two hold the slope below the warlord, a tile apart, so the middle stops you. |

The ones who hold a tile are `kind = boss`, which already meant "doesn't leave its post". So they also can't be shoved, bribed or
robbed, and never rout. A defend map is won when a boss falls, so the only one there is The Capture's General,
whose fall is the goal.

## The Rapier

Sword, mid tier, might 7, hit 85, crit 5, weight 5, 25 uses. Might doubles against armor, using the rule the Maul already had. Any
sword user can carry it, and both standard forges make it (300 gold, 240 from the Diadem's) from the start of the game.

How it is weaker than Fire Emblem's: nothing extra against horses, doubled rather than tripled, and less might than a Steel Sword (8)
against everyone else. Damage per blow at level 20 (each strikes twice, except against the war captain, whom only Sigrun and Kest double):

| | General, Steel | General, Rapier | General, Silver | War captain, Steel | War captain, Rapier | War captain, Silver |
|---|---|---|---|---|---|---|
| Sigrun | 9 | 15 | 14 | 14 | 13 | 19 |
| Kest | 4 | 10 | 9 | 9 | 8 | 14 |
| Dietmar | 6 | 12 | 11 | 11 | 10 | 16 |

## Before and after

`autoplay_run.gd`, 20 plays each: wins, average turns to win, HP lost. "Level 20" is `--level=20` (expected growth, certified, Steel weapons), the
level of most enemies there. "Base" is starting stats, the floor.

| Map | Level 20 before | Level 20 after | Base before | Base after |
|---|---|---|---|---|
| map_ct19 | 20/20, 2.0, 4% | 20/20, 3.0, 6% | 20/20, 2.0, 5% | 20/20, 3.0, 31% |
| map_tp19 | 20/20, 1.0, 0% | 20/20, 1.0, 2% | 20/20, 1.0, 0% | 20/20, 1.8, 23% |
| map_rf20 | 20/20, 1.0, 0% | 20/20, 1.4, 2% | 20/20, 1.0, 1% | 20/20, 2.0, 18% |
| map_k21 | 20/20, 2.2, 3% | 20/20, 2.9, 5% | 18/20, 3.4, 38% | 10/20, 5.1, 64% |
| map_k22 | 20/20, 1.0, 1% | 20/20, 1.4, 1% | 20/20, 1.0, 10% | 20/20, 2.0, 33% |
| map_e31 | 20/20, 10.0, 8% | 20/20, 10.0, 4% | 15/20, 10.0, 92% | 10/20, 10.0, 98% |
| map_e32_sanctified | 0/20, -, 10% | 0/20, -, 11% | 0/20, -, 97% | 0/20, -, 100% |
| map_e32_perverse | 0/20, -, 19% | 0/20, -, 18% | 0/20, -, 51% | 0/20, -, 69% |
| map_h31 | 0/20, -, 11% | 0/20, -, 18% | 0/20, -, 97% | 0/20, -, 97% |
| map_h33_mercy | 0/20, -, 10% | 0/20, -, 12% | 0/20, -, 100% | 0/20, -, 100% |
| map_h34_war1 | 20/20, 10.0, 9% | 20/20, 10.0, 5% | 0/20, -, 100% | 2/20, 10.0, 99% |
| map_h34_war2 | 20/20, 10.0, 5% | 20/20, 10.0, 12% | 2/20, 10.0, 99% | 2/20, 10.0, 99% |
| map_h34_war3 | 0/20, -, 16% | 0/20, -, 13% | 0/20, -, 95% | 0/20, -, 97% |

What it showed, **before the goals were fixed the same day** (`SECOND_HALF_GOALS_DESIGN.md` has the newer results):

- **Five of these maps can't be won by anyone**, before or after: `map_e32_perverse`, `map_h31`, `map_h33_mercy` and `map_h34_war3` ask you to seize a
  tile that isn't on the map, and `map_e32_sanctified` is a defence with no turn limit and no boss. The 2026-12-17 sweep wrongly put
  that down to weak parties.
- At level 20 the second half is easy everywhere. Armor adds a turn or so, not danger.
- The Throat Pass, the Reunion and What Feeds the Colossus can still fall on turn 1 at level 20, because the captain stands beside the goal and not on it.
- Giving the sword users Rapiers changes the map totals very little: few of the company use swords. The table above is the better measure.

## Drafted guesses to confirm

- The second half starts at chapter 19, after Sarn (chapter 18), which Nick put "around mid game" (ledger Q376). All eight paralogues open before it.
- Every number, tile and job above.
- The company now deploys together on the west side of the Throat Pass. It used to start on both sides of the pass, which made holding it pointless.

## Not built

- Armor for chapters 32 to 35 of the Enlightened One's road and the Kaisareia Trial, which have no maps yet.
- The rapier's picture in the weapon flipbook.

Data: `tools/canon_edits/heavy_armor.py`. Tests: `game/tests/test_blocking.gd`.
