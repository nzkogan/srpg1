"""Chapter 7 is a fight with Forneus. 2027-01-01, Nick (story ledger, Q545): "Forneus, and we'll make the hermits mostly mages". Re-runnable.
Marks the drafted chapter (looters, hermits who don't fight) out of date. The map, its enemies and the scene don't change until it's built
(docs/design/CHAPTER_7_PLAN.md). Reverse: restore these cells from the commit before this one."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['chapters']
h = [c.value for c in ws[1]]
r = next(r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == 'ch_d07')
MARK = 'NICK (ledger Q545): "Forneus, and we\'ll make the hermits mostly mages". NOT BUILT. The looters, and hermits who don\'t fight, are OUT OF DATE. '
for col in ('story_job', 'notes'):
    c = ws.cell(r, h.index(col) + 1)
    if not c.value.startswith('NICK (ledger Q545)'):
        c.value = MARK + c.value
wb.save('canon.xlsx')
