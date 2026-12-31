"""Pay Kest or don't. 2026-12-31, Nick (story ledger, Q471 to Q476; he approved the choice as an exception to the systems freeze,
for this one scene). Re-runnable. The choice itself is Scenes.CHOICES in game/scripts/scenes.gd.
- canon_flags gets flag_kest_terms (paid | refused).
- scenes gets sc_d02_camp, which plays only if the Avatar refused. Both spoken lines are Nick's (Q474, Q476).
Reverse: delete the two rows, both game/dialogue/sc_d02_camp*.txt files and the CHOICES entry."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def put(tab, after, vals):
    ws = wb[tab]
    h = [c.value for c in ws[1]]
    at = {ws.cell(r, 1).value: r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value}
    r = at.get(vals[h[0]])
    if r is None:
        r = at[after] + 1
        ws.insert_rows(r)
        for c in range(1, len(h) + 1):
            ws.cell(r, c)._style = ws.cell(r - 1, c)._style
    for k, v in vals.items():
        ws.cell(r, h.index(k) + 1).value = v


put('canon_flags', 'flag_d03_boss', {
    'flag_id': 'flag_kest_terms',
    'question': "In the abandoned house after the weighbridge, did the Avatar pay Kest's 200 gold?",
    'allowed_values': 'paid | refused',
    'affects': 'refused: Kest is caught trying to rob the camp and fights as penance (ledger Q472, sc_d02_camp). Kest joins either way.',
    'severity': 'info'})
put('scenes', 'sc_d02_post', {
    'scene_id': 'sc_d02_camp', 'chapter_id': 'ch_d02', 'type': 'post-battle', 'speaker_ids': 'u_hedron|u_kest',
    'depends_on_flags': 'flag_kest_terms=refused',
    'summary': "Only if the Avatar wouldn't pay: Hedron catches Kest trying to rob the company's camp, and Kest has to fight as penance.",
    'status': 'drafted', 'word_count': 52})
wb.save('canon.xlsx')
