"""Classes that know two weapon skills, named by Nick from the grid in docs/design/WEAPON_PAIRS.md. 2026-12-24, Nick (story ledger, Q382): "tome + lance is Arcane Knight, tome +
axe is Battlemage, tome + sword is Spellblade, tome + bow is Sagittarian"; "gauntlet + rite is
Monk, sword + lance is chevalier"; "make the Chevalier mounted; Sword + Gauntlet is Cestus; Sword + Axe is a Huscarl; Lance +
Gauntlet is Guardian; Axe + Bow is Warden; Bow + Gauntlet is Kyudoka", then
"nevermind about the Huscarl"; "sword and axe can be vanguard"; "lance and rite is
Astrata". Lance + bow and gauntlet + tome keep the Immortal
and the Ash Ascetic: "no need to overwrite if we already have something". Re-runnable.
DRAFTED: hybrid tier, on foot like every hybrid (the Chevalier rides: Nick), grown from the weapon's Trained class, no signature skill. They open after the
Sarn chapter (map_r16), standing in for Al-San's class crests (Q380) until the shop is built.
Reverse: delete the rows."""
import openpyxl

NEW = [('cls_spellblade', 'Spellblade', 'sword'), ('cls_arcane_knight', 'Arcane Knight', 'lance'),
       ('cls_battlemage', 'Battlemage', 'axe'), ('cls_sagittarian', 'Sagittarian', 'bow'),
       ('cls_chevalier', 'Chevalier', 'sword', 'lance'), ('cls_monk', 'Monk', 'brawl', 'faith'),
       ('cls_cestus', 'Cestus', 'brawl', 'sword'),
       ('cls_guardian', 'Guardian', 'lance', 'brawl'), ('cls_warden', 'Warden', 'axe', 'bow'),
       ('cls_kyudoka', 'Kyudoka', 'bow', 'brawl'), ('cls_vanguard', 'Vanguard', 'axe', 'sword'),
       ('cls_astrata', 'Astrata', 'lance', 'faith')]
RIDES = {'cls_chevalier'}
wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['classes']
hdr = [c.value for c in ws[1]]
after = 'cls_templar'
for cid, name, art, *second in NEW:
    ids = [ws.cell(row=r, column=1).value for r in range(1, ws.max_row + 1)]
    if cid in ids:
        at = ids.index(cid) + 1
    else:
        at = ids.index(after) + 2
        ws.insert_rows(at)
    row = {'class_id': cid, 'name': name, 'tier': 'hybrid', 'art_primary': art, 'art_secondary': second[0] if second else 'reason', 'movement': 'riding' if cid in RIDES else 'infantry',
           'promotes_from': f'cls_tr_{art}', 'provenance': 'setting-new', 'unlock_map_id': 'map_r16',
           'notes': "NICK's name and pair (ledger Q382). DRAFTED: no signature skill, and on foot unless "
                    "movement says riding. Opens after Sarn, standing in for "
                    "Al-San's class crest until the shop is built."}
    for k, v in row.items():
        ws.cell(row=at, column=hdr.index(k) + 1).value = v
    after = cid
wb.save('canon.xlsx')
