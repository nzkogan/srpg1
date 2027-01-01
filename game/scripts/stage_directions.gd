extends RefCounted
## Stage directions: the "@" lines of a scene script, read into plain data. Pure (no nodes), so a typo can be caught by a test.
## One line is one beat; "&" puts several directions in the same beat. Tiles are x,y. See docs/design/SCENE_ACTING_DESIGN.md.
##   @ stage plain 9x9                      @ strike Sargath at Guard
##   @ place Sargath at 2,4 facing east     @ fall Guard          (@ fall Guard to 6,4)
##   @ walk Sargath to 4,4 4,6              @ leave Guard
##   @ turn Sargath to Guard                @ pause 1.5
##   @ camera on Guard close from west      @ camera follow Guard far
##   @ raise pillar at 4,3 height 4         @ crumble pillar onto Guard
## "over 2" at the end of a direction sets its seconds ("over 0" is at once).

const TILE := "-?\\d+\\s*,\\s*-?\\d+"
const SIDES := ["north", "south", "east", "west"]
## verb -> its pattern. Named groups become the direction's fields.
const PATTERNS := {
	"stage": "^stage (?<set>\\w+)(?: (?<w>\\d+)x(?<h>\\d+))?$",
	"place": "^place (?<who>.+?) at (?<at>" + TILE + ")(?: facing (?<facing>.+))?$",
	"walk": "^walk (?<who>.+?) to (?<path>" + TILE + "(?:\\s+" + TILE + ")*)$",
	"turn": "^turn (?<who>.+?) to (?<to>.+)$",
	"strike": "^strike (?<who>.+?) at (?<to>.+)$",
	"fall": "^fall (?<who>.+?)(?: to (?<at>" + TILE + "))?$",
	"leave": "^leave (?<who>.+)$",
	"pause": "^pause (?<seconds>\\d+(?:\\.\\d+)?)$",
	"camera": "^camera (?<how>on|follow) (?<to>.+?)(?: (?<size>close|middle|far))?(?: from (?<side>north|south|east|west))?$",
	"raise": "^raise (?<who>.+?) at (?<at>" + TILE + ")(?: height (?<height>\\d+(?:\\.\\d+)?))?$",
	"crumble": "^crumble (?<who>.+?)(?: onto (?<to>.+))?$",
}

## One script line (with or without its "@") as a beat: an Array of directions, each {"verb", ...fields as text}. A direction
## that can't be read comes back as {"error": why}.
static func parse_beat(line: String) -> Array:
	var out: Array = []
	for part in line.strip_edges().trim_prefix("@").split("&"):
		out.append(_parse_one(part.strip_edges()))
	return out

static func _parse_one(text: String) -> Dictionary:
	var verb := text.get_slice(" ", 0).to_lower()
	if not PATTERNS.has(verb):
		return {"error": "\"%s\": no such direction. Use one of: %s" % [text, ", ".join(PATTERNS.keys())]}
	var body := text
	var out := {"verb": verb}
	var over := RegEx.create_from_string("^(.*) over (\\d+(?:\\.\\d+)?)$").search(text)
	if over != null:
		body = over.get_string(1).strip_edges()
		out["over"] = over.get_string(2).to_float()
	var m := RegEx.create_from_string("(?i)" + PATTERNS[verb]).search(body)
	if m == null:
		return {"error": "\"%s\": can't read this %s" % [text, verb]}
	for field in m.names:
		if m.get_string(field) != "":
			out[field] = m.get_string(field).strip_edges()
	return out

## "4,3" as a tile, or null if it isn't one.
static func tile(text: String) -> Variant:
	if RegEx.create_from_string("^" + TILE + "$").search(text.strip_edges()) == null:
		return null
	return Vector2i(text.get_slice(",", 0).strip_edges().to_int(), text.get_slice(",", 1).strip_edges().to_int())

static func tiles(text: String) -> Array:
	return RegEx.create_from_string(TILE).search_all(text).map(func(m): return tile(m.get_string()))

## Everyone and everything a direction names (not tiles or compass sides).
static func names_in(d: Dictionary) -> Array:
	var out: Array = []
	for field in ["who", "to", "facing"]:
		var v := str(d.get(field, ""))
		if v != "" and tile(v) == null and not v.to_lower() in SIDES:
			out.append(v)
	return out
