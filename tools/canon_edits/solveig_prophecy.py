"""Solveig's prophecy, and her and Gunnar's ages. 2026-12-22, Nick's words (story ledger, Q272), into units.history.

Gunnar's note loses the word "old" (it said "old huntsman"): he is 45.
The paralogue where the sunstone can be destroyed is not built: no chapter or map row yet.
Run after avatar_history.py, which adds the column. Reverse: clear the two history cells, put "old " back."""
import openpyxl

QUOTE = ('NICK (story ledger): "Gunnar is 45 Solveig is 36; Solveig\'s prophecy is that she will haunt whoever she falls '
         'in love with provided the \'sun still shines\'; she thinks it\'s inevitable, but the sun in question is a '
         'sunstone that can be destroyed in a paralogue" (Q272)')
wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['units']
col = {c.value: c.column for c in ws[1] if c.value}
rows = {ws.cell(row=r, column=1).value: r for r in range(2, ws.max_row + 1)}
for uid in ('u_solveig', 'u_gunnar'):
    ws.cell(row=rows[uid], column=col['history']).value = QUOTE
ws.cell(row=rows['u_solveig'], column=col['history']).value += ' "the sunstone is protected by a mythical beast" (Q273)'
ws.cell(row=rows['u_solveig'], column=col['history']).value += (
    ' "we\'ll make the sunstone embedded in the chest of the beast. The sunstone extended his life indefinitely, a reward '
    'for a service done 500 years ago, carrying boulders to dam a river that flooded a town." (Q274)')
ws.cell(row=rows['u_solveig'], column=col['history']).value += (
    ' Does the beast still want to live? "No, he\'s tired and ready to die" (Q275)')
ws.cell(row=rows['u_solveig'], column=col['history']).value += (
    ' "The dam still needs him, the town would flood; the beast is a gargoyle" (Q276)')
ws.cell(row=rows['u_solveig'], column=col['history']).value += (
    ' "The party evacuates the town before the dam breaks, the paralogue has logistics about evacuating the town '
    'downstream" (Q277)')
ws.cell(row=rows['u_solveig'], column=col['history']).value += (
    ' Where the town is: "western portion of the high plateau" (Q278)')
ws.cell(row=rows['u_solveig'], column=col['history']).value += (
    ' "it\'s called Nyingma, and the water at high elevation provides the opportunity to grow rare herbs that get people '
    'high" (Q279; the name is dropped: "we can do a new name", Q280)')
note = ws.cell(row=rows['u_gunnar'], column=col['notes'])
note.value = note.value.replace('old huntsman', 'huntsman')
wb.save('canon.xlsx')
