"""Generic template maps (2026-11-30): eight starter battlefields to copy and adjust, plus the terrain and palette
data the painted map renderer reads. Everything here is DRAFTED and meant to be edited.

- terrain: forest 'f' (Balkan firs and oaks; a palm grove in the North African palette) and sand 'z'.
- maps.palette: which painted look a map gets: 'balkan', 'maghreb' (North African) or 'cave'. Filled for every
  existing map from its chapter's region (the Ashland, the Glass Flats and the Throat are 'maghreb'; the prologue's
  Ur-Nashet is mudbrick, so 'maghreb' too); edit the column to change a map's look.
- maps.template = 'yes' marks a template: not a chapter, not on the world map; open them from the overworld's map
  gallery (key M).
Re-runnable: it rewrites the template rows, their spawns and their files each time."""
import openpyxl, os

W, H = 20, 14
DEPLOY = ["u_avatar", "u_sigrun", "u_ricberta", "u_emmerich", "u_waldrada", "u_jost", "u_tancred", "u_kest"]
TEMPLATES = {
 'map_t_forest': dict(title='Template: forest crossing', palette='balkan', verb='seize', turns=0, min_units=1,
   note='A river through fir and oak woods, a two-wide stone bridge to the west and a foot-only ford to the east. Seize the woodcutters\' camp.',
   grid=["ffff..ffff....ffffff",
         "fff....ff..*...fffff",
         "ff...........ffff..f",
         "f...ffff.........fff",
         "...ffffff....ff....f",
         "cccccaaccccccccFcccc",
         "cccccaaccccccccFcccc",
         "..ff.......ffff.....",
         ".ffff..ff....ff..ff.",
         "..ff..ffff.......fff",
         "f.......ff..ff......",
         "ff..f........ffff..f",
         "....ff..........ff..",
         "...................."],
   spawns=[('boss', 'ea_ford_captain', 1, 11), ('mook', 'ea_ford_bandit', 4, 5), ('mook', 'ea_ford_bandit', 4, 15),
           ('mook', 'ea_looter', 2, 8), ('mook', 'ea_looter', 3, 13), ('mook', 'ea_ford_bandit', 8, 10)]),
 'map_t_town': dict(title='Template: hill town', palette='balkan', verb='seize', turns=0, min_units=1,
   note='A stone town on a hill: wide streets for riders, foot-only lanes between the houses, a market square, and a stream with two bridges. Seize the town hall.',
   grid=["bbbbbbbbddbbbbbbbbbb",
         "bbbsbbb*..bbbsssbbbb",
         "bbbsbbb...bbbsbsbbbb",
         "...s....pppp..bs....",
         "dddddddpppppppddddd.",
         "bb.s.bbpppppp.bbs.bb",
         "bb.s.bb......bbbs.bb",
         "cccaccccccccccccaccc",
         "...d.....gggg...d...",
         "bb.d.bb..gggg.bbd.bb",
         "bb.dddddddddddddd.bb",
         "...d..hh.....hh.....",
         "..........hh........",
         "...................."],
   spawns=[('boss', 'ea_house_steward', 1, 7), ('mook', 'ea_house_retainer', 4, 9), ('mook', 'ea_house_retainer', 3, 12),
           ('mook', 'ea_conscript_levy', 6, 8), ('mook', 'ea_conscript_levy', 8, 12), ('mook', 'ea_looter', 5, 3)]),
 'map_t_castle': dict(title='Template: castle', palette='balkan', verb='seize', turns=0, min_units=1,
   note='A curtain wall in a moat, one drawbridge to the gate, ramparts riders cannot climb (stairs up from the yard), and a keep with its lord. Seize the keep.',
   grid=["gggggggggggggggggggg",
         "ggccccccccccccccccgg",
         "ggcxxxxxxxxxxxxxxcgg",
         "ggcxTTTxxx*xxxTTTxcg",
         "ggcxTt.xx...xx.tTxcg",
         "ggcxT..........Tx.cg",
         "ggcxT..........Txccg",
         "ggcxTt........tTxcgg",
         "ggcxxxxxxddxxxxxxcgg",
         "ggccccccaaccccccccgg",
         "gg......dd........gg",
         "g..hh...dd...hh....g",
         "....................",
         "...................."],
   spawns=[('boss', 'ea_house_steward', 3, 10), ('mook', 'ea_house_retainer', 4, 10), ('mook', 'ea_house_retainer', 6, 6),
           ('mook', 'ea_house_retainer', 6, 13), ('mook', 'ea_relic_hunter', 5, 5), ('mook', 'ea_relic_hunter', 5, 14),
           ('mook', 'ea_conscript_levy', 10, 9)]),
 'map_t_gorge': dict(title='Template: river gorge', palette='balkan', verb='survive', turns=8, min_units=1,
   note='Cliffs either side of a river, two bridges and a ford. Hold the south bank for 8 turns while the far bank keeps coming.',
   grid=["ffffxxx......xxxffff",
         "fff.xxx......xxx.fff",
         "ff...............fff",
         "f.....ff....ff.....f",
         "xxx.....ff........xx",
         "xxcccccaacccFccaaccx",
         "xxcccccaacccFccaaccx",
         "xx.......ff.......xx",
         "f....ff......ff....f",
         "ff...ffff....ffff.ff",
         "f..................f",
         "..xx.....ff.....xx..",
         "....................",
         "...................."],
   spawns=[('den', 'ea_ford_bandit', 0, 9), ('den', 'ea_looter', 0, 2), ('mook', 'ea_ford_bandit', 3, 8),
           ('mook', 'ea_ford_bandit', 2, 14), ('mook', 'ea_looter', 4, 3)]),
 'map_t_port': dict(title='Template: harbour', palette='maghreb', verb='defend', turns=8, min_units=1,
   note='A whitewashed harbour: piers out into the sea, quays and warehouses, a covered market fliers cannot cross. Hold the customs house for 8 turns against boats landing at the pier heads.',
   grid=["cccccccccccccccccccc",
         "ccaccccccaccccccacc c".replace(' ', ''),
         "ccaccccccaccccccaccc",
         "..a......a......a...",
         "....................",
         "bbb..kkkk...kkkk..bb",
         "bbb..kkkk...kkkk..bb",
         "......................"[:20],
         "dddddddd....dddddddd",
         "bb..bbb..D...bbb..bb",
         "bb..bbb......bbb..bb",
         "....................",
         "..pppp........pppp..",
         "...................."],
   spawns=[('den', 'ea_privateer', 1, 2), ('den', 'ea_privateer', 1, 9), ('den', 'ea_privateer', 1, 16),
           ('mook', 'ea_privateer', 4, 6), ('mook', 'ea_privateer', 4, 13)]),
 'map_t_medina': dict(title='Template: walled medina', palette='maghreb', verb='seize', turns=0, min_units=1,
   note='A walled old town: one gate, foot-only alleys, a covered souk, a fountain square, and a canal with a bridge. Seize the governor\'s house.',
   grid=["xxxxxxxxxxxxxxxxxxxx",
         "xbbbsbbbb*bbbsbbbbbx",
         "xbbbsbbbb.bbbsbbbbbx",
         "x...s....p....s....x",
         "xbbbskkkkpkkkksbbbbx",
         "xbbbskkkkpkkkksbbbbx",
         "x...s...ppp...s....x",
         "xbbbsbbb...bbbsbbbbx",
         "xccccccccaccccccccc x".replace(' ', ''),
         "xbbbsbbb...bbbsbbbbx",
         "x...s...ppp...s....x",
         "xxxxxxxxxddxxxxxxxxx",
         "zzz......dd......zzz",
         "zzzz..............zz"],
   spawns=[('boss', 'ea_house_steward', 1, 9), ('mook', 'ea_house_retainer', 3, 9), ('mook', 'ea_looter', 6, 9),
           ('mook', 'ea_looter', 3, 4), ('mook', 'ea_looter', 3, 14), ('mook', 'ea_house_retainer', 10, 9)]),
 'map_t_kasbah': dict(title='Template: desert kasbah', palette='maghreb', verb='seize', turns=0, min_units=1,
   note='Open sand that slows everyone, a palm grove round an oasis, and a rammed-earth kasbah with one gate. Seize the keep.',
   grid=["zzzzzxxxxxxxxxxzzzzz",
         "zzzzzx.*......xzzzzz",
         "zzzzzx........xzzzzz",
         "zzzzzxTt....tTxzzzzz",
         "zzzzzxxxxddxxxxzzzzz",
         "zzzzzzzzz..zzzzzzzzz",
         "zzffzzzzz..zzzzzzzzz",
         "zffccfzzz..zzzzffzzz",
         "zfcccffzz..zzzfccfzz",
         "zzffffzz....zzffffzz",
         "zzzzzzz......zzzzzzz",
         "zzzz............zzzz",
         "zz................zz",
         "...................."],
   spawns=[('boss', 'ea_wharf_boss', 1, 7), ('mook', 'ea_house_retainer', 2, 10), ('mook', 'ea_relic_hunter', 3, 7),
           ('mook', 'ea_relic_hunter', 3, 12), ('mook', 'ea_ford_bandit', 6, 3), ('mook', 'ea_ford_bandit', 9, 15)]),
 'map_t_cave': dict(title='Template: cave', palette='cave', verb='escape', turns=0, min_units=2,
   note='Tunnels under the hill, too low for fliers; an underground river with one rope bridge. Get two units out through the far opening.',
   grid=["xxxxxxxxxxxxxxxxEExx",
         "xxxxxxiiiiixxxxxiixx",
         "xxiiiiiiiiiiixxiiixx",
         "xxixxxxxiiiiiiiiixxx",
         "xxiixxxxiixxxxxiixxx",
         "xcccccccacccccccccxx",
         "xcccccccacccccccccxx",
         "xxiiiiiiiiixxxxxxxxx",
         "xxxxiixxxiiiiiiiixxx",
         "xxiiiixxxxxxxxxiiixx",
         "xxiixxxiiiiixxxiixxx",
         "xxiiiiiiixiiiiiiiixx",
         "xiiiiiiiiiiiiiiiiiix",
         "iiiiiiiiiiiiiiiiiiii"],
   spawns=[('mook', 'ea_relic_hunter', 2, 8), ('mook', 'ea_looter', 7, 6), ('mook', 'ea_looter', 9, 16),
           ('mook', 'ea_relic_hunter', 1, 16), ('den', 'ea_looter', 2, 3)]),
}
for k, t in TEMPLATES.items():
    assert len(t['grid']) == H, (k, len(t['grid']))
    for i, row in enumerate(t['grid']):
        assert len(row) == W, (k, i, len(row), row)
    for kind, eid, r, c in t['spawns']:
        assert t['grid'][r][c] not in 'xbc', (k, 'spawn on impassable', r, c, t['grid'][r][c])

REGION_PALETTE = {'rgn_ashland': 'maghreb', 'rgn_glass_flats': 'maghreb', 'rgn_the_throat': 'maghreb'}
wb = openpyxl.load_workbook('canon.xlsx')
def hdr(ws): return [c.value for c in ws[1]]
def addcol(ws, name):
    h = hdr(ws)
    if name in h:
        return h.index(name) + 1
    col = ws.max_column + 1
    ws.cell(1, col, name)._style = ws.cell(1, col - 1)._style
    return col
def copy_style(ws, r, src):
    for c in range(1, ws.max_column + 1):
        ws.cell(r, c)._style = ws.cell(src, c)._style

# --- terrain
tc = wb['terrain_costs']; h = hdr(tc)
have = {tc.cell(r, 1).value: r for r in range(2, tc.max_row + 1) if tc.cell(r, 1).value}
for tid, sym, name, mi, ma, mr, mf, note in [
    ('ter_forest', 'f', 'forest (a palm grove in the North African palette)', 2, 3, 3, 1,
     'DRAFTED 2026-11-30 (template maps): slows everyone on the ground, armour and riders most; fliers pass over.'),
    ('ter_sand', 'z', 'sand', 2, 2, 3, 1, 'DRAFTED 2026-11-30 (template maps): slows everyone on the ground, riders most.')]:
    r = have.get(tid)
    if r is None:
        r = max(have.values()) + 1
        tc.insert_rows(r); copy_style(tc, r, r - 1)
        have[tid] = r
    for k, v in dict(terrain_id=tid, symbol=sym, name=name, move_infantry=mi, move_armor=ma, move_riding=mr, move_flying=mf,
                     hazard_dmg=0, notes=note).items():
        tc.cell(r, h.index(k) + 1).value = v

# --- maps: palette + template columns
mp = wb['maps']
pc = addcol(mp, 'palette'); tcol = addcol(mp, 'template')
h = hdr(mp)
chapters = {}
ch = wb['chapters']; chh = hdr(ch)
for r in range(2, ch.max_row + 1):
    cid = ch.cell(r, 1).value
    if cid:
        chapters[cid] = ch.cell(r, chh.index('location_id') + 1).value
locs = {}
lo = wb['locations']; loh = hdr(lo)
for r in range(2, lo.max_row + 1):
    lid = lo.cell(r, 1).value
    if lid:
        locs[lid] = lo.cell(r, loh.index('region_id') + 1).value
for r in range(mp.max_row, 1, -1):
    if str(mp.cell(r, 1).value or '').startswith('map_t_'):
        mp.delete_rows(r)
for r in range(2, mp.max_row + 1):
    mid = mp.cell(r, 1).value
    if not mid or not str(mid).startswith('map_'):
        continue
    if mp.cell(r, pc).value in (None, ''):
        region = locs.get(chapters.get(mp.cell(r, h.index('chapter_id') + 1).value))
        mp.cell(r, pc).value = 'maghreb' if mid == 'map_f00' else REGION_PALETTE.get(region, 'balkan')
    if mp.cell(r, tcol).value in (None, ''):
        mp.cell(r, tcol).value = 'no'
last = max(r for r in range(2, mp.max_row + 1) if str(mp.cell(r, 1).value or '').startswith('map_'))
for i, (mid, t) in enumerate(TEMPLATES.items()):
    r = last + 1 + i
    mp.insert_rows(r); copy_style(mp, r, last)
    vals = dict(map_id=mid, title=t['title'], width=W, height=H, objective_verb=t['verb'], turn_limit=t['turns'],
                terrain='template', chapter_id=None, design_note='DRAFTED 2026-11-30 (template). ' + t['note'],
                reinforcement_source='den' if any(s[0] == 'den' for s in t['spawns']) else 'none',
                den_capturable='yes' if any(s[0] == 'den' for s in t['spawns']) else 'no',
                min_solution_units=t['min_units'], palette=t['palette'], template='yes')
    for k, v in vals.items():
        mp.cell(r, h.index(k) + 1).value = v

# --- spawns
es = wb['encounter_spawns']; h = hdr(es)
for r in range(es.max_row, 1, -1):
    if str(es.cell(r, h.index('map_id') + 1).value or '').startswith('map_t_'):
        es.delete_rows(r)
last = max(r for r in range(2, es.max_row + 1) if es.cell(r, 1).value)
n = 0
for mid, t in TEMPLATES.items():
    for j, (kind, eid, row, col) in enumerate(t['spawns']):
        n += 1
        r = last + n
        es.insert_rows(r); copy_style(es, r, last)
        vals = dict(spawn_id=f'spn_{mid[4:]}_{j + 1}', map_id=mid, kind=kind, enemy_id=eid, row=row, col=col,
                    spawn_interval=3 if kind == 'den' else None, max_waves=3 if kind == 'den' else None, wave_size=1,
                    notes='DRAFTED 2026-11-30 (template): a starter enemy, meant to be replaced.', drop_weapon_id=None)
        for k, v in vals.items():
            es.cell(r, h.index(k) + 1).value = v
wb.save('canon.xlsx')

# --- the map files and scenes
for mid, t in TEMPLATES.items():
    head = (f"# {mid} -- {t['title']}   {W} x {H}   (DRAFTED 2026-11-30, a template to copy and adjust)\n"
            f"# palette: {t['palette']}. {t['note']}\n"
            "# . open ground  f forest  z sand  c water  a bridge  F ford (foot only)  x wall / rock  b building\n"
            "# d road / gate  s lane (foot only)  p square  k covered market (no fliers)  T rampart (no riders)  t stair\n"
            "# i tunnel / indoors (no fliers)  g fields  h hedgerow  * seize  D defend  E escape\n")
    open(f'game/data/maps/{mid}.txt', 'w').write(head + "\n" + "\n".join(t['grid']) + "\n")
    node = ''.join(p.capitalize() for p in mid.split('_'))
    ids = ', '.join(f'"{u}"' for u in DEPLOY)
    open(f'game/scenes/{mid}.tscn', 'w').write(
        '[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://scripts/map_grid.gd" id="1"]\n\n'
        f'[node name="{node}" type="Node2D"]\nposition = Vector2(48, 48)\nscript = ExtResource("1")\nmap_id = "{mid}"\n'
        f'deploy_unit_ids = Array[String]([{ids}])\ndeploy_row = {H - 1}\ndeploy_col_start = 2\ndeploy_col_step = 2\nwet = false\n')
