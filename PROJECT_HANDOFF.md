# Project handoff

Last rewritten 2026-11-17, after a whole-project review. This replaces the September handoff, which predated the code.

## Handoff, 2026-12-31

**State.** `main` holds everything finished through 2026-12-31 (Nick: "Update progress and push to main"): the story through Q464, and the work
below. Validator 0 blocking / 13 warning / 13 info; 64 tests and a sweep of 57 maps pass. Nick's words are in `docs/story/LEDGER.md`.

**Built since the last merge, at Nick's request** (exceptions to the systems freeze; every number and tile is DRAFTED)

| What | Where |
|---|---|
| Units block each other; Pass; armored units stop whoever walks past | `BLOCKING_DESIGN.md` |
| Heavy armor on the second half maps, and a Rapier to answer it | `HEAVY_ARMOR_DESIGN.md` |
| A goal for every second half map | `SECOND_HALF_GOALS_DESIGN.md` |
| Levels past 20: a company finishes at 40 to 45 | `LEVEL_CURVE_DESIGN.md` |
| The 72 demons: chapters 32 to 35 and the nine kings | `DEMONS_ARC_DESIGN.md` |
| Ozun, Kizen's grandson, joins in chapter 20 and leaves if the Avatar kneels | `DEFECTIONS_DESIGN.md` |
| The Dove Colony's two endings | `RETRIEVE_DESIGN.md` |
| Throwing Knives from the family at the weighbridge | `VISITS_DESIGN.md` |
| Clicks reach the battle maps, the world map and the 3D prologue's characters | "Mouse controls" below |

**Waiting for Antigravity:** the battle UI, `docs/briefs/2026-12-31-battle-ui.md`.

**Story decided** (read `CANON.md`): the signs of an heir, who struck the Venerated and why he hid, Hector Braso and the war, Jost's and Maren's
pasts, Buko and the Dove Colony, the doves' shining bird, the kneeling and the circlet, the rune stone, the Nullidei and Ozun.
- **Pambo is the Venerated (Q438).** The company works it out just before Sanctification, from the villagers' clues (Q439, Q440). Nothing in the
  game's data should say so before then.

**Next for Nick.** He wants questions in the order the game is played (2026-12-29).
- `sc_d02_camp` is written (Q472 to Q476). Hedron doesn't
  tell the Avatar (Q475), so nothing else may mention the robbery until Hedron and Kest's supports, which Nick has yet to fit to it. Also open:
  whether Hedron's offer (Q474) is the penance of Q472. It plays only if the player won't pay Kest's 200 gold at the end of
  `sc_d02_post` (Q472). Nick approved that choice for this scene only; the answer is saved as `flag_kest_terms`. The button labels are drafts.
- **Asked next, Q598:** what Hedron answers when the Avatar asks him if they have a choice. Vashti's Lord Ahas has asked the company to root out the Unstained in return for taking in the healthy. He's the acolyte of the demon Marbas, means to secede, and his experiments killed the king's last men (Q589 to Q597; the gate, the battle, Memuc and Lord Ahas are Q583 to Q589; General Valon is they, Q576; Eunice is Q578 to Q582; she; a mounted healer, a new recruit not in the data yet), in chapter 10 (the order is Q574; the plague is the crisis and Filus only recommended them, Q573: `docs/design/CHAPTER_10_PLAN.md`). Nick said "Yes build all of it" to His Lake, door rule included (2027-01-01); a separate thread is building it on its own branch. His Lake's story is complete on the Diadem's road, Q555 to Q571 (they pass out and wake there, Q567, and fight ghost soldiers, Q568; the scenes after it are answered, Q563 to Q566; the pillar, Q561, is supernatural and stays unexplained, Q562: don't ask again; Q560, "Thank you", is a reading he hasn't confirmed; Q557 to Q559 replace the drafted raid; the level needs one new rule, approved; the talk is Q441 to Q444 and Q556; His Lake, `ch_p_pambo`; plan in `docs/design/HIS_LAKE_PLAN.md`). Chapter 7's story is finished, not built (Q540 to Q554; plan in `docs/design/CHAPTER_7_PLAN.md`). Chapter 5's story is finished: the badges, then the cargo is delivered (Q522 to Q539; plan in `docs/design/CHAPTER_5_PLAN.md`). The Assembly sends the privateers (Q529). The company takes supplies by boat to Filus's standing army, which is recruiting on the southern border (Q526 to Q528; the old reason, buying grain abroad, is out of date). He pays 10,000 gold (Q525; nothing is paid in the game yet, see the chapter 4 plan). Filus also sends the company to sea in chapter 5 (Q522). The ambush at the capital and its aftermath (Q513 to Q521) are planned as chapter 4, with what it still needs from Nick, in `docs/design/CHAPTER_4_PLAN.md`. Hedron's raven message (Q510) baits the Tigers with where
  the grain is going (Q511), through a known double agent, Eldos (Q512). Then back to play order: the wagons reaching the capital, and the Dove Colony. The night of Jost's camp scene he lays a false trail and writes to his liaison (Q508, Q509); the
  company doesn't know, so no scene may say so. Jost's "paid based on what we could take" (Q507) doesn't fit "stiffed them"
  (Q367); Nick has been asked, and the narration stays until he answers. If the Avatar won him over in the battle,
  or the company killed him, `sc_d03_jost` plays instead. The camp scene (`sc_d03_camp`) plays only if nobody talked to him in the battle (Q499). The bandits' boss is Rinko (Q497, `ea_rinko`). `sc_d03_pre` ends with the arrow, three shouts and Jost's remark (Q493 to Q498); the talk before it is out of date. Their boss shot the arrow, "I guess"
  (Q494), in the scene only. In the battle the bandits now go for the wagons (`maps.enemies_after`) and the boss has a head start (Q495). The battle pays 2,000, 1,000 or nothing for three, two or
  one wagon across (Q492, `maps.cargo_pay`). "Good sir" in his second line needs a word that doesn't assume
  the Avatar's gender. He's immune to the plague because Filus gave him silkroot, which Filus had by
  "extortion from the royal family" (Q485, Q486). Don't put silkroot in Nisu's scene until Nick says so: the company first hears of it in Buko (Q426). They meet Nisu in Minix, the
  new city between the weighbridge and the grain road, where people are "reticent to speak to outsiders" (Q483, Q484). There Nisu hands
  them the job of guarding the chapter 3 wagons (Q481, Q482). The grain is Filus's, a merchant whose own soldiers are away on the southern border
  (Q468, Q477 to Q480). `sc_d03_minix` is the scene, written apart from how they meet Nisu and who says the terms. `sc_d03_pre` waits on all this; its lines that
  contradict Q468 are marked out of date.
- The prologue's two scenes are still all Claude's drafts.
- Parked until the story gets there: who works out how to make more silkroot (Q433), Q382 and the rest of the
  ledger's open list.
- TK in the game: Ozun's joining lines and supports, the vow after chapter 31, the gigas, and the titles, places and scenes of chapters 32 to 35.

**To follow up**
- Drafted supports contradict canon: Jost and Maren as strangers, and the war as something nobody under thirty remembers.
- The Dove Colony also opens on the Assembly route, where visiting Buko makes less sense and Jost isn't there. `sc_p_karkadann_buko` names Hedron
  and Jost even when one is missing.
- `sc_p_karkadann` is an old draft that never mentions the herb, and is wrong if the beast was captured. Buko isn't on the world map.
- The lake map's palette is `balkan`, but Nick calls the islands tropical (Q440).
- A Dragoon is carried by a wyvern (Q467; it was Q387 on `main` until 2026-12-31). The other mounts in the class flipbook are guesses, listed in
  `tools/flipbook_figures.py`.
- Confirm or change the demon for each stat, and the names Cestus, Monk and Warden. The boss of Jost's gang and the weighbridge captain have no
  names, and Hedron's sister Edna is one letter from Edda.
- On Nick's word: build Al-San's shop (`SHOP_DESIGN.md`). Until then chapters 15 and 18 can't be won and the twelve new classes stay shut.
- The regenerated world map, when it arrives: check it against `docs/briefs/2026-12-24-world-map-prompt.md`.
- `backup/nick-pc-2026-12-28` holds Nick's own 3D models and is not on `main`.

**Mouse controls, 2026-12-28**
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
- **Game:** a Godot 4.3 project in `game/` that runs end to end: world map, 49 battle maps and 8 templates, two Act 1 routes of six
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
