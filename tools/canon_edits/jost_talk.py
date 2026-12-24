"""Jost can be talked round on the grain road (map_d03). 2026-12-24, Nick (story ledger, Q368): "Avatar talks to him
mid-battle, Fire Emblem style". Re-runnable.
- encounter_spawns gains recruit_unit_id (who joins), recruit_by_id (who can talk them round) and recruit_reply (what they
  answer).
- Jost takes the place of the bandit by the west road (spn_d03_ambush1), with Jost's own stats from unit_base_stats.
- The talk line is what the Avatar says, in Nick's words (Q369). So is what Jost answers (Q372).
Reverse: ambush1 back to ea_ford_bandit, delete ea_jost, clear the three new columns."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def head(ws):
    return {c.value: c.column for c in ws[1] if c.value}


def put(tab, key, vals):
    ws = wb[tab]
    h = head(ws)
    r = next((r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == key), None)
    if r is None:
        r = ws.max_row + 1
        ws.cell(r, 1).value = key
    for k, v in vals.items():
        ws.cell(r, h[k]).value = v


ws = wb['encounter_spawns']
for name in ('recruit_unit_id', 'recruit_by_id', 'recruit_reply'):
    if name not in head(ws):
        ws.cell(1, ws.max_column + 1).value = name

ub = wb['unit_base_stats']
h = head(ub)
row = next(r for r in range(2, ub.max_row + 1) if ub.cell(r, h['unit_id']).value == 'u_jost')
stats = {k: ub.cell(row, h[k]).value for k in ('tier', 'level', 'hp', 'str', 'mag', 'dex', 'spd', 'lck', 'def', 'res')}
put('enemy_archetypes', 'ea_jost', {
    **stats, 'name': 'Jost', 'weapon_art': 'axe', 'weapon_tier': 'basic', 'movement_type': 'infantry',
    'behavior': 'NICK (ledger Q367, Q368): one of the gang the Tigers hired and stiffed. The Avatar can talk to Jost mid-battle.',
    'first_seen_map_id': 'map_d03', 'talk_line': 'You there, you hesitate; you know this is wrong, we can protect you if you join us.',
    'affiliation': 'band', 'death_noun': 'axe'})
put('encounter_spawns', 'spn_d03_ambush1', {
    'enemy_id': 'ea_jost', 'recruit_unit_id': 'u_jost', 'recruit_by_id': 'u_avatar',
    'recruit_reply': "The boss is a coward, flank him or he'll get away.",
    'notes': 'Jost, by the west road. Joins if the Avatar talks to Jost (ledger Q368). Jost hesitates and starts no fight (Q369). Where Jost stands is DRAFTED.'})
put('units', 'u_jost', {'join_condition': 'the Avatar talks to Jost mid-battle on map_d03 (ledger Q368)'})
put('scenes', 'sc_d03_post', {'summary': "Jost is with the company: the Tigers hired Jost's gang and stiffed them, and the Avatar talked to Jost mid-battle."})
wb.save('canon.xlsx')
