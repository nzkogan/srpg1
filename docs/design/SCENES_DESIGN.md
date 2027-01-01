# The scene pipeline -- design and status

Status: **implemented** (first pass). Added 2026-11-03. Canon's `scenes` tab lists 36 scenes by chapter -- 31 *post-battle*, 4 *pre-battle*, 1 *narrative* (the Kaisareia Trial, a screen of its own) -- each with speakers, a one-line summary,
and optional conditions. Every one is still `drafted` with `word_count` 0: canon has **summaries, not scripts**. Nothing played them, which is what the "Not built: the scenes" lines in DEFECTIONS, DEPUTY, TRIAL and FLASHBACKS all point at.
This builds the vehicle so a script, once authored, has somewhere to go; until then each scene is a **card** that shows its summary and says it has no script yet.

## How it works

- **When a scene is shown:** a *pre-battle* scene when you press Enter on a chapter (the scene card first, then the map); a *post-battle* scene on the way out of a **won** map (Escape from the victory screen goes through the card, then back to the overworld). Memories (flashbacks) have none.
- **Once:** a scene is shown the first time and counted as seen (saved with the run, `GameState.scenes_seen`); a replay of the chapter does not show it again. A new run sees them all again.
- **Conditions** (canon `depends_on_*`): a scene that reads `flag_hierophant_verdict` waits until a verdict is recommended; one that names units (`u_ricberta|u_emmerich`, `u_maren|u_kest`) shows once **any** of them has joined; `flag_deaths` is the
  epilogue record, always present. A scene whose conditions do not hold is simply not shown.
- **The card:** the chapter and when ("What Feeds the Colossus -- after the battle"), who speaks (units and npcs by name), the summary, and *"(This scene is drafted but has no script yet; this is its summary.)"* until a scene has words. Enter / Space
  for the next card, Escape skips what is left (skipped scenes count as seen). `Scenes.has_script` reads canon's `word_count`; when canon gains a script field, the card is where it appears.

## Drafted guesses to confirm

- "Any" rather than "all" for `depends_on_units` (safer: a canonical scene is not lost because only one of two characters joined).
- Showing summaries as cards rather than skipping unscripted scenes; showing post-battle scenes on leaving the victory screen (not mid-map).
- The 'narrative' scene (the Trial) stays the Trial screen's own; the Second Writ's scene is 'post-battle' in canon even though the writ screen precedes the map.

## Not built

- The scripts themselves (authored dialogue), portraits, and scenes for the new systems (defection signposting, the memories, the mounts' leaving) -- there are no canon rows for those yet.
- Scenes flagged to the world map (a scene on arriving somewhere), and replaying a seen scene from a log.

Tests: `tests/test_scenes.gd` (28 checks, mutation-checked; one survivor is the Second Writ guard, equivalent because that chapter has no pre-battle scene).

- **The first scene in Nick's own words (2026-12-22):** `sc_m21_reunion`, after The Drowned March (ledger Q300, Q303), then
  `sc_m21_goodbye` (Q304), with one line before the battle (`sc_m21_pre`). A scene that needs a unit no longer plays if that unit has died.
- **Chapter 1's opening (2026-12-23):** `sc_d01_pre` and `sc_d01_post` hold Nick's lines (ledger Q328 to Q347). The second scene needs Dietmar alive. The old placeholder, where Hedron offered grain on credit, is gone.

A scene that makes no sense once someone has died can have a second script, `<scene_id>.without_<unit_id>.txt`, which plays instead
(2026-12-31; none uses it now, because Hedron retires instead of dying). Otherwise the dead speaker's lines are just skipped.

## The one choice (2026-12-31)

Nick approved a pay-or-refuse choice for Kest's scene only, as an exception to the systems freeze (ledger Q471, Q472).

- `Scenes.CHOICES` holds it. After the last line of `sc_d02_post`, two buttons replace "continue". Click one, press 1 or 2, or use the
  arrows and Enter. Nothing is picked at first, so a hurried Enter answers nothing. Escape stops at the choice instead of skipping it.
- Paying takes 200 gold. With less than that the button is off, and refusing is always open. Kest joins either way.
- The answer is saved in `flag_kest_terms` (`paid` or `refused`). A scene can wait for one answer with `depends_on_flags` =
  `flag_kest_terms=refused`; `sc_d02_camp` does, and plays straight after.
- The flag is unset on the Assembly route, in older saves, and if the player quits in the middle of the scene. Later scenes must cope with that.
- **Drafted guesses to confirm:** the button labels.

## Scripts and the dialogue screen (2026-11-18, vertical slice)

- A scene's script is `game/dialogue/<scene_id>.txt`: `Name: line` for speech, `> text` for narration, `#` for notes.
  Names are matched to the scene's `speaker_ids`, so each line gets its speaker's portrait. A scene with no file still
  shows its summary card.
- The scene screen plays a script line by line (Enter, Space or a click), with the portrait, the name and the line in a
  dialogue box, and a chapter's painted backdrop behind it when `game/art/backdrops/<chapter_id>.png` exists.
  Portraits come from `game/art/portraits/<speaker_id>.png`; until then a placeholder in a stable colour stands in.
- The prologue's own people (the prologue roster) can speak in scenes, and a memory's post-battle scene now plays.
- Eight slice scenes exist: before and after the prologue and Diadem chapters 1-3. **Every script is DRAFTED** and a
  placeholder for Nick's own: written only from canon facts and Act 1's drafted story jobs. The prologue never shows
  the name; Kest's scene withholds the twin, as canon requires.

## Acting (2027-01-01)

A script can also have people walk, strike and fall on a 3D stage, in lines that start with `@`. See `SCENE_ACTING_DESIGN.md`. No scene uses it yet.
