"""The Enlightened One's road becomes six chapters (Nick, 2026-12-21: "We should just make more chapters, the
sanctification plot arc should be six chapters"; split at the last; chapter rows only).

ch_e31 stays first. Four new shared chapters, ch_e32..ch_e35, have no map yet and TK placeholders for everything
Nick writes. The two endings keep their ids (ch_e32_sanctified, ch_e32_perverse: renaming would ripple through the
scenes, the rules and the tests) but move to number 36 and open after ch_e35. That mirrors the Hierophant's
road, h31 to h36.

Run from the repo root: python3 tools/canon_edits/enlightened_road_six.py   (re-running is a no-op)
"""
import openpyxl

WB = "canon.xlsx"
NEW = ["ch_e32", "ch_e33", "ch_e34", "ch_e35"]

wb = openpyxl.load_workbook(WB)
ws = wb["chapters"]
head = [c.value for c in ws[1]]
col = {h: i + 1 for i, h in enumerate(head)}
rows = {ws.cell(row=r, column=1).value: r for r in range(2, ws.max_row + 1)}

for end in ("ch_e32_sanctified", "ch_e32_perverse"):
    r = rows[end]
    ws.cell(row=r, column=col["number"]).value = 36
    ws.cell(row=r, column=col["unlock_after"]).value = "ch_e35"
    note = ws.cell(row=r, column=col["notes"]).value or ""
    ws.cell(row=r, column=col["notes"]).value = note.replace("(act 3, number 32)", "(act 3, number 36)").replace(
        "same slot, only one", "same slot (number 36, after ch_e35), only one")

prev = "ch_e31"
for i, cid in enumerate(NEW):
    if cid not in rows:
        r = ws.max_row + 1
        vals = {
            "chapter_id": cid, "act": "3", "route": "both", "column": "unified", "number": 32 + i,
            "title": "TK: what is chapter %d of the Enlightened One's road?" % (2 + i),
            "map_id": None, "sect_id": "sect_road", "unlock_after": prev,
            # a stand-in: where e31 and both endings stand. Where each chapter happens is Nick's.
            "location_id": "loc_caravanserai",
            "notes": "Shared chapter %d of 6 on the Enlightened One's road (Nick, 2026-12-21: six chapters, split "
                     "at the last). No map yet. One of e32-e35 is where Sigrun is blessed into the Exarch "
                     "(ledger Q241, Q242)." % (2 + i),
            "story_job": "TK: Nick writes this chapter's job.",
        }
        for k, v in vals.items():
            ws.cell(row=r, column=col[k]).value = v
    else:
        ws.cell(row=rows[cid], column=col["location_id"]).value = ws.cell(row=rows[cid], column=col["location_id"]).value or "loc_caravanserai"
    prev = cid

wb.save(WB)
print("chapters: e32-e35 added, endings moved to 36")
