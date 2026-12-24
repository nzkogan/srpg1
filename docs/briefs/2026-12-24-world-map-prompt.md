# The world map, redrawn (a prompt for Gemini)

Nick, 2026-12-24: "trace all of our geography changes and make a prompt so that I can get gemini to regenerate our map".
The old map is `world_map_with_forges.png`. Quoted words are Nick's, with the story ledger's question number.

## How to use it

1. In Gemini, upload [`world_map/guide.jpg`](world_map/guide.jpg). It is the old map with the pins taken off and the names
   moved to where they belong. The lake, the dam and the cliffs on it are rough stand-ins.
2. Paste the prompt below. Ask for a 5:4 landscape picture at the highest resolution it offers.
3. Check the result against the list at the bottom. Image models misspell names, so fix one thing at a time with the
   follow-up lines rather than starting over.
4. Ask for the version with no words as well. The game can print the names itself, and they will always be spelled right.

## The map page

The current map is on a private page: https://claude.ai/artifact/Wb7NrptmXX9pEwk3ruDWF4 (Nick, 2026-12-24: "let's stamp that
map to an artifact so we can access it and update as needed"). Update that page, don't make a second one. Its three files are
`world_map/index.html`, `map.jpg` (a copy of `world_map/guide.jpg` until there is a painted map) and `prompt.txt` (the prompt
below). When the map changes, check the place finder's coordinates in `index.html` too.

## The prompt

```
Redraw the attached map as one finished, hand-painted fantasy atlas page. The attached image is a rough layout guide.
Keep its coastlines, its proportions and the position of every place, but repaint all of it in one consistent style.
Paint over the blurry patches, and turn the rough shapes (the blue oval lake, the thick lines, the round dots) into proper
illustration.

STYLE: an antique cartographer's map in ink and watercolour on warm parchment. Fine dark ink outlines, small hand-drawn
mountains, trees and walled towns seen at a slight angle, soft washes of colour, pale blue-green seas with fine ink ripples
along the coasts. Seen from straight above, north at the top. Landscape, 5:4.

THE LAND, from north to south:
- Far north: THE ICE SHELF, white pack ice and broken floes along a frozen coast, with a wall of snowy mountains behind it.
- Below it, a wide belt of dark pine forest. The western and middle part is THE DROWNED MARCH and the eastern part is
  THE TAIGA. In the middle of the Drowned March lies one large lake in a sunken valley. Around the lake runs a ring of
  bare, paler ground, the old shoreline, with tiny villages on it. The top of a drowned bell tower sticks up out of the
  water. A single high mountain stands north of the lake. A line of sheer cliffs runs north-east from the lake.
- South of the forest: THE HIGH PLATEAU, open grey-green grassland with horses, herds and a few tents, and no cities. Its
  southern part is THE HERD LANDS. Mountains close it off from the south.
- On the WESTERN part of the plateau, a small stream runs down from the southern mountains. An old dam of huge boulders
  holds back a small lake, and the little town of Kindra sits just below the dam. The stream runs on to Marrow.
- High in the mountains between Kindra and Kaisareia stands an old stone monastery with a bell tower and terraced herb
  gardens. A steep path leads up to it from Kindra and down from it to the capital. Give it NO name.
- South-west: a dry, ochre peninsula split from north to south by the rift, a long narrow arm of water. The capital,
  Kaisareia, is a large walled twin city on BOTH banks where the rift is narrowest, joined by a bridge.
- The peninsula's west side is THE STEPPED COAST: three raised terraces like giant stairs, each one an old shoreline. A
  ruined harbour sits high and dry on the middle terrace.
- East of the rift: THE ASHLAND, a red-brown volcanic field with black lava, thin smoke and small green farms in the ash.
- South of that: THE GLASS FLATS, one perfectly straight-edged diamond of pale fused glass where nothing grows.
- East of the Ashland: THE SHOULDER, a tall unbroken wall of mountains running north to south. It has exactly ONE gap,
  a narrow pass called THE THROAT, and one road goes through it.
- East of the wall: THE SALT DESERT, white salt pans and dunes. The road from the Throat crosses it through three oases, from
  west to east: Lade, Sarn, Esselt.
- Far east: THE RIVER KINGDOMS, a green river valley and delta emptying into THE WARM SEA. Twelve old walled cities stand
  along the rivers, but name only four. Cyrgus is the northernmost, upstream among green rolling hills with sheep.
  Anbar is the largest, where the desert road ends. Eresh is a great earth mound with a village on top, near the delta.
  Nirash is in the south of the delta, with three unnamed cities close to it.
- South: a mountain range, and below it THE MONSOON COAST, thick green jungle, rice terraces and busy ports. At its
  south-east end, one faint unlabelled footpath climbs from the jungle over the mountains to the southern river cities.
- Seas: THE DEEP SEA to the west, THE SOUTHERN REACHES to the south, and THE SCATTERED ISLES in the south-west.

TOWNS, each a small drawing with its name beside it: Vetch (timber walls, west coast of the Drowned March), Halder (a small
ice-bound port on the north coast), Marrow (inland, in the forest), Ostrova (on the edge of the plateau), Kolm (an empty
ruin in the forest), Kindra, Kaisareia, Anthe (on the terraces, above a dry harbour), Nikaia (large walls with fields inside
them), Thessala (a busy harbour on the south coast, with a grain fleet), Vashti (in the Ashland), Sardeis (a burned ruin in
the Ashland), Lade, Sarn, Esselt, Anbar, Cyrgus, Eresh, Nirash, Sindar (the main port of the Monsoon Coast), Pelagos (a
fishing village on the Scattered Isles).

LETTERING: region and sea names in spaced capitals, town names smaller in upper and lower case. Spell every name exactly
as written here. Use each name once only. Add no other words anywhere.

DO NOT include: numbered pins, icons, a legend, a title, a compass rose, a border, a page fold, modern roads, or
any place called Kesh. Do not copy the words "(ruin)", "the monastery" or "the stranded harbour" from the guide. There is no lake on the south-western peninsula.
```

## Follow-up lines

- **No words:** "Now give me exactly the same map with every word removed, and the ground painted in where the letters were."
- **A wrong name:** "Keep everything the same. Change only the word '…' so it reads '…'."
- **A wrong place:** "Keep everything the same. Move only … so that it is …."
- **Two gaps in the mountains:** "Keep everything the same. Close every gap in the Shoulder except the Throat, west of Lade."

## What changed, and why

| Old map | New map | Where it comes from |
|---|---|---|
| The desert oasis Kesh | **Esselt** | "looks like we have two Keshes, desert one is now Esselt" (Q337) |
| The other Kesh, at the north end of the River Kingdoms | **Cyrgus**, with rolling hills and sheep | "Hedron is from Cyrgus, our rename of the other Kesh" (Q361); "the sheep's milk cheese, the rolling hills" (Q363) |
| Nothing | **Kindra**, a stream and a dam of boulders above it | "western portion of the high plateau" (Q278); "carrying boulders to dam a river" (Q274) |
| Nothing | **The monastery**, with a path up from Kindra and down to the capital | "in the mountains between Kindra and the capital" (Q370) |
| No name for the northern forest's west | **The Drowned March** | "drowned march is perfect locale for Viking style folks" (Q251) |
| The lake and its mountain on the capital's peninsula | In the **Drowned March**, with the old shoreline and the bell tower | the workbook: `rgn_drowned_march`, `loc_lake_shore`, `loc_simurgh_nest` |
| "The Throat" beside the River Kingdoms | The one gap in the **western** wall, just before Lade | the workbook: "the one gap through the wall"; Lade is the "first oasis past the wall" |
| No name for that wall | **The Shoulder** | the workbook: `rgn_the_shoulder` |
| Kaisareia at the top of the rift | On **both banks at the narrows** | the workbook: "twin city on both banks at the rift narrows" |
| The Cindered Plains | **The Ashland** | the workbook's region, and the name the written canon uses |
| No mark | A faint path from the Monsoon Coast's south-east edge over the mountains | "a smuggling operation through the southeastern edge of the monsoon coast through the mountains" (Q360) |
| Several towns unnamed | Halder, Marrow, Ostrova, Kolm, Nikaia, Thessala, Sardeis, Eresh, Sindar and Pelagos | the workbook's `settlements` |
| Chapter pins, smiths and a legend | Gone | the pins no longer match the chapters; the game draws its own |

## Drafted guesses to confirm

- The exact spots of Halder, Kolm, Nikaia, Sardeis, Eresh, Sindar and Pelagos. Canon gives each a region, not a point.
- Which way Kindra's stream runs, and that it joins the river at Marrow.
- What the monastery looks like (stone, a bell tower, herb gardens), and the two paths.
- The two names for the northern forest side by side: the Drowned March in the west and middle, the Taiga in the east.

## Open for Nick

- TK: What is the monastery called? (Q371) Until it has a name, it is drawn without one.
- TK: What are the three other southern river cities called? Nirash is the only one with a name.

## Check the result

- 21 town names and 17 region and sea names, each spelled right and used once.
- One gap in the Shoulder. Kaisareia on both banks. Kindra **below** its dam. The monastery in the mountains south of Kindra, with no name. Cyrgus north, Nirash south.
- One big lake, in the north. No pins, no legend, no Kesh.
