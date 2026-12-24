# Heal

Nick, 2026-12-19 (story ledger): "Yes, design a heal action for faith classes". Before this, nothing healed on
command. Faith was an attack art, and HP came back only from a few weapon effects (heal_allies, renew, drain) and the
Simurgh mount.

## The rule

- **Who.** Any unit whose class has the faith art, primary or secondary. At the start that's Maren (Trained
  (faith)) and Anselm (Martyr) on the Assembly route, and Sigrun (the Vitez, her own sword + faith class) on the Diadem route. She loses it if she certifies as a Swordmaster (sword only); the Exarch, her senior form, isn't reachable yet. After certifying, it's also Bishop, Great shield,
  Valkyrie, Seraph knight, Templar, Ferryman, Pardoner, Miasma Warden, Monk, Astrata and Krivis. Units canon's units table doesn't
  hold (the prologue's roster, guests) heal if their weapon art is faith, so Ilat can heal in the prologue.
- **How.** [H], or Heal in the action menu, then an arrow key or a click on an adjacent ally. It restores
  `heal_base` (10) + the healer's MAG, never past max HP. An unhurt ally is refused, and a refusal costs nothing.
- **Cost and reward.** It takes the healer's action for the turn; the healer may still move first. It earns
  `heal_exp` (10, an equal-level fight's worth) with the unit's EXP multipliers, so healers level without fighting.
  Level-ups show in the message.
- **Enemies heal too.** On its phase, an enemy faith unit first checks for a wounded ally. If it can stand beside
  one below `enemy_heal_below_pct` (60%) of max HP, it moves there and heals the most hurt one instead of attacking.
  A Martyr's Provoke still comes first: a provoked healer attacks. Today's enemy healers are Boyan the preacher
  (a02) and the Simurgh (p_simurgh). Both are bosses who hold their tile, so each heals only an ally standing
  beside it.
- **Numbers** are canon rows in `promotion_rules`: `prm_heal_base`, `prm_heal_exp`, `prm_enemy_heal_below_pct`
  (tools/canon_edits/heal_action.py).
- **Code:** `map_grid.gd` (`can_heal`, `heal_amount`, `heal_toward`, `_enemy_try_heal`), and the auto-player
  (`tools/autoplay.gd` step 5: a healer tends the most hurt ally under half HP it can reach, before fighting).
  Tests: `game/tests/test_heal.gd`.

## Far heal (2026-12-22)

Nick (ledger, Q287): "We need a white magic equivalent of physic before this", where "this" is Kindra. From
`far_heal_level`, a roster unit who can heal may also click a wounded ally up to `far_heal_range` tiles away. It
restores `far_heal_base` + MAG and can be cast `far_heal_uses` times a battle by each healer. It costs the action and earns the
same EXP. A suspended battle keeps the count. Code: `map_grid.gd` (`far_heals_left`, `heal_at`); rows from
`tools/canon_edits/far_heal.py`.

## Drafted guesses to confirm

- The 60% threshold for enemy healers, and that healing always beats attacking for them when it applies.
- Far heal's four numbers: level 10, 6 tiles, 3 a battle, 5 + MAG.
- Cargo wagons can be healed like anyone.
- ~~The Diadem route has no healer until level 15.~~ Settled 2026-12-21: Sigrun heals from d01 with a sword + faith
  personal class, the Exarch (tools/canon_edits/sigrun_healer.py, exarch_name.py).
- The auto-player heals allies under 50%. It's a measuring stick, not a design choice.

## Not built

- A heal effect in the view (a number or glow on the healed unit). That's view work for Antigravity, in
  `map_view.gd`. The rules only write the message line.
- Staves or any separate healing item. A heal uses no weapon and spends no uses.
- Area heals, status cures. Enemies and the auto-player never far heal.
- A name for the far heal. Physic is Fire Emblem's, so the game just says "heals from afar" until Nick names it.
