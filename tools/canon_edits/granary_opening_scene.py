"""Chapter 1's opening: the granary scenes in Nick's words, replacing the 2026-11-18 placeholders. 2026-12-23.

Story ledger Q249, Q328 to Q344. The scripts are game/dialogue/sc_d01_pre and sc_d01_post; word_count is filled from them.
The unnamed thief becomes an npc so he can speak. The second scene needs Dietmar alive.
Reverse: delete the npc_granary_thief row and restore the two scenes rows and scripts from git."""
import re
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def put(ws, key, after, vals):
    h = {c.value: c.column for c in ws[1] if c.value}
    ids = [ws.cell(r, 1).value for r in range(1, ws.max_row + 1)]
    r = ids.index(key) + 1 if key in ids else ids.index(after) + 2
    if key not in ids:
        ws.insert_rows(r)
        for c in range(1, ws.max_column + 1):
            ws.cell(r, c)._style = ws.cell(r - 1, c)._style
    for k, v in vals.items():
        ws.cell(r, h[k]).value = v


put(wb['npcs'], 'npc_granary_thief', 'npc_orion', {
    'npc_id': 'npc_granary_thief', 'name': 'Thief', 'role': 'granary thief', 'act1': 'yes', 'act2': 'no', 'act3': 'no',
    'canon_dependent': 'no', 'notes': 'one of the men loading the cart in chapter 1 (NICK, ledger Q329, Q331)'})
for sid, speakers, needs, summary in (
        ('sc_d01_pre', 'u_avatar|npc_granary_thief|u_sigrun', None,
         'The Avatar, about to clock out, finds several men loading grain sacks onto a cart and asks who signed off on this.'),
        ('sc_d01_post', 'u_dietmar|u_hedron|u_avatar', 'u_dietmar',
         'Dietmar is grazed by poison from the other side of the continent. Hedron has the antidote and offers it freely.')):
    lines = [l for l in open(f'game/dialogue/{sid}.txt').read().split('\n') if l.strip() and not l.startswith('#')]
    put(wb['scenes'], sid, None, {
        'speaker_ids': speakers, 'depends_on_units': needs, 'summary': summary,
        'word_count': str(sum(len(re.sub(r'^[^:>]*:\s*|^>\s*', '', l).split()) for l in lines))})
wb.save('canon.xlsx')
