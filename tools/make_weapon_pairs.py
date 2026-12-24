"""Writes docs/design/WEAPON_PAIRS.md: which weapon and which class goes with each pair of weapon skills, read from game/data.
Run it after exporting the data. Names are Nick's (story ledger, Q382); ? is open."""
import json

ARTS = {'sword': 'Sword', 'lance': 'Lance', 'axe': 'Axe', 'bow': 'Bow', 'brawl': 'Gauntlet', 'reason': 'Tome', 'faith': 'Rite'}
A = list(ARTS)
PAIRS = [(a, b) for i, a in enumerate(A) for b in A[i + 1:]]


def table(name):
    return json.load(open(f'game/data/{name}.json', encoding='utf8'))


weapons, classes = {}, {}
for w in table('weapons'):
    if w.get('req_arts'):
        weapons.setdefault(frozenset(w['req_arts'].split('|')), []).append(w['name'])
for c in table('classes'):
    if c.get('art_primary') in ARTS and c.get('art_secondary') in ARTS:
        classes.setdefault(frozenset((c['art_primary'], c['art_secondary'])), []).append(c['name'])


def grid(d):
    out = '| | ' + ' | '.join(ARTS[b] for b in A[1:]) + ' |\n|---|' + '---|' * 6 + '\n'
    for i, a in enumerate(A[:-1]):
        cells = ['·' if j <= i else ' / '.join(d.get(frozenset((a, b)), ['**?**'])) for j, b in enumerate(A) if j > 0]
        out += f'| **{ARTS[a]}** | ' + ' | '.join(cells) + ' |\n'
    return out


def gaps(have, lack):
    return ', '.join(f'{ARTS[a]} + {ARTS[b]}' for a, b in PAIRS
                     if (frozenset((a, b)) in weapons) == have and (frozenset((a, b)) in classes) == lack) or 'none'


open('docs/design/WEAPON_PAIRS.md', 'w', encoding='utf8').write(f'''# Weapon pairs

Nick, 2026-12-24: "let's create a quick matrix showing weapon by weapon combinations so we can name each (including what we
already have), then we'll do a matrix of classes based on weapon x weapon mastery". Names are Nick's; **?** is open.
Generated from the workbook by `tools/make_weapon_pairs.py`; add weapons in `tools/canon_edits/weapon_pairs.py`.

## Weapons that need both skills ({len(weapons)} of {len(PAIRS)} pairs)

{grid(weapons)}
## Classes that have both skills ({len(classes)} of {len(PAIRS)} pairs)

{grid(classes)}
## Gaps

- **A class, but no weapon for it:** {gaps(False, True)}.
- **A weapon, but no class for it:** {gaps(True, False)}.
- **Neither yet:** {gaps(False, False)}.
''')
print(open('docs/design/WEAPON_PAIRS.md', encoding='utf8').read())
