"""Bows hit fliers harder. 2027-01-01, Nick (story ledger, Q535): "Bows should hit pegasi harder." Re-runnable.
- Every weapon on the bow skill gets effective_vs 'flying' (Claude's reading of "pegasi": every flier, for both armies). It uses the rule the
  halberd and the maul already have: might x2, shown in the battle forecast. DRAFTED: the x2, and that the slingshot, Bow Blade, Bayonet and
  Indulgence count as bows.
Reverse: clear effective_vs on every bow except wpn_vila_moonbow."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['weapons']
h = [c.value for c in ws[1]]
art, eff = h.index('art') + 1, h.index('effective_vs') + 1
for r in range(2, ws.max_row + 1):
    if ws.cell(r, art).value == 'bow' and ws.cell(r, eff).value is None:
        ws.cell(r, eff).value = 'flying'
wb.save('canon.xlsx')
