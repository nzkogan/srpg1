"""Pass and zone of control, by class (classes.movement_skill). 2026-12-31, Nick's decisions.

Every unit blocks its tile to the other side ("The former", to "Does everyone block the square they stand on, with armor
also controlling the squares around it"). Pass: "Your list is fine except jaguar knights, that would make them especially
dangerous", then "Give jaguar knights pass". Zone: "I think heavy armored units get zone of control as a special passive
skill, balances my natural bias for dodge tanks". Which classes count as heavy armor is a guess (the certified classes that
move as armor). See docs/design/BLOCKING_DESIGN.md. Safe to run twice. Reverse: delete the movement_skill column."""
import openpyxl

SKILLS = {
    "pass": ["grappler", "cestus", "monk", "ash_ascetic", "toa", "thief", "assassin", "trickster", "jaguar_knight"],
    "zone": ["sentinel", "general", "housecarl", "pavisier", "war_monk", "baron", "great_shield", "immortal"],
}
wb = openpyxl.load_workbook("canon.xlsx")
ws = wb["classes"]
head = [c.value for c in ws[1]]
col = head.index("movement_skill") + 1 if "movement_skill" in head else len(head) + 1
ws.cell(row=1, column=col).value = "movement_skill"
ws.cell(row=1, column=col)._style = ws.cell(row=1, column=1)._style
rows = {ws.cell(row=r, column=1).value: r for r in range(2, ws.max_row + 1)}
for skill, classes in SKILLS.items():
    for c in classes:
        ws.cell(row=rows["cls_" + c], column=col).value = skill
wb.save("canon.xlsx")
