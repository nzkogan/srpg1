# Map templates, the map painter and the gallery

Built 2026-11-30. Generic battle maps to start chapters from, and a painted look for every battle map.

## What is built

- **Eight template maps** (canon `maps` rows with `template = yes`, written by `tools/canon_edits/template_maps.py`,
  which is re-runnable): each 20x14, deploy row 13, the same eight-unit test party.

  | map | palette | objective | the idea |
  |---|---|---|---|
  | `map_t_forest` | balkan | seize | a river through fir and oak, a two-wide stone bridge west, a foot-only ford east |
  | `map_t_town` | balkan | seize | a hill town: terracotta roofs, a stream with two bridges, lanes, hedged fields |
  | `map_t_castle` | balkan | seize | curtain wall in a moat, one drawbridge, ramparts with stairs, a keep |
  | `map_t_gorge` | balkan | survive 8 | cliffs either side of a river, two bridges and a ford, reinforcement dens |
  | `map_t_port` | maghreb | defend 8 | a harbour: three piers, souk arcades, privateer dens at the pier heads |
  | `map_t_medina` | maghreb | seize | walled town: gate, alleys, a souk, a canal with one bridge |
  | `map_t_kasbah` | maghreb | seize | open sand, a palm grove and oasis, a rammed-earth kasbah |
  | `map_t_cave` | cave | escape (2) | tunnels, an underground river with a rope bridge, two exits |

  All eight are won by the auto-player on 5 of 5 seeds (castle is the harshest: about 35% HP lost, deaths common).
- **Two terrains**: `f` forest/grove (2/3/3/1 move cost, infantry/armor/riding/flying) and `z` sand (2/2/3/1).
- **`maps.palette`** (`balkan`, `maghreb`, `cave`) on every map: campaign maps were given one from their chapter's
  region (Ashland, the Glass Flats and the Throat, and the prologue, are maghreb; the rest balkan). The validator
  (c06) blocks a map without a valid palette and no longer warns about a template that no chapter uses.
- **The painter** (`game/scripts/map_painter.gd`): every battle map is painted in code from its own tiles. A wash
  per tile, short overlapping dabs that spill into the neighbours (so the ground reads as one painted surface), then
  features: fir and oak (balkan) or palms (maghreb), terracotta-roofed houses or whitewashed ones with blue doors,
  stone courses or rammed earth with putlog holes, bridges laid across whichever way the water runs, fords, furrows,
  hedges, awnings, banners on seize and defend tiles. Seeded per tile, so a map looks the same every time; edit the
  map's text file and it repaints itself. The old plain colour rects stay underneath, hidden, so tools and tests
  that read `tile_rects` still work; a breach or the prologue's wall and statue repaint the ground.
- **The map gallery** (`M` on the overworld, `scenes/map_gallery.tscn`): the templates with a painted preview and
  their design notes. Enter plays one as a try-out. The playthrough is held aside first (`SaveGame.hold`) and put
  back when the overworld opens again (`SaveGame.release`); the autosave does nothing meanwhile, and a template
  can't be suspended. Nothing a try-out does reaches the campaign.
- `game/tests/test_map_templates.gd` covers all of it.

## Making a chapter map from a template

Copy the template's block in `tools/canon_edits/template_maps.py` into a new canon edit (new map_id, a chapter_id,
template `no`, real spawns), edit the grid, regenerate, and check it with
`autoplay_run.gd -- map_x --seeds=10`.

## Drafted guesses to confirm

- Which regions are "maghreb" and which "balkan" (derived from region, all DRAFTED). Change `palette` per map.
- The two new terrains' costs, and the templates' enemy placements (every spawn is marked DRAFTED: a stand-in).
- The palettes themselves: colours are a first pass toward Erin's work. They are constants at the top of
  `map_painter.gd`, easy to retune once her paintings are photographed.

## Not built

- Painted art for map tiles from files. When Erin's tile paintings exist, the painter is the place to blend them in.
- Elevation or shading by height; animated water.
- A map editor. Maps are text grids edited by hand (or by a canon_edits script).
