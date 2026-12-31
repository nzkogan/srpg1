"""Kest's scene (sc_d02_post): Ricberta as a speaker, and the word count, after Nick's lines went in (story ledger, Q446, Q463 to Q465, Q469 to Q471). 2026-12-31.
Re-runnable: run it again when the scene changes. Reverse: speaker_ids was u_avatar|u_kest; the count follows the script."""
import re

import openpyxl

wb = openpyxl.load_workbook('canon.xlsx')
ws = wb['scenes']
h = {c.value: c.column for c in ws[1] if c.value}
r = next(r for r in range(2, ws.max_row + 1) if ws.cell(r, h['scene_id']).value == 'sc_d02_post')
lines = [l for l in open('game/dialogue/sc_d02_post.txt', encoding='utf-8').read().split('\n') if l.strip() and not l.startswith('#')]
ws.cell(r, h['word_count']).value = sum(len(re.sub(r'^[^:>]*:\s*|^>\s*', '', l).split()) for l in lines)
ws.cell(r, h['speaker_ids']).value = 'u_avatar|u_kest|u_ricberta'
wb.save('canon.xlsx')
