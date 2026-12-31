"""Minix, the city between the weighbridge and the grain road. 2026-12-31, Nick (story ledger, Q481 to Q483). Re-runnable; run after
grain_merchant.py (npc_nisu).
- settlements gets set_minix. DRAFTED: where exactly it stands, and that it is the Diadem's.
- scenes gets sc_d03_minix, before sc_d03_pre. The spoken lines are Nick's (Q487 to Q491); the meeting before them is TK.
Reverse: delete the two rows and game/dialogue/sc_d03_minix.txt."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def put(tab, beside, below, vals):
    ws = wb[tab]
    h = [c.value for c in ws[1]]
    at = {ws.cell(r, 1).value: r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value}
    r = at.get(vals[h[0]])
    if r is None:
        r = at[beside] + (1 if below else 0)
        ws.insert_rows(r)
        for c in range(1, len(h) + 1):
            ws.cell(r, c)._style = ws.cell(r - 1 if below else r + 1, c)._style
    for k, v in vals.items():
        ws.cell(r, h.index(k) + 1).value = v


put('settlements', 'set_buko', True, {
    'settlement_id': 'set_minix', 'name': 'Minix', 'polity_id': 'pol_diadem', 'status': 'living', 'region_id': 'rgn_center',
    'notes': 'NICK (story ledger): "A new city" (Q483), "the next city" the company reaches after the weighbridge (Q481), where Nisu hands them the '
             'job of guarding the wagons (Q482). DRAFTED: its exact position, halfway along the road from the weighbridge to the grain road (about '
             "585, 328 on the game's map, where it isn't drawn), and that it belongs to the Diadem."})
put('scenes', 'sc_d03_pre', False, {
    'scene_id': 'sc_d03_minix', 'chapter_id': 'ch_d03', 'type': 'pre-battle', 'speaker_ids': 'u_avatar|npc_nisu',
    'summary': 'In Minix, Nisu has the job of guarding three wagons of grain. The Avatar tells him about the thieves and the poison, he gets '
               'scared, and he hands the job to the company.',
    'status': 'drafted', 'word_count': 164})
wb.save('canon.xlsx')
