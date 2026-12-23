"""The Avatar's history goes into the workbook, in Nick's words. 2026-12-22, Nick's decision ("Yes do that").

units gets a new column, history (blank for everyone else), so notes stay short: they feed the sheets and portrait
prompts. The Avatar's holds Nick's answers Q154, Q168 and Q246 to Q256, quoted, each with its
question number. docs/story/LEDGER.md is where the quotes come from; the script fails if one isn't there verbatim.
Reverse: delete the history column."""
import re

import openpyxl

FACTS = [
    ("Q154", "The avatar's family was killed by zealous bandits."),
    ("Q154", "was taken in by monks, taught to read, and sent to the city at 16 when monastery life didn't suit them."),
    ("Q168", "descendant of Sargath, but no powers, just his family targeted."),
    ("Q246", "The Avatar thinks about complexity and scope and being fair and just; secondarily wondering if he "
             "sacrifices too much of themselves and what is the right balance"),
    ("Q247", "The avatar learned of an inheritance due someone else he could access easily but decided to notify the "
             "children impacted first"),
    ("Q248", "As an orphan in a large city he spent all his savings finding work, he's on the edge of poverty, the arc "
             "of the story is him gaining authority, influence, and ability and trying to use that fairly as a "
             "tactician under difficult circumstances"),
    ("Q249", "The Avatar uses his training from the monks to fend off several attackers, Sigrun and Dietmar join to "
             "help asking 'what's going on?' essentially."),
    ("style", "His style is akin to drunken monkey"),
    ("Q252", "the monks thought the zealous bandits were the drowned men and proactively reached the avatar's village "
             "and saw his parents slain"),
    ("Q253", "The old monk told the avatar the raiders wanted to steal their chartreuse, but they were actually trying "
             "to find an old tome showing the rites necessary to revive the dead."),
    ("after Q253", "They suspected Sargath's heirs, as the family were the last to be known in possession of it; they "
                   "gave it away long ago."),
    ("Q254", "The killers were an extremist band seeking to revive the venerated."),
    ("Q256", "The Continuing Word, and they don't know"),
]


def flat(text):
    return re.sub(r"\s+", " ", text)


ledger = flat(" ".join(line[1:] for line in open("docs/story/LEDGER.md", encoding="utf-8") if line.startswith(">")))
for q, words in FACTS:
    if words not in ledger:
        raise SystemExit(f"not in the ledger verbatim ({q}): {words}")
wb = openpyxl.load_workbook("canon.xlsx")
ws = wb["units"]
hdr = [c.value for c in ws[1]]
if "history" not in hdr:
    ws.cell(row=1, column=len(hdr) + 1).value = "history"
    hdr.append("history")
col = hdr.index("history") + 1
for r in range(2, ws.max_row + 1):
    if ws.cell(row=r, column=1).value == "u_avatar":
        ws.cell(row=r, column=col).value = "NICK (story ledger): " + " ".join(
            f'"{words}" ({q})' for q, words in FACTS)
        break
else:
    raise SystemExit("no u_avatar row")
wb.save("canon.xlsx")
