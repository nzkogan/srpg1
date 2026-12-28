"""What carries a Dragoon. 2026-12-28, Nick (story ledger, Q387): "dragoon is carried by a wyvern". Re-runnable.
Reverse: put 'lv15+, pair-certified' back in classes.cls_dragoon.notes."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['classes']
h = {c.value: c.column for c in ws[1] if c.value}
r = next(r for r in range(2, ws.max_row + 1) if ws.cell(r, h['class_id']).value == 'cls_dragoon')
ws.cell(r, h['notes']).value = 'lv15+, pair-certified. Carried by a wyvern (NICK, ledger Q387).'
wb.save('canon.xlsx')
