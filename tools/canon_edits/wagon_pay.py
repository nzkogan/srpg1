"""What the grain road's wagons are worth. 2026-12-31, Nick (story ledger, Q490 to Q492): 2,000 crowns "if they protect all three, 1000 if they
protect 2, 0 if they protect 1". Re-runnable.
- maps gets cargo_pay: gold for 0, 1, 2, 3... wagons across. A map that has it goes on until every wagon still on it is across.
- map_d03: cargo_pay 0|0|1000|2000, and cargo_needed 1 (it was 2), because he has a price for saving one.
GUESSES: a crown is one gold; it comes on top of what winning already pays; "protect" means across the river; losing all three still loses the map.
Reverse: clear cargo_pay, set cargo_needed back to 2 and cut the note's addendum."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['maps']
h = [c.value for c in ws[1]]
if 'cargo_pay' not in h:
    ws.cell(1, len(h) + 1).value = 'cargo_pay'
    ws.cell(1, len(h) + 1)._style = ws.cell(1, len(h))._style
    h.append('cargo_pay')
r = next(r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == 'map_d03')
ws.cell(r, h.index('cargo_pay') + 1).value = '0|0|1000|2000'
ws.cell(r, h.index('cargo_needed') + 1).value = 1
note = ws.cell(r, h.index('design_note') + 1)
MORE = (' ADDENDUM (2026-12-31): no longer 2 of 3. NICK (ledger Q492): 2,000 "if they protect all three, 1000 if they protect 2, 0 if they protect 1". '
        'The battle goes on until every wagon left is across; losing all three loses it.')
if MORE not in note.value:
    note.value += MORE
wb.save('canon.xlsx')
