"""The grain road (map_d03): room for ten, and who the bandits work for. 2026-12-24, Nick (story ledger, Q366):
"Bandits hired by the Tigers to stop the wagons; we may also need more units to join the Avatar, three wagons is a lot to
protect for the current company".
- deploy_slots 8 -> 10, so nobody in the company sits out; the scene's default party adds Emmerich.
- Measured with autoplay_run (20 seeds): 8, 9 or 10 people win 19 or 20 of 20 and usually lose the west wagon; without
  Dietmar all three win 0 of 20. More people don't fix that; who else joins is Nick's (Q367).
Reverse: deploy_slots back to 8, and take u_emmerich out of game/scenes/map_d03.tscn."""
import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
for tab, key, vals in (
        ('maps', 'map_d03', {'deploy_slots': 10}),
        ('chapters', 'ch_d03', {'story_job': 'NICK (ledger Q366): bandits hired by the Tigers wait on the road to stop the wagons. DRAFTED: what feeding the '
                                             'capital costs the villages along the way. Jost and Tancred join; the first escort.'})):
    ws = wb[tab]
    h = {c.value: c.column for c in ws[1] if c.value}
    r = next(r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value == key)
    for k, v in vals.items():
        ws.cell(r, h[k]).value = v
wb.save('canon.xlsx')
