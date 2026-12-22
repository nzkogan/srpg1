"""The Avatar fights with gauntlets, not a sword. 2026-12-22, Nick's decision.

Nick (story ledger, Q250): "The avatar switches to Gauntlets".
- classes.cls_strategist.art_primary: sword -> brawl. The Avatar starts with the Iron Gauntlet and can't take a mount
  (canon has no mounted brawlers).
Reverse: set it back to 'sword'."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['classes']
col = [c.value for c in ws[1]].index('art_primary') + 1
for r in range(2, ws.max_row + 1):
    if ws.cell(row=r, column=1).value == 'cls_strategist':
        ws.cell(row=r, column=col).value = 'brawl'
        break
else:
    raise SystemExit('no cls_strategist row')
wb.save('canon.xlsx')
