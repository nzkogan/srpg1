"""The Dove Colony ends two ways. 2026-12-28, Nick (story ledger, Q434): "the map ends once they get the root and the Avatar
and Ricberta escape or the monster is slain". He approved building it as an exception to the systems freeze.
Run after heirs_and_buko.py. Re-runnable. docs/design/RETRIEVE_DESIGN.md has the rules.
- enums.objective_verb gets 'retrieve'; maps gets retrieve_tile, retrieve_item and must_escape_ids.
- map_p_karkadann is a 'retrieve' map. DRAFTED: where the root and the way out are, and that the beast gives chase.
Reverse: objective_verb back to 'seize', deploy_slots to 6, clear the three columns, and restore the map's text file and scene."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['enums']
col = [c.value for c in ws[1]].index('objective_verb') + 1
verbs = [ws.cell(r, col).value for r in range(2, ws.max_row + 1)]
if 'retrieve' not in verbs:
    ws.cell(max(i for i, v in enumerate(verbs) if v) + 3, col).value = 'retrieve'

ws = wb['maps']
hdr = [c.value for c in ws[1]]
for name in ('retrieve_tile', 'retrieve_item', 'must_escape_ids'):
    if name not in hdr:
        ws.cell(1, len(hdr) + 1).value = name
        hdr.append(name)
at = next(r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == 'map_p_karkadann')
for k, v in {'objective_verb': 'retrieve', 'retrieve_tile': '3,8', 'retrieve_item': 'the silkroot',
             'must_escape_ids': 'u_avatar|u_ricberta', 'deploy_slots': 7}.items():
    ws.cell(at, hdr.index(k) + 1).value = v
note = ws.cell(at, hdr.index('design_note') + 1)
MORE = (" ADDENDUM (2026-12-28): objective_verb is now 'retrieve' (NICK, ledger Q434): take the silkroot and get the Avatar and "
        "Ricberta out, or slay the Karkadann. DRAFTED: the tiles, and that the beast leaves its post once the root is taken.")
if MORE not in note.value:
    note.value += MORE
wb.save('canon.xlsx')
