"""Cyrgus, Hedron's home city, one of the River Kingdoms. 2026-12-24, Nick (story ledger, Q361, Q363).
Reverse: delete the set_cyrgus row."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['settlements']
h = {c.value: c.column for c in ws[1] if c.value}
ids = [ws.cell(r, 1).value for r in range(1, ws.max_row + 1)]
if 'set_cyrgus' in ids:
    r = ids.index('set_cyrgus') + 1
else:
    r = ids.index('set_eresh') + 2
    ws.insert_rows(r)
    for c in range(1, ws.max_column + 1):
        ws.cell(r, c)._style = ws.cell(r - 1, c)._style
for k, v in {'settlement_id': 'set_cyrgus', 'name': 'Cyrgus', 'polity_id': 'pol_rivers', 'status': 'living', 'region_id': 'rgn_glass_flats',
             'notes': "NICK (story ledger): Hedron's city (Q361); a rival of the four southern cities (Q359); prefers strong trading "
                      "relationships (Q348). He \"misses the sheep's milk cheese, the rolling hills, the minstrels, his dog\" (Q363). "
                      "At the north end of the River Kingdoms: the old painted map's second Kesh (world_map_with_forges.png)."}.items():
    ws.cell(r, h[k]).value = v
wb.save('canon.xlsx')
