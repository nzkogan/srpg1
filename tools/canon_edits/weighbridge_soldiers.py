"""The weighbridge (map_d02): the company fights the soldiers, not the family. 2026-12-24, Nick's decision.

Story ledger Q350, Q351: "The soldiers, Ricberta switches sides when the steward pleads; you can get a helpful item if you
reach the family in FE GBA style; after the battle Ricberta discloses that the boss of the troop (and level) likely took a
bribe before they reached the area".
- The steward and the house's retainers become the captain and soldiers of the troop, with the same numbers. They can't
  be talked down (the retainers' line was about the steward). The conscript levies stay: they are the army's now.
- The troop is the Diadem's: Ricberta is a Diadem sergeant (Q233, Q235) and it is her captain she turns on.
- maps gets visits: "row,col:weapon_id". Stopping on that tile puts the weapon in the convoy, once a playthrough.
  They give Throwing Knives: "1-2 range throwing knives usable by sword weilders" (2026-12-29, Q354). DRAFTED: the tile, the numbers,
  and that forges don't make them (the new column weapons.not_forged).
- A new scene after the battle, sc_d02_ricberta, before Kest's. The scripts mark what Nick hasn't written with TK.
Reverse: restore the rows from git, and delete the visits and not_forged columns, wpn_throwing_knives, npc_weighbridge_steward and sc_d02_ricberta."""
import re
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def cols(ws):
    return {c.value: c.column for c in ws[1] if c.value}


def row_of(ws, key):
    return next((r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == key), None)


def put(ws, r, vals):
    c = cols(ws)
    for k, v in vals.items():
        ws.cell(r, c[k]).value = v


ws = wb['enemy_archetypes']
for old, new, name, note in (
        ('ea_house_retainer', 'ea_troop_soldier', 'Soldier', "One of the troop taking the family's grain (NICK, ledger Q350, Q351). Numbers DRAFTED."),
        ('ea_house_steward', 'ea_troop_captain', 'Troop captain', "Boss of map_d02: likely took a bribe before the troop reached the area (NICK, ledger Q351). Name and numbers DRAFTED.")):
    r = row_of(ws, old) or row_of(ws, new)
    put(ws, r, {'enemy_id': new, 'name': name, 'behavior': note, 'talk_mod': None, 'talk_line': None, 'affiliation': 'state'})

ws = wb['encounter_spawns']
swap = {'ea_house_retainer': 'ea_troop_soldier', 'ea_house_steward': 'ea_troop_captain'}
c = cols(ws)
for r in range(2, ws.max_row + 1):
    e = ws.cell(r, c['enemy_id'])
    e.value = swap.get(e.value, e.value)
for sid, note in (('spn_d02_boss', 'DRAFTED: the captain, on the weighbridge (the seize tile).'), ('spn_d02_ret1', "DRAFTED: the captain's guard."),
                  ('spn_d02_ret2', "DRAFTED: the captain's guard."), ('spn_d02_ret4', 'DRAFTED: a soldier out in the field with the levies, stiffening them.'),
                  ('spn_d02_den', 'More levies come up the road every 3 turns, 3 times, until it is taken.')):
    put(ws, row_of(ws, sid), {'notes': note})

ws = wb['maps']
if 'visits' not in cols(ws):
    ws.cell(1, max(cols(ws).values()) + 1).value = 'visits'
put(ws, row_of(ws, 'map_d02'), {'visits': '1,14:wpn_throwing_knives', 'enemy_polity_id': 'pol_diadem'})

ws = wb['weapons']
if 'not_forged' not in cols(ws):
    ws.cell(1, max(cols(ws).values()) + 1).value = 'not_forged'
if not row_of(ws, 'wpn_throwing_knives'):
    r = max(r for r in range(2, ws.max_row + 1) if str(ws.cell(r, 1).value or '').startswith('wpn_')) + 1
    ws.insert_rows(r)
    for k in range(1, ws.max_column + 1):
        ws.cell(r, k)._style = ws.cell(r - 1, k)._style
    ws.cell(r, 1).value = 'wpn_throwing_knives'
put(ws, row_of(ws, 'wpn_throwing_knives'), {
    'name': 'Throwing Knives', 'art': 'sword', 'tier': 'basic', 'might': 4, 'hit': 80, 'crit': 5, 'weight': 3, 'uses': 20, 'range_min': 1,
    'range_max': 2, 'convoy_qty': 0, 'not_forged': 'yes',
    'notes': 'What the family at the weighbridge gives (NICK, ledger Q354: "1-2 range throwing knives usable by sword weilders"). Numbers DRAFTED.'})


def words(sid):
    lines = [l for l in open(f'game/dialogue/{sid}.txt').read().split('\n') if l.strip() and not l.startswith('#')]
    return sum(len(re.sub(r'^[^:>]*:\s*|^>\s*', '', l).split()) for l in lines)


ws = wb['npcs']
if not row_of(ws, 'npc_weighbridge_steward'):
    r = row_of(ws, 'npc_granary_thief') + 1
    ws.insert_rows(r)
    for k in range(1, ws.max_column + 1):
        ws.cell(r, k)._style = ws.cell(r - 1, k)._style
    ws.cell(r, 1).value = 'npc_weighbridge_steward'
put(ws, row_of(ws, 'npc_weighbridge_steward'), {'name': 'Steward', 'role': "the family's steward", 'act1': 'yes', 'act2': 'no', 'act3': 'no',
    'canon_dependent': 'no', 'notes': 'pleads with the soldiers taking the grain in chapter 2 (NICK, ledger Q350, Q355)'})
ws = wb['scenes']
put(ws, row_of(ws, 'sc_d02_pre'), {'speaker_ids': 'npc_weighbridge_steward|u_ricberta', 'word_count': words('sc_d02_pre'),
    'summary': "Soldiers load a family's grain while the steward pleads. Ricberta, who came with them, switches sides."})
if not row_of(ws, 'sc_d02_ricberta'):
    r = row_of(ws, 'sc_d02_post')
    ws.insert_rows(r)
    for k in range(1, ws.max_column + 1):
        ws.cell(r, k)._style = ws.cell(r + 1, k)._style
    ws.cell(r, 1).value = 'sc_d02_ricberta'
put(ws, row_of(ws, 'sc_d02_ricberta'), {'chapter_id': 'ch_d02', 'type': 'post-battle', 'speaker_ids': 'u_ricberta', 'depends_on_units': 'u_ricberta',
    'summary': 'Ricberta tells the company that the boss of the troop likely took a bribe before they reached the area.',
    'status': 'drafted', 'word_count': words('sc_d02_ricberta')})
ws = wb['chapters']
put(ws, row_of(ws, 'ch_d02'), {'story_job': "NICK (ledger Q350, Q351): soldiers load a family's grain while the steward pleads; the company fights the soldiers; "
    "Ricberta switches sides, and says afterwards that the boss of the troop likely took a bribe. DRAFTED: Kest pockets her twin's decan token (the Act 3 "
    "evidence); Ricberta's hidden literacy is first visible to an attentive player."})
wb.save('canon.xlsx')
