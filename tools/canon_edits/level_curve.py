"""Levels past 20: every map gets a level, the enemies grow to it, and winning pays EXP to the whole company. 2026-12-31.

Nick: "We need mechanics to level up beyond level 20, end game parties should generally be level 40-45, we should rebalance
everything accordingly". And on a reset at the class change: "New Fire Emblem, no reset".
There was never a cap (PROMOTION_DESIGN.md), but a played-through company reached about level 7, because a map has a handful of
enemies and only whoever fights learns. So:
- maps.party_level: the level the company is expected to be on arrival. Sets the EXP for winning, the gold and the enemies.
- encounter_spawns.level / weapon_id: that enemy's level and weapon on that map (blank = the archetype's own).
- enemy_archetypes.growth_profile_id: how an enemy grows, from the same tab the company grows by.
- eleven enemies named after their classes (riders, fliers, casters, bows, two with Pass) for the second half, on the map from
  the start. Act 3's reinforcement dens are gone except in the two maps about holding out.
The prologue and Diadem 1 to 3 keep the enemies they had; the Dove Colony's Karkadann is two levels up. The other paralogue beasts
stay alone with more HP (BEASTS), and the paralogues' human bosses have guards (ADD). All numbers and tiles are DRAFTED.
Run after goals_second_half.py. Safe to run twice. Terrain is in game/data/maps/*.txt. Reverse: restore canon.xlsx from git.
See docs/design/LEVEL_CURVE_DESIGN.md."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def cols(ws):
    return {c.value: c.column for c in ws[1] if c.value}


def add_col(tab, name):
    ws = wb[tab]
    if name not in cols(ws):
        n = max(cols(ws).values()) + 1
        ws.cell(1, n).value = name
        ws.cell(1, n)._style = ws.cell(1, 1)._style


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


add_col('maps', 'party_level')
add_col('encounter_spawns', 'level')
add_col('encounter_spawns', 'weapon_id')
add_col('enemy_archetypes', 'growth_profile_id')

# ------------------------------------------------------------------ the rules
RULES = {
    'win_exp_base': (130, 'EXP for winning a map, to the whole company, once a map: clamp(win_exp_base + win_exp_per_level x (maps.party_level - '
                          'unit level), 0, win_exp_max). A unit at the map\'s level gains a level and a third. DRAFTED 2026-12-31.'),
    'win_exp_per_level': (60, 'See win_exp_base: more for each level a unit is behind the map, less for each it is ahead. DRAFTED.'),
    'win_exp_max': (400, 'See win_exp_base. DRAFTED.'),
    'win_exp_bench_pct': (75, 'Percent of win_exp earned by those with the company who sat the map out. DRAFTED.'),
    'enemy_growth_bonus': (18, 'Added to every growth rate (percentage points) of an enemy grown past its archetype\'s level. The one dial for how hard '
                               'the later maps hit. DRAFTED.'),
    'income_per_level': (40, 'Extra gold for winning a map, for each of its party_level: certification, paragon and silver cost far more than the opening '
                             'chapters pay. DRAFTED.'),
    'mine_damage_per_level': (0.4, 'Sapper: extra mine damage for each level the Sapper is past 5. DRAFTED.'),
}
# levels now pass about twice as fast as these were set for, so waiting costs half as much a level
CHANGED = {'fee_per_level': 50, 'paragon_fee_per_level': 75}
for k, v in CHANGED.items():
    upsert('promotion_rules', 'prm_', f'prm_{k}', {'value': v})
# the people on the Drowned March can't fight or learn: they are a little hardier, and their pursuers stay under the map's level
cargo = wb['cargo_units']
cc = cols(cargo)
for r in range(2, cargo.max_row + 1):
    if cargo.cell(r, cc['map_id']).value == 'map_m21':
        cargo.cell(r, cc['hp']).value, cargo.cell(r, cc['def']).value, cargo.cell(r, cc['res']).value = 24, 4, 2
for k, (v, note) in RULES.items():
    upsert('promotion_rules', 'prm_', f'prm_{k}', {'value': v, 'notes': note})

# ------------------------------------------------------------------ the curve
PARTY = {
    'd01': 3, 'd02': 5, 'd03': 6, 'p_karkadann': 8, 'd05': 9, 'd07': 11, 'd10': 13,
    'a01': 3, 'a02': 5, 'a03': 7, 'a07': 9, 'a09': 11, 'a10': 13,
    'p_poemen': 10, 'p_simurgh': 10, 'p_pambo': 12, 'p_shadhavar': 12, 'p_buried_works': 15, 'p_anzu': 16, 'p_huma': 16,
    'x11': 15, 'v21': 17, 'm21': 17, 'v22': 19, 'm22': 19, 'c21': 21, 'b15': 23, 'r16': 24, 'ct19': 25, 'tp19': 25, 'rf20': 27,
    'k21': 30, 'k22': 32, 'h31': 35, 'e31': 35, 'h33_mercy': 37, 'h34_war1': 39, 'h34_war2': 41, 'h34_war3': 43,
    'e32_sanctified': 43, 'e32_perverse': 43,
}
for m, lv in PARTY.items():
    upsert('maps', 'map_', f'map_{m}', {'party_level': lv})
for m in ('e31', 'e32_sanctified', 'h31', 'h33_mercy', 'h34_war3'):
    upsert('maps', 'map_', f'map_{m}', {'reinforcement_source': 'none'})
KEEP = {'map_d01', 'map_d02', 'map_d03', 'map_p_karkadann', 'map_a01', 'map_a02'}   # these keep the enemies they had

# ------------------------------------------------------------------ enemies
GROW = {
    'ea_conscript_levy': 'gp_bruiser', 'ea_looter': 'gp_bruiser', 'ea_relic_hunter': 'gp_archer', 'ea_privateer': 'gp_cavalry',
    'ea_hardened_veteran': 'gp_cavalry', 'ea_war_captain': 'gp_bruiser', 'ea_warlord': 'gp_bruiser', 'ea_preacher_boyan': 'gp_healer',
    'ea_relic_hunter_captain': 'gp_archer', 'ea_shadhavar': 'gp_mage', 'ea_simurgh': 'gp_healer', 'ea_karkadann': 'gp_bruiser',
    'ea_anzu': 'gp_archer', 'ea_billman': 'gp_bruiser', 'ea_wharf_boss': 'gp_bruiser', 'ea_troop_soldier': 'gp_bruiser',
    'ea_troop_captain': 'gp_cavalry', 'ea_ford_bandit': 'gp_bruiser', 'ea_ford_captain': 'gp_bruiser', 'ea_jost': 'gp_bruiser',
    'ea_general': 'gp_armor', 'ea_sentinel': 'gp_armor', 'ea_housecarl': 'gp_armor', 'ea_pavisier': 'gp_armor', 'ea_war_monk': 'gp_armor',
    'ea_baron': 'gp_mage', 'ea_great_shield': 'gp_healer', 'ea_immortal': 'gp_armor',
}
for e, g in GROW.items():
    upsert('enemy_archetypes', 'ea_', e, {'growth_profile_id': g})

NEW = {   # class: art, movement, skill, tier, weapon tier, level, noun, hp str mag dex spd lck def res, growth, how it fights
    'swordmaster': ('sword', 'infantry', None, 'order', 'mid', 20, 'sword', (36, 11, 3, 16, 16, 9, 8, 7), 'gp_cavalry', 'quick, and strikes twice'),
    'paladin': ('lance', 'riding', None, 'order', 'mid', 20, 'lance', (40, 13, 4, 13, 13, 8, 11, 8), 'gp_cavalry', 'reaches your back line; halberds stop it'),
    'falcon_knight': ('lance', 'flying', None, 'order', 'mid', 20, 'lance', (34, 11, 5, 14, 17, 10, 7, 12), 'gp_flier', 'over any wall, shrugs off magic'),
    'wyvern_lord': ('axe', 'flying', None, 'order', 'mid', 20, 'axe', (42, 14, 2, 12, 11, 6, 13, 4), 'gp_bruiser', 'over any wall, and hard; magic is the answer'),
    'sniper': ('bow', 'infantry', None, 'order', 'mid', 20, 'arrow', (36, 13, 3, 17, 13, 9, 8, 6), 'gp_archer', 'two tiles away, helpless up close'),
    'bow_knight': ('bow', 'riding', None, 'order', 'mid', 20, 'arrow', (37, 12, 3, 14, 14, 8, 9, 6), 'gp_archer', 'rides in, shoots, helpless up close'),
    'warlock': ('reason', 'infantry', None, 'order', 'mid', 20, 'spell', (32, 3, 14, 14, 12, 8, 6, 12), 'gp_mage', 'burns armor; falls to a blade'),
    'bishop': ('faith', 'infantry', None, 'order', 'mid', 20, 'rite', (32, 3, 13, 12, 11, 11, 5, 14), 'gp_healer', 'heals its own; take it first'),
    'mage_knight': ('reason', 'riding', None, 'order', 'mid', 20, 'spell', (34, 5, 13, 12, 13, 8, 8, 10), 'gp_mage', 'magic that rides'),
    'grappler': ('brawl', 'infantry', 'pass', 'order', 'mid', 20, 'fists', (40, 13, 2, 13, 15, 8, 10, 5), 'gp_bruiser', 'walks through your line (Pass)'),
    'jaguar_knight': ('axe', 'infantry', 'pass', 'paragon', 'high', 30, 'axe', (52, 18, 2, 16, 16, 9, 14, 7), 'gp_bruiser', 'walks through your line (Pass), and hits like a wall'),
}
BEASTS = {   # a paralogue beast stands alone, so it has to be a fight by itself: more HP than a captain, and never helpless up close
    'shadhavar': {'hp': 98}, 'simurgh': {'hp': 92},
    'anzu': {'hp': 132, 'weapon_art': 'reason', 'growth_profile_id': 'gp_mage'},   # range 1-2: with a bow it couldn't answer anyone beside it
}
for b, vals in BEASTS.items():
    upsert('enemy_archetypes', 'ea_', f'ea_{b}', vals)

cw = wb['classes']
NAMES = {cw.cell(r, 1).value: cw.cell(r, 2).value for r in range(2, cw.max_row + 1)}
for cls, (art, mv, skill, tier, wt, lv, noun, st, grow, how) in NEW.items():
    vals = dict(zip(('hp', 'str', 'mag', 'dex', 'spd', 'lck', 'def', 'res'), st))
    vals.update(name=NAMES[f'cls_{cls}'], weapon_art=art, weapon_tier=wt, movement_type=mv, tier=tier, level=lv, movement_skill=skill,
                behavior=f'DRAFTED 2026-12-31: {how}.', first_seen_map_id=None, affiliation='state', death_noun=noun, growth_profile_id=grow)
    upsert('enemy_archetypes', 'ea_', f'ea_{cls}', vals)

# ------------------------------------------------------------------ who stands where
ws = wb['encounter_spawns']
c = cols(ws)
DROP_DENS = {'spn_e31_den', 'spn_e32s_den', 'spn_h31_den', 'spn_h33_den', 'spn_hw3_den'}
for r in range(ws.max_row, 1, -1):
    if ws.cell(r, 1).value in DROP_DENS:
        ws.delete_rows(r)

MOVE = {   # these stood beside the goal, which let the fastest unit walk onto it on turn 1. Now they hold it.
    'spn_v21_mook2': (2, 9), 'spn_d10_boss': (4, 15), 'spn_a10_boss': (4, 15), 'spn_a09_boss': (5, 8), 'spn_ppoemen_boss': (5, 13),
    'spn_pshadhavar_boss': (4, 8), 'spn_psimurgh_boss': (6, 8), 'spn_panzu_boss': (6, 9),
}
for s, (row, col) in MOVE.items():
    upsert('encounter_spawns', 'spn_', s, {'row': row, 'col': col, 'kind': 'boss'})

ADD = {
    'p_poemen': [('hardened_veteran', 4, 12), ('relic_hunter', 6, 12), ('privateer', 2, 11)],
    'p_pambo': [('swordmaster', 7, 6), ('falcon_knight', 4, 11), ('billman', 6, 9), ('troop_soldier', 8, 8), ('bishop', 3, 8)],   # his_lake.py
    'p_buried_works': [('hardened_veteran', 8, 12), ('sniper', 5, 12), ('warlock', 4, 12)],
    'd10': [('sniper', 1, 13), ('hardened_veteran', 7, 12)],
    'a10': [('sniper', 1, 12), ('hardened_veteran', 7, 12)],
    'a07': [('privateer', 2, 11), ('relic_hunter', 7, 12)],
    'a09': [('conscript_levy', 4, 5), ('relic_hunter', 4, 11), ('conscript_levy', 6, 13)],
    'v21': [('swordmaster', 3, 9), ('warlock', 2, 10)],
    'v22': [('warlock', 1, 7), ('hardened_veteran', 2, 2), ('hardened_veteran', 3, 12)],
    'c21': [('warlock', 2, 9), ('paladin', 6, 1), ('sniper', 5, 13)],
    'ct19': [('bow_knight', 5, 17), ('falcon_knight', 1, 14)],
    'tp19': [('sniper', 3, 12), ('warlock', 7, 12)],
    'rf20': [('paladin', 7, 15), ('warlock', 5, 10)],
    'k21': [('falcon_knight', 2, 4), ('sniper', 8, 12)],
    'k22': [('mage_knight', 9, 11), ('wyvern_lord', 3, 13), ('sniper', 4, 11), ('grappler', 13, 10), ('paladin', 12, 13), ('warlock', 9, 13)],
    'h31': [('paladin', 5, 20), ('bow_knight', 6, 17), ('warlock', 5, 12), ('grappler', 7, 7), ('bishop', 2, 16), ('wyvern_lord', 2, 19)],
    'h33_mercy': [('swordmaster', 2, 10), ('sniper', 3, 9), ('grappler', 7, 3), ('wyvern_lord', 4, 16), ('warlock', 7, 14), ('bishop', 1, 9)],
    'h34_war1': [('paladin', 4, 14), ('paladin', 5, 17), ('sniper', 5, 7), ('bishop', 4, 5), ('swordmaster', 6, 9)],
    'h34_war2': [('falcon_knight', 3, 4), ('wyvern_lord', 3, 10), ('warlock', 5, 3), ('mage_knight', 4, 15), ('bishop', 5, 11)],
    'h34_war3': [('jaguar_knight', 7, 5), ('jaguar_knight', 7, 16), ('warlock', 5, 8), ('sniper', 3, 12), ('bishop', 3, 10), ('bow_knight', 8, 19)],
    'e31': [('paladin', 6, 14), ('mage_knight', 5, 18), ('grappler', 7, 3), ('sniper', 6, 7), ('falcon_knight', 4, 10), ('wyvern_lord', 3, 16)],
    'e32_sanctified': [('falcon_knight', 2, 8), ('paladin', 8, 21), ('warlock', 6, 11), ('jaguar_knight', 6, 4), ('sniper', 6, 17), ('wyvern_lord', 1, 22),
                       ('bishop', 5, 13)],
    'e32_perverse': [('swordmaster', 10, 6), ('warlock', 5, 13), ('jaguar_knight', 11, 17), ('jaguar_knight', 11, 7), ('bishop', 5, 10), ('bow_knight', 5, 18)],
}
for r in range(ws.max_row, 1, -1):     # so a map's list can shrink on a second run
    sid = str(ws.cell(r, 1).value or '')
    if '_lv' in sid and sid.startswith('spn_'):
        ws.delete_rows(r)
for m, foes in ADD.items():
    for i, (e, row, col) in enumerate(foes):
        upsert('encounter_spawns', 'spn_', f'spn_{m}_lv{i + 1}', {'map_id': f'map_{m}', 'kind': 'mook', 'enemy_id': f'ea_{e}', 'row': row, 'col': col,
               'spawn_interval': None, 'max_waves': None, 'wave_size': 1, 'notes': 'DRAFTED 2026-12-31: here from the start (LEVEL_CURVE_DESIGN.md).'})

# levels: the map's own, a boss two above it, and whoever ends a road five above
BOSS_PLUS = {'spn_hw3_boss': 5, 'spn_e32p_boss': 5, 'spn_k22_boss': 4,
             'spn_ppoemen_boss': 7, 'spn_psimurgh_boss': 2, 'spn_pshadhavar_boss': 4, 'spn_panzu_boss': 9, 'spn_v21_mook2': 4,
             'spn_pburiedworks_boss': 5}
LEVEL = {'spn_pkarkadann_boss': 10, 'spn_m21_den': 10, 'spn_m21_mook1': 10, 'spn_m21_mook2': 10, 'spn_m21_mook3': 11, 'spn_m21_mook4': 11}
LOWER = {'map_k21': 3, 'map_p_pambo': 1}     # everyone here stands this many levels under the map (it was the hardest map before the last chapters)
SILVER_FROM = 37      # from here on the plain ranks carry silver too
BASIC_UNTIL = 14      # and up to here they carry iron
e = wb['enemy_archetypes']
ec = cols(e)
ARCH = {e.cell(r, 1).value: {k: e.cell(r, n).value for k, n in ec.items()} for r in range(2, e.max_row + 1)}
for r in range(2, ws.max_row + 1):
    sid, mid = ws.cell(r, 1).value, ws.cell(r, c['map_id']).value
    if mid in KEEP and sid in LEVEL:
        ws.cell(r, c['level']).value = LEVEL[sid]      # the Karkadann: a level only, no other change
    if not str(sid or '').startswith('spn_') or mid in KEEP or str(mid)[4:] not in PARTY:
        continue
    lv = PARTY[mid[4:]] - LOWER.get(mid, 0)
    boss = ws.cell(r, c['kind']).value == 'boss'
    ws.cell(r, c['level']).value = LEVEL.get(sid, lv + (BOSS_PLUS.get(sid, 2) if boss else 0))
    a = ARCH[ws.cell(r, c['enemy_id']).value]
    wid = None
    if a['weapon_id'] is None and a['named_id'] is None:
        tier = a['weapon_tier']
        if lv >= SILVER_FROM:
            tier = 'high'
        elif lv >= 17 and tier == 'basic' and mid != 'map_m21':
            tier = 'mid'
        elif lv <= BASIC_UNTIL and tier == 'mid':
            tier = 'basic'
        elif lv < 25 and tier == 'high':
            tier = 'mid'
        if tier != a['weapon_tier']:
            wid = f"wpn_{a['weapon_art']}_{tier}"
    ws.cell(r, c['weapon_id']).value = wid
wb.save('canon.xlsx')
