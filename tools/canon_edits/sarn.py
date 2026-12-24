"""Chapter 18, The Toll League, moves from Lade to Sarn, and Al-San's shop is there. 2026-12-24, Nick (story ledger, Q376):
"It should be around mid game we get to the secret shop"; "Move chapter 18 to Sarn". Run after al_san.py. Re-runnable.
- locations.loc_sarn, a road on from the Lade caravanserai, and chapters.ch_r16 is there. Chapter 15 stays in Lade.
- DRAFTED: the spot on the canvas, and the patron pair (26, Haaiah and Bune).
Reverse: ch_r16.location_id back to loc_caravanserai; delete the location and the path."""
import openpyxl

ROWS = {
    'locations': {'location_id': 'loc_sarn', 'name': 'Sarn', 'region_id': 'rgn_the_throat', 'route': 'both',
                  'chapters': '18', 'acts': '2',
                  'what_the_ground_is_for': "the middle oasis; the League's treaty was signed here and is read aloud every year",
                  'map_x': 1095, 'map_y': 270, 'patron_id': 'pat_26', 'patron_side': 'balanced',
                  'patron_note': 'a treaty read aloud, and a trade nobody mentions'},
    'world_paths': {'path_id': 'path_caravanserai_sarn', 'from_location_id': 'loc_caravanserai',
                    'to_location_id': 'loc_sarn', 'route': 'both', 'kind': 'road'},
    'chapters': {'chapter_id': 'ch_r16', 'location_id': 'loc_sarn'},
    'npcs': {'npc_id': 'npc_al_san', 'act2': 'yes',
             'notes': 'a Sarnian who runs the secret shop in Sarn: unique weapons, tomes and items, for whoever holds the '
                      'member card (NICK, ledger Q373, Q375, Q376)'},
    'canon_flags': {'flag_id': 'flag_d03_boss', 'affects': (
        "caught: the company holds the member card to Al-San's secret shop in Sarn, chapter 18 (ledger Q373, Q375, Q376; not "
        'built yet). escaped: he and two men are at the Stranded Harbour, working for the Tigers (ledger Q373, Q374).')},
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
