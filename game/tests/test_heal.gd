extends SceneTree
## Heal (Nick, 2026-12-19, story ledger): any unit whose class has the faith art restores heal_base + MAG to an adjacent
## wounded ally, never past max HP; it takes the healer's action and earns heal_exp. Enemy faith units heal an ally they
## can stand beside when it is below enemy_heal_below_pct of its max HP, instead of attacking.
## Run from the repo root:
##   godot --headless --path game --script res://tests/test_heal.gd
## Exits 0 if every check passes, 1 otherwise.

var _failures: int = 0
var _checks: int = 0

func check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		print("FAIL: ", label)

func _initialize() -> void:
	await process_frame
	await _player_heal()
	await _far_heal()
	await _no_healer_no_help()
	await _sigrun_heals_from_d01()
	await _templar_heals()
	await _enemy_heal()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

func _load(map_id: String, reset := true) -> Node:
	if reset:
		root.get_node("GameState").reset()
	var m: Node = load("res://scenes/%s.tscn" % map_id).instantiate()
	root.add_child(m)
	await process_frame
	return m

func _index_of(m: Node, pid: String) -> int:
	for i in m.units.size():
		if m.units[i].get("punit_id", "") == pid:
			return i
	return -1

## Puts `pid` on the tile beside `of` (to the right) and returns the direction from `of` to it.
func _beside(m: Node, pid: String, of: String) -> Vector2i:
	var dir := Vector2i(1, 0)
	m.unit_positions[pid] = m.unit_positions[of] + dir
	return dir

func _has_entry(m: Node, label: String) -> bool:
	for e in m.action_entries():
		if e["label"] == label:
			return true
	return false

func _player_heal() -> void:
	var prog: Node = root.get_node("Progression")
	var m: Node = await _load("map_a02")
	var maren := _index_of(m, "u_maren")
	var brandt := _index_of(m, "u_brandt")
	check(maren >= 0 and brandt >= 0, "map_a02 deploys Maren and Brandt")
	check(m.can_heal(m.units[maren]) and not m.can_heal(m.units[brandt]), "Maren (faith) can heal; Brandt (lance) can't")
	check(m.status_text.contains("[H] heal"), "the key help lists [H] heal where someone can heal")
	m._select_unit(brandt)
	check(not _has_entry(m, "Heal"), "Brandt's menu has no Heal")
	m._select_unit(maren)
	check(_has_entry(m, "Heal"), "Maren's menu offers Heal")

	var dir := _beside(m, "u_ricberta", "u_maren")
	var max_hp := int(m.defender_row_for("u_ricberta").get("hp", 0))
	m.unit_hp["u_ricberta"] = max_hp
	check(not m.heal_toward(dir) and m.info_text.contains("not hurt"), "an unhurt ally can't be healed")
	check(not m.attacked_this_turn.has("u_maren"), "a refused heal costs no action")

	var mag := int(m.units[maren].get("mag", 0))
	var amount: int = m.heal_amount(mag)
	check(amount == 10 + mag, "a heal restores 10 + MAG (%d)" % amount)
	m.unit_hp["u_ricberta"] = 1
	var exp_before: int = prog.exp_of("u_maren")
	var want_exp := int(round(prog.param("heal_exp") * prog.exp_multiplier("u_maren")))
	check(m.heal_toward(dir), "Maren heals Ricberta")
	check(int(m.unit_hp["u_ricberta"]) == mini(max_hp, 1 + amount), "Ricberta gains 10 + MAG HP")
	check(m.attacked_this_turn.has("u_maren"), "healing takes Maren's action")
	check(prog.exp_of("u_maren") == exp_before + want_exp or prog.level("u_maren") > 5, "Maren earns the heal's EXP")
	check(m.info_text.contains("heals") and m.info_text.contains("EXP"), "the message says who healed whom, and the EXP")
	check(not m.heal_toward(dir), "no second heal in the same turn")
	m._select_unit(maren)
	check(not _has_entry(m, "Heal"), "after acting, the menu drops Heal")

	m.attacked_this_turn.erase("u_maren")
	m.unit_hp["u_ricberta"] = max_hp - 2
	m._select_unit(maren)
	check(m.heal_toward(dir) and int(m.unit_hp["u_ricberta"]) == max_hp, "a heal never passes max HP")
	m.queue_free()
	await process_frame

## Far heal (Nick, 2026-12-22, ledger Q287): from far_heal_level, an ally up to far_heal_range away, far_heal_uses a battle.
func _far_heal() -> void:
	var gs: Node = root.get_node("GameState")
	var prog: Node = root.get_node("Progression")
	var m: Node = await _load("map_a02")
	var maren := _index_of(m, "u_maren")
	var me: Vector2i = m.unit_positions["u_maren"]
	var reach := int(prog.param("far_heal_range"))
	var uses := int(prog.param("far_heal_uses"))
	var step := Vector2i(1, 0) if me.x + reach + 1 < m.grid[0].length() else Vector2i(-1, 0)
	for pid in m.unit_positions.keys():
		if pid not in ["u_maren", "u_brandt"]:
			m.unit_positions[pid] = Vector2i(m.unit_positions[pid].x, 0)
	m.unit_positions["u_brandt"] = me + step * reach
	m.unit_hp["u_brandt"] = 1
	m._select_unit(maren)
	gs.progression["u_maren"]["level"] = int(prog.param("far_heal_level")) - 1
	check(m.far_heals_left(m.units[maren]) == 0 and not m.heal_at(me + step * reach), "too low a level: no far heal")
	gs.progression["u_maren"]["level"] = int(prog.param("far_heal_level"))
	check(m.far_heals_left(m.units[maren]) == uses, "at the level, every far heal is ready")
	m._begin_heal()
	check(m.info_text.contains("up to %d tiles" % reach), "the heal prompt offers it")
	m.unit_positions["u_brandt"] = me + step * (reach + 1)
	check(not m.heal_at(me + step * (reach + 1)) and m.info_text.contains("too far"), "past the range is refused")
	check(not m.attacked_this_turn.has("u_maren") and m.far_heals_left(m.units[maren]) == uses, "and a refusal costs nothing")
	m.unit_positions["u_brandt"] = me + step * reach
	var mag := int(m.units[maren].get("mag", 0))
	var max_hp := int(m.defender_row_for("u_brandt").get("hp", 0))
	m._heal_mode = true
	m._heal_click(me + step * reach)
	check(int(m.unit_hp["u_brandt"]) == mini(max_hp, 1 + int(prog.param("far_heal_base")) + mag), "a click heals from afar for less than a close heal")
	check(m.attacked_this_turn.has("u_maren") and m.info_text.contains("from afar"), "it takes the action, and says so (%s)" % m.info_text)
	var snap: Dictionary = m.capture_state()
	m.far_heals_used.clear()
	m._restore_progress(snap)
	check(m.far_heals_left(m.units[maren]) == uses - 1, "a suspended battle remembers it")
	for i in uses - 1:
		m.attacked_this_turn.clear()
		m.unit_hp["u_brandt"] = 1
		m.heal_at(me + step * reach)
	m.attacked_this_turn.clear()
	m.unit_hp["u_brandt"] = 1
	check(m.far_heals_left(m.units[maren]) == 0 and not m.heal_at(me + step * reach), "then there are none left this battle")
	m.unit_positions["u_brandt"] = me + step
	check(m.heal_at(me + step), "but a heal beside the healer still works")
	m.queue_free()
	await process_frame

func _no_healer_no_help() -> void:
	var m: Node = await _load("map_d10")
	check(not m.status_text.contains("[H] heal"), "d10 (no faith unit) doesn't list [H] heal")
	m.queue_free()
	await process_frame

## Sigrun heals from d01, the Diadem route's first map (Nick, 2026-12-21): sword + faith, her stats unchanged.
func _sigrun_heals_from_d01() -> void:
	var m: Node = await _load("map_d01")
	var sig := _index_of(m, "u_sigrun")
	check(sig >= 0 and m.can_heal(m.units[sig]), "Sigrun deploys on d01 and can heal")
	check(m.status_text.contains("[H] heal"), "d01 lists [H] heal")
	check(str(m.units[sig].get("weapon_art", "")) == "sword", "she still fights with a sword")
	var other := ""
	for pid in m.unit_positions:
		if pid != "u_sigrun" and pid != "u_avatar":
			other = pid
			break
	var dir := _beside(m, other, "u_sigrun")
	m.unit_hp[other] = 1
	m._select_unit(sig)
	check(m.heal_toward(dir) and int(m.unit_hp[other]) == 1 + 10 + int(m.units[sig].get("mag", 0)), "Sigrun heals for 10 + MAG (13)")
	m.queue_free()
	await process_frame

func _templar_heals() -> void:
	var gs: Node = root.get_node("GameState")
	var prog: Node = root.get_node("Progression")
	gs.reset()
	prog.state("u_ricberta")
	gs.progression["u_ricberta"]["level"] = 15
	gs.gold = 5000
	check(prog.promote("u_ricberta", "cls_templar")["ok"], "Ricberta certifies as a Templar")
	var m: Node = await _load("map_a02", false)
	var ric := _index_of(m, "u_ricberta")
	check(m.can_heal(m.units[ric]), "a Templar can heal")
	var dir := _beside(m, "u_brandt", "u_ricberta")
	m.unit_hp["u_brandt"] = 1
	m._select_unit(ric)
	check(m.heal_toward(dir) and int(m.unit_hp["u_brandt"]) > 1, "Templar Ricberta heals Brandt")
	m.queue_free()
	await process_frame

func _enemy_heal() -> void:
	var m: Node = await _load("map_a02")
	var boyan = null
	var levy = null
	for e in m.enemies:
		if e.archetype.get("enemy_id", "") == "ea_preacher_boyan":
			boyan = e
		elif levy == null and e.kind == "mook":
			levy = e
	check(boyan != null and levy != null, "map_a02 has Boyan and a levy")
	levy.pos = boyan.pos + Vector2i(1, 0)
	var player_hp_before: Dictionary = m.unit_hp.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7

	levy.hp = int(ceil(levy.max_hp * 0.7))
	var hp_70: int = levy.hp
	m.enemy_log.clear()
	m._enemy_act(boyan, rng)
	check(levy.hp == hp_70, "an ally at 70% isn't healed (the threshold is 60%)")

	levy.hp = 2
	m.enemy_log.clear()
	m._enemy_act(boyan, rng)
	var mag := int(boyan.archetype.get("mag", 0))
	check(levy.hp == mini(int(levy.max_hp), 2 + 10 + mag), "Boyan heals the hurt levy for 10 + MAG")
	check(" ".join(m.enemy_log).contains("heals"), "the enemy log says so")
	check(m.unit_hp == player_hp_before, "a turn spent healing hurts no one")
	m.queue_free()
	await process_frame
