"""The Templar is axe + rite. 2026-12-24, Nick (story ledger, Q383): "Templar is axe and rite", "Ricberta comes with a hammer
specifically". Was lance + rite (templar_class.py). It still grows from Trained (lance), so Ricberta can take it: a DRAFTED
choice, which means taking the vows is also putting down the lance. The Hammer itself is in weapon_pairs.py, and
Progression.CERTIFY_GIFTS hands it over. Re-runnable.
Reverse: art_primary back to lance."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['classes']
hdr = [c.value for c in ws[1]]
row = [r for r in range(2, ws.max_row + 1) if ws.cell(row=r, column=1).value == 'cls_templar']
assert len(row) == 1
ws.cell(row=row[0], column=hdr.index('art_primary') + 1).value = 'axe'
ws.cell(row=row[0], column=hdr.index('notes') + 1).value = (
    "NICK, ledger Q383: 'Templar is axe and rite'; 'Ricberta comes with a hammer specifically'. The holy knight Ricberta becomes "
    "on an Assembly run (Q238, Q239). It heals, as every rite class does. DRAFTED: grown from Trained (lance) so Ricberta can take "
    "it, on foot, no signature skill, no unlock map (open at lv15). TK: which faith's knights (Q239).")
wb.save('canon.xlsx')
