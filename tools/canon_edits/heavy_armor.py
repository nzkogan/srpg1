"""Heavy armor in the second half, and a rapier to answer it. 2026-12-31, Nick's decision.

Nick: "We need to assign probably at least one heavy armor unit on every second half map; we probably also need a rapier type
weapon so swordwielders can do something against armored units; rapiers are frequently OP in vanilla Fire Emblem, we should
weaken it a little".
Then, on who they are: "Indicates their class mostly, we don’t need to overexplain enemy army composition, we want diverse,
compelling levels above all".
- enemy_archetypes gets movement_skill (as classes has it) and one enemy for each armored class, named after the class.
- Every map from chapter 19 on has one or two, each used differently. There from the start, never in waves.
- wpn_rapier: armor only (Fire Emblem's also beats horses), might below Steel's, any sword user, bought from the standard forges.
All numbers, tiles and the chapter 19 line are DRAFTED. See docs/design/BLOCKING_DESIGN.md. Safe to run twice.
Reverse: delete the spn_*_armor* rows, the eight ea_ rows below, wpn_rapier and enemy_archetypes.movement_skill."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def cols(ws):
    return {c.value: c.column for c in ws[1] if c.value}


def upsert(tab, prefix, key, vals):
    """Write a row, adding it after the tab's last data row (note text can follow the data)."""
    ws = wb[tab]
    ids = {ws.cell(r, 1).value: r for r in range(2, ws.max_row + 1)}
    r = ids.get(key)
    if r is None:
        last = max(n for i, n in ids.items() if str(i or '').startswith(prefix))
        r = last + 1
        ws.insert_rows(r)
        for k in range(1, ws.max_column + 1):
            ws.cell(r, k)._style = ws.cell(last, k)._style
        ws.cell(r, 1).value = key
    c = cols(ws)
    for k, v in vals.items():
        ws.cell(r, c[k]).value = v


ws = wb['enemy_archetypes']
if 'movement_skill' not in cols(ws):
    n = max(cols(ws).values()) + 1
    ws.cell(1, n).value = 'movement_skill'
    ws.cell(1, n)._style = ws.cell(1, 1)._style

ENEMIES = {   # class: art, tier, weapon tier, level, death noun, hp str mag dex spd lck def res, how it fights
    'general': ('lance', 'order', 'mid', 20, 'lance', (44, 13, 2, 11, 6, 5, 16, 4), 'the plain wall'),
    'sentinel': ('sword', 'order', 'mid', 20, 'sword', (42, 12, 2, 13, 8, 6, 15, 5), 'the surest hand, a little quicker'),
    'housecarl': ('axe', 'order', 'mid', 20, 'axe', (48, 15, 1, 9, 5, 4, 15, 3), 'hits hardest, misses most'),
    'pavisier': ('bow', 'order', 'mid', 20, 'bolt', (38, 12, 2, 14, 6, 5, 14, 4), 'shoots from two tiles, helpless up close'),
    'war_monk': ('brawl', 'order', 'mid', 20, 'fists', (44, 13, 4, 13, 8, 6, 14, 7), 'magic is less of an answer'),
    'baron': ('reason', 'order', 'mid', 20, 'spell', (38, 5, 13, 11, 6, 5, 14, 9), 'armor that casts, near or far'),
    'great_shield': ('faith', 'order', 'mid', 20, 'rite', (42, 5, 11, 10, 4, 7, 17, 9), 'heals its own'),
    'immortal': ('lance', 'paragon', 'high', 30, 'lance', (50, 16, 2, 14, 9, 7, 18, 6), 'the best of them'),
}
NAMES = {wb['classes'].cell(r, 1).value: wb['classes'].cell(r, 2).value for r in range(2, wb['classes'].max_row + 1)}
STATS = ('hp', 'str', 'mag', 'dex', 'spd', 'lck', 'def', 'res')
for cls, (art, tier, wtier, level, noun, stats, how) in ENEMIES.items():
    upsert('enemy_archetypes', 'ea_', f'ea_{cls}', {
        'name': NAMES[f'cls_{cls}'], 'weapon_art': art, 'weapon_tier': wtier, 'movement_type': 'armor', 'movement_skill': 'zone', 'tier': tier,
        'level': level, **dict(zip(STATS, stats)), 'behavior': f'Heavy armor with zone of control: {how}. Numbers DRAFTED against the war captain.',
        'affiliation': 'state', 'death_noun': noun})

upsert('weapons', 'wpn_', 'wpn_rapier', {
    'name': 'Rapier', 'art': 'sword', 'tier': 'mid', 'might': 7, 'hit': 85, 'crit': 5, 'weight': 5, 'uses': 25, 'range_min': 1, 'range_max': 1,
    'effective_vs': 'armor', 'convoy_qty': 0,
    'notes': 'NICK, 2026-12-31: "we probably also need a rapier type weapon so swordwielders can do something against armored units; rapiers are '
             'frequently OP in vanilla Fire Emblem, we should weaken it a little". Numbers DRAFTED: might x2 against armor, nothing extra against '
             'horses, and weaker than a Steel Sword against everyone else.'})

# kind 'boss' already means "holds its tile", so the ones who guard a place are bosses. Never on a defend map, where a boss's fall wins.
HOLD, WALK = 'boss', 'mook'
SPAWNS = {   # map: (what the armor does there, [(class, row, col, kind)])
    'map_ct19': ('Holds the far bank: the straight road stops you in the miasma, under its bow. Go around by the edges.', [('pavisier', 3, 13, HOLD)]),
    'map_tp19': ('Two hold the pass shut between the cliffs. One has to fall before anyone gets through.', [('general', 5, 8, HOLD), ('housecarl', 7, 8, HOLD)]),
    'map_rf20': ('Two stand at the goal and close it from the south and west. Fight them or go around by the north.', [('sentinel', 8, 10, HOLD), ('sentinel', 7, 9, HOLD)]),
    'map_k21': ('Stands by the captain and heals. Cut it off first or hit the captain hard.', [('great_shield', 7, 15, WALK)]),
    'map_k22': ('Holds the foot of the colossus, so one tile is left to reach the goal from.', [('war_monk', 11, 15, HOLD)]),
    'map_e31': ('Armor that casts, walking at your line. Your own armor is the wrong answer.', [('baron', 9, 10, WALK)]),
    'map_e32_sanctified': ('Two march down the road side by side, a moving wall.', [('immortal', 9, 12, WALK), ('immortal', 9, 13, WALK)]),
    'map_e32_perverse': ('One bow on each side of the idol, so either way around it stops you in range.', [('pavisier', 8, 9, HOLD), ('pavisier', 8, 14, HOLD)]),
    'map_h31': ('Leads the captains at you.', [('general', 10, 14, WALK)]),
    'map_h33_mercy': ('Hunts the west side, but armor cannot enter the narrow street. The street is your shelter.', [('housecarl', 6, 6, WALK)]),
    'map_h34_war1': ('Two come at different parts of your line, one lance and one axe.', [('general', 8, 5, WALK), ('housecarl', 8, 14, WALK)]),
    'map_h34_war2': ('Bow and tome behind the captains: armor that hurts you from two tiles.', [('pavisier', 7, 8, WALK), ('baron', 7, 12, WALK)]),
    'map_h34_war3': ('Two hold the slope below the warlord, a tile apart, so the middle stops you.', [('immortal', 6, 9, HOLD), ('immortal', 6, 11, HOLD)]),
}
for m, (why, spots) in SPAWNS.items():
    for i, (cls, row, col, kind) in enumerate(spots, 1):
        upsert('encounter_spawns', 'spn_', f'spn_{m[4:]}_armor{i}', {
            'map_id': m, 'kind': kind, 'enemy_id': f'ea_{cls}', 'row': row, 'col': col, 'wave_size': 1, 'notes': f'DRAFTED: {why}'})
    for cls in {c for c, *_ in spots}:
        ws = wb['enemy_archetypes']
        r = next(r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == f'ea_{cls}')
        if not ws.cell(r, cols(ws)['first_seen_map_id']).value:
            ws.cell(r, cols(ws)['first_seen_map_id']).value = m
wb.save('canon.xlsx')
