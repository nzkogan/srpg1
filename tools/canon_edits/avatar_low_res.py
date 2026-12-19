"""Give the Avatar low resistance. 2026-12-19, Nick's decision.

Nick (story ledger, Q168): the Avatar descends from Sargath, with "no powers, just his family targeted", and "in
gameplay it should make him have higher susceptibility to divine magic attacks (low resistance)". Asked whether that
meant all magic (a data change) or divine magic only (a new rule, ruled out by the systems freeze), Nick chose all
magic. Resistance guards against both reason and faith (combat.gd).

- growths.gp_avatar: res 35 -> 15 (the lowest of any non-jagen profile; bruiser is 20), total_check 315 -> 295.
- unit_base_stats.u_avatar: res 5 -> 2 at level 1, the lowest in the cast (everyone else starts at 4 or more). An
  override of the table's formula (tier baseline + round(growth/20) would give 4), so the starting gap is felt.
Reverse by setting the old values back (35, 315, 5)."""
import openpyxl

NOTE = (" ADDENDUM (2026-12-19): u_avatar's res is set to 2 by hand, below the formula's 4: Nick's decision that the "
        "Avatar, Sargath's descendant, is more easily hurt by magic (tools/canon_edits/avatar_low_res.py).")

wb = openpyxl.load_workbook('canon.xlsx')


def set_col(ws, key, col, value):
    hdr = [c.value for c in ws[1]]
    i = hdr.index(col)
    for row in ws.iter_rows(min_row=2):
        if row[0].value == key:
            row[i].value = value
            return
    raise SystemExit(f"{ws.title}: no row {key}")


g = wb['growths']
set_col(g, 'gp_avatar', 'res', '15')
set_col(g, 'gp_avatar', 'total_check', '295')
b = wb['unit_base_stats']
set_col(b, 'u_avatar', 'res', '2')
for row in b.iter_rows(min_row=2):
    v = row[0].value
    if isinstance(v, str) and v.startswith('NOTE') and 'ADDENDUM (2026-12-19)' not in v:
        row[0].value = v + NOTE
wb.save('canon.xlsx')
