"""Haagenti is the demon the leader of the Avatar's monks bargained with. 2026-12-22, Nick's decision.

Nick (story ledger, Q251): "Leader of the monks; drowned march is perfect locale for Viking style folks; demon is
Haagenti". Only patrons.pat_48.notes changes. The monastery and the raiders get rows when Nick names them.
Reverse: clear the note."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['patrons']
hdr = [c.value for c in ws[1]]
for r in range(2, ws.max_row + 1):
    if ws.cell(row=r, column=1).value == 'pat_48':
        ws.cell(row=r, column=hdr.index('notes') + 1).value = (
            'NICK (ledger Q251): the leader of the monks who raised the Avatar sought this blessing "in secret for '
            'the knowledge and power".')
        break
else:
    raise SystemExit('no pat_48 row')
wb.save('canon.xlsx')
