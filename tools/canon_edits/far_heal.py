"""Healing at a distance. 2026-12-22, Nick's decision.

Nick (story ledger, Q286-Q287): "The party needs to have long range healing options by this point"; "We need a white magic
equivalent of physic before this". "This" is Kindra (docs/design/KINDRA_DESIGN.md).
Any roster unit who can heal learns to reach further at far_heal_level: a few times a battle, for less than a heal at
arm's length. All four numbers are DRAFTED. Lives in map_grid.gd (heal_at), numbers in promotion_rules after heal_exp.
Reverse: delete the four rows."""
import openpyxl

ROWS = [
    ('prm_far_heal_level', 10, "Far heal: the level at which a roster unit who can heal may heal an ally who isn't beside "
     "them. Nick, 2026-12-22 (story ledger, Q287): a white magic equivalent of Physic. DRAFTED level."),
    ('prm_far_heal_range', 6, 'Far heal: how many tiles away the ally may be. DRAFTED.'),
    ('prm_far_heal_uses', 3, 'Far heal: times per battle, for each healer. A heal beside the healer is never limited. DRAFTED.'),
    ('prm_far_heal_base', 5, "Far heal: HP restored is far_heal_base + the healer's MAG (a heal beside the healer is "
     "heal_base + MAG). DRAFTED."),
]
wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['promotion_rules']
ids = [ws.cell(row=r, column=1).value for r in range(1, ws.max_row + 1)]
at = ids.index('prm_heal_exp') + 2
for pid, val, note in reversed(ROWS):
    if pid in ids:
        r = ids.index(pid) + 1
    else:
        ws.insert_rows(at)
        r = at
    for c, v in ((1, pid), (2, val), (4, note)):
        ws.cell(row=r, column=c).value = v
wb.save('canon.xlsx')
