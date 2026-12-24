"""The boss who got away on the grain road is at the Stranded Harbour (map_d07). 2026-12-24, Nick (story ledger, Q374): "at the
Stranded Harbour, he's working for the Tigers now". Run after d03_boss_runs.py. Re-runnable.
- encounter_spawns gains only_if ('flag_id=value': the row is on the map only then) and arrival_line (shown as the map opens).
- Three rows on map_d07, only if flag_d03_boss is 'escaped'. DRAFTED: two men with him, where they stand, the same stats as
  on the grain road, and that he stands on the tile to seize.
Reverse: delete the three rows, clear the two columns."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def head(ws):
    return {c.value: c.column for c in ws[1] if c.value}


def put(tab, key, vals):
    ws = wb[tab]
    h = head(ws)
    r = next((r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == key), None)
    if r is None:
        r = ws.max_row + 1
        ws.cell(r, 1).value = key
    for k, v in vals.items():
        ws.cell(r, h[k]).value = v


ws = wb['encounter_spawns']
for name in ('only_if', 'arrival_line'):
    if name not in head(ws):
        ws.cell(1, ws.max_column + 1).value = name
common = {'map_id': 'map_d07', 'wave_size': 1, 'only_if': 'flag_d03_boss=escaped'}
put('encounter_spawns', 'spn_d07_captain', {
    **common, 'kind': 'boss', 'enemy_id': 'ea_ford_captain', 'row': 4, 'col': 10,
    'arrival_line': 'The Ford captain who got away on the grain road is here. He works for the Tigers now.',
    'notes': "NICK (ledger Q374): \"he's working for the Tigers now\". DRAFTED: on the tile to seize."})
put('encounter_spawns', 'spn_d07_captain_man1', {
    **common, 'kind': 'mook', 'enemy_id': 'ea_ford_bandit', 'row': 3, 'col': 9, 'notes': 'DRAFTED: with the Ford captain.'})
put('encounter_spawns', 'spn_d07_captain_man2', {
    **common, 'kind': 'mook', 'enemy_id': 'ea_ford_bandit', 'row': 6, 'col': 10, 'notes': 'DRAFTED: with the Ford captain.'})
AFFECTS = ('caught: the company holds the member card to a secret shop later in the game (TK: what is the shop, and who runs it?). '
           'escaped: he and two men are at the Stranded Harbour, working for the Tigers (ledger Q373, Q374).')
put('canon_flags', 'flag_d03_boss', {'affects': AFFECTS})
wb.save('canon.xlsx')
