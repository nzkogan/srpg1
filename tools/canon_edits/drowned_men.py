"""The raiders of the Drowned March are the drowned men. 2026-12-22, Nick's decision.

Nick (story ledger): "Yes, call the raiders the drowned men"; "A Viking style war band from the north" (Q251).
Appended to regions.rgn_drowned_march.texture. They get a polities row when Nick says how they live and who leads them.
Reverse: remove the appended sentence."""
import openpyxl

ADD = '; the drowned men, Viking-style raiders, come from here (NICK, ledger Q251)'
wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['regions']
col = [c.value for c in ws[1]].index('texture') + 1
for r in range(2, ws.max_row + 1):
    if ws.cell(row=r, column=1).value == 'rgn_drowned_march':
        cell = ws.cell(row=r, column=col)
        if ADD not in cell.value:
            cell.value += ADD
        break
else:
    raise SystemExit('no rgn_drowned_march row')
wb.save('canon.xlsx')
