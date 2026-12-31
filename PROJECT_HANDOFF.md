# Project handoff

Last rewritten 2026-11-17, after a whole-project review. This replaces the September handoff, which predated the code.

## Handoff, 2026-12-27

**State.** Q386 to Q443, Q445, Q354, Q446, Q463 and Q464 are recorded on `claude/project-thread-sg31qk`, which starts from `claude/friendly-carson-vmktmw`. Not merged to
`main`; the online docs and pages stop at Q385.

**Decided** (Nick's words are in `docs/story/LEDGER.md`): the relic in the Reliquary Sword, the signs of an heir, who struck the
Venerated and why he hid, Hector Braso and the war, Jost's and Maren's pasts, the Avatar's ring, and the Dove Colony's story:
Ricberta's mother is sick in Buko, and the company goes for an herb.

**To follow up**
- Nick wants questions in the order the game is played (2026-12-29). Q445 finished `sc_d02_ricberta`; the family's gift is built (Q354); Kest's scene
  (`sc_d02_post`) runs as far as the Avatar's reply (Q446, Q463, Q464), and Q465, what Kest answers, is next. Its `word_count` in the workbook is out of date.
- Q433: who works out how to make more silkroot; the Avatar kept some (Q431).
- Q434 is built (2026-12-28, an exception to the freeze Nick approved): the Dove Colony is won by getting the silkroot, the Avatar and
  Ricberta out, or by slaying the beast. Guesses to confirm are in `docs/design/RETRIEVE_DESIGN.md`.
- Q435: slay the beast and the doves become one shining bird (`sc_p_karkadann_bird`). It flies to the Scattered
  Islands (Q436), which stays out of the game's data because the Venerated was hidden there. Its nest is
  near the hermit, read as Pambo (Q437). Pambo is the Venerated (Q438), and the
  company works it out just before Sanctification, from clues the villagers of Pelagos gave them (Q439). Nothing in the game's data
  should say so before then. Not built: the villagers' lines (his clues are in
  Q440), `sc_p_pambo` (the exchange so far is Q441 to Q443; Q444 is parked) and the moment they realize. The lake map's palette is `balkan`, but he calls the place tropical. `sc_p_karkadann_buko` has no gaps left, but it names Hedron and Jost even when
  one is missing; Nick hasn't said who speaks then.
- Drafted supports now contradict canon: Jost and Maren as strangers, and the war as something nobody under thirty remembers.
- The Dove Colony also opens on the Assembly route, where visiting Buko (Diadem country) makes less sense and Jost isn't there.
- `sc_p_karkadann`, after the battle, is still the old draft and doesn't mention the herb. It now plays only if the beast wasn't
  slain, but it also plays if the beast was captured, when "Still guarded" is wrong. Nobody has said what the doves do then.
- Buko isn't on the world map yet.

## Handoff, 2026-12-24

**State.** Work is on `claude/friendly-carson-vmktmw`. `main` and the two online canon docs were brought up to date through
Q385 on 2026-12-24. Validator 0 blocking / 19 warning / 13 info; 58 tests and a sweep of
53 maps pass.

**Decided since the last merge** (Nick's words are in `docs/story/LEDGER.md`, Q369 and Q371 to Q385):
- The monastery is Yaha. Jost is talked round mid-battle; the gang's boss runs, and turns up at the Stranded Harbour if he
  gets away. If caught he drops the member card to Al-San's shop in Sarn (chapter 18).
- Al-San sells class crests, combination weapons, demon accessories made by the demons' acolytes, and stat boosts
  (`docs/design/SHOP_DESIGN.md`).
- Every pair of weapon skills has a class, and all but one have a weapon (`docs/design/WEAPON_PAIRS.md`).
- The Templar is axe + rite. Ricberta's hammer was her father's, a blacksmith; her mother refused to sell it.

**Open questions for Nick**
- Q382: the Arcane Knight's weapon (lance + tome).
- Q386: whose relic is in the Reliquary Sword? And should the sword be the Exarch's alone, given to Sigrun with the blessing?
- Q354: what the family at the weighbridge gives. The rest are at the top of the ledger.
- Confirm or change the demon for each stat, and the drafted numbers and unlocks for the new weapons and classes.
- Names: "Cestus" is a glove rather than a person; the Monk sits beside the War Monk, and the Warden beside the Miasma Warden.
- The boss of Jost's gang and the weighbridge captain still have no names. Hedron's sister Edna is one letter from Edda.

**Next steps**
1. On Nick's word: build the shop and the `purchase` objective together. Until then chapters 15 and 18 can't be won, and the
   twelve new classes can't be reached.
2. Slice scenes still waiting for Nick's words: `sc_d02_ricberta`, `sc_d03_pre` and Kest's.
3. The regenerated world map, when it arrives: check it against `docs/briefs/2026-12-24-world-map-prompt.md`.

**Mouse controls, 2026-12-28** (branch `claude/project-thread-co3cjh`)
- Clicks now reach the battle maps and the world map: decorative rectangles were swallowing them. Anything new drawn over
  the tiles needs `mouse_filter = IGNORE`; `test_mouse` pushes real clicks and fails if something blocks them.
- 2D battles: click a unit to select, a blue tile to move, an enemy in range for the forecast and again to attack. The
  prologue's statue must be struck from beside it, as in the 3D version.
- 3D prologue (`f00_diorama.gd` only; `f00_unit_visual.gd`, where Antigravity's models go, is untouched): characters are
  clickable on their bodies, the info panels are shorter, and the opening camera keeps every tile clear of them.
- Not built: the 3D prologue still isn't joined to the world map, has no story scenes, and stays on its board after the win.

## Where things stand

- **Canon:** `canon.xlsx`, about 50 tabs, validated by `canon_validate.py` (0 blocking). Story questions that canon
  deliberately leaves open, and that the author must answer privately, are in `TRUTH.md`.
- **Game:** a Godot 4.3 project in `game/` that runs end to end: world map, 44 battle maps, two Act 1 routes of six
  chapters, Act 2 columns, the Act 3 branches, eight paralogues, three playable flashbacks, saving, supports, the
  barracks, forges, mounts, the deputy's ledger, the trial, the epilogue roll and the patron procs. About 2,500 headless
  test checks and a map sweep run on every push.
- **Plays in a browser:** CI exports a web build (Compatibility renderer, single-threaded).
- **No art, no audio, little written dialogue** (as of 2026-12-23, three scenes in *The Drowned March* are in Nick's
  words, and so are chapter 1's two; the rest are placeholders). Every visual is procedural. The 29 scenes are one-line specs; the 153
  support chains are summaries.

## Decisions from the 2026-11-17 review

1. **Systems are frozen.** The game was wide and thin: about 30 systems on maps with one or two enemies. New work goes
   into making a small part of the game good, not into more rules.
2. **Cut:** bound ground (seals), the patron of the day, and the 72 patron offices. All three modified the same rolls as
   the patron procs: the "second stat system" canon warns against. Act 1 cut from ten chapters a route to six; the cut
   chapters had no story job. Their places remain on the world map as waypoints.
3. **Renamed:** the Fire Emblem residue. Indech and Macuil (Three Houses' hermit saints) are now Pambo and Poemen, after
   two Desert Fathers who refused to judge; Anna is Alexia (still after Anna Komnene, via the *Alexiad*); the workbook
   is no longer titled after Fodlan.
4. **Re-anchored:** the Enlightened One's Perverse ending now cites the Great Disappointment, not Sabbatai Zevi, so the
   lending sect's false god no longer leans on a Jewish model. The Hierophant keeps the Sabbatai/Nathan model.
5. **Controls:** a context action menu (Space or right-click) lists what the selected unit can do. The hotkeys remain
   as shortcuts.
6. **Art direction (changed 2026-12-16, Nick):** low-poly 3D in the Legend of Dragoon sense, moving on from painted 2D
   in the Chrono Cross sense (painted backdrops, characters on top, anchored on Erin's paintings). Antigravity's F0
   work is the starting point: the 3D diorama (`scenes/f00_diorama.tscn`, painted textures, rain-water shader) and
   PS1-style rigged character models (`blender/build_ps1_characters.py`, `assets/chars/`). The game still boots into
   the overworld and plays the 2D maps. Open: whether Erin's paintings still anchor portraits and backdrops, and which
   rules a 3D map runs on (the diorama's own `f00_board.gd`, or `map_grid.gd` behind 3D drawing).

## What to do next, in order

1. **Answer `TRUTH.md`** (five decisions). Everything in the story leans on them.
2. **Build the vertical slice:** the prologue, Diadem chapters 1-3 and one paralogue. Done 2026-11-18: real rosters
   and new layouts for Diadem 1-3 tuned with the auto-player, the dialogue screen, drafted scripts for the eight slice
   scenes, and art slots with placeholders. The paralogue is the Karkadann's (Nick's choice): it now opens after
   chapter 3 and is scaled to an Act 1 party (DRAFTED). Every battle map is now painted in code (balkan, maghreb or
   cave palette), and eight template maps (forest, town, castle, gorge, port, medina, kasbah, cave) sit in the map
   gallery (M) to build chapters from (2026-11-30, `docs/design/MAP_TEMPLATES_DESIGN.md`). Still to do: Nick's own
   scripts, portraits and backdrops, and tuning the painter's palettes to Erin's paintings.
3. **`map_grid.gd` is split** (2026-12-17): the rules stay in `map_grid.gd`, the drawing is `map_view.gd`. A 3D
   board can stand in for the view by answering the same calls (`show_reachable`, `move_unit_token`,
   `add_enemy_token`, `refresh_ground`, `show_info` ...), which is one answer to "which rules a 3D map runs on".
   `tools/trace_maps.gd` proves a refactor changed no rules.
4. **Confirm or cut the drafted guesses:** each `docs/design/*_DESIGN.md` lists them (about 70 in all).
5. **The campaign sweep is in** (`docs/playtest/CAMPAIGN_SWEEP_2026-12-17.md`): eight seize maps fall on turn 1,
   Diadem 3 still leans on Dietmar (won 1 in 10 without Dietmar), `map_a03` is the harshest Act 1 map, and the purchase maps
   need a human playtest. Act 3 needs re-running with a levelled party.

## Still open in canon

The validator's 13 warnings: three runs of seize maps, and pacing in Act 3 (the war arc runs about ten chapters without
a warm or wondrous one) and before the Poemen paralogue. Fixing the pacing is a story decision: which chapters change
register, or where a warm chapter is added.

## Art and data pipeline notes that still hold

- Image models restructure a map well only from a flat colour-block layout plus a separate style reference, generated
  fresh. Asking them to edit an existing image preserves its composition.
- Flat files bundled with the build (`game/data/*.json`); no hosted backend.
