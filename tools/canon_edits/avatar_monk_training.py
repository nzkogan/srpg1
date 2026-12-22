"""The Avatar's personal skill: harder to hit, from the monks' training. 2026-12-21, Nick's decision.

Nick (story ledger, Q249): "From the training the Avatar should have a personal skill increasing Avoid. I've always
had a soft spot for dodge tanks."
- abilities gets ab_monk_training, pool class:cls_strategist, +15 avoid, always on. It sits above ab_orders, so it is
  the Avatar's default pick in the one slot a unit starts with. Orders and Improvise stay in the pool.
- The name is Nick's (2026-12-22: "Yes, name it Drunken Monkey"); the size is a drafted number, checked with autoplay.
Reverse: delete the ab_monk_training row."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['abilities']
hdr = [c.value for c in ws[1]]
rows = [ws.cell(row=r, column=1).value for r in range(1, ws.max_row + 1)]
if 'ab_monk_training' in rows:
    at = rows.index('ab_monk_training') + 1
else:
    at = rows.index('ab_orders') + 1
    ws.insert_rows(at)
row = {'ability_id': 'ab_monk_training', 'name': 'Drunken Monkey', 'pool': 'class:cls_strategist',
       'cond': 'always', 'hit': 0, 'avoid': 15, 'crit': 0, 'dodge': 0, 'dmg': 0, 'guard': 0, 'speed': 0, 'exp_pct': 0,
       'notes': "NICK (ledger Q249): \"From the training the Avatar should have a personal skill increasing Avoid.\" "
                "The +15 is DRAFTED."}
for i, key in enumerate(hdr, 1):
    if key in row:
        ws.cell(row=at, column=i).value = row[key]
wb.save('canon.xlsx')
