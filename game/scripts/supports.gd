extends Node
## Autoload singleton: read-only queries over canon's supports table (all 153
## pairs among the 18 main units) plus the rank rules that follow from the
## data itself. Register after Canon and GameState in project.godot.
##
## Static data comes from Canon ("supports", "signs"); per-playthrough
## progress lives in GameState.support_ranks. This file holds RULES that are
## implied by canon, not balance:
##   - ranks go C -> B -> A -> S, one step at a time, never down
##   - S exists only on chains flagged romance_eligible == "yes"; every other
##     chain tops out at A (see supports!A2 in canon.xlsx)
##
## EARNING RULE (see "Earning" below). canon.xlsx does not define one, so this
## is a design proposal, not canon: every number is a const at the top of that
## section and expected to move after playtesting. Summary:
##   1. At the end of each turn, every pair of living deployed units standing
##      within PROXIMITY_RANGE tiles of each other earns their chain +1 point,
##      up to MAP_POINT_CAP points per chain per map.
##   2. Points are banked only when the map is WON, once per map per
##      playthrough (no farming by replaying, none for abandoned maps).
##   3. When banked points reach the next rank's threshold the chain ranks up
##      -- at most one rank per chain per map, so a bond deepens over
##      chapters rather than all at once.
##   4. Diadem x assembly pairs only earn on chapters whose route is "both"
##      (canon's own convergence point); same-route pairs, and anyone with
##      route "both", earn anywhere.
##
## RANK EFFECTS (see "Effects" at the end of this file) are also a design
## proposal, not canon. A unit standing within EFFECT_RANGE tiles of the
## partner they share the highest rank with gets that rank's hit/crit bonus,
## and the same again as avoid/crit-avoid when attacked. One partner only --
## bonuses never stack across partners.
##
## Not defined anywhere: how a scene is presented. Callers of settle_map() get
## the list of ranks raised and can show scene_text() however they like.
##
## Text: canon stores each chain's scenes as one string,
## "C: ... B: ... A: ... [S (romance): ...]". _parse_summary() splits it once
## at load so callers can ask for one rank's text at a time.

const RANKS: Array[String] = ["C", "B", "A", "S"]
const S_MARKER := " S (romance): "

## Where the win screen and the overworld send the player to read supports.
const VIEWER_SCENE := "res://scenes/support_viewer.tscn"

var _by_id: Dictionary = {}     # chain_id -> supports row
var _by_pair: Dictionary = {}   # "unit_x|unit_y" (sorted) -> chain_id
var _by_unit: Dictionary = {}   # unit_id -> Array[chain_id]
var _text: Dictionary = {}      # chain_id -> {"C": String, "B": ..., "A": ..., "S": ...}

func _ready() -> void:
	_index()

func _index() -> void:
	_by_id.clear()
	_by_pair.clear()
	_by_unit.clear()
	_text.clear()
	for row in Canon.get_table("supports"):
		var id: String = row["chain_id"]
		var a: String = row["unit_a_id"]
		var b: String = row["unit_b_id"]
		_by_id[id] = row
		_by_pair[_pair_key(a, b)] = id
		for u in [a, b]:
			if not _by_unit.has(u):
				_by_unit[u] = []
			_by_unit[u].append(id)
		var summary = row.get("summary")
		if summary != null and String(summary) != "":
			var parsed := _parse_summary(String(summary))
			if parsed.is_empty():
				push_error("Supports: could not parse summary for %s" % id)
			else:
				_text[id] = parsed

static func _pair_key(a: String, b: String) -> String:
	return "%s|%s" % ([a, b] if a < b else [b, a])

## Splits "C: x B: y A: z [S (romance): w]" into {"C","B","A"[,"S"]}.
## Returns {} if the markers are missing or out of order.
static func _parse_summary(s: String) -> Dictionary:
	if not s.begins_with("C: "):
		return {}
	var i_b := s.find(" B: ")
	if i_b == -1:
		return {}
	var i_a := s.find(" A: ", i_b)
	if i_a == -1:
		return {}
	var i_s := s.find(S_MARKER, i_a)
	var out := {}
	out["C"] = s.substr(3, i_b - 3)
	out["B"] = s.substr(i_b + 4, i_a - (i_b + 4))
	if i_s == -1:
		out["A"] = s.substr(i_a + 4)
	else:
		out["A"] = s.substr(i_a + 4, i_s - (i_a + 4))
		out["S"] = s.substr(i_s + S_MARKER.length())
	return out

# ---------------------------------------------------------------- lookups

## The chain row for two units, in either order. {} if there is none
## (including a unit paired with itself).
func get_chain(unit_x: String, unit_y: String) -> Dictionary:
	var id: String = _by_pair.get(_pair_key(unit_x, unit_y), "")
	return _by_id.get(id, {})

func get_chain_by_id(chain_id: String) -> Dictionary:
	return _by_id.get(chain_id, {})

## Every chain id a unit belongs to (17 for a main-roster unit).
func chains_for(unit_id: String) -> Array:
	return _by_unit.get(unit_id, [])

## The other unit in a chain, or "" if unit_id isn't in it.
func partner_of(chain_id: String, unit_id: String) -> String:
	var row: Dictionary = _by_id.get(chain_id, {})
	if row.is_empty():
		return ""
	if row["unit_a_id"] == unit_id:
		return row["unit_b_id"]
	if row["unit_b_id"] == unit_id:
		return row["unit_a_id"]
	return ""

func is_romance_eligible(chain_id: String) -> bool:
	var row: Dictionary = _by_id.get(chain_id, {})
	return not row.is_empty() and row["romance_eligible"] == "yes"

## Highest rank this chain can reach: "S" for romance-eligible chains, "A"
## for every other chain, "" if the chain doesn't exist or has no text yet.
func max_rank(chain_id: String) -> String:
	if not _text.has(chain_id):
		return ""
	return "S" if _text[chain_id].has("S") else "A"

## The scene text for one rank of one chain, or "" if it doesn't exist
## (unknown chain, or asking for S on a non-romance chain).
func scene_text(chain_id: String, rank: String) -> String:
	var t: Dictionary = _text.get(chain_id, {})
	return t.get(rank, "")

## Display names of a chain's two signs, in unit_a/unit_b order, e.g.
## ["the Crab", "the Archer"]. "" for a missing sign.
func sign_names(chain_id: String) -> Array:
	var row: Dictionary = _by_id.get(chain_id, {})
	if row.is_empty():
		return []
	var out: Array = []
	for key in ["sign_a", "sign_b"]:
		var sign_row = Canon.find_by("signs", "sign_id", String(row.get(key, "")))
		out.append(sign_row["name"] if sign_row != null else "")
	return out

# ------------------------------------------------------- playthrough state

## Current rank of a chain this playthrough: "" (none yet), or C/B/A/S.
func current_rank(chain_id: String) -> String:
	return GameState.get_support_rank(chain_id)

## The rank raise_rank() would grant next, or "" if the chain is unknown,
## has no text, or is already at its maximum.
func next_rank(chain_id: String) -> String:
	var top := max_rank(chain_id)
	if top == "":
		return ""
	var cur := current_rank(chain_id)
	var idx := -1 if cur == "" else RANKS.find(cur)
	var nxt := idx + 1
	if nxt >= RANKS.size() or (RANKS[nxt] == "S" and top != "S"):
		return ""
	return RANKS[nxt]

## Advances a chain one rank. Returns the new rank, or "" if refused.
func raise_rank(chain_id: String) -> String:
	var nxt := next_rank(chain_id)
	if nxt == "":
		return ""
	GameState.set_support_rank(chain_id, nxt)
	return nxt

## What the epilogue's support clause needs (canon epilogue_generation D9:
## "paired_with unit_id + tier, OR unpaired"). Considers every chain the unit
## has reached at least rank C in this playthrough and picks the closest
## bond: the highest rank (at S, a chain marked preferred first), ties broken by chain_id order so the result is
## deterministic. Pass ids of units who should not count as partners (e.g.
## ones who are also dead) in exclude_partners.
##
## "romantic" means the chain reached S -- a romance-eligible chain still at
## A reads as platonic, since S is the rank canon labels "(romance)".
##
## Returns {"paired": false} or
##   {"paired": true, "partner": id, "tier": "C".."S", "romantic": bool,
##    "chain_id": id}
func support_status(unit_id: String, exclude_partners: Array = []) -> Dictionary:
	var best_chain := ""
	var best_score := -1
	for chain_id in chains_for(unit_id):
		var partner := partner_of(chain_id, unit_id)
		if exclude_partners.has(partner):
			continue
		var rank := current_rank(chain_id)
		if rank == "":
			continue
		var score := RANKS.find(rank) * 2
		if rank == "S" and str(_by_id[chain_id].get("preferred")) == "yes":
			score += 1            # Nick's preferred ending beats another romance at S (supports.preferred)
		if score > best_score or (score == best_score and chain_id < best_chain):
			best_score = score
			best_chain = chain_id
	if best_chain == "":
		return {"paired": false}
	var tier := current_rank(best_chain)
	return {
		"paired": true,
		"partner": partner_of(best_chain, unit_id),
		"tier": tier,
		"romantic": tier == "S",
		"chain_id": best_chain,
	}

# ------------------------------------------------------------------ Earning
# Design proposal -- tune these after playtesting.

## Cumulative banked points needed to reach each rank. With MAP_POINT_CAP = 3
## and one rank per map, a pair that is together every turn of every map
## reaches C after 1 map, B after 3, A after 5, S after 9; a pair that is
## together on half its maps takes about twice as long.
const POINTS_FOR_RANK := {"C": 3, "B": 8, "A": 15, "S": 25}

## Manhattan distance, in tiles, at which two units count as "together" at
## turn end. 2 rather than 1 because non-boss maps deploy units in a row two
## columns apart, and support should not depend on a strict hug.
const PROXIMITY_RANGE := 2

## Most points one chain can earn on a single map.
const MAP_POINT_CAP := 3

var _map_points: Dictionary = {}  # chain_id -> points earned this map, not yet banked

## Call when a map starts. Discards any points from an unfinished map.
func begin_map() -> void:
	_map_points.clear()

## The support points earned on the current map and not yet banked (for a mid-map save).
func snapshot_map_points() -> Dictionary:
	return _map_points.duplicate()

## Puts back what snapshot_map_points() returned.
func restore_map_points(points: Dictionary) -> void:
	_map_points.clear()
	for chain_id in points:
		_map_points[chain_id] = int(points[chain_id])

## Whether two units may earn together on a chapter of the given route
## ("diadem", "assembly" or "both"). Opposed-route units only meet once the
## routes converge; canon marks that with chapters.route == "both".
func pair_allowed(unit_x: String, unit_y: String, chapter_route: String) -> bool:
	var ux = Canon.find_by("units", "unit_id", unit_x)
	var uy = Canon.find_by("units", "unit_id", unit_y)
	if ux == null or uy == null:
		return false
	var rx: String = ux["route"]
	var ry: String = uy["route"]
	if rx == ry or rx == "both" or ry == "both":
		return true
	return chapter_route == "both"

## Whether a chain can still gain points: it exists, has text, and hasn't
## reached its maximum rank.
func chain_can_earn(chain_id: String) -> bool:
	var top := max_rank(chain_id)
	return top != "" and current_rank(chain_id) != top

## Applies the proximity rule for one turn end. positions maps unit_id ->
## Vector2i for every LIVING deployed unit (units with no chain, such as the
## prologue roster, are ignored). Returns how many points were awarded.
func record_turn_end(positions: Dictionary, chapter_route: String) -> int:
	var ids: Array = positions.keys()
	ids.sort()
	var awarded := 0
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var chain: Dictionary = get_chain(ids[i], ids[j])
			if chain.is_empty():
				continue
			var chain_id: String = chain["chain_id"]
			if not chain_can_earn(chain_id):
				continue
			if _map_points.get(chain_id, 0) >= MAP_POINT_CAP:
				continue
			var a: Vector2i = positions[ids[i]]
			var b: Vector2i = positions[ids[j]]
			if abs(a.x - b.x) + abs(a.y - b.y) > PROXIMITY_RANGE:
				continue
			if not pair_allowed(ids[i], ids[j], chapter_route):
				continue
			_map_points[chain_id] = _map_points.get(chain_id, 0) + 1
			awarded += 1
	return awarded

## Points earned on the current map so far (not yet banked).
func map_points(chain_id: String) -> int:
	return _map_points.get(chain_id, 0)

## Points a chain counts toward its ranks this playthrough: what has been banked, plus canon's head start
## (supports.head_start_points, for a pair with a seed offscreen; Nick, story ledger Q235-Q237).
func points(chain_id: String) -> int:
	return int(GameState.support_points.get(chain_id, 0)) + head_start(chain_id)

## Canon's head start for a chain: points it counts as already banked, 0 for most. It never ranks a chain up
## by itself: settle_map() only ranks chains that have earned points on a map, so a pair still has to fight
## side by side before their first conversation opens.
func head_start(chain_id: String) -> int:
	var row: Dictionary = _by_id.get(chain_id, {})
	var v = row.get("head_start_points")
	return 0 if v == null or str(v) == "" else int(str(v))

## Points still needed for the next rank, or -1 if there is none.
func points_to_next(chain_id: String) -> int:
	var nxt := next_rank(chain_id)
	if nxt == "":
		return -1
	return max(0, POINTS_FOR_RANK[nxt] - points(chain_id))

## Call when a map is won. Banks this map's points (once per map_id per
## playthrough), then ranks up every chain whose banked points have reached
## its next threshold -- at most one rank per chain. Returns one entry per
## rank-up: {"chain_id", "rank", "unit_a", "unit_b"}. Returns [] if this map
## was already settled.
## grants_talks: whether this win refills the post-chapter talks (false for flashback maps).
func settle_map(map_id: String, grants_talks: bool = true) -> Array:
	var results: Array = []
	if GameState.support_settled_maps.has(map_id):
		_map_points.clear()
		return results
	GameState.support_settled_maps[map_id] = true
	if grants_talks:
		GameState.support_talks = TALKS_PER_CHAPTER
	for chain_id in _map_points:
		GameState.support_points[chain_id] = int(GameState.support_points.get(chain_id, 0)) + _map_points[chain_id]
	_map_points.clear()
	var chain_ids: Array = GameState.support_points.keys()
	chain_ids.sort()
	for chain_id in chain_ids:
		var nxt := next_rank(chain_id)
		if nxt == "" or points(chain_id) < POINTS_FOR_RANK[nxt]:
			continue
		var rank := raise_rank(chain_id)
		var row: Dictionary = _by_id[chain_id]
		results.append({
			"chain_id": chain_id,
			"rank": rank,
			"unit_a": row["unit_a_id"],
			"unit_b": row["unit_b_id"],
		})
	# What the viewer calls NEW: this map's rank-ups (none, if it raised nothing).
	GameState.support_recent = {}
	for entry in results:
		GameState.support_recent[entry["chain_id"]] = entry["rank"]
	return results

# ------------------------------------------------------------ post-chapter talks
## Between chapters the player can spend a few talks on pairs to grow their supports, alongside the battle rule
## above (Nick, 2026-12-19, story ledger: "a post chapter menu option to let finite character interactions
## happen"). Each campaign map won refills the talks; they don't carry over. A talk banks TALK_POINTS on the
## chain and can raise one rank. Only a pair that has already fought side by side (a rank, or banked points)
## can talk, which keeps the route rules and late joiners right without a roster check.

## Talks the player gets after each campaign map won.
const TALKS_PER_CHAPTER := 2

## Points one talk banks on a chain.
const TALK_POINTS := 2

func talks_left() -> int:
	return GameState.support_talks

## {"ok": bool, "reason": String} -- whether this chain can be given a talk now, and if not, why (player-facing).
func can_talk(chain_id: String) -> Dictionary:
	var row: Dictionary = _by_id.get(chain_id, {})
	if row.is_empty():
		return {"ok": false, "reason": "No such pair."}
	if talks_left() <= 0:
		return {"ok": false, "reason": "No talks left. Win the next chapter for more."}
	if not chain_can_earn(chain_id):
		return {"ok": false, "reason": "This bond is as deep as it goes."}
	for u in [row["unit_a_id"], row["unit_b_id"]]:
		if Epilogue.has_died(u):
			return {"ok": false, "reason": "%s has fallen." % _unit_name(u)}
	if current_rank(chain_id) == "" and not GameState.support_points.has(chain_id):
		return {"ok": false, "reason": "These two haven't fought side by side yet."}
	return {"ok": true, "reason": ""}

## Spends one talk on a chain. Returns {"ok", "reason", "rank"}: rank is the rank just reached, or "" if none.
func talk(chain_id: String) -> Dictionary:
	var gate := can_talk(chain_id)
	if not gate["ok"]:
		return {"ok": false, "reason": gate["reason"], "rank": ""}
	GameState.support_talks -= 1
	GameState.support_points[chain_id] = int(GameState.support_points.get(chain_id, 0)) + TALK_POINTS
	var nxt := next_rank(chain_id)
	var rank := ""
	if nxt != "" and points(chain_id) >= POINTS_FOR_RANK[nxt]:
		rank = raise_rank(chain_id)
		GameState.support_recent[chain_id] = rank
	return {"ok": true, "reason": "", "rank": rank}

func _unit_name(unit_id: String) -> String:
	var row = Canon.find_by("units", "unit_id", unit_id)
	return str(row.get("name", unit_id)) if row != null else unit_id

## One line of player-facing text for a settle_map() entry.
func describe_raise(entry: Dictionary) -> String:
	var na = Canon.find_by("units", "unit_id", entry["unit_a"])
	var nb = Canon.find_by("units", "unit_id", entry["unit_b"])
	return "Support: %s and %s reach rank %s." % [
		na["name"] if na != null else entry["unit_a"],
		nb["name"] if nb != null else entry["unit_b"],
		entry["rank"],
	]

# ---------------------------------------------------------------- Effects

## Manhattan distance, in tiles, within which a partner's support counts in
## combat. Same reach as earning: units deploy two columns apart.
const EFFECT_RANGE := PROXIMITY_RANGE

## What each rank gives, as flat additions to the combat formulas (Combat.gd):
## hit/crit when this unit attacks, avoid/dodge (crit avoid) when it is
## attacked. Calibrated 2026-10-02 against the 240 real player-unit x enemy
## matchups (weapons.json, unit_base_stats.json, enemy_archetypes.json):
## base hit is already high (mean 76.6%, 20.8% guaranteed), so hit grows
## slowly -- +10 at S lifts the mean to 84.1% and the guaranteed share to
## 37.9%, which is why it tops out there; base crit is rare (mean 2.3%), so
## crit starts at B and S roughly triples it (+4). Platonic chains stop at A
## (+7 hit, +2 crit), so S is a real, romance-only step up.
const RANK_EFFECTS := {
	"C": {"hit": 3, "avoid": 3, "crit": 0, "dodge": 0},
	"B": {"hit": 5, "avoid": 5, "crit": 1, "dodge": 1},
	"A": {"hit": 7, "avoid": 7, "crit": 2, "dodge": 2},
	"S": {"hit": 10, "avoid": 10, "crit": 4, "dodge": 4},
}
const NO_EFFECT := {"hit": 0, "avoid": 0, "crit": 0, "dodge": 0}

## The bonuses for a rank ("" or unknown -> all zero).
func rank_effect(rank: String) -> Dictionary:
	return RANK_EFFECTS.get(rank, NO_EFFECT)

## "+5 hit/avoid, +1 crit/dodge", or "" when the effect is all zero.
func effect_text(effect: Dictionary) -> String:
	var parts: Array[String] = []
	if effect.get("hit", 0) != 0 or effect.get("avoid", 0) != 0:
		parts.append("+%d hit/avoid" % effect["hit"])
	if effect.get("crit", 0) != 0 or effect.get("dodge", 0) != 0:
		parts.append("+%d crit/dodge" % effect["crit"])
	return ", ".join(parts)

## The one partner whose support applies to unit_id right now: among the other
## units in `positions` (unit_id -> Vector2i, living deployed units only) that
## are within EFFECT_RANGE, allowed to pair on this chapter's route, and share
## a ranked chain with it, the one with the highest rank -- ties go to the
## lowest chain_id, so the answer is deterministic. Returns {} if none, else
## {"partner", "chain_id", "rank", "effect"}.
func best_partner(unit_id: String, positions: Dictionary, chapter_route: String) -> Dictionary:
	if not positions.has(unit_id):
		return {}
	var here: Vector2i = positions[unit_id]
	var best: Dictionary = {}
	var best_idx := -1
	for other in positions:
		if other == unit_id:
			continue
		var there: Vector2i = positions[other]
		if abs(here.x - there.x) + abs(here.y - there.y) > EFFECT_RANGE:
			continue
		var chain_id: String = get_chain(unit_id, other).get("chain_id", "")
		if chain_id == "" or not pair_allowed(unit_id, other, chapter_route):
			continue
		var rank := current_rank(chain_id)
		var idx := RANKS.find(rank)
		if idx < 0:
			continue
		if idx > best_idx or (idx == best_idx and chain_id < best["chain_id"]):
			best_idx = idx
			best = {"partner": other, "chain_id": chain_id, "rank": rank, "effect": rank_effect(rank)}
	return best

## The keys Combat.hit_chance / crit_chance read, from an effect dictionary:
## attacker side (sup_hit, sup_crit) and defender side (sup_avoid, sup_dodge).
func combat_keys(effect: Dictionary) -> Dictionary:
	return {
		"sup_hit": effect.get("hit", 0), "sup_crit": effect.get("crit", 0),
		"sup_avoid": effect.get("avoid", 0), "sup_dodge": effect.get("dodge", 0),
	}
