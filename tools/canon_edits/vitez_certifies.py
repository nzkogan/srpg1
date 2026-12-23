"""The Vitez certifies into the Swordmaster off the Sanctification route. 2026-12-21, Nick's decision.

Nick (story ledger): "Will just be a swordmaster if no Sanctification".
- classes gets a new column, certifies_into: for a personal class, the classes it may certify into at level 15
  instead of its own milestone (pipe-separated class ids). Blank keeps the milestone, as for every other
  personal class.
- classes.cls_vitez.certifies_into = 'cls_swordmaster'. The Exarch (its Sanctification-route senior form) is left
  off until that route can be told apart in play.
Reverse: delete the certifies_into column."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['classes']
hdr = [c.value for c in ws[1]]
if 'certifies_into' in hdr:
    col = hdr.index('certifies_into') + 1
else:
    col = len(hdr) + 1
    ws.cell(row=1, column=col).value = 'certifies_into'
for r in range(2, ws.max_row + 1):
    if ws.cell(row=r, column=1).value == 'cls_vitez':
        ws.cell(row=r, column=col).value = 'cls_swordmaster'
        break
else:
    raise SystemExit('no cls_vitez row')
wb.save('canon.xlsx')
