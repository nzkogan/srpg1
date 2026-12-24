"""Why Jost joins on the grain road. 2026-12-24, Nick (story ledger, Q367): "Jost, the Tigers hired his gang and stiffed them".
Updates the sc_d03_post row to match its script. Reverse: restore the row and the script from git."""
import re
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def put(tab, key, vals):
    ws = wb[tab]
    h = {c.value: c.column for c in ws[1] if c.value}
    r = next(r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == key)
    for k, v in vals.items():
        ws.cell(r, h[k]).value = v


lines = [l for l in open('game/dialogue/sc_d03_post.txt').read().split('\n') if l.strip() and not l.startswith('#')]
put('scenes', 'sc_d03_post', {'summary': "Jost joins: the Tigers hired Jost's gang and stiffed them.",
    'word_count': sum(len(re.sub(r'^[^:>]*:\s*|^>\s*', '', l).split()) for l in lines)})
put('chapters', 'ch_d03', {'story_job': "NICK (ledger Q366, Q367): bandits hired by the Tigers wait on the road to stop the wagons; Jost joins, because the "
    "Tigers hired Jost's gang and stiffed them. DRAFTED: what feeding the capital costs the villages along the way. Tancred joins; the first escort."})
wb.save('canon.xlsx')
