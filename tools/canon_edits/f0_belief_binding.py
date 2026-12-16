"""F0 binding lore: writing and the broken monument are both true (2026-12-16).

Nick's ruling, 2026-12-16, on the two versions Antigravity's port left in canon ("you cannot write down a god that people
can still see" vs "you cannot bind a god whose monument still stands"): "they're both sort of true, the act of
destroying the monument decimated people's ability to believe; the belief is at the core of the manifestation."
The winged-bull statue stays canon (same day). Claude worded the cells below from that ruling; Nick reviews the
wording before the branch merges.

What it changes (exact-text replacements, each in exactly one cell):
  - maps.map_f00 design_note: restores the original "write down" line and adds the belief clause.
  - prologue_structures (note text, row 9): same.
  - eras (era of the Binding) how_the_game_uses_it: the manifestations faded "as belief in them failed".

Usage (from the repo root):
  python3 tools/canon_edits/f0_belief_binding.py            # dry run: writes f0_belief_plan.csv, no edits
  python3 tools/canon_edits/f0_belief_binding.py --apply    # writes canon.xlsx
Re-runnable: a second --apply changes nothing. Runs after antigravity_f0_diorama.py."""
import csv, sys
import openpyxl

WB = "canon.xlsx"
PLAN = "f0_belief_plan.csv"

TEXT = [
    ("maps",
     "Physical manifestation fades only AFTER the image is rubble and the scribe writes: you cannot bind a god whose "
     "monument still stands, though the empty plinth and its shadow still cover the valley.",
     "It goes still only AFTER the image is rubble and the scribe writes: you cannot write down a god that people can "
     "still see. Breaking the monument breaks their ability to believe, and belief is the core of the manifestation; "
     "the empty plinth and its shadow still cover the valley."),
    ("prologue_structures",
     "cannot write down a god whose monument still stands, and the player cannot be told what a god is",
     "cannot write down a god that people can still see -- breaking the image breaks their ability to believe, and "
     "belief is the core of the manifestation -- and the player cannot be told what a god is"),
    ("eras",
     "whose physical manifestations faded over centuries, leaving their weight in ancient structures and empty niches",
     "whose physical manifestations faded over centuries as belief in them failed, leaving their weight in ancient "
     "structures and empty niches"),
]


def main(apply: bool) -> None:
    wb = openpyxl.load_workbook(WB)
    plan = []
    for sheet, old, new in TEXT:
        ws = wb[sheet]
        cells = [c for row in ws.iter_rows() for c in row if isinstance(c.value, str) and (old in c.value or new in c.value)]
        if len(cells) != 1:
            sys.exit(f"{sheet}: expected 1 cell, found {len(cells)}: {old[:60]!r}")
        c = cells[0]
        if old in c.value:
            if c.value.count(old) != 1:
                sys.exit(f"{sheet} {c.coordinate}: old text appears more than once")
            updated = c.value.replace(old, new)
            plan.append((sheet, c.coordinate, c.value, updated))
            c.value = updated
    with open(PLAN, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["sheet", "cell", "old", "new"])
        w.writerows(plan)
    print(f"{len(plan):,} changes -> {PLAN}")
    if apply:
        wb.save(WB)
        print(f"applied to {WB}")
    else:
        print("dry run: workbook not written (pass --apply)")


if __name__ == "__main__":
    main("--apply" in sys.argv)
