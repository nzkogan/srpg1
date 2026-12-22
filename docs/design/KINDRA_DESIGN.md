# Kindra: the sunstone paralogue

Status: **planned, not built.** Nick's story (ledger, Q271 to Q286), 2026-12-22. It waits for the vertical slice. What
is his is quoted; the rest is a proposal.

## The chapter

1. The company comes to Kindra, below the gargoyle's dam. The town knows he is ready to die.
2. "The party evacuates the town before the dam breaks, the paralogue has logistics about evacuating the town
   downstream" (Q277).
3. "Solveig must reach the gargoyle and place her hand upon its chest three times. After the first time the gargoyle
   loses its sense of self and fights back. The party needs to have long range healing options by this point." (Q286)
4. The sunstone is destroyed and the dam breaks. The monks take the town in (Q284, Q285).
5. At the monastery, the Avatar takes the herb and sees the past (Q286).

## Nick's scene

> Solveig: Your memory will stay with us forever, you may now rest
>
> The gargoyle: Protect those below and you may have your wish. Know that this stone binds my nature, you may be in danger.
>
> Solveig: We must accept risk if we are to put fate in our own hands.
>
> The gargoyle: perhaps we are both ready for our sunset

## What the game already has

- Escorting civilians: a count, how many are needed, and people who must survive (`cargo_units`, `maps.cargo_needed`;
  The Drowned March).
- A unit whose death loses the map (`maps.must_live_ids`): Solveig would need it here.
- Kindra on the world map (`loc_kindra`), with no chapter.

## What it would need

- **Healing at a distance.** Heal only reaches an adjacent ally (`HEAL_DESIGN.md`). Nothing in the game heals from
  further away.
- **The three touches:** an action only Solveig has, beside the gargoyle, counted to three. The first one turns him
  from neutral to hostile.
- **A gargoyle who isn't killed by damage.** Open: what happens if his HP reaches 0 before the third touch.
- Rows for the chapter, the map and the scenes; art for the gargoyle (a brief for Antigravity).

## To settle

- Solveig is on the Assembly route only, and can die before this. A run without her has no Kindra as written, and then
  the Avatar needs another way to learn that the old monk lied.
- When the chapter opens. It has to come after the party can heal at a distance.
- Whether the herb's name is Kindred: he wrote "the Kindred drug".
