"""Orion and five civilians on The Drowned March. 2026-12-22, Nick's decision.

Nick (story ledger): "He meets his son before; if the son dies it's a game over" (Q265); "Put him on the drowned march
map now along with another five civilians; his name is Orion" (Q266).
- cargo_units gets two columns: must_survive (his death loses the map; the map is won when he is across and nobody is
  left behind) and person (the screen says "civilians", not "cargo").
- map_m21 gets six rows. DRAFTED: hit points, start tiles, and that the other five may die without ending the game.
- maps.cargo_needed = 1 turns the escort rules on for map_m21.
- units.u_brandt.history gains the son's name.
Reverse: delete the six rows and the two columns, clear map_m21.cargo_needed, cut the added sentence."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def cols(ws):
    return {c.value: c.column for c in ws[1] if c.value}


def row_of(ws, key):
    for r in range(2, ws.max_row + 1):
        if ws.cell(row=r, column=1).value == key:
            return r


ws = wb['cargo_units']
for name in ('must_survive', 'person'):
    if name not in cols(ws):
        ws.cell(row=1, column=len(cols(ws)) + 1).value = name
c = cols(ws)
PEOPLE = [('cargo_m21_orion', 'Orion', 10, 3)] + [
    (f'cargo_m21_civilian{i}', f'Civilian ({w})', 14, col)
    for i, (w, col) in enumerate((('first', 5), ('second', 7), ('third', 11), ('fourth', 13), ('fifth', 15)), 1)]
for cid, name, hp, col in PEOPLE:
    r = row_of(ws, cid) or ws.max_row + 1
    orion = cid.endswith('orion')
    for k, v in {
        'cargo_id': cid, 'map_id': 'map_m21', 'name': name, 'movement': 'infantry', 'hp': hp, 'def': 0, 'res': 0,
        'spawn_row': 13, 'spawn_col': col, 'person': 'yes', 'must_survive': 'yes' if orion else None,
        'notes': "map_m21: Brandt's son, ten (NICK, ledger Q262 to Q266). Hit points DRAFTED" if orion else None,
    }.items():
        ws.cell(row=r, column=c[k]).value = v

ws = wb['maps']
ws.cell(row=row_of(ws, 'map_m21'), column=cols(ws)['cargo_needed']).value = 1

ws = wb['units']
cell = ws.cell(row=row_of(ws, 'u_brandt'), column=cols(ws)['history'])
ADD = ' The son: "his name is Orion" (Q266)'
if ADD not in cell.value:
    cell.value += ADD
ADD = ' "Tyra chose it, knowing exactly what it said about Brandt" (Q267)'
if ADD not in cell.value:
    cell.value += ADD
ADD = (' "Brandt had a crush on her as a youth, nothing came of it until that one night stand, no rape just a somewhat '
       'cowardly man and a hurt woman" (Q268)')
if ADD not in cell.value:
    cell.value += ADD
wb.save('canon.xlsx')
