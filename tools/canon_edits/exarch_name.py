"""Sigrun's class is the Exarch. 2026-12-21, Nick's name.

Nick (story ledger), asked what Sigrun's sword + faith class is called: "Exarch".
- classes.cls_sigrun_personal -> cls_exarch, name 'TK: Sigrun's class name' -> 'Exarch'; the note drops its TK.
- units.u_sigrun.base_class_id follows the new id.
Reverse: rename back (or re-run sigrun_healer.py's reverse)."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['classes']
hdr = [c.value for c in ws[1]]
for r in ws.iter_rows(min_row=2):
    if r[0].value == 'cls_sigrun_personal':
        r[0].value = 'cls_exarch'
        r[hdr.index('name')].value = 'Exarch'
        note = r[hdr.index('notes')]
        note.value = note.value.replace(" TK: the class's name is Nick's.", " Named the Exarch by Nick, 2026-12-21.")
        break
else:
    raise SystemExit('no cls_sigrun_personal row')
wu = wb['units']
uh = [c.value for c in wu[1]]
for r in wu.iter_rows(min_row=2):
    if r[0].value == 'u_sigrun':
        r[uh.index('base_class_id')].value = 'cls_exarch'
        break
wb.save('canon.xlsx')
