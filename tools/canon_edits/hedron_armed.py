"""Hedron fights. 2027-01-01, Nick (story ledger): "Hedron should have a weapon, he should have been playable this whole time"; "Arrow first,
generally sword later". Re-runnable. His stats don't change. DRAFTED: everything but the bow and the sword.
- The Factor uses a bow, and still has the bribe; the extra gold goes with Hedron himself.
- certifies_into: the Swordmaster first, then the Sniper, or he stays a Factor. A Swordmaster can become a Fianna (sword and bow) at 30.
- map_p_karkadann takes eight, so he can go to the Dove Colony (the roster is in the scene file).
Reverse: art_primary none, clear certifies_into, deploy_slots 7."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def put(tab, key, vals):
    ws = wb[tab]
    h = [c.value for c in ws[1]]
    r = next(r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == key)
    for k, v in vals.items():
        ws.cell(r, h.index(k) + 1).value = v


put('classes', 'cls_factor', {
    'art_primary': 'bow', 'certifies_into': 'cls_swordmaster|cls_sniper|cls_factor',
    'notes': 'Hedron; end-map income, bribe one enemy to neutral. NICK (2027-01-01): "Arrow first, generally sword later".'})
put('maps', 'map_p_karkadann', {'deploy_slots': 8})
wb.save('canon.xlsx')

# Retuned because his bow made them easier (docs/design/LEVEL_CURVE_DESIGN.md says how to measure). DRAFTED. Reverse: clear these levels.
wb = openpyxl.load_workbook('canon.xlsx')
for sid, lv in {'spn_d02_ret1': 5, 'spn_d02_ret2': 5, 'spn_d02_ret3': 5, 'spn_d02_ret4': 5, 'spn_d02_boss': 8, 'spn_d03_boss': 11}.items():
    put('encounter_spawns', sid, {'level': lv})
wb.save('canon.xlsx')
