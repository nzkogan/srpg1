"""Three combination weapons for Al-San's shop. 2026-12-24, Nick (story ledger, Q379): "Tiger Shuriken are a new combination
item sold there (gauntlet + sword), the bardiche (axe + sword), the slingshot (gauntlet + bow)". Re-runnable.
Names and weapon pairs are Nick's; every number is DRAFTED. Nothing hands them out until the shop is built, and no class has
any of the three pairs yet (docs/design/SHOP_DESIGN.md).
Reverse: delete the three weapons."""
import openpyxl

NOTE = "OVERLAP WEAPON, sold by Al-San (NICK, ledger Q379). Numbers DRAFTED. No class has this pair yet. "
ROWS = [
    {'weapon_id': 'wpn_tiger_shuriken', 'name': 'Tiger Shuriken', 'art': 'sword', 'might': 6, 'hit': 85, 'crit': 10,
     'weight': 4, 'uses': 25, 'range_min': 1, 'range_max': 2, 'req_arts': 'brawl|sword', 'notes': NOTE + 'Light, near or far. "the go-to weapon of the Tigers" (NICK, ledger Q380).'},
    {'weapon_id': 'wpn_bardiche', 'name': 'Bardiche', 'art': 'axe', 'might': 11, 'hit': 70, 'crit': 5,
     'weight': 12, 'uses': 25, 'range_min': 1, 'range_max': 1, 'req_arts': 'axe|sword', 'notes': NOTE + 'Heavy, and the hardest hitter of the overlap weapons.'},
    {'weapon_id': 'wpn_slingshot', 'name': 'Slingshot', 'art': 'bow', 'might': 6, 'hit': 80, 'crit': 0,
     'weight': 3, 'uses': 30, 'range_min': 1, 'range_max': 2, 'req_arts': 'brawl|bow', 'notes': NOTE + 'Unlike a bow, it works up close.'},
]
wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['weapons']
hdr = [c.value for c in ws[1]]
ids = [ws.cell(row=r, column=1).value for r in range(1, ws.max_row + 1)]
for row in ROWS:
    if row['weapon_id'] in ids:
        at = ids.index(row['weapon_id']) + 1
    else:
        at = max(i for i, v in enumerate(ids, 1) if str(v or '').startswith('wpn_')) + 1
        ws.insert_rows(at)
        ids.insert(at - 1, row['weapon_id'])
    for k, v in {**row, 'tier': 'mid', 'convoy_qty': 0}.items():
        ws.cell(row=at, column=hdr.index(k) + 1).value = v
wb.save('canon.xlsx')
