"""Ricberta and Sigrun's support starts with a head start. 2026-12-19, Nick's decision.

Nick (story ledger Q235-Q237): on a Diadem run Ricberta stays with the Diadem because "love trumps awful politics";
"We watch it happen with Sigrun, but a seed was already there offscreen"; "sometimes people vibe". Asked whether to
break the systems freeze for it: "Yes, most folks only have one romantic pairing so far, this is not a big deal".

- supports gets a new column, head_start_points: points a chain counts as already banked on a new playthrough. Blank
  means none. The rank still has to be earned: a chain ranks up only after a map where the pair earned points
  together (Supports.settle_map), so the head start can't open a conversation before they've fought side by side.
- supports.sup_ricberta_sigrun: head_start_points = 3 (C costs 3), so their C opens after the first map on which
  they earn anything together (d02 at the earliest) instead of after a full map's worth of turns side by side.
- The note row (row 2) gets an ADDENDUM recording the column.
Reverse: delete the head_start_points column."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['supports']
hdr = [c.value for c in ws[1]]
if 'head_start_points' in hdr:
    col = hdr.index('head_start_points') + 1
else:
    col = len(hdr) + 1
    ws.cell(row=1, column=col).value = 'head_start_points'
for r in range(3, ws.max_row + 1):
    if ws.cell(row=r, column=1).value == 'sup_ricberta_sigrun':
        ws.cell(row=r, column=col).value = '3'
        break
else:
    raise SystemExit('no sup_ricberta_sigrun row')
note = ws.cell(row=2, column=1)
add = (" ADDENDUM (2026-12-19): head_start_points (Nick, story ledger Q235-Q237) is points a chain counts as already"
       " banked on a new playthrough, for a pair with a seed offscreen; blank means none. The rank is still earned:"
       " nothing ranks up until the pair has earned points together on a map. sup_ricberta_sigrun has 3.")
if 'head_start_points (Nick' not in (note.value or ''):
    note.value = (note.value or '') + add
wb.save('canon.xlsx')
