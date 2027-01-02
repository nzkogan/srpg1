"""Takes Marbas off the apothecary town (loc_still_town). 2027-01-02, Nick: "Can we detach Marbas from that town or did we go in to detail?"
The link was only ever a draft: a seal on the world map and one line of hover text. Re-runnable.
Every place must have one of the 72 (c-rule in canon_validate.py, test_patrons), so Samigina stands in. DRAFTED, Claude's pick: in the Goetia
Samigina "gives an account of dead souls", the plague took half the town, and no other place has Samigina.
Marbas is left with no place. He isn't tied to Vashti: the demon there is Nick's to choose (ledger Q591).
Reverse: patron_id pat_05, patron_note 'the apothecary town: cure and plague in one hand'."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['locations']
h = [c.value for c in ws[1]]
r = next(r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == 'loc_still_town')
ws.cell(r, h.index('patron_id') + 1).value = 'pat_04'
ws.cell(r, h.index('patron_note') + 1).value = 'a town half lost to the plague: the one who answers for the dead'
wb.save('canon.xlsx')
