"""Brandt must live through The Drowned March, and Tyra's amulet. 2026-12-22, Nick's decision.

Nick (story ledger, Q264): "Orion learns after Brandt tells them after the battle; Brandt also can't die in the fight
if he makes it there or it's Game Over; Brandt promises to give half his salary to Tyra and asks for a chance at a
family once the journey is complete. Tyra partially forgives him and gives him an amulet that gives a boon to his hit%."
- maps gets must_live_ids: units whose death loses that map, if they are on it. map_m21 = u_brandt.
- abilities gets ab_tyras_amulet, pool gift:map_m21:u_brandt: once map_m21 is won, Brandt always has it, without
  using a slot, and nobody can pick it. DRAFTED: +10 hit, and the item's name and note.
- units.u_brandt.history gains the quote.
Reverse: delete the column and the row, cut the added sentence."""
import openpyxl

QUOTE = ("Orion learns after Brandt tells them after the battle; Brandt also can't die in the fight if he makes it there "
         "or it's Game Over; Brandt promises to give half his salary to Tyra and asks for a chance at a family once the "
         "journey is complete. Tyra partially forgives him and gives him an amulet that gives a boon to his hit%.")
wb = openpyxl.load_workbook('canon.xlsx')


def cols(ws):
    return {c.value: c.column for c in ws[1] if c.value}


def row_of(ws, key):
    for r in range(2, ws.max_row + 1):
        if ws.cell(row=r, column=1).value == key:
            return r


ws = wb['maps']
if 'must_live_ids' not in cols(ws):
    ws.cell(row=1, column=max(cols(ws).values()) + 1).value = 'must_live_ids'
ws.cell(row=row_of(ws, 'map_m21'), column=cols(ws)['must_live_ids']).value = 'u_brandt'

ws = wb['abilities']
r = row_of(ws, 'ab_tyras_amulet') or ws.max_row + 1
for k, v in {'ability_id': 'ab_tyras_amulet', 'name': "Tyra's amulet", 'pool': 'gift:map_m21:u_brandt',
             'cond': 'always', 'hit': 10, 'avoid': 0, 'crit': 0, 'dodge': 0, 'dmg': 0, 'guard': 0, 'speed': 0,
             'exp_pct': 0, 'notes': "A gift from Tyra. It was her mother's. It takes no ability slot."}.items():
    ws.cell(row=r, column=cols(ws)[k]).value = v

ws = wb['units']
cell = ws.cell(row=row_of(ws, 'u_brandt'), column=cols(ws)['history'])
ADD = f' "{QUOTE}" (Q264)'
if ADD not in cell.value:
    cell.value += ADD
ADD = ' The amulet: "It was her mother\'s, she kept it for Orion" (Q269)'
if ADD not in cell.value:
    cell.value += ADD
ADD = ' "Orion is still upset; Tyra tells him \'Don\'t die, you dunce\'" (Q270)'
if ADD not in cell.value:
    cell.value += ADD
wb.save('canon.xlsx')
