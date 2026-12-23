"""Solveig can fall for Gunnar or the Avatar as well as Brandt. 2026-12-22, Nick's decision.

Nick (story ledger, Q270-Q271): "Solveig should get secondary romance options"; "Gunnar and the Avatar; preferred
ending with Gunnar, who teaches her that no prophecy should dictate the way life is lived".
- supports: sup_solveig_gunnar and sup_avatar_solveig become romance_eligible with an S rank. The S scenes are Nick's
  to write, so each is a TK placeholder.
- supports gets a new column, preferred: at rank S, this pair wins a tie when a unit has more than one S (see
  Supports.support_status). sup_solveig_gunnar = yes.
Reverse: set romance_eligible back to no, cut the S text, delete the preferred column."""
import openpyxl

S_TEXT = {
    'sup_solveig_gunnar': 'TK: how does Gunnar teach Solveig that no prophecy should dictate the way life is lived?',
    'sup_avatar_solveig': 'TK: what does Solveig choose when she chooses the Avatar?',
}
wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['supports']
if 'preferred' not in [c.value for c in ws[1]]:
    ws.cell(row=1, column=max(c.column for c in ws[1] if c.value) + 1).value = 'preferred'
col = {c.value: c.column for c in ws[1] if c.value}
found = 0
for r in range(2, ws.max_row + 1):
    cid = ws.cell(row=r, column=1).value
    if cid not in S_TEXT:
        continue
    found += 1
    ws.cell(row=r, column=col['romance_eligible']).value = 'yes'
    s = ws.cell(row=r, column=col['summary'])
    if ' S (romance): ' not in s.value:
        s.value += ' S (romance): ' + S_TEXT[cid]
    n = ws.cell(row=r, column=col['notes'])
    n.value = n.value.replace('Platonic chain, capped at A.', 'Romance since 2026-12-22 (Nick, ledger Q271).')
    if cid == 'sup_solveig_gunnar':
        ws.cell(row=r, column=col['preferred']).value = 'yes'
assert found == 2
wb.save('canon.xlsx')
