"""The battle to protect the Enlightened One's ascension goes in ch_e35, the last shared chapter of his road, before
the split (Nick, 2026-12-21: "Put battle at e35"; story ledger Q243, Q244).

- ch_e35.story_job: Nick's two answers, verbatim. Its title stays TK, and it still has no map.
- ch_e35.notes: what the map must do when it's built (a long defend; his death loses the map, the Q179 exception).
- ch_e32..ch_e34.notes: the arc they belong to.
- the two endings' notes: he has already ascended (Sanctification) or staged it (The Idol) when they open.

Run from the repo root: python3 tools/canon_edits/ascension_at_e35.py   (re-running is a no-op)
"""
import openpyxl

WB = "canon.xlsx"
Q243 = ("A faction of the old guard religions merges to confront and kill the enlightened one, culminating in a "
        "battle where you must protect him for a long time as he 'ascends' and leaves this mortal plane in a manner "
        "that is massively broadcast to the people; this 'locks in' his holiness to the populace writ large")
Q244 = "On the idol it's a scam"
MARK = "ASCENSION (ledger Q244)"

wb = openpyxl.load_workbook(WB)
ws = wb["chapters"]
head = [c.value for c in ws[1]]
col = {h: i + 1 for i, h in enumerate(head)}
rows = {ws.cell(row=r, column=1).value: r for r in range(2, ws.max_row + 1)}

def cell(cid, field):
    return ws.cell(row=rows[cid], column=col[field])

cell("ch_e35", "story_job").value = 'NICK (ledger Q243): "%s". NICK (Q244), on The Idol: "%s".' % (Q243, Q244)
cell("ch_e35", "notes").value = (
    "Shared chapter 5 of 6 on the Enlightened One's road, and its climax: the battle to protect his ascension, "
    "before the split (Nick, 2026-12-21: \"Put battle at e35\"). Real on Sanctification, a staged scam on The Idol; "
    "the player defends him without knowing which. When the map is built: objective_verb defend with a long "
    "turn_limit, the Enlightened One a unit on it, and his death loses the map (the Q179 exception to the Avatar "
    "rule, moved here from ch_e32_sanctified). Enemies: the merged old guard religions (which sects: TK). The hidden "
    "ascension_signals decide the split when this chapter ends. One of e32-e35 is where Sigrun is blessed into the "
    "Exarch (ledger Q241, Q242). No map yet.")
for i, cid in enumerate(["ch_e32", "ch_e33", "ch_e34"]):
    cell(cid, "notes").value = (
        "Shared chapter %d of 6 on the Enlightened One's road (Nick, 2026-12-21: six chapters, split at the last). "
        "The arc (ledger Q243): the old guard religions merge to confront and kill him, building to the ascension "
        "battle in ch_e35. One of e32-e35 is where Sigrun is blessed into the Exarch (ledger Q241, Q242). "
        "No map yet." % (2 + i))
for cid, line in (("ch_e32_sanctified", "He has really ascended in ch_e35; this is what follows."),
                  ("ch_e32_perverse", "The ascension in ch_e35 was a scam (Nick, Q244); he is still alive.")):
    note = cell(cid, "notes").value or ""
    if MARK not in note:
        cell(cid, "notes").value = "%s %s: %s" % (note, MARK, line)

wb.save(WB)
print("ch_e35 holds the ascension battle")
