"""Brandt, Orion and Tyra start together on The Drowned March, cut off from the company. 2026-12-22, Nick's decision.

Nick (story ledger, Q301): "He sees Brandt heroically go the extra mile to save him; this should be reflected on the
battle map, Brandt is next to him and Tyra".
- cargo_units gets Tyra. DRAFTED: her hit points, and that her death loses the map like Orion's (she is in the scene
  after the battle).
- maps gets start_tiles: "id:row,col|id:row,col". Those people start there instead of in the deploy row, if the first
  one named is on the map; if Brandt isn't with the company, everyone starts in the ordinary places. DRAFTED: the tiles.
- encounter_spawns gets two privateers between them and the company, so the danger comes from behind and Brandt holds it
  while his son runs. DRAFTED: who they are and where. (Auto-player: 20 of 20 won, 9% HP lost, about 1 civilian lost.)
Reverse: delete cargo_m21_tyra, spn_m21_mook3, spn_m21_mook4 and the start_tiles column."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def cols(ws):
    return {c.value: c.column for c in ws[1] if c.value}


def row_of(ws, key):
    for r in range(2, ws.max_row + 1):
        if ws.cell(row=r, column=1).value == key:
            return r


ws = wb['cargo_units']
c = cols(ws)
r = row_of(ws, 'cargo_m21_tyra')
if not r:
    r = row_of(ws, 'cargo_m21_orion') + 1
    ws.insert_rows(r)
for k, v in {
    'cargo_id': 'cargo_m21_tyra', 'map_id': 'map_m21', 'name': 'Tyra', 'movement': 'infantry', 'hp': 14, 'def': 0, 'res': 0,
    'spawn_row': 13, 'spawn_col': 17, 'person': 'yes', 'must_survive': 'yes',
    'notes': "map_m21: Orion's mother (NICK, ledger Q264, Q301). Hit points and must_survive DRAFTED",
}.items():
    ws.cell(row=r, column=c[k]).value = v

ws = wb['maps']
if 'start_tiles' not in cols(ws):
    ws.cell(row=1, column=len(cols(ws)) + 1).value = 'start_tiles'
ws.cell(row=row_of(ws, 'map_m21'), column=cols(ws)['start_tiles']).value = \
    'u_brandt:7,9|cargo_m21_orion:7,10|cargo_m21_tyra:7,8'

ws = wb['encounter_spawns']
c = cols(ws)
for sid, col in (('spn_m21_mook3', 8), ('spn_m21_mook4', 11)):
    r = row_of(ws, sid)
    if not r:
        r = row_of(ws, 'spn_m21_mook2') + 1
        ws.insert_rows(r)
    for k, v in {'spawn_id': sid, 'map_id': 'map_m21', 'kind': 'mook', 'enemy_id': 'ea_privateer', 'row': 10, 'col': col,
                 'wave_size': 1, 'notes': 'DRAFTED: chases Brandt, Orion and Tyra up the causeway (ledger Q301).'}.items():
        ws.cell(row=r, column=c[k]).value = v
wb.save('canon.xlsx')
