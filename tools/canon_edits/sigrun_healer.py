"""Sigrun heals from the start: a sword + faith personal class. 2026-12-21, Nick's decision.

Nick (story ledger): "Diadem needs a healer early, Sigrun could be one" / "We need a healer before that" (before
level 15, when the first Diadem unit could certify into a faith class). His answers: a sword + faith class of her
own, so she keeps her blade and heals; her stats stay as they are (MAG 3, so a heal restores 13).

- classes gets cls_sigrun_personal, after cls_sapper: personal tier (like Gunnar's, Edda's and Rinsa's), sword +
  faith, infantry (her movement today). A personal class is kept for good, with the level-15 milestone instead of
  certification.
- The class name is Nick's: it reads 'TK: Sigrun's class name' until he names it.
- units.u_sigrun: base_class_id cls_tr_sword -> cls_sigrun_personal. Stats, growths and weapons are unchanged.
Reverse: set u_sigrun back to cls_tr_sword and delete the cls_sigrun_personal row."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['classes']
hdr = [c.value for c in ws[1]]
ids = [ws.cell(row=r, column=1).value for r in range(1, ws.max_row + 1)]
if 'cls_sigrun_personal' in ids:
    raise SystemExit('cls_sigrun_personal already exists')
at = ids.index('cls_sapper') + 2
ws.insert_rows(at)
row = {
    'class_id': 'cls_sigrun_personal', 'name': "TK: Sigrun's class name", 'tier': 'personal',
    'art_primary': 'sword', 'art_secondary': 'faith', 'movement': 'infantry', 'provenance': 'no paperwork exists',
    'notes': ("Sigrun. ADDED 2026-12-21 (Nick, story ledger: 'Diadem needs a healer early, Sigrun could be one'): "
              "sword + faith, so the courier keeps her blade and heals from d01, the Diadem route's first map. "
              "Her stats are unchanged (Nick). TK: the class's name is Nick's."),
}
for k, v in row.items():
    ws.cell(row=at, column=hdr.index(k) + 1).value = v

wu = wb['units']
uh = [c.value for c in wu[1]]
for r in wu.iter_rows(min_row=2):
    if r[0].value == 'u_sigrun':
        if r[uh.index('base_class_id')].value != 'cls_tr_sword':
            raise SystemExit('u_sigrun is not Trained (sword) any more')
        r[uh.index('base_class_id')].value = 'cls_sigrun_personal'
        break
else:
    raise SystemExit('no u_sigrun row')
wb.save('canon.xlsx')
