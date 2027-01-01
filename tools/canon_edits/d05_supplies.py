"""Chapter 5 is a delivery. 2027-01-01, Nick (story ledger, Q526): "They are delivering supplies by boat." Re-runnable.
Marks the drafted reason for the voyage (buying grain abroad on credit) out of date. The map, the title and the enemies don't change.
Reverse: restore the story_job and notes from the commit before this one."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['chapters']
h = [c.value for c in ws[1]]
r = next(r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == 'ch_d05')
c = ws.cell(r, h.index('story_job') + 1)
MARK = 'NICK (2027-01-01, ledger Q522, Q525, Q526): Filus sends the company, for 10,000. "They are delivering supplies by boat." OUT OF DATE, the old draft: '
if not c.value.startswith('NICK'):
    c.value = MARK + c.value
c = ws.cell(r, h.index('notes') + 1)
if 'OUT OF DATE' not in c.value:
    c.value = 'OUT OF DATE (ledger Q526: they are delivering supplies, and where to is open): ' + c.value
wb.save('canon.xlsx')
