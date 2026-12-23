"""Brandt, Tyra and Orion: the line before The Drowned March and the reunion and goodbye after it. 2026-12-22, Nick's words.

Story ledger Q300, Q303 and Q304. The scripts are game/dialogue/sc_m21_pre, sc_m21_reunion and sc_m21_goodbye; word_count is filled
from them. Tyra and Orion become npcs so they can speak. All three need Brandt to have joined and be alive.
Reverse: delete the two npcs rows and the three scenes rows."""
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


ws = wb['npcs']
for nid, name, after, note in (
        ('npc_tyra', 'Tyra', 'npc_methodios', "a barmaid, Orion's mother (NICK, ledger Q263, Q264)"),
        ('npc_orion', 'Orion', 'npc_tyra', "Brandt's son, ten (NICK, ledger Q262, Q266)")):
    put(ws, nid, after, {'npc_id': nid, 'name': name, 'role': "Brandt's family", 'act1': 'no', 'act2': 'yes',
                         'act3': 'no', 'canon_dependent': 'no', 'notes': note})
ws = wb['scenes']
last = [ws.cell(r, 1).value for r in range(2, ws.max_row + 1) if str(ws.cell(r, 1).value).startswith('sc_')
        and not str(ws.cell(r, 1).value).startswith('sc_m21')][-1]
for sid, kind, speakers, after, summary in (
        ('sc_m21_pre', 'pre-battle', 'u_brandt|npc_tyra', last, 'Brandt reaches Tyra and Orion before the company can.'),
        ('sc_m21_reunion', 'post-battle', 'u_avatar|u_brandt|npc_tyra|npc_orion', 'sc_m21_pre',
         'At the refugee camp, Orion learns that the man who saved him is his father.'),
        ('sc_m21_goodbye', 'post-battle', 'u_brandt|npc_tyra|npc_orion', 'sc_m21_reunion',
         'The next morning, before the company rides. Tyra gives Brandt the amulet.')):
    lines = [l for l in open(f'game/dialogue/{sid}.txt').read().split('\n') if l.strip() and not l.startswith('#')]
    put(ws, sid, after, {
        'scene_id': sid, 'chapter_id': 'ch_m21', 'type': kind, 'speaker_ids': speakers, 'depends_on_flags': None,
        'depends_on_units': 'u_brandt', 'summary': summary, 'status': 'drafted',
        'word_count': sum(len(re.sub(r'^[^:>]*:\s*|^>\s*', '', l).split()) for l in lines)})
wb.save('canon.xlsx')
