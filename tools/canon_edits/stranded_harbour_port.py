"""The Stranded Harbour is a working port on the sea. 2027-01-01, Nick (story ledger, Q541 follow-up):
"It should be a working port, this isn't Monty python". Re-runnable.
Changes the words for the place only. The battle map, the world map, the name and Anthe don't change.
Reverse: restore these cells from the commit before this one."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def cell(sheet, key, col):
    ws = wb[sheet]
    h = [c.value for c in ws[1]]
    r = next(r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == key)
    return ws.cell(r, h.index(col) + 1)


NICK = "a working port on the sea, underused (NICK, 2027-01-01, ledger Q541)"
cell('settlements', 'set_stranded', 'status').value = 'shrunken'
cell('settlements', 'set_stranded', 'notes').value = NICK + '; the renunciants live in it'
# The player sees these, so they carry no notes.
cell('locations', 'loc_stranded_harbour', 'what_the_ground_is_for').value = 'a working port on the sea, underused; the renunciants live in it'
c = cell('locations', 'loc_stranded_harbour', 'patron_note')
c.value = c.value.replace("the renunciants' ruin", "the renunciants' harbour")
c = cell('scenes', 'sc_d07', 'summary')
c.value = c.value.replace('live in this ruin', 'live in this harbour').replace('off the middle terrace', 'out of it')
for sheet, key, col in [('chapters', 'ch_d07', 'story_job'), ('chapters', 'ch_d07', 'notes'), ('maps', 'map_d07', 'design_note')]:
    c = cell(sheet, key, col)
    if 'OUT OF DATE' not in c.value:
        c.value = 'OUT OF DATE where it says ruin or terrace (ledger Q541: it is ' + NICK.split(' (')[0] + '): ' + c.value
wb.save('canon.xlsx')
