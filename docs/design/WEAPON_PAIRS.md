# Weapon pairs

Nick, 2026-12-24: "let's create a quick matrix showing weapon by weapon combinations so we can name each (including what we
already have), then we'll do a matrix of classes based on weapon x weapon mastery". Names are Nick's; **?** is open.
Generated from the workbook by `tools/make_weapon_pairs.py`; add weapons in `tools/canon_edits/weapon_pairs.py`.

## Weapons that need both skills (20 of 21 pairs)

| | Lance | Axe | Bow | Gauntlet | Tome | Rite |
|---|---|---|---|---|---|---|
| **Sword** | Glaive | Bardiche | Bow Blade | Tiger Shuriken / Pata | Athame | Reliquary Sword |
| **Lance** | · | Halberd | Atlatl | Katar | **?** | Vesper |
| **Axe** | · | · | Bayonet | Maul | Labrys | Hammer |
| **Bow** | · | · | · | Slingshot | Astrolabe | Indulgence |
| **Gauntlet** | · | · | · | · | Lamin | Vajra |
| **Tome** | · | · | · | · | · | Censer |

## Classes that have both skills (21 of 21 pairs)

| | Lance | Axe | Bow | Gauntlet | Tome | Rite |
|---|---|---|---|---|---|---|
| **Sword** | Chevalier | Vanguard | Fianna | Cestus | Spellblade | Vitez / Exarch |
| **Lance** | · | Billman | Immortal | Guardian | Arcane Knight | Astrata |
| **Axe** | · | · | Warden | Jaguar knight | Battlemage | Ferryman / Templar |
| **Bow** | · | · | · | Kyudoka | Sagittarian | Pardoner |
| **Gauntlet** | · | · | · | · | Ash Ascetic | Monk |
| **Tome** | · | · | · | · | · | Miasma Warden |

## Gaps

- **A class, but no weapon for it:** Lance + Tome.
- **A weapon, but no class for it:** none.
- **Neither yet:** none.

## The weapons' numbers (all drafted)

| Weapon | Pair | Might | Hit | Crit | Weight | Uses | Range | Hits with |
|---|---|---|---|---|---|---|---|---|
| Halberd | Axe + Lance | 9 | 70 | 0 | 12 | 25 | 1 | STR |
| Maul | Axe + Gauntlet | 10 | 65 | 5 | 13 | 25 | 1 | STR |
| Censer | Tome + Rite | 9 | 75 | 0 | 7 | 25 | 1-2 | MAG |
| Tiger Shuriken | Gauntlet + Sword | 6 | 85 | 10 | 4 | 25 | 1-2 | STR |
| Bardiche | Axe + Sword | 11 | 70 | 5 | 12 | 25 | 1 | STR |
| Slingshot | Gauntlet + Bow | 6 | 80 | 0 | 3 | 30 | 1-2 | STR |
| Glaive | Sword + Lance | 9 | 80 | 5 | 9 | 25 | 1 | STR |
| Pata | Gauntlet + Sword | 9 | 80 | 10 | 8 | 25 | 1 | STR |
| Bow Blade | Sword + Bow | 7 | 80 | 5 | 7 | 25 | 1-2 | STR |
| Bayonet | Axe + Bow | 8 | 75 | 0 | 9 | 25 | 1-2 | STR |
| Katar | Lance + Gauntlet | 7 | 85 | 15 | 5 | 25 | 1 | STR |
| Hammer | Axe + Rite | 9 | 75 | 0 | 10 | never wears out | 1 | STR |
| Athame | Sword + Tome | 7 | 85 | 10 | 4 | 25 | 1 | MAG |
| Lamin | Gauntlet + Tome | 8 | 80 | 0 | 5 | 25 | 1-2 | MAG |
| Vajra | Gauntlet + Rite | 8 | 85 | 5 | 6 | 25 | 1 | STR |
| Astrolabe | Bow + Tome | 8 | 85 | 5 | 7 | 25 | 2-3 | MAG |
| Indulgence | Bow + Rite | 7 | 90 | 0 | 5 | 25 | 2 | STR |
| Labrys | Axe + Tome | 10 | 70 | 5 | 11 | 25 | 1 | STR |
| Vesper | Lance + Rite | 8 | 85 | 5 | 7 | 25 | 1-2 | MAG |
| Reliquary Sword | Sword + Rite | 9 | 85 | 5 | 7 | 25 | 1 | STR |
| Atlatl | Lance + Bow | 9 | 75 | 5 | 7 | 25 | 1-3 | STR |

## Drafted guesses to confirm

- Every number above, and which weapons hit with MAG instead of STR.
- The twelve classes named on 2026-12-24 have no signature skill, walk (only the Chevalier rides, Nick's word) and open after
  the Sarn chapter. Details: `PROMOTION_DESIGN.md`.
- The Reliquary Sword was named for the Exarch, but the Vitez has the same pair and can use it too.

## Not built

- Nothing sells or drops these weapons, apart from the Halberd (two enemies drop it) and Ricberta's Hammer. Most wait for
  Al-San's shop (`SHOP_DESIGN.md`).
