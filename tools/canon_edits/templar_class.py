"""A Templar class: lance + faith. 2026-12-19, Nick's decision.

Nick (story ledger, the answer to Q239): "Create Templar for lance + faith, lots of faith users is fine, players need
to heal somehow." On an Assembly run Ricberta becomes one (Q238: "Ricberta becomes a Templar/holy knight without
Sigrun").

- classes gets cls_templar, after cls_billman. Hybrid tier, like the other two-art classes (Ferryman axe + faith,
  Pardoner bow + faith); certified from Trained (lance), so any lance unit can take it at level 15.
- Drafted guesses, recorded in its note: infantry movement (every hybrid walks), no signature skill and no class
  ability, and no unlock map, so it opens at level 15 like an order class. Which order's knights and where the class
  opens wait on Q239.
- It doesn't heal. The game has no heal action; faith is an attack art.
Reverse: delete the cls_templar row."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['classes']
hdr = [c.value for c in ws[1]]
ids = [ws.cell(row=r, column=1).value for r in range(1, ws.max_row + 1)]
if 'cls_templar' in ids:
    raise SystemExit('cls_templar already exists')
at = ids.index('cls_billman') + 2          # the row after Billman (1-based)
ws.insert_rows(at)
row = {
    'class_id': 'cls_templar', 'name': 'Templar', 'tier': 'hybrid', 'art_primary': 'lance', 'art_secondary': 'faith',
    'movement': 'infantry', 'promotes_from': 'cls_tr_lance', 'provenance': 'setting-new',
    'notes': ("ADDED 2026-12-19 (Nick, story ledger Q239: 'Create Templar for lance + faith, lots of faith users is "
              "fine, players need to heal somehow'). The holy knight: on an Assembly run Ricberta becomes one, a "
              "celibate knight (Q238, Q239). DRAFTED, to confirm: hybrid tier, infantry movement, no signature skill, "
              "no unlock map (open at lv15 like an order class). TK: which faith's knights, and where the class "
              "opens (Q239). Does not heal: the game has no heal action; faith is an attack art."),
}
for k, v in row.items():
    ws.cell(row=at, column=hdr.index(k) + 1).value = v
wb.save('canon.xlsx')
