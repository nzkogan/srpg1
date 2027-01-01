"""Hedron never dies. 2027-01-01, Nick (story ledger, "Hedron never dies"): "I don't think Hedron ever 'dies', he's just retired from use in
battle permanently". Re-runnable.
- units gets retires: 'yes' means a fall that would be final takes them out of battles for good, but they are still in the story.
- epilogue_text gets epi_retires, the line the game shows instead of "falls" and the death sentence. TK: Nick's to write.
Reverse: clear retires, delete epi_retires."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['units']
h = [c.value for c in ws[1]]
if 'retires' not in h:
    ws.cell(1, len(h) + 1).value = 'retires'
    ws.cell(1, len(h) + 1)._style = ws.cell(1, len(h))._style
    h.append('retires')
r = next(r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == 'u_hedron')
ws.cell(r, h.index('retires') + 1).value = 'yes'

ws = wb['epilogue_text']
h = [c.value for c in ws[1]]
r = next((r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == 'epi_retires'), ws.max_row + 1)
ws.cell(r, h.index('phrase_id') + 1).value = 'epi_retires'
ws.cell(r, h.index('text') + 1).value = 'TK: {NAME} is out of battles for good, but alive. What does the game say?'
ws.cell(r, h.index('notes') + 1).value = "a unit with units.retires = yes, in the battle and when it is won. Nick's to write."
wb.save('canon.xlsx')
