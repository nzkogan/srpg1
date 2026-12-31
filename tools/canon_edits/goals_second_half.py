"""Goals for the second half maps that could not be won, and for the three that fell on turn 1. 2026-12-31. All DRAFTED: Nick has not
seen these choices. No story was added; where canon doesn't settle something, the design note says TK.
Run after heavy_armor.py (it moves some of that armor). Safe to run twice. The goal tiles are in game/data/maps/*.txt and the
deploy rows in game/scenes/*.tscn. See docs/design/SECOND_HALF_GOALS_DESIGN.md. Reverse: restore the rows from git."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def put(tab, key, vals):
    ws = wb[tab]
    c = {x.value: x.column for x in ws[1] if x.value}
    r = next(r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == key)
    note = vals.pop('add_note', None)
    if note and note not in str(ws.cell(r, c['design_note']).value):
        ws.cell(r, c['design_note']).value = f"{ws.cell(r, c['design_note']).value} {note}"
    for k, v in vals.items():
        ws.cell(r, c[k]).value = v


D = 'GOAL DRAFTED 2026-12-31:'
put('maps', 'map_h31', {'objective_verb': 'defend', 'turn_limit': 0, 'add_note': f'{D} bring down the General at the far end of the siege road; it cannot be waited out. '
                        'TK: where is the Hierophant in this battle, and who takes him alive?'})
put('maps', 'map_h33_mercy', {'add_note': f'{D} the goal is at the foot of the hidden image, inside the narrow street, so only people on foot (or in the air) can take it.'})
put('maps', 'map_h34_war3', {'add_note': f'{D} the warlord stands on the goal, on the high ground, where nobody can ride. TK: is the warlord somebody?'})
put('maps', 'map_e32_perverse', {'add_note': f'{D} the goal is behind the Idol, under the boss, so the company has to come round one side or the other. '
                                 'Canon says "the party fights HIM directly"; TK: is this boss the Enlightened One himself?'})
put('maps', 'map_e32_sanctified', {'turn_limit': 10, 'add_note': f'{D} hold until turn 10. TK: what ends the fight?'})
put('maps', 'map_rf20', {'objective_verb': 'escape', 'min_solution_units': 4, 'add_note': f'{D} four of the company reach the other column\'s camp. The captain in the middle '
                         'of the field can be left alone.'})
put('maps', 'map_k22', {'add_note': f'{D} the company now starts across the rubble, so the conduit cannot be reached on turn 1.'})
put('maps', 'map_tp19', {'add_note': f'{D} the captain stands on the checkpoint itself, and the company starts in the corner below the pass.'})

S = 'encounter_spawns'
put(S, 'spn_h31_armor1', {'kind': 'boss', 'row': 3, 'col': 16, 'notes': 'DRAFTED: waits at the far end of the siege road. The battle ends when it falls.'})
put(S, 'spn_h33_mook1', {'kind': 'boss', 'row': 5, 'col': 9, 'notes': 'DRAFTED: stands in the narrow street and leaves one side of it open.'})
put(S, 'spn_tp19_boss', {'col': 9})
put(S, 'spn_rf20_armor1', {'row': 4, 'col': 3, 'notes': 'DRAFTED: guards the near side of the camp. Its zone costs you a turn; go wide or fight.'})
put(S, 'spn_rf20_armor2', {'row': 3, 'col': 5, 'notes': 'DRAFTED: guards the east side of the camp.'})
wb.save('canon.xlsx')
