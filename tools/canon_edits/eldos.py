"""Eldos, a Tiger and a known double agent. 2027-01-01, Nick (story ledger, Q512). Re-runnable. He (Q513).
Reverse: delete the npcs row."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['npcs']
h = [c.value for c in ws[1]]
r = next((r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == 'npc_eldos'), None)
if r is None:
    r = max(r for r in range(1, ws.max_row + 1) if ws.cell(r, 1).value) + 1
    for c in range(1, len(h) + 1):
        ws.cell(r, c)._style = ws.cell(r - 1, c)._style
for k, v in {
        'npc_id': 'npc_eldos', 'name': 'Eldos', 'role': 'a Tiger, and a known double agent',
        'notes': '"A Tiger named Eldos" (NICK, ledger Q512). "informing the known double agent will lead to an ambush" (NICK, Q511). The company doesn\'t '
                 'know any of it until he is captured (Q513, a reading). In no scene yet.'}.items():
    ws.cell(r, h.index(k) + 1).value = v
wb.save('canon.xlsx')
