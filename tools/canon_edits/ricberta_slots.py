"""One more deploy slot on the later Assembly Act 1 maps, for Ricberta. 2026-12-19, Nick's decision.

Ricberta now joins on both routes (ricberta_both_routes.py). a03, a07, a09 and a10 already fielded as many units as
their slots allowed, and Nick chose (story ledger Q232): "Add a slot for her on those maps."

- maps.deploy_slots: map_a03 9 -> 10; map_a07, map_a09, map_a10 6 -> 7.
- The scenes (edited by hand) add u_ricberta to deploy_unit_ids. map_a03's deploy row is 17 tiles wide and could not
  hold ten units two tiles apart, so its formation moves to one tile apart from column 3 (deploy_col_start 1 -> 3,
  deploy_col_step 2 -> 1); that also stops the quartermaster guest landing on the last unit's tile. On map_a07 and
  map_a10 the seventh tile two apart is the cliff void, so their formations start one tile left (deploy_col_start
  1 -> 0).
Reverse: set the old slot counts back and undo the scene edits."""
import openpyxl

SLOTS = {'map_a03': '10', 'map_a07': '7', 'map_a09': '7', 'map_a10': '7'}
wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['maps']
hdr = [c.value for c in ws[1]]
col = hdr.index('deploy_slots')
seen = set()
for row in ws.iter_rows(min_row=2):
    if row[0].value in SLOTS:
        row[col].value = SLOTS[row[0].value]
        seen.add(row[0].value)
missing = set(SLOTS) - seen
if missing:
    raise SystemExit(f'no rows for {sorted(missing)}')
wb.save('canon.xlsx')
