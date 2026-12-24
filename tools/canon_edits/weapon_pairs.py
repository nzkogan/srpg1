"""Weapons that need two skills, named by Nick from the grid in docs/design/WEAPON_PAIRS.md (story ledger, Q382; the Hammer Q383).
Names and pairs are Nick's; every number is DRAFTED. Nothing hands them out yet. Re-runnable: add a line to PAIRS and run again,
then regenerate the data and run tools/make_weapon_pairs.py.
Reverse: delete the rows."""
import openpyxl

# id, name, art (physical or magic, and which triangle face it would have), pair, might, hit, crit, weight, uses, range
PAIRS = [
    ('wpn_glaive', 'Glaive', 'lance', 'sword|lance', 9, 80, 5, 9, 25, 1, 1),
    ('wpn_pata', 'Pata', 'sword', 'brawl|sword', 9, 80, 10, 8, 25, 1, 1),
    ('wpn_bow_blade', 'Bow Blade', 'bow', 'sword|bow', 7, 80, 5, 7, 25, 1, 2),
    ('wpn_bayonet', 'Bayonet', 'bow', 'axe|bow', 8, 75, 0, 9, 25, 1, 2),
    ('wpn_katar', 'Katar', 'brawl', 'lance|brawl', 7, 85, 15, 5, 25, 1, 1),
    ('wpn_hammer', 'Hammer', 'axe', 'axe|faith', 9, 75, 0, 10, 25, 1, 1),        # Ricberta's, as a Templar
    ('wpn_athame', 'Athame', 'reason', 'sword|reason', 7, 85, 10, 4, 25, 1, 1),  # a blade that hits with MAG
    ('wpn_lamin', 'Lamin', 'reason', 'brawl|reason', 8, 80, 0, 5, 25, 1, 2),
    ('wpn_vajra', 'Vajra', 'brawl', 'brawl|faith', 8, 85, 5, 6, 25, 1, 1),
    ('wpn_astrolabe', 'Astrolabe', 'reason', 'bow|reason', 8, 85, 5, 7, 25, 2, 3),      # a bow that hits with MAG
    ('wpn_indulgence', 'Indulgence', 'bow', 'bow|faith', 7, 90, 0, 5, 25, 2, 2),
    ('wpn_labrys', 'Labrys', 'axe', 'axe|reason', 10, 70, 5, 11, 25, 1, 1),
    ('wpn_vesper', 'Vesper', 'faith', 'lance|faith', 8, 85, 5, 7, 25, 1, 2),            # a lance that hits with MAG
    ('wpn_reliquary_sword', 'Reliquary Sword', 'sword', 'sword|faith', 9, 85, 5, 7, 25, 1, 1),
    ('wpn_atlatl', 'Atlatl', 'lance', 'lance|bow', 9, 75, 5, 7, 25, 1, 3),
]
wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['weapons']
hdr = [c.value for c in ws[1]]
for wid, name, art, req, might, hit, crit, weight, uses, lo, hi in PAIRS:
    ids = [ws.cell(row=r, column=1).value for r in range(1, ws.max_row + 1)]
    if wid in ids:
        at = ids.index(wid) + 1
    else:
        at = max(i for i, v in enumerate(ids, 1) if str(v or '').startswith('wpn_')) + 1
        ws.insert_rows(at)
    row = {'weapon_id': wid, 'name': name, 'art': art, 'tier': 'mid', 'might': might, 'hit': hit, 'crit': crit, 'weight': weight,
           'uses': uses, 'range_min': lo, 'range_max': hi, 'req_arts': req, 'convoy_qty': 0,
           'notes': 'OVERLAP WEAPON (NICK, ledger Q382). Numbers DRAFTED. Nothing hands it out yet.'}
    if wid == 'wpn_hammer':
        row['notes'] = ("OVERLAP WEAPON (NICK, ledger Q383). Numbers DRAFTED. Ricberta receives it on becoming a Templar. It was "
                        "her father's, a blacksmith (Q384). Never wears out (NICK, Q385).")
        row['effect'] = 'unbreakable'
    for k, v in row.items():
        ws.cell(row=at, column=hdr.index(k) + 1).value = v
wb.save('canon.xlsx')
