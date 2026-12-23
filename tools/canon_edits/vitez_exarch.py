"""Vitez, and the Exarch above it. 2026-12-21, Nick's names.

Nick (story ledger): "Well, exarch should be a senior version on the sanctification route, vitez will be the junior
version".
- classes.cls_exarch (Sigrun's sword + faith personal class) becomes cls_vitez, "Vitez": what she starts as.
- A new classes.cls_exarch, "Exarch", after it: the senior form, also personal, sword + faith, on foot,
  promotes_from cls_vitez. It's reached only on the Sanctification route. TK: that route can't be told apart in play
  yet. ascension_signals' telemetry, which picks Sanctification over the Idol, isn't built, so nothing offers the
  Exarch, and the Vitez keeps the ordinary level-15 milestone meanwhile.
- units.u_sigrun.base_class_id -> cls_vitez.
Reverse: delete the new cls_exarch row, rename cls_vitez back to cls_exarch / "Exarch", and point u_sigrun at it."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['classes']
hdr = [c.value for c in ws[1]]
col = {k: hdr.index(k) + 1 for k in hdr}
ids = [ws.cell(row=r, column=1).value for r in range(1, ws.max_row + 1)]
if 'cls_vitez' in ids:
    raise SystemExit('cls_vitez already exists')
r = ids.index('cls_exarch') + 1
ws.cell(row=r, column=col['class_id']).value = 'cls_vitez'
ws.cell(row=r, column=col['name']).value = 'Vitez'
ws.cell(row=r, column=col['notes']).value = (
    "Sigrun. ADDED 2026-12-21 (Nick, story ledger: 'Diadem needs a healer early, Sigrun could be one'): sword + "
    "faith, so the courier keeps her blade and heals from d01, the Diadem route's first map. Her stats are unchanged "
    "(Nick). Named by Nick: 'vitez will be the junior version'; the Exarch is its senior form on the Sanctification "
    "route.")
ws.insert_rows(r + 1)
new = {
    'class_id': 'cls_exarch', 'name': 'Exarch', 'tier': 'personal', 'art_primary': 'sword', 'art_secondary': 'faith',
    'movement': 'infantry', 'promotes_from': 'cls_vitez', 'provenance': 'no paperwork exists',
    'notes': ("Sigrun's senior form. Nick, 2026-12-21: 'exarch should be a senior version on the sanctification "
              "route'. DRAFTED, to confirm: personal tier, sword + faith, on foot like the Vitez. TK: when on that "
              "route she becomes one. The Sanctification route isn't decided in play yet (ascension_signals is "
              "unbuilt), so nothing offers this class."),
}
for k, v in new.items():
    ws.cell(row=r + 1, column=col[k]).value = v
wu = wb['units']
uh = [c.value for c in wu[1]]
for row in wu.iter_rows(min_row=2):
    if row[0].value == 'u_sigrun':
        row[uh.index('base_class_id')].value = 'cls_vitez'
        break
wb.save('canon.xlsx')
