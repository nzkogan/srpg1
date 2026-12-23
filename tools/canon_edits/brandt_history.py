"""Brandt grew up beside the drowned lake. 2026-12-22, Nick's words (story ledger, Q259 to Q265), into units.history.

Run after avatar_history.py, which adds the column. Reverse: clear the cell."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['units']
col = [c.value for c in ws[1]].index('history') + 1
for r in range(2, ws.max_row + 1):
    if ws.cell(row=r, column=1).value == 'u_brandt':
        ws.cell(row=r, column=col).value = (
            'NICK (story ledger): asked who grew up beside the drowned lake and what they miss: "Brandt, very '
            'nostalgic for fishing, sailing and drinking. He\'s a good time." (Q259) Why he left the water: "Brandt is '
            'an alcoholic womanizer with a child out of a wedlock, he was pressured to leave" (Q260) When they meet again: "When '
            'Brandt sees his child he breaks down and sobs with regret" (Q261) "The child is ten and doesn\'t recognize him" (Q262) "Brandt is 29, a barmaid is '
            'the mother, the son knows who his father is and knows he\'s been a bum" (Q263) "The barmaid\'s name is Tyra." (after Q263) In The Drowned March: "He '
            'meets his son before; if the son dies it\'s a game over" (Q265)')
        break
else:
    raise SystemExit('no u_brandt row')
wb.save('canon.xlsx')
