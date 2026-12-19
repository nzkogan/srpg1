"""Ricberta joins on both routes. 2026-12-19, Nick's decision.

The War ending validates Ricberta (story ledger Q224), and the War is open from either route, but she joined only on
the Diadem route (ch_d02), so an Assembly player could reach her ending without meeting her. Nick (Q228, Q231): "We'll
just make Ricberta join earlier" / "She should join similarly early on Assembly runs."

- units.u_ricberta: route diadem -> both; join_condition records the Assembly join (ch_a02, the same chapter number
  as the Diadem join). join_chapter_id stays ch_d02, the way Kheldar's and the Avatar's rows keep one id for both.
- game/scenes/map_a02.tscn deploys her (edited by hand; scene deploy lists are not generated).
Reverse: route back to diadem, join_condition back to 'auto', and take her off map_a02's deploy list."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['units']
hdr = [c.value for c in ws[1]]
for row in ws.iter_rows(min_row=2):
    if row[0].value == 'u_ricberta':
        row[hdr.index('route')].value = 'both'
        row[hdr.index('join_condition')].value = 'auto (Diadem: ch_d02; Assembly: ch_a02)'
        break
else:
    raise SystemExit('no u_ricberta row')
wb.save('canon.xlsx')
