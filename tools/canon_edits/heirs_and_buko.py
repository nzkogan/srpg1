"""The signs of an heir, Jost's and Maren's pasts, the war, Buko and the Dove Colony. 2026-12-27, Nick (story ledger,
Q386 to Q435). Re-runnable: text is added once.
- units.history for Jost, Maren, Ricberta and the Avatar; notes on the sword, the two eras' public facts, Pintra, the towns.
- set_buko; npc_ricberta_mother; four scenes for ch_p_karkadann (Buko and the way home, only with Ricberta; Jost's words, only
  with Jost; the shining bird, only if the beast is slain, by the new column scenes.depends_on_named).
- The Venerated's wound and hiding place are NOT here: TRUTH.md keeps those answers out of the game's data.
Reverse: take out the text marked "NICK, ledger Q386" to "Q435", and delete the settlement, the npc, the four scenes and the column."""
import os
import re

import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')


def head(ws):
    return [c.value for c in ws[1]]


def ids(ws):
    return [ws.cell(row=r, column=1).value for r in range(1, ws.max_row + 1)]


def put(tab, row, after=None):
    """Sets a row's cells, adding the row after `after` (or after the last id) when it isn't there."""
    ws = wb[tab]
    hdr, have = head(ws), ids(ws)
    key = row[hdr[0]]
    if key in have:
        at = have.index(key) + 1
    else:
        at = (have.index(after) if after else max(i for i, v in enumerate(have) if v)) + 2
        ws.insert_rows(at)
        for c in range(1, ws.max_column + 1):
            ws.cell(at, c)._style = ws.cell(at - 1, c)._style
    for k, v in row.items():
        ws.cell(row=at, column=hdr.index(k) + 1).value = v


def add(tab, key, col, text):
    """Adds text to the end of a cell, once."""
    ws = wb[tab]
    cell = ws.cell(row=ids(ws).index(key) + 1, column=head(ws).index(col) + 1)
    old = str(cell.value or '')
    if text not in old:
        cell.value = (old + ' ' + text).strip()


# ---- people
add('units', 'u_jost', 'history', (
    'NICK (story ledger): "Jost is a bastard whose mother died when he was a teenager, he fell in with a street gang to '
    'survive" (Q394). His father is Duke Ebon Landic of Nikaia (Q395, Q396). "The Duke wants him dead once he learns he\'s '
    'still alive"; "Jost had a crush on Maren" (Q396). "Jost was caught stealing and Maren\'s gang distracted the constable so '
    'he could get away; Maren forgot but Jost did not" (Q397). As a child he met "The Karkadann, Jost flees" (Q416).'))
add('units', 'u_maren', 'history', (
    'NICK (story ledger): "The rest of her gang was hanged and she was sent to live at a temple so she could avoid a life of '
    'prostitution" (Q398). "Her grandfather was the disgraced baron of Anthe" (Q399), Lord Linzer Jocun (renamed, Q406), who '
    '"Disagreed with the Kaisiarean king about the Venerated One" (Q400).'))
add('units', 'u_ricberta', 'history', (
    'NICK (story ledger): "Ricberta saw comrades in arms forced to do war crimes, and her family was pushed by taxes to live '
    'in poverty, and her father died" (Q234). He was a blacksmith (Q384); her mother kept his hammer, "she refused to sell '
    'it" (Q385). Home is Buko, a village on the grain road, where her mother is sick with the plague (Q419, Q420, Q424).'))
add('units', 'u_avatar', 'history', (
    '"The sacred amulet is a ring he wears that was a nose ring in a small statue of Haagenti; he found it in the monastery '
    'as a teen" (Q412). The old monk "simply smiled and said \'it suits you\'" (Q413). In the stars the Avatar sees "That simply '
    'believing things is powerful, irrespective of their truth, self-fulfilling zodiac style" (Q414).'))
put('npcs', {'npc_id': 'npc_ricberta_mother', 'name': "Ricberta's mother", 'role': "Ricberta's family", 'act1': 'yes',
             'act2': 'no', 'act3': 'no', 'canon_dependent': 'no',
             'notes': 'a blacksmith\'s widow in Buko, sick with the plague (NICK, ledger Q385, Q419 to Q424). No name yet.'})

# ---- places
put('settlements', {'settlement_id': 'set_buko', 'name': 'Buko', 'polity_id': 'pol_diadem', 'status': 'living',
                    'region_id': 'rgn_center',
                    'notes': 'NICK (story ledger): "a village on the grain road" (after Q419), Ricberta\'s home; "many were hit '
                             'by the plague there" (Q420)'}, after='set_kindra')
add('settlements', 'set_nikaia', 'notes', '(NICK, ledger Q395, Q396: Ebon Landic is its Duke, and Jost\'s father)')
add('settlements', 'set_anthe', 'notes', "(NICK, ledger Q399, Q406: Lord Linzer Jocun, Maren's grandfather, was its baron)")
add('settlements', 'set_sardeis', 'notes', (
    '(NICK, ledger Q408: destroyed by "An alliance of religious members of the diadem and the assembly")'))

# ---- the old war, the heir, the sword
add('eras', 'era_war', 'what_happened', (
    'NICK (story ledger): the alliance that destroyed Sardeis broke because "The assembly wanted to elect the victorious '
    'military leader to run the state, the diadem wanted the status quo" (Q409). He was Hector Braso (Q410). "Braso wanted to '
    'sign a treaty halfway through the war; he was assasinated by motivated arms dealers and his fail son continued the war '
    'for another 20 years" (Q411)'))
add('sects', 'sect_march', 'notes', (
    'NICK (story ledger): its saint Pintra is the disciple the Venerated "supposedly" saved with his own blood (Q387, Q388).'))
add('weapons', 'wpn_reliquary_sword', 'notes', (
    'The relic: "it is the crystallized form of blood taken from the Venerated, transformed by the enlightened one" (NICK, '
    'ledger Q386).'))
claim = wb['the_claimant']
POINT = 'The signs of an heir'
if POINT not in ids(claim):
    claim.insert_rows(9)
    for c, v in enumerate([POINT, 'NICK (story ledger Q389 to Q393)', (
            '"Noble birth but owns no land; survived an encounter with an invincible beast as a child; was provided a sacred '
            'amulet; received a vision from the holy land; eyes that know the stars" (Q392). The Venerated gave them "in one of '
            'their gospels before disappearing, the Enlightened One has those signs" (Q391), so an apostle gave him the blood '
            '(Q389, Q390). Also "The Avatar and the other folks we\'ve indicated" (Q393; read as Jost and Maren, unconfirmed).')], 1):
        claim.cell(9, c).value = v
        claim.cell(9, c)._style = claim.cell(8, c)._style

# ---- the Dove Colony
put('chapters', {'chapter_id': 'ch_p_karkadann', 'story_job': (
    'NICK (ledger Q417 to Q435): the company comes for "An herb that treats the plague", for Ricberta\'s mother in Buko. A '
    'traveling merchant brings the news; the paralogue "starts from checking in on her mom". Jost faces the beast he fled as '
    'a child. Hedron knows the herb, silkroot (Q426), then Jost knows where it grows (Q425). Silkroot works: "Her mother is cured" (Q430). OPEN: who knows when either is missing. "The '
    'plague will be cured by synthetic replication, the Avatar pockets extra" (Q431); OPEN: who works out how (Q433). "the '
    'map ends once they get the root and the Avatar and Ricberta escape or the monster is slain" (Q434). If slain, "the doves unite into one brilliant shining bird and flies away" (Q435).')})
ws = wb['scenes']
if 'depends_on_named' not in head(ws):
    ws.cell(1, len(head(ws)) + 1).value = 'depends_on_named'
put('scenes', {'scene_id': 'sc_p_karkadann', 'depends_on_named': 'nmd_karkadann=alive'})
put('scenes', {'scene_id': 'sc_p_karkadann_bird', 'chapter_id': 'ch_p_karkadann', 'type': 'post-battle',
               'depends_on_named': 'nmd_karkadann=slain',
               'summary': 'The Karkadann is slain, and the doves unite into one brilliant shining bird.', 'status': 'drafted'},
    after='sc_p_karkadann')
put('scenes', {'scene_id': 'sc_p_karkadann_buko', 'chapter_id': 'ch_p_karkadann', 'type': 'pre-battle',
               'speaker_ids': 'u_ricberta|npc_ricberta_mother|u_hedron|u_avatar|u_jost', 'depends_on_units': 'u_ricberta',
               'summary': 'A traveling merchant says many in Buko were hit by the plague. Ricberta checks in on her mother, who '
                          'is sick too.', 'status': 'drafted'}, after='sc_d03_post')
put('scenes', {'scene_id': 'sc_p_karkadann_jost', 'chapter_id': 'ch_p_karkadann', 'type': 'pre-battle',
               'speaker_ids': 'u_jost', 'depends_on_units': 'u_jost',
               'summary': 'Jost, who fled the Karkadann as a child, speaks to it.', 'status': 'drafted'},
    after='sc_p_karkadann_pre')
put('scenes', {'scene_id': 'sc_p_karkadann_home', 'chapter_id': 'ch_p_karkadann', 'type': 'post-battle',
               'speaker_ids': 'u_ricberta|npc_ricberta_mother', 'depends_on_units': 'u_ricberta',
               'summary': 'Ricberta brings the silkroot home, and her mother is cured.', 'status': 'drafted'},
    after='sc_p_karkadann_jost')
put('scenes', {'scene_id': 'sc_p_karkadann_pre', 'speaker_ids': 'u_avatar|u_tancred'})
for sid in ('sc_p_karkadann_buko', 'sc_p_karkadann_pre', 'sc_p_karkadann_jost', 'sc_p_karkadann_home',
            'sc_p_karkadann_bird'):
    path = f'game/dialogue/{sid}.txt'
    if os.path.exists(path):
        body = [l for l in open(path, encoding='utf-8').read().split('\n') if l.strip() and not l.startswith('#')]
        put('scenes', {'scene_id': sid, 'word_count': sum(len(re.sub(r'^[^:>]*:\s*|^>\s*', '', l).split()) for l in body)})
wb.save('canon.xlsx')
