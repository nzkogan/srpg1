extends Node2D
## Paints a battle map in a soft, impressionistic hand, under the units and over nothing: every tile gets a base wash,
## a scatter of short overlapping brush dabs that spill into its neighbours (so the grid reads as one painted ground,
## not a board), and then its features (trees, houses, walls, water, bridges), lit from the upper left.
##
## Three palettes (canon maps.palette): 'balkan' (fir and oak, grey stone, terracotta roofs, slate rivers),
## 'maghreb' (ochre earth, whitewash with blue doors, rammed-earth walls, palms, turquoise water) and 'cave' (umber
## floors, violet-black rock, a teal underground river). Everything is drawn in code from the map's own tiles, so a map
## edited in its text file is repainted with no art to update; a seeded random per tile keeps each map the same every
## time it is drawn. The map calls repaint() when a tile changes (a breach, the prologue's wall and statue).
## `map` is the battle map (map_grid.gd) or anything with `grid` and `map_id` (the gallery's preview).

const CELL := 32
const BLEED := 5.0                  # how far a dab may spill into the next tile

const PALETTES := {
	"balkan": {
		"ground": Color("8d9768"), "ground2": Color("b0a97a"), "road": Color("b39d76"), "lane": Color("857563"),
		"plaza": Color("bfb49b"), "stone": Color("8f8b84"), "stone_dark": Color("55524d"), "wall": Color("7a766f"),
		"roof": Color("a8553c"), "roof_dark": Color("743726"), "plaster": Color("dccfb4"), "water": Color("4b7489"),
		"water_light": Color("a5c6c8"), "forest": Color("2e4730"), "forest_light": Color("6a8448"), "trunk": Color("4b3a2c"),
		"field": Color("a9a35a"), "field2": Color("7f8f48"), "sand": Color("c8b27e"), "accent": Color("37598a"),
		"awning": Color("9a5a45"), "awning2": Color("d9ccb0"), "floor": Color("a49c8c"),
	},
	"maghreb": {
		"ground": Color("d0ad79"), "ground2": Color("c39561"), "road": Color("c4a079"), "lane": Color("a6845f"),
		"plaza": Color("e0cfae"), "stone": Color("c69b70"), "stone_dark": Color("8c5f43"), "wall": Color("b88459"),
		"roof": Color("f0e7d6"), "roof_dark": Color("c8b89d"), "plaster": Color("f3ecde"), "water": Color("2d8796"),
		"water_light": Color("a3ddd6"), "forest": Color("3b6636"), "forest_light": Color("93ad4c"), "trunk": Color("7a5636"),
		"field": Color("b8a85b"), "field2": Color("8f9a4a"), "sand": Color("e2c48d"), "accent": Color("2d68b2"),
		"awning": Color("a8634a"), "awning2": Color("ddd0b2"), "floor": Color("dcc9a6"),
	},
	"cave": {
		"ground": Color("4b4038"), "ground2": Color("5b4b3f"), "road": Color("5e4f43"), "lane": Color("4a3e35"),
		"plaza": Color("675749"), "stone": Color("3a3340"), "stone_dark": Color("1d1922"), "wall": Color("2c2632"),
		"roof": Color("57504a"), "roof_dark": Color("2f2a28"), "plaster": Color("6e6458"), "water": Color("1f5a66"),
		"water_light": Color("74bdb6"), "forest": Color("2f3d2e"), "forest_light": Color("566b43"), "trunk": Color("3a2e26"),
		"field": Color("5a5442"), "field2": Color("4a4a38"), "sand": Color("6b5c48"), "accent": Color("d0a24a"),
		"awning": Color("6b3a2c"), "awning2": Color("8a7a60"), "floor": Color("4e443b"),
	},
}

## Which painted category each map symbol belongs to.
const KIND := {
	".": "ground", "*": "ground", "D": "ground", "E": "ground", "R": "ground", "o": "ground", "t": "stair", "v": "rubble",
	"d": "road", "s": "lane", "p": "plaza", "a": "bridge", "F": "ford", "c": "water", "x": "wall", "W": "wall",
	"b": "building", "r": "roof", "T": "terrace", "g": "field", "h": "hedge", "f": "forest", "z": "sand", "u": "rubble",
	"m": "miasma", "n": "ice", "i": "floor", "k": "arcade", "S": "plinth",
}

var map: Node = null
var palette := "balkan"
var _pal: Dictionary = {}
var _grid: Array = []
var _size := Vector2.ZERO          # the map in pixels

## Binds the painter to a map (map_grid.gd) and picks its palette.
func setup(owner_map: Node, palette_name: String) -> void:
	map = owner_map
	palette = palette_name if PALETTES.has(palette_name) else "balkan"
	_pal = PALETTES[palette]
	z_index = -1

func repaint() -> void:
	queue_redraw()

# ------------------------------------------------------------------ helpers

func _sym(x: int, y: int) -> String:
	if map == null or y < 0 or y >= map.grid.size() or x < 0 or x >= map.grid[y].length():
		return ""
	if map.has_method("_effective_symbol"):
		return map._effective_symbol(Vector2i(x, y))
	return map.grid[y][x]           # a preview (the map gallery): the tiles as written

func _kind(x: int, y: int) -> String:
	var s := _sym(x, y)
	if s == "":
		return ""
	if palette == "cave" and s == "i":
		return "ground"            # a cave's tunnels are its open ground
	if palette == "cave" and s == "x":
		return "rock"
	return KIND.get(s, "ground")

func _rng(x: int, y: int, salt: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s|%d|%d|%d" % [map.map_id if map != null else "", x, y, salt])
	return r

## A colour nudged a little in value, saturation and hue: the painter's hand.
func _vary(c: Color, r: RandomNumberGenerator, amount := 1.0) -> Color:
	var h := c.h + r.randf_range(-0.015, 0.015) * amount
	var s := clampf(c.s + r.randf_range(-0.06, 0.06) * amount, 0.0, 1.0)
	var v := clampf(c.v + r.randf_range(-0.08, 0.08) * amount, 0.0, 1.0)
	return Color.from_hsv(wrapf(h, 0.0, 1.0), s, v, c.a)

## One brush dab: a soft elongated hexagon.
func _dab(center: Vector2, length: float, width: float, angle: float, color: Color) -> void:
	var pts := PackedVector2Array()
	var d := Vector2(cos(angle), sin(angle))
	var n := Vector2(-d.y, d.x)
	pts.append(center - d * length * 0.5)
	pts.append(center - d * length * 0.25 + n * width * 0.5)
	pts.append(center + d * length * 0.25 + n * width * 0.5)
	pts.append(center + d * length * 0.5)
	pts.append(center + d * length * 0.25 - n * width * 0.5)
	pts.append(center - d * length * 0.25 - n * width * 0.5)
	draw_colored_polygon(pts, color)

func _blob(center: Vector2, radius: float, color: Color, r: RandomNumberGenerator, points := 9) -> void:
	var pts := PackedVector2Array()
	for i in points:
		var a := TAU * i / points
		pts.append(center + Vector2(cos(a), sin(a)) * radius * r.randf_range(0.82, 1.1))
	draw_colored_polygon(pts, color)

func _base_color(kind: String) -> Color:
	match kind:
		"ground": return _pal["ground"]
		"road": return _pal["road"]
		"lane": return _pal["lane"]
		"plaza": return _pal["plaza"]
		"bridge", "water": return _pal["water"]
		"ford": return _pal["water"].lerp(_pal["water_light"], 0.35)
		"wall", "plinth": return _pal["wall"]
		"rock": return _pal["stone"]
		"building", "roof": return _pal["plaster"]
		"terrace": return _pal["stone"].lightened(0.1)
		"field": return _pal["field"]
		"hedge", "forest": return _pal["ground"].lerp(_pal["forest"], 0.35)
		"sand": return _pal["sand"]
		"rubble": return _pal["ground"].lerp(_pal["stone"], 0.5)
		"miasma": return Color("6f6b62")
		"ice": return Color("c9dbe0")
		"floor": return _pal["floor"]
		"arcade": return _pal["plaza"]
		"stair": return _pal["stone"].lightened(0.15)
	return _pal["ground"]

## The angle the ground's strokes lean: one gentle flow across the whole map, bent a little per tile.
func _flow(x: int, y: int, r: RandomNumberGenerator) -> float:
	return 0.45 + sin(x * 0.35 + y * 0.2) * 0.35 + r.randf_range(-0.25, 0.25)

# ------------------------------------------------------------------ drawing

func _draw() -> void:
	if map == null:
		return
	_grid = map.grid
	var h := _grid.size()
	if h == 0:
		return
	var w: int = _grid[0].length()
	_size = Vector2(w * CELL, h * CELL)
	# 1. the wash
	for y in h:
		for x in w:
			var r := _rng(x, y, 1)
			draw_rect(Rect2(x * CELL, y * CELL, CELL, CELL), _vary(_base_color(_kind(x, y)), r, 0.6))
	# 2. the dabs, spilling into the neighbours
	for y in h:
		for x in w:
			_strokes(x, y)
	# 3. what stands on the ground
	for y in h:
		for x in w:
			_feature(x, y)
	# 4. a faint grid, so the board still reads as a board
	var line := Color(0, 0, 0, 0.07)
	for x in w + 1:
		draw_line(Vector2(x * CELL, 0), Vector2(x * CELL, h * CELL), line, 1.0)
	for y in h + 1:
		draw_line(Vector2(0, y * CELL), Vector2(w * CELL, y * CELL), line, 1.0)

func _strokes(x: int, y: int) -> void:
	var kind := _kind(x, y)
	var r := _rng(x, y, 2)
	var base := _base_color(kind)
	var origin := Vector2(x * CELL, y * CELL)
	var count := 12
	var length := Vector2(7, 13)
	var width := Vector2(3, 5)
	var angle := _flow(x, y, r)
	var bleed := BLEED
	match kind:
		"water", "bridge", "ford":
			angle = r.randf_range(-0.08, 0.08)
			length = Vector2(10, 18)
			width = Vector2(2, 3)
			count = 14
		"field":
			angle = 0.0
		"wall", "rock", "building", "roof", "plinth":
			bleed = 1.0
		"sand":
			count = 10
			length = Vector2(6, 10)
	for i in count:
		var c := _vary(base, r, 1.6)
		if kind in ["water", "bridge", "ford"] and r.randf() < 0.25:
			c = _vary(_pal["water_light"], r, 1.0)
		elif kind == "ground" and r.randf() < 0.3:
			c = _vary(_pal["ground2"], r, 1.2)
		elif kind == "field" and i % 3 == 0:
			c = _vary(_pal["field2"], r, 1.0)
		c.a = r.randf_range(0.45, 0.8)
		var p := origin + Vector2(r.randf_range(-bleed, CELL + bleed), r.randf_range(-bleed, CELL + bleed))
		p = p.clamp(Vector2(4, 4), _size - Vector2(4, 4))     # spill into neighbours, never off the map's edge
		_dab(p, r.randf_range(length.x, length.y), r.randf_range(width.x, width.y), angle + r.randf_range(-0.2, 0.2), c)

func _feature(x: int, y: int) -> void:
	var kind := _kind(x, y)
	var r := _rng(x, y, 3)
	var o := Vector2(x * CELL, y * CELL)
	match kind:
		"forest": _trees(o, r)
		"building": _house(o, r, x, y)
		"roof": _roof_only(o, r)
		"wall": _wall(o, r, x, y)
		"rock": _rock(o, r)
		"water": _shore(o, x, y)
		"bridge": _bridge(o, r, x, y)
		"ford": _ford(o, r)
		"road", "lane": _ruts(o, r, x, y, kind)
		"plaza": _cobbles(o, r, 7)
		"floor": _cobbles(o, r, 9)
		"field": _furrows(o, r)
		"hedge": _hedge(o, r)
		"sand": _sand(o, r)
		"rubble": _rubble(o, r)
		"terrace": _terrace(o, r, x, y)
		"stair": _stairs(o)
		"arcade": _awning(o, r, x)
		"miasma": _haze(o, r)
		"ice": _ice(o, r)
		"plinth": _rubble(o, r)
	match _sym(x, y):
		"*": _banner(o, _pal["accent"].lerp(Color("d1a851"), 0.8))
		"D": _banner(o, Color("b8392f"))
		"E": _exit(o)
		"R": draw_rect(Rect2(o + Vector2(10, 12), Vector2(12, 9)), Color("d4af37"))

func _trees(o: Vector2, r: RandomNumberGenerator) -> void:
	var n := r.randi_range(2, 3)
	for i in n:
		var c := o + Vector2(r.randf_range(7, 25), r.randf_range(9, 24))
		draw_colored_polygon(_ellipse(c + Vector2(3, 6), 8, 3), Color(0, 0, 0, 0.18))      # its shadow
		if palette == "maghreb":
			_palm(c, r)
		elif r.randf() < 0.6:
			_fir(c, r)
		else:
			_oak(c, r)

func _ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts

func _fir(c: Vector2, r: RandomNumberGenerator) -> void:
	var dark := _vary(_pal["forest"], r, 1.2)
	var lite := _vary(_pal["forest_light"], r, 1.0)
	for k in 3:
		var y := c.y - 4 - k * 5
		var wdt := 9.0 - k * 2.2
		draw_colored_polygon(PackedVector2Array([Vector2(c.x - wdt, y + 6), Vector2(c.x + wdt, y + 6), Vector2(c.x, y - 4)]), dark)
		_dab(Vector2(c.x - wdt * 0.35, y + 2), 6, 2, -0.6, Color(lite, 0.7))

func _oak(c: Vector2, r: RandomNumberGenerator) -> void:
	draw_line(c + Vector2(0, 2), c + Vector2(0, 7), _pal["trunk"], 2.0)
	_blob(c + Vector2(0, -3), 8.5, _vary(_pal["forest"], r, 1.0), r)
	_blob(c + Vector2(-2.5, -5.5), 5.0, Color(_vary(_pal["forest_light"], r, 1.0), 0.85), r)

func _palm(c: Vector2, r: RandomNumberGenerator) -> void:
	var top := c + Vector2(r.randf_range(-3, 3), -12)
	draw_line(c + Vector2(0, 6), top, _pal["trunk"], 2.0)
	for k in 6:
		var a := -PI / 2 + (k - 2.5) * 0.55 + r.randf_range(-0.1, 0.1)
		var tip := top + Vector2(cos(a), sin(a) + 0.6) * 9.0
		draw_line(top, tip, _vary(_pal["forest"] if k % 2 == 0 else _pal["forest_light"], r, 0.8), 2.0)

func _house(o: Vector2, r: RandomNumberGenerator, x: int, y: int) -> void:
	var inset := 3.0
	var body := Rect2(o + Vector2(inset, 11), Vector2(CELL - inset * 2, CELL - 13))
	if palette == "maghreb":
		var wall := _vary(_pal["plaster"], r, 0.5)
		draw_rect(Rect2(o + Vector2(inset, inset + 2), Vector2(CELL - inset * 2, CELL - inset * 2 - 2)), wall)
		draw_rect(Rect2(o + Vector2(inset, inset + 2), Vector2(CELL - inset * 2, 4)), _pal["roof_dark"])       # the parapet's shade
		draw_rect(Rect2(o + Vector2(CELL - inset - 5, inset + 2), Vector2(5, CELL - inset * 2 - 2)), Color(0, 0, 0, 0.12))
		var door_x: float = [7.0, 13.0, 19.0][r.randi() % 3]
		var door: Color = _pal["accent"] if r.randf() < 0.7 else Color("2f7f6f")
		draw_rect(Rect2(o + Vector2(door_x, CELL - 12), Vector2(6, 9)), door)                                 # a blue (or green) door
		draw_circle(o + Vector2(door_x + 3, CELL - 12), 3, door)                                               # arched
		if r.randf() < 0.5:
			draw_rect(Rect2(o + Vector2(28 - door_x, 12), Vector2(3, 4)), Color(_pal["stone_dark"], 0.6))     # a small high window
		if r.randf() < 0.25:
			draw_colored_polygon(_ellipse(o + Vector2(16, 10), 6, 4), _vary(_pal["plaster"], r, 0.3).lightened(0.05))   # a little dome
	else:
		draw_rect(body, _vary(_pal["plaster"], r, 0.6))
		var roof := _vary(_pal["roof"].lerp(_pal["roof_dark"], r.randf_range(0.0, 0.35)), r, 0.8)
		draw_colored_polygon(PackedVector2Array([o + Vector2(1, 13), o + Vector2(CELL - 1, 13), o + Vector2(CELL - 5, 3), o + Vector2(5, 3)]), roof)
		draw_line(o + Vector2(5, 3), o + Vector2(CELL - 5, 3), _pal["roof_dark"], 1.5)
		for k in 3:
			_dab(o + Vector2(9 + k * 7, 8), 5, 1.5, 0.0, Color(_pal["roof_dark"], 0.5))
		if r.randf() < 0.35:
			draw_rect(Rect2(o + Vector2(r.randf_range(8, 20), 1), Vector2(3, 5)), _pal["stone_dark"])         # a chimney
		draw_rect(Rect2(o + Vector2(8, 19), Vector2(4, 4)), _pal["stone_dark"])
		draw_rect(Rect2(o + Vector2(19, 19), Vector2(4, 4)), _pal["stone_dark"])
	draw_rect(Rect2(o + Vector2(3, CELL - 3), Vector2(CELL - 3, 3)), Color(0, 0, 0, 0.15))

func _roof_only(o: Vector2, r: RandomNumberGenerator) -> void:
	if palette == "maghreb":
		draw_rect(Rect2(o + Vector2(2, 2), Vector2(CELL - 4, CELL - 4)), _vary(_pal["roof"], r, 0.4))
		return
	for k in 4:
		draw_rect(Rect2(o + Vector2(1, 2 + k * 7.5), Vector2(CELL - 2, 6)), _vary(_pal["roof"], r, 0.9))

func _wall(o: Vector2, r: RandomNumberGenerator, x: int, y: int) -> void:
	if palette == "maghreb":
		draw_rect(Rect2(o, Vector2(CELL, CELL)), _vary(_pal["wall"], r, 0.5))
		for k in 5:      # rammed earth: soft vertical streaks of wash
			_dab(o + Vector2(r.randf_range(3, 29), r.randf_range(8, 24)), r.randf_range(10, 18), 3, PI / 2, Color(_vary(_pal["wall"], r, 1.6), 0.5))
		for k in 2:      # the putlog holes left by the shuttering beams
			var hy := 9.0 + k * 13
			for hx in [5.0, 15.0, 25.0]:
				draw_rect(Rect2(o + Vector2(hx + (k % 2) * 4, hy), Vector2(2, 2)), Color(_pal["stone_dark"], 0.55))
		if _kind(x, y - 1) not in ["wall", ""]:
			for k in 4:
				draw_rect(Rect2(o + Vector2(1 + k * 8, -3), Vector2(5, 4)), _pal["wall"].darkened(0.08))      # merlons
		return
	draw_rect(Rect2(o, Vector2(CELL, CELL)), _vary(_pal["stone_dark"], r, 0.4))
	for row in 4:
		var off := 0.0 if row % 2 == 0 else 5.0
		var cx := -off
		while cx < CELL:
			var wdt := r.randf_range(7, 11)
			draw_rect(Rect2(o + Vector2(cx + 1, row * 8 + 1), Vector2(minf(wdt, CELL - cx) - 1.5, 6.5)), _vary(_pal["wall"], r, 1.2))
			cx += wdt
	draw_line(o + Vector2(0, 1), o + Vector2(CELL, 1), Color(1, 1, 1, 0.12), 1.0)

func _rock(o: Vector2, r: RandomNumberGenerator) -> void:
	draw_rect(Rect2(o, Vector2(CELL, CELL)), _vary(_pal["stone_dark"], r, 0.4))
	for k in 4:
		var c := o + Vector2(r.randf_range(4, 28), r.randf_range(4, 28))
		_blob(c, r.randf_range(5, 9), _vary(_pal["stone"], r, 1.0), r, 7)
		_dab(c + Vector2(-2, -3), 6, 2, -0.5, Color(_pal["stone"].lightened(0.25), 0.6))

func _shore(o: Vector2, x: int, y: int) -> void:
	var foam := Color(_pal["water_light"], 0.7)
	for d in [[Vector2i(0, -1), Vector2(0, 0), Vector2(CELL, 0)], [Vector2i(0, 1), Vector2(0, CELL), Vector2(CELL, CELL)],
			[Vector2i(-1, 0), Vector2(0, 0), Vector2(0, CELL)], [Vector2i(1, 0), Vector2(CELL, 0), Vector2(CELL, CELL)]]:
		var k := _kind(x + d[0].x, y + d[0].y)
		if k != "" and k not in ["water", "bridge", "ford"]:
			draw_line(o + d[1], o + d[2], foam, 2.0)

func _bridge(o: Vector2, r: RandomNumberGenerator, x: int, y: int) -> void:
	var wet_lr := _kind(x - 1, y) in ["water", "ford"] or _kind(x + 1, y) in ["water", "ford"]
	var wet_ud := _kind(x, y - 1) in ["water", "ford"] or _kind(x, y + 1) in ["water", "ford"]
	var deck: Color = _pal["stone"].lightened(0.12) if palette != "cave" else _pal["trunk"].lightened(0.2)
	if not wet_lr and not wet_ud:
		draw_rect(Rect2(o, Vector2(CELL, CELL)), _vary(_pal["stone"], r, 0.5))       # a causeway on dry ground
		return
	if wet_lr:      # the river runs across: the deck runs up and down
		draw_rect(Rect2(o + Vector2(4, 0), Vector2(CELL - 8, CELL)), _vary(deck, r, 0.4))
		for k in 5:
			draw_line(o + Vector2(4, 3 + k * 6.5), o + Vector2(CELL - 4, 3 + k * 6.5), Color(0, 0, 0, 0.18), 1.0)
		draw_line(o + Vector2(4, 0), o + Vector2(4, CELL), _pal["stone_dark"], 2.0)
		draw_line(o + Vector2(CELL - 4, 0), o + Vector2(CELL - 4, CELL), _pal["stone_dark"], 2.0)
	else:
		draw_rect(Rect2(o + Vector2(0, 4), Vector2(CELL, CELL - 8)), _vary(deck, r, 0.4))
		for k in 5:
			draw_line(o + Vector2(3 + k * 6.5, 4), o + Vector2(3 + k * 6.5, CELL - 4), Color(0, 0, 0, 0.18), 1.0)
		draw_line(o + Vector2(0, 4), o + Vector2(CELL, 4), _pal["stone_dark"], 2.0)
		draw_line(o + Vector2(0, CELL - 4), o + Vector2(CELL, CELL - 4), _pal["stone_dark"], 2.0)

func _ford(o: Vector2, r: RandomNumberGenerator) -> void:
	for k in 4:
		var c := o + Vector2(6 + k * 6.5 + r.randf_range(-1, 1), 16 + r.randf_range(-6, 6))
		draw_colored_polygon(_ellipse(c, 3.5, 2.5), _vary(_pal["stone"], r, 0.8))

func _ruts(o: Vector2, r: RandomNumberGenerator, x: int, y: int, kind: String) -> void:
	if kind == "lane":
		_cobbles(o, r, 6)
		return
	var vertical := _kind(x, y - 1) in ["road", "bridge"] or _kind(x, y + 1) in ["road", "bridge"]
	var c := Color(_pal["lane"], 0.45)
	if vertical:
		draw_line(o + Vector2(11, 0), o + Vector2(11 + r.randf_range(-1, 1), CELL), c, 2.0)
		draw_line(o + Vector2(21, 0), o + Vector2(21 + r.randf_range(-1, 1), CELL), c, 2.0)
	else:
		draw_line(o + Vector2(0, 11), o + Vector2(CELL, 11 + r.randf_range(-1, 1)), c, 2.0)
		draw_line(o + Vector2(0, 21), o + Vector2(CELL, 21 + r.randf_range(-1, 1)), c, 2.0)

func _cobbles(o: Vector2, r: RandomNumberGenerator, n: int) -> void:
	for k in n:
		var c := o + Vector2(r.randf_range(3, 29), r.randf_range(3, 29))
		draw_colored_polygon(_ellipse(c, r.randf_range(2.5, 4), r.randf_range(2, 3)), Color(_pal["stone_dark"], 0.22))

func _furrows(o: Vector2, r: RandomNumberGenerator) -> void:
	for k in 4:
		draw_line(o + Vector2(1, 4 + k * 8), o + Vector2(CELL - 1, 4 + k * 8 + r.randf_range(-1, 1)), Color(_pal["field2"].darkened(0.2), 0.5), 2.0)

func _hedge(o: Vector2, r: RandomNumberGenerator) -> void:
	for k in 4:
		_blob(o + Vector2(5 + k * 7.5, 16 + r.randf_range(-3, 3)), 5.5, _vary(_pal["forest"], r, 1.0), r, 7)
		_dab(o + Vector2(4 + k * 7.5, 13), 5, 2, -0.5, Color(_pal["forest_light"], 0.7))

func _sand(o: Vector2, r: RandomNumberGenerator) -> void:
	if r.randf() < 0.45:
		var c := o + Vector2(r.randf_range(10, 22), r.randf_range(14, 26))
		draw_arc(c, r.randf_range(9, 14), PI * 1.2, PI * 1.8, 8, Color(_pal["sand"].darkened(0.15), 0.35), 1.5)
	for k in 6:
		draw_circle(o + Vector2(r.randf_range(2, 30), r.randf_range(2, 30)), 0.8, Color(_pal["ground2"].darkened(0.2), 0.5))

func _rubble(o: Vector2, r: RandomNumberGenerator) -> void:
	for k in 5:
		var c := o + Vector2(r.randf_range(4, 28), r.randf_range(4, 28))
		draw_colored_polygon(_ellipse(c, r.randf_range(2.5, 5), r.randf_range(2, 3.5)), _vary(_pal["stone"], r, 1.2))

func _terrace(o: Vector2, r: RandomNumberGenerator, x: int, y: int) -> void:
	for k in [[Vector2i(0, 1), Rect2(0, CELL - 4, CELL, 4)], [Vector2i(1, 0), Rect2(CELL - 4, 0, 4, CELL)]]:
		if _kind(x + k[0].x, y + k[0].y) not in ["terrace", "wall", ""]:
			draw_rect(Rect2(o + k[1].position, k[1].size), Color(0, 0, 0, 0.25))       # the drop off the rampart
	_cobbles(o, r, 4)

func _stairs(o: Vector2) -> void:
	for k in 5:
		draw_line(o + Vector2(3, 4 + k * 6), o + Vector2(CELL - 3, 4 + k * 6), Color(0, 0, 0, 0.25), 1.5)

func _awning(o: Vector2, r: RandomNumberGenerator, x: int) -> void:
	for k in 4:
		var c: Color = _pal["awning"] if (k + x) % 2 == 0 else _pal["awning2"]
		if (k + x) % 5 == 0:
			c = _pal["accent"].lerp(_pal["awning2"], 0.45)       # now and then a faded blue
		draw_rect(Rect2(o + Vector2(k * 8, 2), Vector2(8, CELL - 8)), _vary(c, r, 0.7))
	draw_rect(Rect2(o + Vector2(0, CELL - 6), Vector2(CELL, 6)), Color(0, 0, 0, 0.22))

func _haze(o: Vector2, r: RandomNumberGenerator) -> void:
	for k in 3:
		_blob(o + Vector2(r.randf_range(6, 26), r.randf_range(6, 26)), r.randf_range(5, 9), Color(0.72, 0.74, 0.35, 0.18), r)

func _ice(o: Vector2, r: RandomNumberGenerator) -> void:
	for k in 3:
		_dab(o + Vector2(r.randf_range(5, 27), r.randf_range(5, 27)), 12, 1.5, r.randf_range(-0.4, 0.4), Color(1, 1, 1, 0.6))

func _banner(o: Vector2, c: Color) -> void:
	draw_line(o + Vector2(10, 27), o + Vector2(10, 5), Color("4b3a2c"), 2.0)
	draw_colored_polygon(PackedVector2Array([o + Vector2(11, 5), o + Vector2(25, 9), o + Vector2(11, 14)]), c)

func _exit(o: Vector2) -> void:
	draw_circle(o + Vector2(16, 16), 11, Color(1.0, 0.95, 0.7, 0.18))
	draw_colored_polygon(PackedVector2Array([o + Vector2(16, 7), o + Vector2(23, 15), o + Vector2(9, 15)]), Color(1.0, 0.95, 0.75, 0.55))
