"""Kindra, the town below the gargoyle's dam, goes on the world map. 2026-12-22, Nick's words (story ledger, Q278-Q281).

"western portion of the high plateau"; "the town is called Kindra, and the herb LSD-ish, providing empathy, abstract
reasoning, and visual impact".
- settlements.set_kindra and locations.loc_kindra, reached by a trail from the apothecary town. It has no chapter yet,
  so the map shows it as a place the road passes through. The player-facing text doesn't mention the gargoyle.
- DRAFTED: the spot on the canvas, the trail, and the patron pair (49, Crocell and Vehuel: Crocell is the spirit of
  rushing waters who teaches geometry).
Reverse: delete the settlement, the location and the path."""
import openpyxl

ROWS = {
    'settlements': {'settlement_id': 'set_kindra', 'name': 'Kindra', 'polity_id': 'pol_clans', 'status': 'living',
                    'region_id': 'rgn_drowned_march',
                    'notes': 'NICK (story ledger): on the "western portion of the high plateau" (Q278), below the '
                             'gargoyle\'s dam (Q274-Q277). "the town is called Kindra, and the herb LSD-ish, providing '
                             'empathy, abstract reasoning, and visual impact" (Q281). What they know of him: "they feel his exhaustion and know he\'s ready to die" (Q282). Why they haven\'t let him go: "they have nowhere else to go and they\'re ashamed of it; their use of the herb makes them social outcasts elsewhere" (Q283). After the flood: "the monks take them in; people call them invert" (Q284). Why the monks do: "they took in the avatar, they don\'t turn people away" (Q285). The scene at the dam and the Avatar\'s vision: Q286, docs/design/KINDRA_DESIGN.md. "the herb is called Kindred" (Q287). DRAFTED: its polity, taken from '
                             'who holds the plateau.'},
    'locations': {'location_id': 'loc_kindra', 'name': 'Kindra', 'region_id': 'rgn_drowned_march', 'route': 'both',
                  'chapters': 'P', 'acts': 'paralogue',
                  'what_the_ground_is_for': 'a town below an old dam, where rare herbs grow', 'map_x': 430, 'map_y': 215,
                  'patron_id': 'pat_49', 'patron_side': 'balanced',
                  'patron_note': 'the town below the dam: the voice of rushing waters'},
    'world_paths': {'path_id': 'path_still_town_kindra', 'from_location_id': 'loc_still_town',
                    'to_location_id': 'loc_kindra', 'route': 'both', 'kind': 'trail'},
}
wb = openpyxl.load_workbook('canon.xlsx')
for tab, row in ROWS.items():
    ws = wb[tab]
    hdr = [c.value for c in ws[1]]
    ids = [ws.cell(row=r, column=1).value for r in range(1, ws.max_row + 1)]
    key = row[hdr[0]]
    at = ids.index(key) + 1 if key in ids else max(i for i, v in enumerate(ids, 1) if v) + 1
    for k, v in row.items():
        ws.cell(row=at, column=hdr.index(k) + 1).value = v
wb.save('canon.xlsx')
