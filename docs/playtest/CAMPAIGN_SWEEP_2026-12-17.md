# Campaign sweep, 2026-12-17

The auto-player (`game/tools/autoplay.gd`) played every campaign battle map, 10 seeds each:

```
godot --headless --path game --script res://tools/autoplay_run.gd -- <every campaign map> --seeds=10
```

This is a report. No map, roster or canon was changed because of it.

**What the numbers mean.** Each map is played with its own scene's deploy roster at **base stats**, meaning each
unit's canon starting numbers with no levels gained and no forged weapons. That is a fair test for Act 1 and the
prologue. For Act 3 it is the floor: a real party will be stronger, so heavy losses there are expected and don't on
their own mean the map is wrong. The auto-player plays a plain game (fight what is in reach, finish the weakest, walk
to the objective). It never uses the class actions (talk, bribe, shove, supply, sapper) and doesn't buy anything.

## Worth a look first

1. **Eight seize maps are won on turn 1 by walking onto the tile.** The seize tile is 2 to 5 tiles from the deploy
   line, so the fastest unit takes it before anyone fights. Each was won 10 of 10, in 1 turn, with almost no HP lost:
   `map_a09` (Torvald), `map_d07` (Dietmar), `map_tp19` (Dietmar), `map_rf20` (Torvald), `map_k22` (Solveig), and the
   paralogues `map_p_anzu`, `map_p_shadhavar` and `map_p_simurgh` (all Waldrada). Options: move the deploy row
   back, move the seize tile, or gate the seize on the boss (as `boss_gated_until_turn` already does elsewhere).
2. **Diadem 3 (`map_d03`) still leans on Dietmar.** With Dietmar: won 9 of 10. Without Dietmar: won 1 of 10, and the
   lead wagon was lost every time. It is the slice's escort, so this matters more than most.
3. **`map_a03` (Act 1, escape) is a meat grinder.** Won 5 of 10 over 13 turns, 79% of HP lost, 67 units lost across
   the runs (Anselm, Maren and Gunnar fell in every run). For an Act 1 map at base stats that is the harshest result
   in the campaign.
4. **Two Act 2 maps run very close to the edge:** `map_m22` (defend; won 6 of 10, 96% HP lost) and
   `map_p_buried_works` (paralogue seize; won 3 of 10, 94% HP lost).
5. **The purchase maps aren't measured.** `map_b15` and `map_r16` (objective `purchase`) were never won because the
   auto-player doesn't know how to buy anything. They need a human playtest or a purchase step in the auto-player.

## Act 3 at base stats

These fail at base stats, which is expected to some degree. Re-run them with a levelled party before drawing
conclusions: `map_h31`, `map_h33_mercy`, `map_h34_war1` and `map_h34_war3` (0 of 10 each), `map_h34_war2` (2 of 10),
`map_e32_perverse` and `map_e32_sanctified` (0 of 10), `map_e31` (9 of 10 but 90% HP lost). `map_k21` and `map_k22`
were fine.

## Every map

| Map | Act | Objective | Won | Avg turns | HP lost | Units lost |
|---|---|---|---|---|---|---|
| map_f00 | prologue | seize | 10/10 | 9.0 | 0% | 0 |
| map_f01 | flashback | defend 8 | 10/10 | 8.0 | 29% | 3 |
| map_f02 | flashback | defend 8 | 10/10 | 8.0 | 39% | 0 |
| map_a01 | 1 | escort | 10/10 | 3.0 | 5% | 0 |
| map_a02 | 1 | defend 8 | 10/10 | 2.0 | 4% | 0 |
| map_a03 | 1 | escape | 5/10 | 13.2 | 79% | 67 |
| map_a07 | 1 | defend 8 | 10/10 | 2.6 | 38% | 14 |
| map_a09 | 1 | seize | 10/10 | 1.0 | 0% | 0 |
| map_a10 | 1 | seize | 10/10 | 2.0 | 18% | 5 |
| map_d01 | 1 | seize | 10/10 | 3.7 | 23% | 0 |
| map_d02 | 1 | seize | 10/10 | 4.0 | 17% | 0 |
| map_d03 | 1 | escort | 9/10 | 6.8 | 23% | 6 |
| map_d05 | 1 | survive 10 | 10/10 | 10.0 | 16% | 5 |
| map_d07 | 1 | seize | 10/10 | 1.0 | 0% | 0 |
| map_d10 | 1 | seize | 10/10 | 2.5 | 64% | 28 |
| map_b15 | 2 | purchase | 0/10 | - | 2% | 0 |
| map_c21 | 2 | defend 6 | 10/10 | 6.0 | 6% | 0 |
| map_ct19 | 2 | escape | 10/10 | 2.0 | 5% | 0 |
| map_m21 | 2 | escort | 10/10 | 4.0 | 2% | 0 |
| map_m22 | 2 | defend 8 | 6/10 | 8.0 | 96% | 71 |
| map_r16 | 2 | purchase | 0/10 | - | 0% | 0 |
| map_rf20 | 2 | seize | 10/10 | 1.0 | 1% | 0 |
| map_tp19 | 2 | seize | 10/10 | 1.0 | 0% | 0 |
| map_v21 | 2 | seize | 10/10 | 2.0 | 46% | 31 |
| map_v22 | 2 | defend 8 | 10/10 | 8.0 | 1% | 0 |
| map_x11 | 2 | escort 9 | 10/10 | 8.1 | 46% | 43 |
| map_e31 | 3 | defend 10 | 9/10 | 10.0 | 90% | 72 |
| map_e32_perverse | 3 | seize | 0/10 | - | 51% | 50 |
| map_e32_sanctified | 3 | defend | 0/10 | - | 97% | 92 |
| map_h31 | 3 | seize | 0/10 | - | 97% | 83 |
| map_h33_mercy | 3 | seize | 0/10 | - | 100% | 80 |
| map_h34_war1 | 3 | survive 10 | 0/10 | - | 100% | 80 |
| map_h34_war2 | 3 | survive 10 | 2/10 | 10.0 | 99% | 78 |
| map_h34_war3 | 3 | seize | 0/10 | - | 94% | 79 |
| map_k21 | 3 | defend 10 | 10/10 | 5.2 | 49% | 31 |
| map_k22 | 3 | seize | 10/10 | 1.0 | 11% | 3 |
| map_p_anzu | paralogue | seize | 10/10 | 1.0 | 0% | 0 |
| map_p_buried_works | paralogue | seize | 3/10 | 5.0 | 94% | 54 |
| map_p_huma | paralogue | escape | 10/10 | 2.0 | 0% | 0 |
| map_p_karkadann | paralogue | seize | 10/10 | 3.0 | 25% | 0 |
| map_p_pambo | paralogue | defend 8 | 10/10 | 8.0 | 66% | 40 |
| map_p_poemen | paralogue | seize | 10/10 | 2.0 | 17% | 10 |
| map_p_shadhavar | paralogue | seize | 10/10 | 1.0 | 0% | 0 |
| map_p_simurgh | paralogue | seize | 10/10 | 1.0 | 0% | 0 |

"Units lost" counts every fall across the 10 runs, with cargo counted. Some defend maps report fewer turns than their
limit (`map_a02` 2, `map_a07` 2.6) because defeating the boss ends them early.

The vertical slice without Dietmar (`--without=u_dietmar`): `map_d01` won 10 of 10 (41% HP lost), `map_d02` 10 of 10
(54%, 12 falls), `map_d03` 1 of 10, `map_p_karkadann` 10 of 10.
