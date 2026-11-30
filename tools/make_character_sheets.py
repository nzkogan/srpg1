#!/usr/bin/env python3
"""Writes docs/characters/<id>.md, one sheet per character, and docs/characters/README.md (the index and how to
prompt an image model with them). Built from the exported canon through the character flipbook's data.

    python3 tools/make_character_sheets.py

Each sheet has three kinds of section:
- "From canon": regenerated every run; change canon, not the sheet.
- "Look" and "Review notes": Nick's. Everything between their <!-- ...:start --> and <!-- ...:end --> markers is kept
  as it is when the sheets are regenerated.
- "Portrait prompt": regenerated from the two above. Lines still marked DRAFTED in Look are guesses from canon; a
  blank line is left out of the prompt.
"""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from flipbook_characters import build_characters  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs" / "characters"

BUILD = {"Bruiser": "thick through the shoulders, built to take a hit", "Armor": "heavy-set, slow, planted",
         "Cavalry": "long-legged and light, a rider's frame", "Flier": "light and quick",
         "Archer": "lean, with steady hands", "Mage": "slight", "Healer": "slight and steady",
         "Frail and lucky": "small and quick", "Veteran": "seasoned, past their first youth, still strong",
         "Avatar": "unremarkable, even"}
MOVE = {"riding": "on horseback, the horse part of the picture", "flying": "with their flying mount",
        "armor": "in heavy armor", "infantry": "on foot"}
ROUTE = {"diadem": "the Diadem: a small, dry, damaged crowned state after the plague; late-imperial church; Balkan "
                   "medieval dress, worn and mended",
         "assembly": "the Assembly: the Drowned March, flooded country under an elected government of great houses "
                     "that may have lost its quorum to the plague; damp-weather clothing",
         "both": "either route", None: "the prologue's lost city, eight hundred years before the game: Ur-Nashet"}
TRAINED = {"sword": "sword fighter", "lance": "lance-bearer", "axe": "axe fighter", "bow": "archer",
           "brawl": "brawler", "reason": "scholar who works magic", "faith": "cleric"}
ELEMENT_COLOUR = {"fire": "a warm red accent", "water": "a cool blue-grey accent", "earth": "an ochre and olive accent",
                  "air": "a pale, washed-out accent"}
LOOK_FIELDS = ["Presents as", "Age", "Build", "Face and hair", "Clothes", "Signature item", "Colours", "Avoid"]

STYLE = ("Use the attached painting only as a style reference: its brushwork, its flat planes of colour and its "
         "muted, warm palette, in the manner of a Cézanne-influenced acrylic painter. Do not copy its subject or "
         "composition.")
FRAME = ("Half-length portrait, three-quarter view, eyes toward the viewer, against a plain painted background. "
         "Grounded, practical clothing that has been worn and repaired; no fantasy armour flourishes, no anime or "
         "comic styling, no glossy rendering. No text, no border, no signature. Portrait orientation, 4:5.")


def section(text, name):
    m = re.search(rf"<!-- {name}:start -->\n(.*?)<!-- {name}:end -->", text, re.S)
    return m.group(1) if m else None


def default_look(c):
    """Look lines drafted from canon, each marked DRAFTED so they read as guesses."""
    lines = {f: "" for f in LOOK_FIELDS}
    if c.get("growth"):
        lines["Build"] = BUILD.get(c["growth"]["profile"], "") + " (DRAFTED from the growth profile)"
    if c.get("weapon"):
        lines["Signature item"] = f"an {c['weapon']['name'].lower()} (DRAFTED: the starting weapon)"
    elif c["cls"]["name"]:
        lines["Signature item"] = f"what a {c['cls']['name'].lower()} carries (DRAFTED)"
    if c.get("birth"):
        lines["Colours"] = f"{ELEMENT_COLOUR.get(c['birth']['element'], 'muted')} (DRAFTED from the sign's {c['birth']['element']})"
    return "\n".join(f"- {f}: {v}".rstrip() for f, v in lines.items()) + "\n"


def look_values(look):
    out = {}
    for line in look.splitlines():
        m = re.match(r"-\s*([^:]+):\s*(.*)", line)
        if m:
            out[m.group(1).strip()] = re.sub(r"\s*\(DRAFTED[^)]*\)", "", m.group(2)).strip()
    return out


def canon_lines(c):
    L = []
    cl = c["cls"]
    if c["kind"] == "prologue":
        L.append(f"- Role: {c.get('role')}. In the prologue's battle: {c.get('does')}.")
        if c.get("ancestor"):
            L.append(f"- Ancestor of {c['ancestor']}.")
    else:
        L.append(f"- Class: {cl['name']} ({cl['tier']}), {cl['movement']}"
                 + (f", arts: {', '.join(cl['arts'])}" if cl["arts"] else ", no weapon art") + ".")
    if c["kind"] == "unit":
        L.append(f"- Route: {c['route']}" + (" (a veteran who starts strong)" if c["status"] == "jagen" else "") + ".")
        if c.get("join"):
            L.append(f"- Joins at {c['join']['title']} (Act {c['join']['act']}"
                     + (f", {c['join']['route']}" if c["join"].get("route") else "") + ")"
                     + (f": {c['joinHow']}" if c.get("joinHow") not in (None, "start", "auto") else "") + ".")
    if c.get("weapon"):
        L.append(f"- Starting weapon: {c['weapon']['name']}.")
    if c.get("level") and c.get("stats"):
        st = ", ".join(f"{k.upper()} {v}" for k, v in c["stats"].items())
        L.append(f"- Level {c['level']}: {st}.")
    if c.get("growth"):
        g = c["growth"]
        top = sorted(g["rates"].items(), key=lambda kv: -kv[1])[:3]
        L.append(f"- Grows as: {g['profile']} (best: {', '.join(f'{k.upper()} {v}%' for k, v in top)}).")
    b = c.get("birth")
    if b:
        L.append(f"- Born under {b['sign']}, day {b['day']} ({b['element']}, {b['season']}). Virtue: {b['virtue']}. "
                 f"Failing: {b['failure']}.")
        if b.get("blessing") and b.get("curse"):
            L.append(f"- Boon: {b['blessing']['name']} ({b['blessing']['chance']}%), {b['blessing']['desc']} "
                     f"Bane: {b['curse']['name']} ({b['curse']['chance']}%), {b['curse']['desc']}")
    if c.get("defection"):
        d = c["defection"]
        L.append(f"- Can leave the company ({d['act']}): {d['trigger']}.")
    if c.get("deputy"):
        L.append("- A candidate for deputy.")
    if c.get("venerated"):
        L.append("- A candidate for the Venerated.")
    if c.get("supports"):
        L.append(f"- Supports with {len(c['supports'])}: {', '.join(s['name'] for s in c['supports'])}.")
    if c.get("note"):
        L.append(f"- Canon note: {c['note']}")
    L.append(f"- Setting: {ROUTE.get(c.get('route'), ROUTE[None]) if c['kind'] != 'guest' else 'a guest of the company'}.")
    return "\n".join(L)


def article(words):
    return ("an " if words[:1].lower() in "aeiou" else "a ") + words


def role_words(c):
    """A plain few words for who they are. Only short canon roles are used: notes can carry design shorthand and
    references to other works, which never belong in an image prompt."""
    if c.get("role"):
        r = c["role"].split(";")[0].strip()
        r = TRAINED.get(r, {"chariot": "charioteer"}.get(r, r))
        return r if r.startswith(("the ", "a ", "an ")) else article(r)
    first = (c.get("note") or "").split(";")[0].strip()
    if first and len(first) <= 32 and first == first.lower() and ":" not in first:
        return article(first)
    cl = c["cls"]
    if cl["tier"] == "trained" and cl["arts"]:
        return article(TRAINED.get(cl["arts"][0], "soldier"))
    return article(cl["name"].lower())


def prompt(c, look):
    v = look_values(look)
    who = c["name"]
    desc = []
    if v.get("Presents as") or v.get("Age"):
        desc.append(" ".join(x for x in (v.get("Presents as"), v.get("Age")) if x))
    subject = f"{who}, {desc[0] + ', ' if desc else ''}{role_words(c)}"
    parts = [STYLE, f"Paint {subject}."]
    for f, lead in (("Build", "Build: "), ("Face and hair", "Face and hair: "), ("Clothes", "Clothes: "),
                    ("Signature item", "Holding "), ("Colours", "Colours: ")):
        if v.get(f):
            parts.append(lead + v[f].rstrip(".") + ".")
    parts.append(f"Shown {MOVE.get(c['cls']['movement'], 'on foot')}." if c["cls"]["movement"] in ("riding", "flying") else "")
    parts.append(FRAME)
    if v.get("Avoid"):
        parts.append("Avoid: " + v["Avoid"].rstrip(".") + ".")
    return " ".join(p for p in parts if p)


def sheet(c, old):
    look = section(old, "look") if old else None
    notes = section(old, "notes") if old else None
    if look is None:
        look = default_look(c)
    if notes is None:
        notes = "\n"
    drafted = "DRAFTED" in look or not look_values(look).get("Presents as")
    return f"""# {c['name']}

`{c['id']}` · portrait file `game/art/portraits/{c['id']}.png` (portrait, 4:5; paint at 396 x 492 or larger)

## From canon

Regenerated by `tools/make_character_sheets.py`; change `canon.xlsx`, not this section.

{canon_lines(c)}

## Look

Yours: kept as written when the sheets are regenerated. Lines marked DRAFTED are guesses from canon; replace them,
or blank them to leave them out of the prompt.

<!-- look:start -->
{look}<!-- look:end -->

## Review notes

Yours: comments from the flipbook and image-model rounds. Kept when the sheets are regenerated.

<!-- notes:start -->
{notes}<!-- notes:end -->

## Portrait prompt

{"Some of Look is still drafted or blank (who they present as and their age matter most), so this prompt is a draft. " if drafted else ""}Attach one of Erin's paintings as the style reference, then paste:

```text
{prompt(c, look)}
```
"""


def readme(chars):
    groups = [("diadem", "Diadem"), ("assembly", "Assembly"), ("both", "Both routes"), ("veteran", "Veterans"),
              ("guest", "Guests"), ("prologue", "Prologue cast")]
    rows = []
    for gid, gname in groups:
        members = [c for c in chars if c["group"] == gid]
        if not members:
            continue
        rows.append(f"\n### {gname}\n")
        for c in members:
            path = OUT / f"{c['id']}.md"
            filled = path.exists() and look_values(section(path.read_text(), "look") or "").get("Presents as")
            rows.append(f"- [{c['name']}]({c['id']}.md) · {c['cls']['name']}" + ("" if filled else " · *Look not filled in*"))
    cast = "".join(r if r.startswith("\n") else r + "\n" for r in rows)
    return f"""# Character sheets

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
{cast}"""


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    chars = build_characters()
    for c in chars:
        path = OUT / f"{c['id']}.md"
        old = path.read_text() if path.exists() else None
        path.write_text(sheet(c, old))
    (OUT / "README.md").write_text(readme(chars))
    print(f"{len(chars)} sheets in {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
