"""Antigravity's F0 diorama data, ported into canon (2026-12-16).

Provenance: Antigravity (a separate coding agent) built a playable 3D F0 diorama in Nick's local checkout between
2026-12-03 and 2026-12-16, editing game/data/*.json and canon.db by hand on a base 144 commits behind main. On
2026-12-16 Nick reviewed it and asked for everything to be ported, deciding:
  - Antigravity's numbers OVERWRITE the shared prologue_roster for the 8 F0 units (hp and str..res), so the shipped
    map_f00 prologue plays as the Lv45 rout too. F1/F2 rows are untouched.
  - Antigravity's lore text goes in as canon (Nick's call: not tagged DRAFTED).
Nick approved both on 2026-12-16; Claude wrote this script.

What it changes:
  - prologue_roster: for the fb_f0 rows, sets hp/str/mag/dex/spd/lck/def/res; adds columns level, weapon_name,
    weapon_type, weapon_mt, weapon_hit, weapon_crit, weapon_min_range, weapon_max_range, inventory_locked
    (blank for F1/F2 rows).
  - prologue_enemies: new sheet, the F0 garrison (15 rows, one boss) read by game/scripts/f00_board.gd.
  - eras, maps (map_f00 design_note), prologue_structures: Antigravity's lore sentences, exact-text replacements.

Usage (from the repo root):
  python3 tools/canon_edits/antigravity_f0_diorama.py            # dry run: writes antigravity_f0_plan.csv, no edits
  python3 tools/canon_edits/antigravity_f0_diorama.py --apply    # writes canon.xlsx
Re-runnable: a second --apply changes nothing. To reverse, restore canon.xlsx from git."""
import csv, sys
import openpyxl

WB = "canon.xlsx"
PLAN = "antigravity_f0_plan.csv"

ROSTER_FIELDS = ["hp", "level", "str", "mag", "dex", "spd", "lck", "def", "res", "weapon_name", "weapon_type",
                 "weapon_mt", "weapon_hit", "weapon_crit", "weapon_min_range", "weapon_max_range", "inventory_locked"]
ROSTER = {
    'pu_sargath': [58, 45, 34, 22, 32, 31, 28, 26, 24, 'Ur-Marduk', 'sword', 17, 95, 15, 1, 1, 1],
    'pu_enmet': [46, 45, 12, 39, 33, 32, 22, 16, 34, "Tzitzimitl's Corrosion", 'reason', 18, 92, 15, 1, 2, 1],
    'pu_tasme': [54, 45, 33, 10, 31, 36, 25, 24, 18, 'Bronze Axle-Pike', 'lance', 16, 90, 10, 1, 1, 1],
    'pu_bel_iddin': [68, 45, 32, 8, 25, 18, 24, 41, 22, 'Rampart-Aegis', 'lance', 16, 90, 5, 1, 1, 1],
    'pu_sirru': [48, 45, 31, 11, 38, 34, 26, 20, 19, 'Rain-String', 'bow', 15, 98, 20, 2, 3, 1],
    'pu_kadar': [62, 45, 40, 6, 28, 27, 22, 27, 14, 'Idol-Cleaver', 'axe', 20, 85, 20, 1, 1, 1],
    'pu_ilat': [44, 45, 14, 36, 30, 29, 32, 18, 39, 'Censer of Ash', 'faith', 12, 95, 5, 1, 2, 1],
    'pu_nashar': [38, 45, 9, 16, 28, 26, 38, 15, 24, 'The Unwritten Ledger', 'none', 0, 0, 0, 0, 0, 1],
}

ENEMY_COLS = ['enemy_id', 'name', 'role', 'col', 'row', 'hp', 'max_hp', 'atk', 'spd', 'def', 'res', 'weapon_name',
              'weapon_type', 'min_range', 'max_range', 'is_boss', 'death_quote', 'notes']
ENEMIES = [
    ['pe_quay_1', 'Battered Halberdier', 'Garrison Levy', 8, 13, 16, 36, 18, 6, 8, 4, 'Cracked Halberd', 'lance', 1, 1, 0, None, 'Wounded on the river line'],
    ['pe_quay_2', 'Span Watchman', 'Garrison Levy', 11, 13, 14, 36, 17, 7, 7, 4, 'Notched Spear', 'lance', 1, 1, 0, None, 'Covers the south approach to the span'],
    ['pe_quay_3', 'Quay Bowman', 'Garrison Archer', 14, 13, 12, 32, 16, 8, 5, 5, 'Damp Shortbow', 'bow', 2, 2, 0, None, 'Water-warped bowstring'],
    ['pe_span_guard', 'Span Shield-Levy', 'Garrison Guard', 11, 11, 21, 42, 19, 5, 11, 5, 'Dented Pike', 'lance', 1, 1, 0, None, 'Holds the north end of the aqueduct span'],
    ['pe_t1_west', 'Wounded Skirmisher', 'Garrison Levy', 6, 11, 13, 34, 17, 9, 6, 4, 'Worn Shortsword', 'sword', 1, 1, 0, None, 'Bleeding from the earlier breach'],
    ['pe_t1_east', 'Battered Pikeman', 'Garrison Levy', 18, 11, 15, 36, 18, 7, 7, 4, 'Rusty Spear', 'lance', 1, 1, 0, None, 'Guards the eastern garden approach'],
    ['pe_stair1_a', 'Stair 1 Warden', 'Garrison Guard', 15, 10, 17, 38, 19, 6, 9, 5, 'Chipped Halberd', 'lance', 1, 1, 0, None, 'Covers the lower switchback stair'],
    ['pe_stair1_b', 'Terrace Watchman', 'Garrison Levy', 17, 9, 15, 36, 17, 8, 7, 5, 'Worn Broadsword', 'sword', 1, 1, 0, None, 'Crowning Stair 1'],
    ['pe_t2_west', 'Wounded Axeman', 'Garrison Levy', 7, 8, 18, 40, 20, 6, 8, 3, 'Split Axe', 'axe', 1, 1, 0, None, 'Limping across the middle garden'],
    ['pe_stair2_a', 'Stair 2 Pikeman', 'Garrison Guard', 6, 7, 19, 38, 19, 7, 9, 5, 'Notched Pike', 'lance', 1, 1, 0, None, 'Covers the middle switchback stair'],
    ['pe_stair2_b', 'Upper Watch-Archer', 'Garrison Archer', 5, 6, 13, 32, 16, 9, 5, 5, 'Damp Shortbow', 'bow', 2, 2, 0, None, 'Crowning Stair 2'],
    ['pe_stair3_a', 'Temple Stair Warden', 'Garrison Guard', 15, 4, 20, 40, 20, 7, 10, 5, 'Worn Glaive', 'lance', 1, 1, 0, None, 'Covers the final stair to the temple'],
    ['pe_temple_w', 'Sanctuary Guard', 'Garrison Guard', 6, 3, 18, 38, 19, 7, 9, 6, 'Chipped Spear', 'lance', 1, 1, 0, None, 'Exhausted flank guard on the high terrace'],
    ['pe_temple_e', 'Sanctuary Guard', 'Garrison Guard', 12, 3, 17, 38, 19, 7, 9, 6, 'Chipped Spear', 'lance', 1, 1, 0, None, 'Exhausted flank guard on the high terrace'],
    ['pe_boss_cleric', 'High Cantor of Ur-Nashet', 'Temple Cleric', 9, 2, 26, 44, 11, 7, 5, 14, 'Cracked Prayer-Rod', 'faith', 1, 2, 1, 'As you wish, so it shall be.', 'Barely fights back; waits on the seize seal'],
]

# (sheet, old text, new text): whole-cell replacements, Antigravity's wording verbatim.
TEXT = [
    ("eras",
     "the founding crime; the demons the nobles borrow from are deposed city-patrons",
     "the founding crime; the demons the nobles borrow from are deposed city-patrons whose physical manifestations "
     "faded over centuries, leaving their weight in ancient structures and empty niches"),
    ("maps",
     "PROLOGUE. Breaks the map laws on purpose -- a flashback is a memory, and memories are unreliable in the direction "
     "of making you look stronger than you were. No permadeath, no dens, no requisition, no forge, one weapon each, no "
     "repair. The garrison is fatigued and not a threat. The living patron stands over the temple terrace, never moves, "
     "never attacks, has no health bar, and watches. It goes still only AFTER the image is rubble and the scribe writes "
     "-- you cannot write down a god that people can still see.",
     "PROLOGUE. Breaks the map laws on purpose -- a flashback is a memory, and memories are unreliable in the direction "
     "of making you look stronger than you were: your Lv45 warband wields locked legendary relics in an overwhelming "
     "rout against 15 wounded, exhausted garrison defenders covering the chokepoints. No permadeath, no dens, no "
     "requisition, no forge, one locked weapon each, no repair. The boss is an exhausted Temple Cleric on the seize "
     "seal who barely fights back ('As you wish, so it shall be.'). The patron's monumental winged-bull image dominates "
     "the temple terrace while the living patron watches overhead -- motionless, untargetable, no health bar. Physical "
     "manifestation fades only AFTER the image is rubble and the scribe writes: you cannot bind a god whose monument "
     "still stands, though the empty plinth and its shadow still cover the valley."),
    ("prologue_structures",
     "no defence, no retaliation, cannot be one-shot by anyone; every unit must walk up and hit it",
     "winged-bull demon monument; no defence, no retaliation, cannot be one-shot by anyone; every unit must walk up "
     "and hit it"),
    ("prologue_structures",
     "cannot write down a god that people can still see, and the player cannot be told what a god is",
     "cannot write down a god whose monument still stands, and the player cannot be told what a god is"),
]


def main(apply: bool) -> None:
    wb = openpyxl.load_workbook(WB)
    plan = []  # (sheet, cell, field, old, new)

    def put(ws, r, c, field, new):
        cell = ws.cell(row=r, column=c)
        if cell.value != new:
            plan.append((ws.title, cell.coordinate, field, cell.value, new))
            cell.value = new

    # prologue_roster: add any missing columns, then set the F0 rows.
    ws = wb["prologue_roster"]
    hdr = [c.value for c in ws[1]]
    for f in ROSTER_FIELDS:
        if f not in hdr:
            hdr.append(f)
            put(ws, 1, len(hdr), "(header)", f)
    col = {h: i + 1 for i, h in enumerate(hdr)}
    seen = set()
    for r in range(2, ws.max_row + 1):
        pid = ws.cell(row=r, column=col["punit_id"]).value
        if pid in ROSTER:
            if ws.cell(row=r, column=col["flashback_id"]).value != "fb_f0":
                sys.exit(f"{pid} is not an fb_f0 row; refusing")
            seen.add(pid)
            for f, v in zip(ROSTER_FIELDS, ROSTER[pid]):
                put(ws, r, col[f], f"{pid}.{f}", v)
    if seen != set(ROSTER):
        sys.exit(f"missing roster rows: {sorted(set(ROSTER) - seen)}")

    # prologue_enemies: create or rewrite, placed right after prologue_structures.
    if "prologue_enemies" not in wb.sheetnames:
        wb.create_sheet("prologue_enemies", wb.sheetnames.index("prologue_structures") + 1)
        plan.append(("prologue_enemies", "-", "(new sheet)", None, f"{len(ENEMIES)} rows"))
    ws = wb["prologue_enemies"]
    for c, h in enumerate(ENEMY_COLS, 1):
        put(ws, 1, c, "(header)", h)
    for r, row in enumerate(ENEMIES, 2):
        for c, v in enumerate(row, 1):
            put(ws, r, c, f"{row[0]}.{ENEMY_COLS[c - 1]}", v)
    if ws.max_row > len(ENEMIES) + 1:
        sys.exit("prologue_enemies has extra rows; refusing to guess which to keep")

    # Lore text: each old (or already-new) string must be in exactly one cell.
    for sheet, old, new in TEXT:
        ws = wb[sheet]
        hits = [c for row in ws.iter_rows() for c in row if c.value in (old, new)]
        if len(hits) != 1:
            sys.exit(f"{sheet}: expected 1 cell matching, found {len(hits)}: {old[:60]!r}")
        if hits[0].value == old:
            plan.append((sheet, hits[0].coordinate, "(text)", old, new))
            hits[0].value = new

    with open(PLAN, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["sheet", "cell", "field", "old", "new"])
        w.writerows(plan)
    print(f"{len(plan):,} changes -> {PLAN}")
    if apply:
        wb.save(WB)
        print(f"applied to {WB}")
    else:
        print("dry run: workbook not written (pass --apply)")


if __name__ == "__main__":
    main("--apply" in sys.argv)
