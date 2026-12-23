"""Chi Riposte, the Avatar's defensive stance. 2026-12-22, Nick's decision.

Nick (story ledger, Q294): "Chi Riposte is another combat skill for the avatar, let's them take a defensive stance where
they take 10% more damage in order to deliver 20% more damage in response". Both numbers are his. The old monk taught it
to them as a child (Q293), so the Avatar has it from the start. Lives in map_grid.gd ([K], take_riposte).
Reverse: delete the two rows."""
import openpyxl

ROWS = [
    ('prm_riposte_take_pct', 10, "Chi Riposte (the Avatar, [K] on the battle map): percent more damage taken from each blow "
     "while in the stance, until your next turn. Nick, 2026-12-22 (story ledger, Q294)."),
    ('prm_riposte_deal_pct', 20, 'Chi Riposte: percent more damage the Avatar deals when answering an attack in the '
     'stance. Nick, 2026-12-22 (story ledger, Q294).'),
]
wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['promotion_rules']
ids = [ws.cell(row=r, column=1).value for r in range(1, ws.max_row + 1)]
at = ids.index('prm_far_heal_base') + 2
for pid, val, note in reversed(ROWS):
    if pid in ids:
        r = ids.index(pid) + 1
    else:
        ws.insert_rows(at)
        r = at
    for c, v in ((1, pid), (2, val), (4, note)):
        ws.cell(row=r, column=c).value = v
wb.save('canon.xlsx')
