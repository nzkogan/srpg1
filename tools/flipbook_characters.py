#!/usr/bin/env python3
"""Derives the character flipbook's data from game/data/*.json (the exported canon): every playable unit, the three
guests and the prologue's cast, with starting class, level, stats, growths, starting weapon, birth sign, the
blessing and curse their patron carries (the game's boons and banes, with their starting odds), supports and
defections. A painted portrait in game/art/portraits/<id>.png is embedded when it exists.
"""
import base64
import math
from pathlib import Path

from flipbook_data import STATS, load, pipe, trim

ROOT = Path(__file__).resolve().parent.parent
PORTRAITS = ROOT / "game" / "art" / "portraits"
ARTS = ["sword", "lance", "axe", "bow", "brawl", "reason", "faith"]
PROMOTED = ("order", "paragon", "hybrid")
RANK_PARAM = {"King": "king", "Prince": "prince", "Duke": "duke", "Marquis": "marquis", "Earl": "earl",
              "President": "president", "Knight": "knight"}
PROFILE_NAMES = {"gp_bruiser": "Bruiser", "gp_armor": "Armor", "gp_cavalry": "Cavalry", "gp_flier": "Flier",
                 "gp_archer": "Archer", "gp_mage": "Mage", "gp_healer": "Healer", "gp_frail_lucky": "Frail and lucky",
                 "gp_jagen": "Veteran", "gp_avatar": "Avatar"}


def humanize(text, names, chapters):
    """Canon ids in a note become words: def_maren -> Maren's defection, ch_x11 -> its title; others go."""
    import re
    if not text:
        return text
    text = re.sub(r"\bdef_(\w+)", lambda m: names.get("u_" + m.group(1), m.group(1).capitalize()) + "'s defection", text)
    text = re.sub(r"\((?:ch_\w+)-adjacent\)", "", text)
    text = re.sub(r"\bch_\w+", lambda m: chapters.get(m.group(0), {}).get("title", "a later chapter"), text)
    text = re.sub(r"\s*\((?:prc|sc|epi)_[^)]*\)", "", text)
    return re.sub(r"\s+,", ",", " ".join(text.split()))


def gd_round(x):
    """Godot's round(): halves away from zero."""
    return int(math.floor(abs(x) + 0.5)) * (1 if x >= 0 else -1)


def portrait(uid):
    for ext, mime in (("png", "image/png"), ("jpg", "image/jpeg"), ("webp", "image/webp")):
        p = PORTRAITS / f"{uid}.{ext}"
        if p.exists():
            return f"data:{mime};base64," + base64.b64encode(p.read_bytes()).decode()
    return None


def build_characters():
    chapters = {c["chapter_id"]: c for c in load("chapters")}
    classes = {c["class_id"]: c for c in load("classes")}
    growths = {g["profile_id"]: g for g in load("growths")}
    base_stats = {b["unit_id"]: b for b in load("unit_base_stats")}
    signs = {s["sign_id"]: s for s in load("signs")}
    patrons = [p for p in load("patrons") if str(p.get("patron_id", "")).startswith("pat_")]
    effects = {e["effect_id"]: e for e in load("patron_effects")}
    weapons = {w["weapon_id"]: w for w in load("weapons")}
    params = {p["param_id"].replace("prm_", ""): p.get("value") for p in load("promotion_rules")}
    units = load("units")
    names = {u["unit_id"]: u["name"] for u in units}
    supports = load("supports")
    defections = {d["unit_id"]: d for d in load("defections")}
    flashbacks = {f.get("flashback_id"): f for f in load("flashbacks")}

    def chapter(cid):
        c = chapters.get(cid)
        if not c:
            return None
        return {"title": c["title"], "act": c.get("act"), "route": c.get("route"), "column": c.get("column"),
                "number": c.get("number")}

    def cls_info(cid):
        c = classes.get(cid) or {}
        arts = [a for a in (c.get("art_primary"), c.get("art_secondary")) if a in ARTS]
        return {"id": cid, "name": c.get("name", cid), "tier": c.get("tier", ""), "arts": arts,
                "movement": c.get("movement", "infantry"), "signature": c.get("signature_skill"),
                "art2raw": c.get("art_secondary"), "note": trim(c.get("notes"), 200),
                "actions": pipe(c.get("map_actions")), "promoted": c.get("tier") in PROMOTED}

    def start_weapon(cl):
        if not cl["arts"]:
            return None
        w = weapons.get(f"wpn_{cl['arts'][0]}_basic")
        if not w:
            return None
        return {"name": w["name"], "art": w["art"], "might": w["might"], "hit": w["hit"], "crit": w["crit"],
                "weight": w["weight"], "uses": w["uses"], "range": [w["range_min"], w["range_max"]]}

    def birth(sign_id, day):
        s = signs.get(sign_id)
        if not s:
            return None
        day = int(day or 0)
        pat = next((p for p in patrons if p["sign_id"] == sign_id and int(p["first_day"]) <= day <= int(p["last_day"])), None)
        d = (day - 1) % 5
        lean = 1 if d <= 1 else (0 if d == 2 else -1)
        out = {"sign": s["name"], "day": day, "season": s.get("season"), "element": s.get("element"),
               "archetype": s.get("archetype"), "virtue": s.get("virtue"), "failure": s.get("failure_mode"),
               "lean": lean, "patron": None, "blessing": None, "curse": None}
        if pat:
            base = float(params.get("patron_chance_" + RANK_PARAM.get(pat.get("demon_rank"), "knight"), 6))
            bend = float(params.get("patron_lean_pct", 15)) / 100.0 * lean
            lo, hi = int(params.get("patron_chance_min", 2)), int(params.get("patron_chance_max", 40))
            out["patron"] = {"angel": pat.get("angel_name"), "demon": pat.get("demon_name"), "rank": pat.get("demon_rank"),
                             "number": pat.get("number"), "days": [pat["first_day"], pat["last_day"]]}
            for side, key, mult in (("blessing", "blessing_effect", 1 + bend), ("curse", "curse_effect", 1 - bend)):
                e = effects.get(pat.get(key))
                if e:
                    desc = str(e.get("description", "")).replace("+amount", "+%s" % e.get("amount", 0)) \
                        .replace("amount", str(e.get("amount", 0)))
                    out[side] = {"name": e["name"], "desc": desc, "trigger": e.get("trigger"),
                                 "chance": max(lo, min(hi, gd_round(base * mult)))}
        return out

    def growth(profile_id, cl):
        g = growths.get(profile_id) or {}
        bonus = int(params.get("growth_bonus", 5)) if cl["promoted"] else 0
        rates = {s: int(g.get(s, 0) or 0) + bonus for s in STATS}
        return {"profile": PROFILE_NAMES.get(profile_id, profile_id), "rates": rates, "bonus": bonus,
                "total": sum(rates.values())}

    out = []
    for u in units:
        uid = u["unit_id"]
        cl = cls_info(u["base_class_id"])
        b = base_stats.get(uid, {})
        stats = {s: int(b.get(s, 0) or 0) for s in STATS}
        partners = []
        for sp in supports:
            if uid in (sp["unit_a_id"], sp["unit_b_id"]):
                other = sp["unit_b_id"] if sp["unit_a_id"] == uid else sp["unit_a_id"]
                partners.append({"name": names.get(other, other), "romance": sp.get("romance_eligible") == "yes"})
        partners.sort(key=lambda p: p["name"])
        d = defections.get(uid)
        out.append({
            "id": uid, "name": u["name"], "group": u["route"] if u["status"] != "jagen" else "veteran",
            "kind": "unit", "route": u["route"], "status": u["status"],
            "join": chapter(u.get("join_chapter_id")), "joinHow": re.sub(r" on map_\w+|\s*\((?:NICK, )?ledger Q\d+\)", "", u.get("join_condition") or "") or None,
            "cls": cl, "level": int(b.get("level", 1) or 1), "stats": stats, "statTotal": sum(stats.values()),
            "growth": growth(u.get("growth_profile_id"), cl), "weapon": start_weapon(cl),
            "birth": birth(u.get("birth_sign"), u.get("birth_day")),
            "supports": partners, "deputy": u.get("deputy_candidate") == "yes",
            "venerated": u.get("venerated_candidate") == "yes",
            "defection": None if not d else {"kind": d.get("kind"), "act": d.get("act"), "why": d.get("why_they_were_contingent"),
                                             "trigger": d.get("trigger"), "back": d.get("recruitable_back")},
            "note": (trim(u.get("notes"), 300) or "").lstrip("/ ").strip(), "portrait": portrait(uid),
        })

    for g in load("guest_units"):
        cl = cls_info(g["base_class_id"])
        like = g.get("stats_like_unit_id")
        b = base_stats.get(like, {}) if like else {}
        stats = {s: int(b.get(s, 0) or 0) for s in STATS} if b else None
        out.append({
            "id": g["guest_id"], "name": g["name"], "group": "guest", "kind": "guest", "route": None, "status": "guest",
            "join": None, "joinHow": humanize(trim(g.get("trigger_condition"), 220) or trim(g.get("joins"), 220), names, chapters),
            "cls": cl, "level": int(b.get("level", 1) or 1) if b else None, "stats": stats,
            "statTotal": sum(stats.values()) if stats else None, "statsLike": names.get(like) if like else None,
            "growth": growth(g.get("growth_profile_id"), cl), "weapon": start_weapon(cl), "birth": None,
            "supports": [], "deputy": False, "venerated": False, "defection": None,
            "leaves": humanize(trim(g.get("departs"), 220), names, chapters),
            "note": humanize(trim(g.get("off_screen_purpose_on_exit"), 260), names, chapters),
            "portrait": portrait(g["guest_id"]),
        })

    for p in load("prologue_roster"):
        art = p.get("weapon_art")
        cl = {"id": None, "name": str(p.get("role", "")).split(";")[0].strip().capitalize() or "Court",
              "tier": "prologue", "arts": [art] if art in ARTS else [], "movement": p.get("movement_type") or "infantry",
              "signature": None, "art2raw": None, "note": "", "actions": [], "promoted": False}
        stats = {s: int(p.get(s, 0) or 0) for s in STATS}
        fb = flashbacks.get(p.get("flashback_id")) or {}
        out.append({
            "id": p["punit_id"], "name": p["name"], "group": "prologue", "kind": "prologue", "route": None,
            "status": "prologue", "join": None, "joinHow": None, "role": p.get("role"),
            "cls": cl, "level": None, "stats": stats, "statTotal": sum(stats.values()), "move": p.get("move"),
            "growth": None, "weapon": start_weapon(cl), "birth": None, "supports": [], "deputy": False,
            "venerated": False, "defection": None,
            "does": p.get("what_they_do"), "teaches": p.get("what_it_teaches"), "ancestor": p.get("ancestor_of"),
            "flashback": fb.get("title") or fb.get("name"), "note": trim(p.get("notes"), 260),
            "portrait": portrait(p["punit_id"]),
        })
    return out
