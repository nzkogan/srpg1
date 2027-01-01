"""The bandits' boss is called Rinko. 2027-01-01, Nick (story ledger, Q497). Re-runnable; run after boss_speaks.py and d07_boss_returns.py.
- enemy_archetypes gains proper_name ('yes': the battle says "Rinko", not "the Rinko") and ea_rinko, a copy of ea_ford_captain.
- map_d03's boss and the boss who returns on map_d07 are ea_rinko. ea_ford_captain stays as a nameless starter enemy on the forest template map.
- npc_ford_captain becomes npc_rinko, in npcs and in sc_d03_pre.
Reverse: point the two spawns back at ea_ford_captain and delete ea_rinko."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def sheet(tab):
    ws = wb[tab]
    return ws, [c.value for c in ws[1]]


def find(ws, key):
    return next((r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == key), None)


ws, h = sheet('enemy_archetypes')
if 'proper_name' not in h:
    ws.cell(1, len(h) + 1).value = 'proper_name'
    ws.cell(1, len(h) + 1)._style = ws.cell(1, len(h))._style
    h.append('proper_name')
if find(ws, 'ea_rinko') is None:
    src = find(ws, 'ea_ford_captain')
    ws.insert_rows(src + 1)
    for c in range(1, len(h) + 1):
        ws.cell(src + 1, c).value = ws.cell(src, c).value
        ws.cell(src + 1, c)._style = ws.cell(src, c)._style
    ws.cell(src + 1, 1).value = 'ea_rinko'
r = find(ws, 'ea_rinko')
for k, v in {'name': 'Rinko', 'proper_name': 'yes',
             'behavior': "NICK (ledger Q497): Rinko, the boss of Jost's gang. Tries to escape (Q373); \"a coward\" (Q372). DRAFTED: his stats."}.items():
    ws.cell(r, h.index(k) + 1).value = v
r = find(ws, 'ea_ford_captain')
ws.cell(r, h.index('behavior') + 1).value = 'DRAFTED: a nameless bandit boss, a starter enemy for template maps. The grain road\'s boss is ea_rinko.'
ws.cell(r, h.index('first_seen_map_id') + 1).value = 'map_t_forest'

ws, h = sheet('encounter_spawns')
for sid in ('spn_d03_boss', 'spn_d07_captain'):
    ws.cell(find(ws, sid), h.index('enemy_id') + 1).value = 'ea_rinko'
ws.cell(find(ws, 'spn_d07_captain'), h.index('arrival_line') + 1).value = 'Rinko, who got away on the grain road, is here. He works for the Tigers now.'
for r in range(2, ws.max_row + 1):
    if ws.cell(r, h.index('notes') + 1).value == 'DRAFTED: with the Ford captain.':
        ws.cell(r, h.index('notes') + 1).value = 'DRAFTED: with Rinko.'

ws, h = sheet('npcs')
r = find(ws, 'npc_ford_captain') or find(ws, 'npc_rinko')
for k, v in {'npc_id': 'npc_rinko', 'name': 'Rinko',
             'notes': 'NICK named him (ledger Q497). The same man as enemy ea_rinko. Shot the stray arrow (NICK, Q494); "does try to escape" (NICK, Q373); '
                      '"a coward" (NICK, Q372, Jost).'}.items():
    ws.cell(r, h.index(k) + 1).value = v
ws, h = sheet('scenes')
c = ws.cell(find(ws, 'sc_d03_pre'), h.index('speaker_ids') + 1)
c.value = c.value.replace('npc_ford_captain', 'npc_rinko')
c = ws.cell(find(ws, 'sc_d03_pre'), h.index('word_count') + 1)
c.value = 175
wb.save('canon.xlsx')
