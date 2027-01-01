"""The bandits' boss answers the Avatar on the grain road. 2027-01-01, Nick (story ledger, Q496). Re-runnable; run after grain_road_bites.py.
- sc_d03_pre: the boss and then Jost (Q498) speak in it.
- npcs gets npc_ford_captain, so he can speak in sc_d03_pre. "Ford captain" is the battle's DRAFTED label for him; he has no name yet (Q497).
Reverse: delete the row and take him out of the scene's speaker_ids."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def put(tab, vals):
    ws = wb[tab]
    h = [c.value for c in ws[1]]
    r = next((r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == vals[h[0]]), None)
    if r is None:
        r = max(r for r in range(1, ws.max_row + 1) if ws.cell(r, 1).value) + 1
        for c in range(1, len(h) + 1):
            ws.cell(r, c)._style = ws.cell(r - 1, c)._style
    for k, v in vals.items():
        ws.cell(r, h.index(k) + 1).value = v


put('npcs', {
    'npc_id': 'npc_ford_captain', 'name': 'Ford captain', 'role': "boss of Jost's gang, on the grain road",
    'notes': 'The same man as enemy ea_ford_captain. Shot the stray arrow (NICK, ledger Q494); "does try to escape" (NICK, Q373); "a coward" (NICK, '
             'Q372, Jost). DRAFTED: the label "Ford captain". TK: his name.'})
put('scenes', {
    'scene_id': 'sc_d03_pre', 'speaker_ids': 'u_avatar|u_tancred|u_sigrun|u_ricberta|npc_ford_captain|u_jost', 'word_count': 175,
    'summary': 'Three wagons of grain, "duly paid for by a powerful merchant who frequently lends money to the crown" (NICK, ledger Q468), and one '
               'bridge a wagon can cross. A stray arrow misses the company; Ricberta sees it and calls them to arms, the Avatar puts everyone by the '
               "wagons, the bandits' boss orders the attack, and Jost wonders why anyone obeys him (NICK, ledger Q493 to Q498). The talk before the arrow is DRAFTED and out of date: see "
               'the script.'})
wb.save('canon.xlsx')
