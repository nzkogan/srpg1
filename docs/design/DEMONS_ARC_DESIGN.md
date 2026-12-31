# The 72 demons on the Enlightened One's road

2026-12-31. **The whole arc is built: chapters 32 to 35 and the nine kings, all 72 once each. Everything but the kings' goal is DRAFTED.** Building 33 to 35 was the coordinator's call, not Nick's. Nick: "So the Enlightened One scenario is missing fights; I think
that we have to fight through the 72 demons in that arc". Why they fight (Q447): "The demons see an authentic monotheist god as a dead end to
their power".

## Built

- **A new goal, `beat_bosses`.** Nick: "Yes add beat every boss for the nine kings". The map is won when no boss is left, in any order and however
  each one left (felled, talked down, taken alive). It can't be waited out. Approved for the kings only; an exception to the systems freeze.
- **The kings (`map_e32_sanctified`).** Nine kings in three courts of three: a grove, a terrace no horse can climb, an island with two bridges.
  A king holds his ground, so each has 40 more HP than the class he fights as. Replaces 12 soldiers and the drafted "hold until turn 10".
- **Chapter 32 (`map_e32`), the size test.** The sixteen fire demons who aren't kings. Furcas holds the middle of the road and Vassago stands on
  the goal. Ordinary Seize.
- **A demon is himself** (`enemy_archetypes.patron_id`): his own name, blessing, curse and seal, on the demon's side.

- **Chapter 33 (`map_e33`), earth: Escape.** Five halls joined by tunnels, three ways across, four people out through the far opening. Nobody can
  fly in a tunnel, so the marquises come in armor, Amon stands before the way out, and two princes have Pass.
- **Chapter 34 (`map_e34`), air: Retrieve.** A gorge with bridges one tile wide. Five fliers and five bows. Take the rune stone (Q455, Q456) from the far cliff and get
  the Avatar and Ricberta out over the west bank. That is the only way to win: beating Malphas isn't enough (`maps.guardian_wins = no`). The gigas is a
  scene after the battle (`sc_e34_gigas`, words TK), so it also settles what becomes of any demon left standing.
- **Chapter 35 (`map_e35`), water: Defend, ten turns.** An island with a bridge on each side. The Enlightened One stands on a terrace no horse can
  climb. He can move but not fight, and his death loses the map. **The Avatar's death does not, here only** (Nick, Q177 and Q179). Three war captains
  stand in for the old guard religions (TK: which). There is no boss, because a boss's fall ends a defence early.

| Map | Company on arrival | Won first try | Turns | HP lost | Falls |
|---|---|---|---|---|---|
| Chapter 32, Seize | 35 | 8/8 | 5 | 50% | 3.5 |
| Chapter 33, Escape | 37 | 8/8 | 10 | 43% | 3 |
| Chapter 34, Retrieve | 39 | 7/8 | 11 | 46% | 3 |
| Chapter 35, Defend | 41 | 8/8 | 10 | 41% | 4 |
| The nine kings | 42 | 8/8 | 8 | 42% | 3 |

Eight whole campaigns by the auto-player (`campaign_run.gd --end=sanctified --runs=4 --no-paralogues`, both routes). **The company finishes at 43**, inside
Nick's 40 to 45; it was 38 before the arc had maps. The Idol road finishes at 44 (7/8 first try). The kings were raised two levels and 14 HP each, because the
company now reaches them five levels higher.

Data: `tools/canon_edits/demons_arc.py`. Tests: `game/tests/test_demons_arc.gd`, `canon_validate.py` c07.

**Known limits.** Burning ground is painted as miasma and costs 2 HP, which is little at this level: Antigravity's to paint. The titles, places
and scenes of chapters 32 to 35 are TK. In chapter 33 a flier can cross rock between halls but not enter a tunnel or leave by the way out, as on
every escape map. All the maps field a stand-in squad that mixes the two routes, as every late map does.

## What canon already fixes

- **They are already the last fight.** The workbook's Sanctification ending: "The party fights the deposed patrons of the Hundred Cities -- the
  full Lesser Key roster". That map had 12 ordinary soldiers. This plan starts the fight four chapters earlier.
- **Beating one isn't killing one.** "a god is never truly killed as belief can be rekindled, but they do lie dormant" (Q27).
- **Being bound doesn't keep them off the field.** Haagenti was bound in Sargath's book (Q323) and still flew to the village (Q317, Q318).
- **Chapter 35 is taken.** The merged old guard religions attack while the company protects the ascension (Q243).
- **One company, two enemies.** Chapters 32 to 35 are shared. Whether he is real is decided when chapter 35 ends.

## The layout

The calendar already sorts the 72 into 12 signs, and the signs into four elements of 18. Nine of the 72 are kings. Take the kings out and
the rest come to 16, 16, 16 and 15.

| Chapter | Element | Spirits | Who |
|---|---|---|---|
| 32 | Fire | 16 | Agares (2), Vassago (3), Samigina (4), Marbas (5), Valefor (6), Glasya-Labolas (25), Bune (26), Ronove (27), Berith (28), Astaroth (29), Forneus (30), Crocell (49), Furcas (50), Alloces (52), Caim (53), Murmur (54) |
| 33 | Earth | 16 | Amon (7), Barbatos (8), Buer (10), Gusion (11), Sitri (12), Foras (31), Gaap (33), Furfur (34), Marchosias (35), Stolas (36), Orobas (55), Gremory (56), Ose (57), Amy (58), Orias (59), Vapula (60) |
| 34 | Air | 16 | Leraje (14), Eligos (15), Zepar (16), Botis (17), Bathin (18), Phenex (37), Halphas (38), Malphas (39), Raum (40), Focalor (41), Vepar (42), Valac (62), Andras (63), Flauros (64), Andrealphus (65), Kimaris (66) |
| 35 | Water | 15 | Sallos (19), Marax (21), Ipos (22), Aim (23), Naberius (24), Sabnock (43), Shax (44), Bifrons (46), Vual (47), Haagenti (48), Amdusias (67), Decarabia (69), Seere (70), Dantalion (71), Andromalius (72) |
| 36, Sanctification | The kings | 9 | Bael (1), Paimon (9), Beleth (13), Purson (20), Asmoday (32), Vine (45), Balam (51), Zagan (61), Belial (68) |

63 + 9 = 72, each on the field once. Everyone is on the map from the start: no reinforcements.

| Chapter | Map's level | Goal | What makes it different |
|---|---|---|---|
| 32 | 36 | Seize | Burning ground (hazard tiles) funnels both sides |
| 33 | 38 | Escape | Tunnels: three ways across, one way out |
| 34 | 40 | Retrieve | Cliffs and bridges, mostly fliers and bows. A rune stone (Q455) |
| 35 | 41 | Defend, long | Water on every side. The Enlightened One is a unit; his death loses the map (Q179). A few old guard captains fight here too |
| 36 | 43 | Beat the kings | Nine kings, each holding his own ground, taken in the order the player likes |

Where chapters 32 to 34 happen is TK. All four point at the caravanserai today only as a stand-in.

## Making them feel like 72 and not 16 of the same

| Rank | 32 | 33 | 34 | 35 | All |
|---|---|---|---|---|---|
| Duke | 8 | 4 | 6 | 5 | 23 |
| Marquis | 3 | 3 | 5 | 4 | 15 |
| President | 3 | 4 | 3 | 2 | 12 |
| Prince | 1 | 4 | 0 | 2 | 7 |
| Earl | 0 | 1 | 2 | 2 | 5 |
| Knight | 1 | 0 | 0 | 0 | 1 |

- **Rank picks the body:** each rank fights as one or two enemy classes the game already has, so a player learns to read it.
- **The pair picks the trick.** Each of the 72 already has a blessing and a curse (`patrons`), and rank already sets how often they fire (king 18%
  down to knight 6%). Today an ordinary enemy's are picked from its type and place. Giving a spirit its own needs a small link in the data, not
  a new rule.
- **Name and seal.** The game already draws all 72 seals.

## Who meets the spirit they were born under

Birth days are drafted, so these can move.

| Chapter | Company |
|---|---|
| 32 | Jost (Agares), Emmerich (Ronove), Dietmar (Glasya-Labolas) |
| 33 | Tancred (Ose), Brandt (Amon), Gunnar (Gremory) |
| 34 | Waldrada (Halphas), Solveig (Andrealphus), Rinsa (Valac) |
| 35 | Avatar (Sabnock), Ricberta (Aim), Maren (Marax), Anselm (Decarabia), Hedron (Haagenti), Torvald (Naberius) |
| 36 | Sigrun (Balam), Edda (Asmoday), Kest (Beleth) |

## Risks

- **Sixteen at once: tested, fine** (see Built).
- **A goal can be reached early.** Chapters 32 to 34 can be won with some spirits still standing. If "through the 72" means beating every one,
  they need the same new goal.
- **Art:** 72 portraits is out of reach. Seals and rank bodies carry it.
- **The slice comes first.** This is late game work.

## Conflicts for Nick, one at a time

1. **Haagenti (48): settled.** "Haagenti's amulet shatters and he stands among the other 71" (Q448). So all 72 are opponents, and the numbers put
   him in chapter 35. The amulet is the ring the Avatar wears (Q412), one of the signs of an heir (Q392). It isn't an item in the game, so
   nothing breaks with it. The pact ending rests on being Sargath's heir (Q217), not on the ring, and Soul Induction stays: "what he
   taught can't be taken back" (Q292). It
   shatters while the Avatar is "Kneeling and offering service to the Enlightened One" (Q449). Drafted placement: after the battle in chapter 31,
   which is before any demon is on a map, so the layout doesn't move. Haagenti can be seen among the 72 from then and is fought in 35.
   Then "He shows brief sadness, but then the Enlightened One places a circlet on his head and tells him to rise" (Q450). The circlet is a story
   object, not an item with numbers, unless Nick says so. It comes from "Thin air as if by magic" (Q451).
   The doubter is a late
   recruit, Ozun (Q461), "the grandson of Kizen" (Q452, Q453); everyone else falls in line. He was raised by the Nullidei (Q454). He
   leaves at the vow: "I have failed, I must go." (Q459). Built 2026-12-31, DRAFTED
   (`tools/canon_edits/ozun.py`, `DEFECTIONS_DESIGN.md`): an Axe knight ("On horseback, primarily with an axe", Q462) who joins in The Reunion (chapter 20) and
   is fielded through 31 here, or to the end on the Hierophant's road. No faith, no second weapon. His joining lines and support talks are TK; he has no support
   rows, so nothing can be earned or shown. Over 24 auto-played campaigns, chapters 20 to 31 were won first try 94 times in 96, against 95 without him.
2. **The Idol.** They fear an "authentic" god, and on The Idol he's a scam. If they stay away, the player knows by chapter 32. If they come, they
   were wrong about him too. In this layout the kings appear only on Sanctification; why is TK.
3. **The old guard religions** want him dead as well (Q243). Are they and the spirits on the same side in chapter 35?
4. **Samigina (4)** belongs to the Hierophant's trial (Q83), the other road. No clash, but someone in the present wears that seal (Q97).
