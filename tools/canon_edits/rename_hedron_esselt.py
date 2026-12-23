"""Kheldar -> Hedron, and the desert city Kesh -> Esselt (Nick, 2026-12-23, ledger Q336 and Q337).

Kheldar is the real name of Silk, the spy in Eddings' Belgariad; Kesh is Feist's desert empire. Ids are renamed too
(u_kheldar -> u_hedron, sup_kheldar_* -> sup_hedron_*, set_kesh -> set_esselt); game/scripts/save_game.gd upgrades old
saves. Kest the thief is a different name and stays. The story ledger is Nick's words and is not touched, nor is its
frozen archive. Run from the repo root; it rewrites canon.xlsx and every other text file, and renames files."""
import openpyxl, os, re, subprocess

RULES = [(r'KHELDAR', 'HEDRON'), (r'Kheldar', 'Hedron'), (r'kheldar', 'hedron'),
         (r'\bKesh\b', 'Esselt'), (r'\bset_kesh\b', 'set_esselt')]
SKIP = ('tools/canon_edits/', 'docs/story/LEDGER', 'docs/briefs/', 'docs/story/CANON.md', 'game/scripts/save_game.gd',
        'game/tests/test_save')
BINARY = ('.xlsx', '.db', '.png', '.glb', '.import')

def apply(text):
    for a, b in RULES:
        text = re.sub(a, b, text)
    return text

wb = openpyxl.load_workbook('canon.xlsx')
n_cells = 0
for ws in wb.worksheets:
    for row in ws.iter_rows():
        for c in row:
            if isinstance(c.value, str) and apply(c.value) != c.value:
                c.value = apply(c.value); n_cells += 1
wb.save('canon.xlsx')

files = [f for f in subprocess.run(['git', 'ls-files'], capture_output=True, text=True).stdout.split('\n')
         if f and os.path.isfile(f) and not f.startswith(SKIP)]
n_files = 0
for f in files:
    if f.endswith(BINARY):
        continue
    try:
        t = open(f, encoding='utf-8', newline='').read()
    except UnicodeDecodeError:
        continue
    if apply(t) != t:
        open(f, 'w', encoding='utf-8', newline='').write(apply(t)); n_files += 1
for f in files:
    if apply(f) != f:
        subprocess.run(['git', 'mv', f, apply(f)], check=True)
print(n_cells, 'cells,', n_files, 'files')
