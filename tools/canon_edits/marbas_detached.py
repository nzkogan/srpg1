"""Takes Marbas off the apothecary town (loc_still_town). 2027-01-02, Nick: "Can we detach Marbas from that town or did we go in to detail?"
The link was only ever a draft: a seal on the world map and one line of hover text. Re-runnable.
Every place must have one of the 72 (c-rule in canon_validate.py, test_patrons), so Murmur stands in. DRAFTED, Claude's pick: in the Goetia Murmur
makes the souls of the dead come and answer, the plague took half the town, and no other place or story has Murmur. (First done with Samigina, which was
a mistake: Samigina is the answer to a mystery in Act 3, ledger Q83 to Q97, so the seal must not turn up on an early town.)
Marbas is left with no place. Nick then chose him for Vashti (ledger Q592); the map's seals there aren't changed.
Reverse: patron_id pat_05, patron_note 'the apothecary town: cure and plague in one hand'."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['locations']
h = [c.value for c in ws[1]]
r = next(r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == 'loc_still_town')
ws.cell(r, h.index('patron_id') + 1).value = 'pat_54'
ws.cell(r, h.index('patron_note') + 1).value = 'a town half lost to the plague: the one who makes the dead answer'
wb.save('canon.xlsx')
