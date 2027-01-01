"""If nobody talks to Jost in the battle, he volunteers at the company's camp. 2027-01-01, Nick (story ledger, Q499). Re-runnable.
- canon_flags gets flag_d03_jost: talked | volunteers | fell, settled when the grain road is won (encounter_spawns.outcome_flag on his row).
- scenes gets sc_d03_jost, after sc_d03_post, unless he volunteers: the line about the Tigers, which sc_d03_post used to have.
- scenes gets sc_d03_camp, after sc_d03_post, only when he volunteers. What is said is TK.
Reverse: delete both rows, clear the outcome_flag on spn_d03_ambush1, delete game/dialogue/sc_d03_camp.txt."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def put(tab, above, vals):
    ws = wb[tab]
    h = [c.value for c in ws[1]]
    at = {ws.cell(r, 1).value: r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value}
    r = at.get(vals[h[0]])
    if r is None:
        r = at[above] + 1
        ws.insert_rows(r)
        for c in range(1, len(h) + 1):
            ws.cell(r, c)._style = ws.cell(r - 1, c)._style
    for k, v in vals.items():
        ws.cell(r, h.index(k) + 1).value = v


put('encounter_spawns', None, {'spawn_id': 'spn_d03_ambush1', 'outcome_flag': 'flag_d03_jost'})
put('canon_flags', 'flag_d03_boss', {
    'flag_id': 'flag_d03_jost', 'question': 'On the grain road, what became of Jost?', 'allowed_values': 'talked | volunteers | fell',
    'affects': "talked: the Avatar won him over in the battle (ledger Q368). volunteers: nobody talked to him, so he volunteers at the company's camp "
               '(NICK, ledger Q499, sc_d03_camp). fell: the company killed him, and he never joins (DRAFTED).', 'severity': 'info'})
put('scenes', 'sc_d03_post', {
    'scene_id': 'sc_d03_camp', 'chapter_id': 'ch_d03', 'type': 'post-battle', 'speaker_ids': 'u_jost|u_hedron|u_avatar', 'depends_on_flags': 'flag_d03_jost=volunteers',
    'summary': 'Only if nobody talked to Jost in the battle: he comes to the company\'s camp and volunteers, and Hedron answers him (NICK, ledger Q499 to Q508).',
    'status': 'drafted', 'word_count': 206})
put('scenes', 'sc_d03_post', {
    'scene_id': 'sc_d03_jost', 'chapter_id': 'ch_d03', 'type': 'post-battle', 'speaker_ids': 'u_avatar|u_jost', 'depends_on_flags': 'flag_d03_jost=talked,fell',
    'summary': "Unless Jost volunteers at camp, where the company asks him: the Tigers hired Jost's gang and stiffed them (NICK, ledger Q367).",
    'status': 'drafted', 'word_count': 8})
put('scenes', None, {'scene_id': 'sc_d03_post', 'speaker_ids': 'u_avatar', 'summary': 'The wagons that made it across are counted. DRAFTED.', 'word_count': 10})
wb.save('canon.xlsx')
