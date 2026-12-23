"""The Heal action's numbers. 2026-12-19, Nick's decision.

Nick (story ledger): "Yes, design a heal action for faith classes". His answers to the design questions: anyone whose
class has the faith art heals; 10 + MAG; it takes the healer's action and earns EXP; enemies heal too. The rule
lives in game/scripts/map_grid.gd ([H], and the enemy phase); these are its numbers, in promotion_rules beside
mount_heal and renew_heal.

- prm_heal_base 10: a heal restores heal_base + the healer's MAG, never past the target's max HP.
- prm_heal_exp 10: EXP a heal earns the healer, before multipliers (a fight with an equal-level enemy pays 10).
- prm_enemy_heal_below_pct 60: an enemy healer spends its turn healing an ally it can reach below this share of max
  HP, the most hurt first, instead of attacking. A drafted guess.
Reverse: delete the three rows."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['promotion_rules']
ids = [ws.cell(row=r, column=1).value for r in range(1, ws.max_row + 1)]
rows = [
    ('prm_heal_base', 10, "Heal (any unit whose class has the faith art, [H] on the battle map): HP restored to an "
     "adjacent wounded ally is heal_base + the healer's MAG, never past max HP. Nick, 2026-12-19 (story ledger)."),
    ('prm_heal_exp', 10, "Heal: EXP the healer earns per heal, before multipliers (a fight with an equal-level enemy "
     "pays exp_base = 10)."),
    ('prm_enemy_heal_below_pct', 60, "Heal: an enemy faith unit spends its turn healing an ally it can reach that is "
     "below this percent of max HP (the most hurt first) instead of attacking. DRAFTED threshold."),
]
at = ids.index('prm_mount_heal') + 2
for pid, val, note in reversed(rows):
    if pid in ids:
        raise SystemExit(pid + ' already exists')
    ws.insert_rows(at)
    ws.cell(row=at, column=1).value = pid
    ws.cell(row=at, column=2).value = val
    ws.cell(row=at, column=4).value = note
wb.save('canon.xlsx')
