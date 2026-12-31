"""Ozun, the late recruit: Kizen's grandson. 2026-12-31 (story ledger Q452 to Q462).

Nick's: his name, that he is he, who raised him, why he joins, his line, that he goes home, and "On horseback, primarily with an axe" (Q462).
DRAFTED: chapter 20, his numbers (the order baseline every certified unit starts from, and the cavalry growths), his birthday, no second weapon.
- units, unit_base_stats: an Axe knight. No faith: he was raised by people who want the end of religion.
- defections: he leaves for good when chapter 31 is won. That map is only on the Enlightened One's road, so he stays on the Hierophant's.
- maps.deploy_slots: one more on the nine maps he is fielded on (the scenes' own lists are edited by hand).
- No supports rows on purpose: his support talks are TK, and without a row nothing can be earned or shown.
Safe to run twice. Reverse: restore canon.xlsx from git."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
D = 'DRAFTED 2026-12-31'


def cols(ws):
    return {c.value: c.column for c in ws[1] if c.value}


def rows(tab, prefix):
    ws = wb[tab]
    return {ws.cell(r, 1).value: r for r in range(2, ws.max_row + 1) if str(ws.cell(r, 1).value or '').startswith(prefix)}


def upsert(tab, prefix, key, vals):
    ws = wb[tab]
    ids = rows(tab, prefix)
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


upsert('units', 'u_', 'u_ozun', {
    'name': 'Ozun', 'status': 'recruitable', 'route': 'both', 'join_chapter_id': 'ch_rf20', 'join_condition': f'start ({D})', 'base_class_id': 'cls_axe_knight',
    'growth_profile_id': 'gp_cavalry', 'venerated_candidate': 'no', 'deputy_candidate': 'no', 'birth_sign': 'sgn_bull', 'birth_day': 22,
    'notes': f"Rides, and fights \"primarily with an axe\" (ledger Q462). {D}: the chapter he joins, his numbers, his birthday. TK: what does he say when he joins? "
             'TK: his support talks.',
    'history': 'NICK (story ledger): "They are the grandson of Kizen" (Q453) "The Nullidei raised him" (Q454) "The end of religion" is what they want (Q457) '
               '"He believes the avatar is powerful and hopes to convince him to join his cause" (Q458) "I have failed, I must go." (Q459) '
               '"He returns to his homeland" (Q460)'})
ws = wb['unit_base_stats']
c = cols(ws)
r = rows('unit_base_stats', 'u_')['u_torvald']            # the order baseline
upsert('unit_base_stats', 'u_', 'u_ozun', {k: ws.cell(r, n).value for k, n in c.items() if k != 'unit_id'})
upsert('defections', 'def_', 'def_ozun', {
    'unit_id': 'u_ozun', 'route': 'both', 'kind': 'scripted', 'act': 'act 3', 'trigger': '"I have failed, I must go."', 'recruitable_back': 'no',
    'why_they_were_contingent': 'joined to win the Avatar to the end of religion, and the Avatar kneels to a god (ledger Q457 to Q459)',
    'signposting': 'TK: what shows his doubts before he goes?', 'trigger_map_id': 'map_e31', 'trigger_unless_map_id': None, 'return_map_id': None, 'appears_map_id': None})
SLOTS = {'rf20': 9, 'k21': 10, 'k22': 10, 'e31': 10, 'h31': 10, 'h33_mercy': 9, 'h34_war1': 9, 'h34_war2': 9, 'h34_war3': 10}
for short, n in SLOTS.items():
    upsert('maps', 'map_', f'map_{short}', {'deploy_slots': n})

# ------------------------------------------------------------------ the vow (ledger Q448 to Q451) and his leaving (Q459, Q460), after chapter 31
upsert('npcs', 'npc_', 'npc_enlightened', {
    'name': 'The Enlightened One', 'role': 'comes out of the Company of the Road', 'act1': 'no', 'act2': 'no', 'act3': 'yes', 'canon_dependent': 'no',
    'notes': 'speaks in sc_e31_vow (words TK)'})
upsert('scenes', 'sc_', 'sc_e31_vow', {
    'chapter_id': 'ch_e31', 'type': 'post-battle', 'speaker_ids': 'u_avatar|npc_enlightened', 'status': 'drafted', 'word_count': '0',
    'depends_on_units': None, 'depends_on_flags': None, 'depends_on_named': None,
    'summary': 'The Avatar is "Kneeling and offering service to the Enlightened One" when Haagenti\'s amulet shatters, and is given a circlet (ledger Q448 to Q451). TK: what they say.'})
upsert('scenes', 'sc_', 'sc_e31_ozun', {
    'chapter_id': 'ch_e31', 'type': 'post-battle', 'speaker_ids': 'u_ozun', 'status': 'drafted', 'word_count': '6',
    'depends_on_units': 'u_ozun', 'depends_on_flags': None, 'depends_on_named': None,
    'summary': 'Ozun sees the circlet: "I have failed, I must go." (ledger Q459) He goes home (Q460).'})
wb.save('canon.xlsx')
