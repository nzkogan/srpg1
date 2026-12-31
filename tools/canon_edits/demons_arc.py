"""The 72 demons on the Enlightened One's road: sixteen of fire (chapter 32), sixteen of earth (33), sixteen of air (34), fifteen of water (35),
and the nine kings (Sanctification). 2026-12-31.

Nick: "I think that we have to fight through the 72 demons in that arc". And: "Yes add beat every boss for the nine kings".
- enums: a new objective_verb, beat_bosses: the map is won when every boss on it has fallen, yielded or been taken.
- enemy_archetypes.patron_id: this enemy IS that demon, so it fights with that pair's own blessing and curse, and wears its seal.
- Each demon's stats are copied from the enemy class its rank fights as (BODY, KINGS), so there are no new stat blocks to balance.
- map_e32_sanctified: the nine kings replace twelve ordinary soldiers and the drafted "hold until turn 10".
- map_e32 (seize), map_e33 (escape), map_e34 (retrieve), map_e35 (defend, with the Enlightened One on the map: cargo_units and must_live_ids).
Bodies, tiles, levels and ground are all DRAFTED. Terrain is in game/data/maps/*.txt.
Run after level_curve.py. Safe to run twice. Reverse: restore canon.xlsx from git. See docs/design/DEMONS_ARC_DESIGN.md."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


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


def drop_spawns(map_id):
    ws = wb['encounter_spawns']
    c = cols(ws)
    for r in range(ws.max_row, 1, -1):
        if ws.cell(r, c['map_id']).value == map_id:
            ws.delete_rows(r)


D = 'DRAFTED 2026-12-31'

# ------------------------------------------------------------------ the goal, and who an enemy is
ws = wb['enums']
c = cols(ws)
verbs = [ws.cell(r, c['objective_verb']).value for r in range(2, ws.max_row + 1)]
if 'beat_bosses' not in verbs:
    ws.cell(max(i for i, v in enumerate(verbs) if v) + 3, c['objective_verb']).value = 'beat_bosses'
ws = wb['enemy_archetypes']
if 'patron_id' not in cols(ws):
    n = max(cols(ws).values()) + 1
    ws.cell(1, n).value = 'patron_id'
    ws.cell(1, n)._style = ws.cell(1, 1)._style

ws = wb['maps']                              # 'no': bringing down the guardian of a 'retrieve' map doesn't win it (chapter 34)
if 'guardian_wins' not in cols(ws):
    n = max(cols(ws).values()) + 1
    ws.cell(1, n).value = 'guardian_wins'
    ws.cell(1, n)._style = ws.cell(1, 1)._style
ws = wb['cargo_units']                       # someone the map is about can have the speed and luck not to be doubled and critted by everyone
for name in ('spd', 'lck'):
    if name not in cols(ws):
        n = max(cols(ws).values()) + 1
        ws.cell(1, n).value = name
        ws.cell(1, n)._style = ws.cell(1, 1)._style

# ------------------------------------------------------------------ the demons
ws = wb['patrons']
c = cols(ws)
PATRON = {ws.cell(r, c['demon_name']).value: (ws.cell(r, 1).value, ws.cell(r, c['demon_rank']).value)
          for r in range(2, ws.max_row + 1) if str(ws.cell(r, 1).value or '').startswith('pat_')}
ws = wb['enemy_archetypes']
ec = cols(ws)
BASE = {k: {h: ws.cell(r, n).value for h, n in ec.items()} for k, r in rows('enemy_archetypes', 'ea_').items()}


def demon(name, body, **more):
    pid, rank = PATRON[name]
    vals = {k: v for k, v in BASE[f'ea_{body}'].items() if k != 'enemy_id'}
    vals.update(name=name, patron_id=pid, affiliation='individual', behavior=f'{D}: one of the 72, a {rank}. Fights as a {BASE[f"ea_{body}"]["name"]}.')
    vals.update(more)
    key = 'ea_dmn_' + name.lower().replace('-', '_')
    upsert('enemy_archetypes', 'ea_', key, vals)
    return key


def spawns(map_id, short, level, foes):
    drop_spawns(map_id)
    for i, (enemy, kind, row, col, plus) in enumerate(foes):
        tier = BASE_TIER[enemy]
        upsert('encounter_spawns', 'spn_', f'spn_{short}_dmn{i + 1:02d}', {
            'map_id': map_id, 'kind': kind, 'enemy_id': enemy, 'row': row, 'col': col, 'wave_size': 1, 'level': level + plus,
            'weapon_id': None if tier[1] == 'high' else f'wpn_{tier[0]}_high', 'notes': f'{D} (DEMONS_ARC_DESIGN.md).'})


BASE_TIER = {'ea_war_captain': ('lance', 'high')}


def make(name, body, **more):
    key = demon(name, body, **more)
    BASE_TIER[key] = (BASE[f'ea_{body}']['weapon_art'], BASE[f'ea_{body}']['weapon_tier'])
    return key


KING_HP = 40        # a king holds his ground, so he has to be a fight by himself: this much more HP than the class he fights as
KINGS = [           # name, body, row, col. Three courts of three: from most tiles beside one king, another can reach you.
    ('Bael', 'baron', 8, 4), ('Beleth', 'paladin', 9, 3), ('Balam', 'sniper', 7, 3),
    ('Paimon', 'mage_knight', 3, 12), ('Zagan', 'war_monk', 4, 13), ('Vine', 'wyvern_lord', 3, 14),
    ('Purson', 'great_shield', 8, 21), ('Asmoday', 'jaguar_knight', 9, 22), ('Belial', 'swordmaster', 7, 22),
]
FIRE = [            # name, body, kind, row, col, levels above or below the map's
    ('Vassago', 'mage_knight', 'boss', 2, 11, 2),
    ('Furcas', 'immortal', 'mook', 6, 11, 0),
    ('Agares', 'paladin', 'mook', 9, 11, -2), ('Berith', 'paladin', 'mook', 8, 12, -2), ('Valefor', 'swordmaster', 'mook', 9, 5, -2),
    ('Crocell', 'swordmaster', 'mook', 9, 18, -2),
    ('Alloces', 'paladin', 'mook', 4, 10, -2), ('Astaroth', 'paladin', 'mook', 4, 13, -2), ('Bune', 'paladin', 'mook', 3, 15, -2),
    ('Murmur', 'swordmaster', 'mook', 5, 4, -2),
    ('Samigina', 'falcon_knight', 'mook', 5, 19, -2), ('Ronove', 'wyvern_lord', 'mook', 5, 2, -2), ('Forneus', 'wyvern_lord', 'mook', 3, 18, -2),
    ('Marbas', 'bishop', 'mook', 2, 9, -2), ('Glasya-Labolas', 'warlock', 'mook', 8, 3, -2), ('Caim', 'warlock', 'mook', 8, 20, -2),
]
# Earth, in tunnels: nobody flies, so the marquises come in armor. Amon stands in the way out.
EARTH = [
    ('Amon', 'general', 'boss', 2, 24, 2), ('Marchosias', 'housecarl', 'mook', 9, 13, 0), ('Orias', 'housecarl', 'mook', 14, 17, -2),
    ('Barbatos', 'swordmaster', 'mook', 4, 6, -2), ('Gusion', 'swordmaster', 'mook', 13, 21, -2), ('Gremory', 'paladin', 'mook', 8, 16, -2),
    ('Vapula', 'swordmaster', 'mook', 8, 11, -2),
    ('Buer', 'bishop', 'mook', 2, 4, -2), ('Foras', 'warlock', 'mook', 12, 23, -2), ('Ose', 'warlock', 'mook', 7, 14, -2), ('Amy', 'warlock', 'mook', 3, 20, -2),
    ('Sitri', 'mage_knight', 'mook', 3, 12, -2), ('Gaap', 'grappler', 'mook', 10, 12, -1), ('Stolas', 'mage_knight', 'mook', 16, 22, -2),
    ('Orobas', 'grappler', 'mook', 5, 3, -1), ('Furfur', 'sniper', 'mook', 4, 22, -1),
]
# Air, over a gorge: wings and bows. Malphas stands by what the company came for.
AIR = [
    ('Malphas', 'baron', 'boss', 1, 14, 2),
    ('Leraje', 'falcon_knight', 'mook', 4, 9, -2), ('Phenex', 'falcon_knight', 'mook', 4, 16, -2), ('Andras', 'wyvern_lord', 'mook', 7, 21, -2),
    ('Andrealphus', 'falcon_knight', 'mook', 7, 4, -2), ('Kimaris', 'wyvern_lord', 'mook', 3, 12, -2),
    ('Halphas', 'pavisier', 'mook', 8, 13, 0), ('Raum', 'sniper', 'mook', 9, 8, -1),
    ('Eligos', 'paladin', 'mook', 8, 5, -2), ('Zepar', 'swordmaster', 'mook', 3, 8, -2), ('Bathin', 'bow_knight', 'mook', 8, 19, -2),
    ('Focalor', 'bow_knight', 'mook', 2, 9, -2), ('Vepar', 'bow_knight', 'mook', 2, 18, -2), ('Flauros', 'swordmaster', 'mook', 9, 20, -2),
    ('Botis', 'warlock', 'mook', 7, 8, -2), ('Valac', 'bishop', 'mook', 2, 12, -2),
]
# Water, from every shore. No boss: a boss's fall ends a defence early.
WATER = [
    ('Naberius', 'wyvern_lord', 'mook', 0, 0, -2), ('Sabnock', 'falcon_knight', 'mook', 0, 27, -2), ('Shax', 'falcon_knight', 'mook', 19, 0, -2),
    ('Decarabia', 'wyvern_lord', 'mook', 19, 27, -2),
    ('Sallos', 'paladin', 'mook', 18, 4, -2), ('Vual', 'paladin', 'mook', 1, 23, -2), ('Amdusias', 'bow_knight', 'mook', 18, 23, -2),
    ('Aim', 'swordmaster', 'mook', 1, 11, -2), ('Dantalion', 'swordmaster', 'mook', 18, 15, -2),
    ('Marax', 'baron', 'mook', 17, 13, 0), ('Haagenti', 'warlock', 'mook', 1, 15, -1),
    ('Ipos', 'mage_knight', 'mook', 12, 0, -2), ('Seere', 'mage_knight', 'mook', 6, 27, -2),
    ('Bifrons', 'sniper', 'mook', 10, 1, -1), ('Andromalius', 'sniper', 'mook', 0, 13, -1),
]
CAPTAINS = [('ea_war_captain', 'mook', 9, 1, -1), ('ea_war_captain', 'mook', 9, 26, -1), ('ea_war_captain', 'mook', 19, 12, -1)]
KEYS = {}
for name, body, *_ in KINGS:
    KEYS[name] = make(name, body, hp=BASE[f'ea_{body}']['hp'] + KING_HP)
for name, body, *_ in FIRE + EARTH + AIR + WATER:
    KEYS[name] = make(name, body)

# ------------------------------------------------------------------ Sanctification: the nine kings
spawns('map_e32_sanctified', 'e32s', 43, [(KEYS[n], 'boss', r, k, 5) for n, b, r, k in KINGS])
ws = wb['maps']
mc = cols(ws)
r = rows('maps', 'map_')['map_e32_sanctified']
note = str(ws.cell(r, mc['design_note']).value).split(' No specific roster is invented')[0].split(' THE NINE KINGS')[0]
upsert('maps', 'map_', 'map_e32_sanctified', {
    'objective_verb': 'beat_bosses', 'turn_limit': 0, 'approaches': 'the grove (west)|the terrace (north, no riders)|the island (east, two bridges)',
    'design_note': note + f' THE NINE KINGS ({D}; the goal is Nick\'s: "Yes add beat every boss for the nine kings"): nine kings of the 72, in three courts of '
    'three, taken in any order. Won when all nine are beaten. Replaces twelve ordinary soldiers and the drafted "hold until turn 10".'})

# ------------------------------------------------------------------ chapter 32: sixteen fire demons
cw = wb['chapters']
cc = cols(cw)
title = cw.cell(rows('chapters', 'ch_')['ch_e32'], cc['title']).value
upsert('maps', 'map_', 'map_e32', {
    'title': title, 'width': 24, 'height': 16, 'objective_verb': 'seize', 'turn_limit': 0, 'terrain': 'TK: where does this happen? Rock, and ground that burns.',
    'chapter_id': 'ch_e32', 'design_note': f'{D} (DEMONS_ARC_DESIGN.md). The size test for the 72: the sixteen fire demons who are not kings, all on the map from the '
    'start. Vassago stands on the goal. A clean road up the middle, held by Furcas; burning ground on both sides, and two gaps only people on foot can use.',
    'reuse_in_act3': 'no', 'reinforcement_source': 'none', 'den_capturable': 'no', 'min_solution_units': 1, 'boss_gated_until_turn': 0,
    'deploy_slots': 10, 'approaches': 'the road (anyone)|the two gaps (foot)|over the rock (flying)', 'palette': 'maghreb', 'template': 'no', 'party_level': 36})
cw.cell(rows('chapters', 'ch_')['ch_e32'], cc['map_id']).value = 'map_e32'
n = cw.cell(rows('chapters', 'ch_')['ch_e32'], cc['notes'])
n.value = str(n.value).replace(' No map yet.', f' Map {D}: the fire demons.')
spawns('map_e32', 'e32', 36, [(KEYS[n], kind, row, col, plus) for n, b, kind, row, col, plus in FIRE])


# ------------------------------------------------------------------ chapters 33 to 35 (the coordinator's go-ahead, not Nick's: all DRAFTED)
def chapter(short, level, foes, what, **vals):
    ids = rows('chapters', 'ch_')
    row = ids[f'ch_{short}']
    upsert('maps', 'map_', f'map_{short}', {
        'title': cw.cell(row, cc['title']).value, 'turn_limit': 0, 'chapter_id': f'ch_{short}', 'reuse_in_act3': 'no', 'reinforcement_source': 'none',
        'den_capturable': 'no', 'min_solution_units': 1, 'boss_gated_until_turn': 0, 'deploy_slots': 10, 'template': 'no', 'party_level': level, **vals})
    cw.cell(row, cc['map_id']).value = f'map_{short}'
    n = cw.cell(row, cc['notes'])
    n.value = str(n.value).replace(' No map yet.', f' Map {D}: {what}.')
    spawns(f'map_{short}', short, level, foes)


def named(foes):
    return [(KEYS[n], kind, row, col, plus) for n, b, kind, row, col, plus in foes]


chapter('e33', 38, named(EARTH), 'the earth demons', width=28, height=17, objective_verb='escape', min_solution_units=4, palette='cave',
        terrain='TK: where does this happen? Halls joined by tunnels under the ground.', approaches='north and round|through the middle|east and up',
        design_note=f'{D} (DEMONS_ARC_DESIGN.md). Four out through the far opening. Five halls, three ways across, and tunnels two tiles wide that nobody can fly in.')
chapter('e34', 40, named(AIR), 'the air demons', width=26, height=17, objective_verb='retrieve', palette='balkan', retrieve_tile='1,15',
        retrieve_item='the rune stone', must_escape_ids='u_avatar|u_ricberta', guardian_wins='no',
        terrain='TK: where does this happen? A gorge, and bridges one tile wide.', approaches='the west bridges|the east bridges|over the water (flying)',
        design_note=f'{D} (DEMONS_ARC_DESIGN.md). Take the rune stone (Nick, ledger Q455) from the far cliff and get '
        'out by the west bank. Bringing down Malphas is not enough: the stone is what ends it.')
upsert('scenes', 'sc_', 'sc_e34_gigas', {
    'chapter_id': 'ch_e34', 'type': 'post-battle', 'speaker_ids': 'u_avatar', 'status': 'drafted', 'word_count': '0',
    'summary': 'NICK (ledger Q455): "You retrieve a rune stone that can be used to summon a gigas, which detonates and destroys the demons at the end of '
    'the battle". TK: who uses the stone, and what do they say?'})
chapter('e35', 41, named(WATER) + CAPTAINS, 'the water demons, and three captains of the old guard religions', width=28, height=20, objective_verb='defend',
        turn_limit=10, palette='maghreb', must_live_ids='cargo_e35_enlightened',
        terrain='TK: where does he ascend? An island with a bridge on each side.', approaches='four bridges|over the water (flying)',
        design_note=f'{D} (DEMONS_ARC_DESIGN.md). Hold until turn 10. The Enlightened One is on the map and his death loses it; the Avatar\'s does not, here only '
        '(Nick, ledger Q177, Q179, Q244). TK: which of the old guard religions the captains fight for.')
upsert('cargo_units', 'cargo_', 'cargo_e35_enlightened', {
    'map_id': 'map_e35', 'name': 'The Enlightened One', 'movement': 'infantry', 'hp': 120, 'def': 22, 'res': 26, 'spd': 26, 'lck': 40, 'spawn_row': 9, 'spawn_col': 13,
    'notes': f'{D}: his numbers. His death loses the map (ledger Q179). He is not escorted anywhere.', 'person': 'yes'})
wb.save('canon.xlsx')
