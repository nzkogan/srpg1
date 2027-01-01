"""His Lake rebuilt as Pintra's soul trial. 2027-01-01, Nick: "Yes build all of it", the one new rule included (story ledger Q557 to Q571).
- maps gets heads, head_charges, door_tiles and captive: giant heads that each speak once, and a door that opens after the last
  (docs/design/HEADS_AND_DOOR_DESIGN.md). Only map_p_pambo uses them.
- maps gets falls_final: "no" means whoever falls is back after the battle. Nick, 2027-01-01, picked "They wake up on the island" (Q567).
- scenes gets depends_on_won ("map_id" or "map_id=no"), so a scene can tell which road the company took.
- The raid on the ford goes; eight ghost soldiers take its place, all enemies the game already had.
- Seven scenes, with NICK's lines in game/dialogue; Pintra and the two villagers join the npcs.
NICK: the heads, the door, the saint, the first three charges. Approved by him: the other four. DRAFTED: the tiles, seven heads with a charge
each, guards on three of them, the mix of ghosts, and that the old weapon drops stay, now on the guard nearest the door.
Run after level_curve.py. Safe to run twice. Reverse: restore canon.xlsx, game/scenes/map_p_pambo.tscn and the map's text file from git."""
import re

import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def cols(ws):
    return {c.value: c.column for c in ws[1] if c.value}


def upsert(tab, prefix, key, vals):
    ws = wb[tab]
    ids = {ws.cell(r, 1).value: r for r in range(2, ws.max_row + 1) if str(ws.cell(r, 1).value or '').startswith(prefix)}
    r = ids.get(key)
    if r is None:
        last = max(ids.values())
        r = last + 1
        ws.insert_rows(r)
        for k in range(1, ws.max_column + 1):
            ws.cell(r, k)._style = ws.cell(last, k)._style
        ws.cell(r, 1).value = key
    c = cols(ws)
    for k, v in vals.items():
        ws.cell(r, c[k]).value = v
    return r


def add(tab, r, col, text):
    cell = wb[tab].cell(r, cols(wb[tab])[col])
    if text not in str(cell.value or ''):
        cell.value = f"{cell.value or ''} {text}".strip()


for tab, names in {'maps': ('heads', 'head_charges', 'door_tiles', 'captive', 'falls_final'), 'scenes': ('depends_on_won',)}.items():
    ws = wb[tab]
    for name in names:
        if name not in cols(ws):
            n = max(cols(ws).values()) + 1
            ws.cell(1, n).value = name
            ws.cell(1, n)._style = ws.cell(1, 1)._style

# ------------------------------------------------------------------ the map
CHARGES = ['Conspiracy against the church', 'Idolatry', 'Unlawful use of state property', 'Feeding the condemned',
           'Refusing to name an accomplice', 'Showing no fear before the court', 'Evading a lawful death']
TK = "[TK: how does the head put this charge?]"
upsert('maps', 'map_', 'map_p_pambo', {
    'objective_verb': 'seize', 'turn_limit': 0, 'min_solution_units': 2,
    'terrain': "Pintra's soul trial: a pale old shrine open to the sky, clear water across the middle and trees growing through it, giant stone heads, "
               "and the saint behind a door at the back",
    'approaches': 'the bridge (foot, riding)|the west side, past a head|the east side, past a head|over the water (flying)',
    'heads': '3,5|3,12|4,15|6,2|8,11|10,4|10,16', 'head_charges': '|'.join(f'{c}. {TK}' for c in CHARGES),
    'door_tiles': '2,8|2,9', 'captive': 'Pintra', 'falls_final': 'no',
    'design_note': "NICK (ledger Q557, Q558): a soul trial, \"something like a flashback to the time of the venerated\", with \"the vibe of Shirley's Shrine in Legend of "
                   "Dragoon\". \"fighting in the foreground, trying to reach the condemned saint who is locked behind a door of some sort towards the back of the level. "
                   "Clearing enemies lets the character interact with a giant head that recites charges towards the saint in different corners of the map. Completing "
                   "all opens the door, and then you see the saint martyred anyway.\" The heads \"can generally distribute around the map\". The charges: three are NICK's, "
                   "four Claude's, approved (Q559). DRAFTED: every tile, seven heads, three of them guarded. The raid on the ford is gone. Rules: "
                   "docs/design/HEADS_AND_DOOR_DESIGN.md."})

# ------------------------------------------------------------------ the ghost soldiers (NICK, Q568: "Ghost soldiers of varying classes"; the mix is DRAFTED)
GHOSTS = {   # spawn: enemy, kind, row, col, level, weapon, what drops, where
    'spn_ppambo_boss': ('sentinel', 'boss', 3, 5, 13, 'wpn_sword_basic', 'wpn_axe_high|wpn_svyatogor_grip', 'stands before the head nearest the door. It carries the two '
                        'weapons the old battle dropped.'),
    'spn_ppambo_boss2': ('sniper', 'boss', 4, 15, 13, 'wpn_bow_basic', None, 'stands before a head.'),
    'spn_ppambo_boss3': ('warlock', 'boss', 6, 2, 13, 'wpn_reason_basic', None, 'stands before a head.'),
    'spn_p_pambo_lv1': ('swordmaster', 'mook', 7, 6, 11, 'wpn_sword_basic', None, 'roams.'),
    'spn_p_pambo_lv2': ('falcon_knight', 'mook', 4, 11, 11, 'wpn_lance_basic', None, 'roams.'),
    'spn_p_pambo_lv3': ('billman', 'mook', 6, 9, 11, None, None, 'roams; starts on the bridge.'),
    'spn_p_pambo_lv4': ('troop_soldier', 'mook', 8, 8, 11, None, None, 'roams.'),
    'spn_p_pambo_lv5': ('bishop', 'mook', 3, 8, 11, 'wpn_faith_basic', None, 'roams, near the others.'),
}
for sid, (e, kind, row, col, lv, wpn, drop, where) in GHOSTS.items():
    upsert('encounter_spawns', 'spn_', sid, {'map_id': 'map_p_pambo', 'kind': kind, 'enemy_id': f'ea_{e}', 'row': row, 'col': col, 'wave_size': 1, 'level': lv,
           'weapon_id': wpn, 'drop_weapon_id': drop, 'notes': f'NICK (ledger Q568): "Ghost soldiers of varying classes". DRAFTED: this one {where}'})

# ------------------------------------------------------------------ people
upsert('npcs', 'npc_', 'npc_pintra', {'name': 'Pintra', 'role': 'a saint, a disciple of the Venerated', 'act1': 'no', 'act2': 'no', 'act3': 'no', 'canon_dependent': 'no',
       'notes': 'Pintra of the Continuing Word (NICK, ledger Q388), the condemned saint of the soul trial at His Lake (Q559). He (Q561). TK: who condemned him?'})
for key, name, q in (('npc_pelagos_villager', 'Villager', 'Q565'), ('npc_pelagos_villager_2', 'Second villager', 'Q566')):
    upsert('npcs', 'npc_', key, {'name': name, 'role': 'a villager of Pelagos', 'act1': 'yes', 'act2': 'no', 'act3': 'no', 'canon_dependent': 'no',
           'notes': f'talks about Pambo on the last evening of His Lake (NICK, ledger {q}). No name.'})

# ------------------------------------------------------------------ scenes
DIADEM, ASSEMBLY = 'map_d07', 'map_d07=no'      # the lake opens after chapter 7 on either road; only the Diadem's plays map_d07
SCENES = {
    'sc_p_pambo': ('pre-battle', 'u_avatar|npc_pambo|u_hedron|u_jost|u_ricberta', DIADEM,
                   "The company asks Pambo about the hermits who stayed calm. He can only assume. Then all of them pass out, and wake in a soul trial."),
    'sc_p_pambo_assembly': ('pre-battle', 'u_avatar|npc_pambo', ASSEMBLY, "The Assembly road's talk with Pambo, before the company passes out. Half of it is TK."),
    'sc_p_pambo_pintra': ('post-battle', 'npc_pintra|u_avatar', None, "The door is open, and Pintra is martyred anyway: a pillar rises, he falls from it, and it crumbles and buries him."),
    'sc_p_pambo_after': ('post-battle', 'npc_pambo|u_avatar', None, "Back on the island, Pambo sends the company on its way. The Avatar says they sail tomorrow."),
    'sc_p_pambo_evening': ('post-battle', 'u_jost|u_avatar|u_hedron', DIADEM, "The last evening. Jost says out loud that this isn't just about grain, and Hedron keeps his promise."),
    'sc_p_pambo_evening_assembly': ('post-battle', 'u_avatar', ASSEMBLY, "The last evening on the Assembly's road. TK."),
    'sc_p_pambo_villagers': ('post-battle', 'npc_pelagos_villager|npc_pelagos_villager_2', None, "Two villagers of Pelagos on Pambo, and where the cats went."),
}
for sid, (kind, who, won, summary) in SCENES.items():
    with open(f'game/dialogue/{sid}.txt') as f:
        said = [l for l in f.read().split('\n') if l.strip() and l[0] not in '#@']
    words = sum(len(re.sub(r'\[TK[^\]]*\]|^[^:>]*:\s*|^>\s*', '', l).split()) for l in said)
    upsert('scenes', 'sc_', sid, {'chapter_id': 'ch_p_pambo', 'type': kind, 'speaker_ids': who, 'depends_on_flags': None, 'depends_on_won': won, 'summary': summary,
           'status': 'drafted', 'word_count': str(words)})

# ------------------------------------------------------------------ the chapter
r = upsert('chapters', 'ch_', 'ch_p_pambo', {
    'story_job': "NICK (ledger Q555 to Q571): the company wants to know why some hermits stayed calm, and asks Pambo. They all pass out and fight through the soul trial of "
                 "Pintra, who is martyred anyway. \"The company now believes they are living in a world with supernatural stakes, and they may be some of the few equipped to "
                 "handle it\" (Q569). No scene may let the company guess that Pambo is the Venerated (Q438, Q439). Plan: docs/design/HIS_LAKE_PLAN.md."})
add('chapters', r, 'notes', "ADDENDUM (2027-01-01): the battle is Pintra's soul trial now (NICK, ledger Q557 to Q571), not a raid on the ford.")
wb.save('canon.xlsx')
