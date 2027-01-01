"""The grain road's bandits go after the wagons, and their boss is harder to catch. 2027-01-01, Nick (story ledger, Q495): "Yes to both".
Re-runnable; run after wagon_pay.py and d03_boss_runs.py.
- maps gets enemies_after: 'cargo' means the map's enemies strike cargo first when they can reach it, and otherwise walk toward it by road.
- DRAFTED: one more bandit, standing by the road on the east side from the start (not a reinforcement).
- DRAFTED: the boss stands three tiles nearer his way out, off the bridge's end.
- sc_d03_pre: Ricberta speaks in it.
Reverse: clear enemies_after, delete spn_d03_east, put the boss back on column 5."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def sheet(tab):
    ws = wb[tab]
    return ws, [c.value for c in ws[1]]


def row(ws, key):
    return next((r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == key), None)


ws, h = sheet('maps')
if 'enemies_after' not in h:
    ws.cell(1, len(h) + 1).value = 'enemies_after'
    ws.cell(1, len(h) + 1)._style = ws.cell(1, len(h))._style
    h.append('enemies_after')
ws.cell(row(ws, 'map_d03'), h.index('enemies_after') + 1).value = 'cargo'

ws, h = sheet('encounter_spawns')
if row(ws, 'spn_d03_east') is None:
    src = row(ws, 'spn_d03_road')
    at = src + 1
    ws.insert_rows(at)
    for c in range(1, len(h) + 1):
        ws.cell(at, c).value = ws.cell(src, c).value
        ws.cell(at, c)._style = ws.cell(src, c)._style
for k, v in {'spawn_id': 'spn_d03_east', 'row': 11, 'col': 19,
             'notes': 'DRAFTED 2027-01-01: by the road on the east side, in reach of the last wagon.'}.items():
    ws.cell(row(ws, 'spn_d03_east') or src + 1, h.index(k) + 1).value = v
boss = row(ws, 'spn_d03_boss')
ws.cell(boss, h.index('col') + 1).value = 8
ws.cell(boss, h.index('notes') + 1).value = (
    'DRAFTED: on the north bank, a few steps east of the bridge. Tries to escape (NICK, ledger Q373), and is hard to catch (NICK, ledger Q495). '
    'DRAFTED: runs once anyone is within 4 tiles, or once hurt, for the north-east corner, past the ford.')

ws, h = sheet('scenes')
r = row(ws, 'sc_d03_pre')
ws.cell(r, h.index('speaker_ids') + 1).value = 'u_avatar|u_tancred|u_sigrun|u_ricberta'
ws.cell(r, h.index('summary') + 1).value = (
    'Three wagons of grain, "duly paid for by a powerful merchant who frequently lends money to the crown" (NICK, ledger Q468), and one bridge a '
    'wagon can cross. A stray arrow misses the company; Ricberta sees it and calls them to arms, and the Avatar puts everyone by the wagons (NICK, '
    'ledger Q493, Q495). The talk before the arrow is DRAFTED and out of date: see the script.')
ws.cell(r, h.index('word_count') + 1).value = 157
wb.save('canon.xlsx')
