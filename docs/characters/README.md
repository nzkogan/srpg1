# Character sheets

One sheet per character, for briefing portraits: what canon says, how they look (yours to write), review notes, and a
prompt for an image model. Regenerate with `python3 tools/make_character_sheets.py` after canon changes; the Look
and Review notes sections are kept. The flipbook (`flipbooks/characters.html`) shows the same canon facts with
stats and growths.

## Prompting an image model with these

- **Attach the style reference every time.** One of Erin's paintings, the same one for the whole cast, so the
  portraits come out as a set. The prompt says to take the style only, not the subject or composition.
- **One character per request, generated fresh.** Editing an earlier image keeps its composition and its mistakes
  (the same thing was found with maps: see `PROJECT_HANDOFF.md`).
- **Once a portrait is right, attach it as a second reference** when making that character's other images (a
  battle sprite, a scene), so the face and clothes stay the same.
- **Write the Look in plain sentences.** Image models follow a described person better than a list of keywords.
- **Save the keeper** as `game/art/portraits/<id>.png`; the game and the flipbook pick it up (re-run
  `python3 tools/make_flipbooks.py` for the flipbook).

## The cast

### Diadem
- [Jost](u_jost.md) · Trained (axe) · *Look not filled in*
- [Emmerich](u_emmerich.md) · Trained (reason) · *Look not filled in*
- [Sigrun](u_sigrun.md) · Vitez · *Look not filled in*
- [Waldrada](u_waldrada.md) · Trained (lance) · *Look not filled in*
- [Tancred](u_tancred.md) · Trained (bow) · *Look not filled in*
- [Kest](u_kest.md) · Footpad · *Look not filled in*

### Assembly
- [Maren](u_maren.md) · Trained (faith) · *Look not filled in*
- [Brandt](u_brandt.md) · Trained (lance) · *Look not filled in*
- [Solveig](u_solveig.md) · Trained (lance) · *Look not filled in*
- [Gunnar](u_gunnar.md) · Bounty hunter · *Look not filled in*
- [Edda](u_edda.md) · Skald · *Look not filled in*
- [Anselm](u_anselm.md) · Martyr · *Look not filled in*

### Both routes
- [Avatar](u_avatar.md) · Strategist · *Look not filled in*
- [Ricberta](u_ricberta.md) · Trained (lance) · *Look not filled in*
- [Hedron](u_hedron.md) · Factor · *Look not filled in*
- [Rinsa](u_rinsa.md) · Sapper · *Look not filled in*
- [Ozun](u_ozun.md) · Axe knight · *Look not filled in*

### Veterans
- [Dietmar](u_dietmar.md) · Paladin · *Look not filled in*
- [Torvald](u_torvald.md) · Axe knight · *Look not filled in*

### Guests
- [Alexia](gst_alexia.md) · Trained (faith) · *Look not filled in*
- [Wolfram](gst_qm_a.md) · Quartermaster · *Look not filled in*
- [Hildegund](gst_qm_b.md) · Quartermaster · *Look not filled in*

### Prologue cast
- [Sargath](pu_sargath.md) · King · *Look not filled in*
- [Enmet](pu_enmet.md) · The wall-breaker · *Look not filled in*
- [Tasme](pu_tasme.md) · Chariot · *Look not filled in*
- [Bel-Iddin](pu_bel_iddin.md) · Shield-bearer · *Look not filled in*
- [Sirru](pu_sirru.md) · Archer · *Look not filled in*
- [Kadar](pu_kadar.md) · Axe · *Look not filled in*
- [Ilat](pu_ilat.md) · Priestess · *Look not filled in*
- [Nashar](pu_nashar.md) · The scribe · *Look not filled in*
- [Hadda](pu_f1_hadda.md) · Reed-captain of the quarter's watch · *Look not filled in*
- [Zimri](pu_f1_zimri.md) · Door-warden of the scriptorium · *Look not filled in*
- [Nuru](pu_f1_nuru.md) · A roof-watcher with a short bow · *Look not filled in*
- [Abil](pu_f1_abil.md) · A porter who carries the reed bundles · *Look not filled in*
- [Sinna](pu_f1_sinna.md) · A temple singer who sat with the copyists · *Look not filled in*
- [Valeria](pu_f2_valeria.md) · The last bishop of the court · *Look not filled in*
- [Corvin](pu_f2_corvin.md) · Captain of the court's guard · *Look not filled in*
- [Decimus](pu_f2_decimus.md) · A veteran of the legions' last levy · *Look not filled in*
- [Lucan](pu_f2_lucan.md) · An archer of the dais · *Look not filled in*
- [Ianthe](pu_f2_ianthe.md) · The court's archivist, who can read the old rites · *Look not filled in*
- [Sabinus](pu_f2_sabinus.md) · A doorward · *Look not filled in*
