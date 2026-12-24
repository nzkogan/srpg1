"""Al-San, who runs the secret shop. 2026-12-24, Nick (story ledger, Q375): "the secret shop holds unique weapons, tomes, and
items, and is run by a Sarnian named Al-San". Re-runnable. Which acts Al-San appears in waits on where the shop is (Q376).
Reverse: delete npc_al_san; put the old wording back in canon_flags.flag_d03_boss.affects."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def row_of(ws, key):
    return next((r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == key), None)


ws = wb['npcs']
h = {c.value: c.column for c in ws[1] if c.value}
r = row_of(ws, 'npc_al_san')
if r is None:
    r = row_of(ws, 'npc_weighbridge_steward') + 1
    ws.insert_rows(r)
for k, v in {'npc_id': 'npc_al_san', 'name': 'Al-San', 'role': 'secret shopkeeper', 'act1': 'no', 'act2': 'no', 'act3': 'no',
             'canon_dependent': 'no',
             'notes': 'a Sarnian who runs the secret shop: unique weapons, tomes and items, for whoever holds the member card '
                      '(NICK, ledger Q373, Q375). TK: where is the shop?'}.items():
    ws.cell(r, h[k]).value = v

ws = wb['canon_flags']
h = {c.value: c.column for c in ws[1] if c.value}
ws.cell(row_of(ws, 'flag_d03_boss'), h['affects']).value = (
    "caught: the company holds the member card to Al-San's secret shop, later in the game (ledger Q373, Q375; TK: where is it?). "
    'escaped: he and two men are at the Stranded Harbour, working for the Tigers (ledger Q373, Q374).')
wb.save('canon.xlsx')
