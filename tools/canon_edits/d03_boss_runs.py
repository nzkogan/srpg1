"""The boss of Jost's gang runs for it on the grain road (map_d03). 2026-12-24, Nick (story ledger, Q373): "the boss does
try to escape, he drops a member card to a secret shop later in the game. If he gets away there are more enemies in a
later map". Re-runnable.
- encounter_spawns gains runs_within (runs once hurt, or once the company is this near), run_to_row / run_to_col (where to),
  keepsake (what it drops for the story when it falls) and outcome_flag (set to 'caught' or 'escaped' when the map is won).
- canon_flags gains flag_d03_boss. The secret shop and the later map don't exist yet (Q374, Q375).
- DRAFTED: he runs once anyone is within 4 tiles or he is hurt, and makes for the north-east corner, past the ford.
Reverse: clear the five columns, delete flag_d03_boss."""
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
for name in ('runs_within', 'run_to_row', 'run_to_col', 'keepsake', 'outcome_flag'):
    if name not in head(ws):
        ws.cell(1, ws.max_column + 1).value = name
put('encounter_spawns', 'spn_d03_boss', {
    'runs_within': 4, 'run_to_row': 1, 'run_to_col': 19, 'keepsake': 'member card', 'outcome_flag': 'flag_d03_boss',
    'notes': 'DRAFTED: at the north end of the bridge, beside the only crossing a wagon can use. Tries to escape (NICK, ledger '
             'Q373). DRAFTED: runs once anyone is within 4 tiles, or once hurt, for the north-east corner.'})
put('canon_flags', 'flag_d03_boss', {
    'question': "On the grain road, was the boss of Jost's gang caught, or did he get away?",
    'allowed_values': 'caught | escaped',
    'affects': 'caught: the company holds the member card to a secret shop later in the game. escaped: more enemies in a later '
               'map (ledger Q373). Neither is built yet: TK which map, and what the shop is.',
    'severity': 'info'})
wb.save('canon.xlsx')
