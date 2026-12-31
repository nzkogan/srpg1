"""Whose grain is in the three wagons. 2026-12-31, Nick (story ledger, Q468, Q477 to Q486). Re-runnable; run after slice_scenes.py.
- sc_d03_pre's summary stops calling it the weighbridge's grain. The drafted lines it contradicts are marked in the script file.
- ch_d03's story_job gets Nick's answer.
- npcs gets npc_filus, the merchant, and npc_nisu, who had the job of guarding the wagons.
Reverse: restore both cells from git and delete the two npc rows."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def cell(tab, key, col):
    ws = wb[tab]
    h = [c.value for c in ws[1]]
    return next(ws.cell(r, h.index(col) + 1) for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == key)


cell('scenes', 'sc_d03_pre', 'summary').value = (
    'Three wagons of grain, "duly paid for by a powerful merchant who frequently lends money to the crown" (NICK, ledger Q468), and one '
    'bridge a wagon can cross. Tancred is here. DRAFTED, and partly out of date: see the script.')
job = cell('chapters', 'ch_d03', 'story_job')
MORE = 'NICK (ledger Q468): the wagons carry "Grain duly paid for by a powerful merchant who frequently lends money to the crown". '
if MORE not in job.value:
    job.value = MORE + job.value
ws = wb['npcs']
h = [c.value for c in ws[1]]
ids = {ws.cell(r, 1).value: r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value}
NICK = [
    {'npc_id': 'npc_filus', 'name': 'Filus', 'role': 'merchant who lends to the crown',
             'notes': 'a powerful merchant who frequently lends money to the crown, and paid for the grain in the chapter 3 wagons (NICK, ledger Q468, Q477). '
                      'He wants "Ongoing favorable treatment in his attempts at trade expansionism, a Dutch East India company style arrangement" (NICK, Q478). He has soldiers of his own (NICK, Q479): "They are on loan securing the southern border" (NICK, Q480). He had silkroot: '
                      '"Extortion from the royal family" (NICK, Q486)'},
    {'npc_id': 'npc_nisu', 'name': 'Nisu', 'role': 'had the job of guarding the chapter 3 wagons',
     'notes': 'hands the job to the company: "The Avatar tells Nisu about the thieves and poison and he gets scared" (NICK, ledger Q482). Talks to outsiders when Minix won\'t: '
              '"Filus gave him silkroot years ago, so he is now immune to the plague" (NICK, Q485)'}]
for row in NICK:
    r = ids.get(row['npc_id'])
    if r is None:
        r = max(ids.values()) + 1
        ids[row['npc_id']] = r
        for c in range(1, len(h) + 1):
            ws.cell(r, c)._style = ws.cell(r - 1, c)._style
    for k, v in row.items():
        ws.cell(r, h.index(k) + 1).value = v
wb.save('canon.xlsx')
