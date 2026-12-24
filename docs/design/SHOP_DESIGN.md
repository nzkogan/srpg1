# Al-San's shop

Not built. This page collects what Nick has decided (story ledger, Q373 to Q378, 2026-12-24), so it can be built in one go.

## Decided

- **How you get in:** the boss of Jost's gang drops "a member card to a secret shop later in the game" (Q373) if he is caught
  on the grain road. The game already remembers it: `flag_d03_boss` is `caught`.
- **What it is:** it "holds unique weapons, tomes, and items, and is run by a Sarnian named Al-San" (Q375).
- **Where and when:** Sarn, chapter 18 (`ch_r16`, `loc_sarn`), "around mid game" (Q376).
- **Showing the card** (Q377): "Al-San says 'well friends, you either have interesting allies or interesting enemies. Right
  this way.' And then you get the enhanced shopping menu".
- **On the shelves** (Q378): "Class upgrade items, rare combination weapons (requires skill in multiple weapon types),
  accessories, permanent stat boosts".

## What the game already has for each

- **Combination weapons:** built (`weapons.req_arts`). Three exist: the Halberd (axe and lance), the Maul (axe and brawl) and
  the Censer (reason and faith). The Maul and the Censer can't be found anywhere in the game today.
- **Accessories:** only Tyra's amulet, as a gift that always applies and takes no slot (`Progression.gifts`). An accessory you
  buy and hand to anyone needs a slot and a way to move it.
- **Class upgrade items:** none. Certifying costs gold from level 15 and nothing else, so what would the item do?
- **Permanent stat boosts:** none.

## To settle before building

- What everything costs, and how many of each there are.
- What a class upgrade item does that gold doesn't: certify early, skip the fee, or open a class nobody else teaches.
- "Enhanced" suggests an ordinary shopping menu too, for a company without the card. The game has no shop of any kind yet.
- Chapters 15 and 18 have the objective `purchase`, which was never built: neither can be won (tested 2026-12-24: every enemy
  beaten, 30 turns waited). Chapter 15 also blocks chapter 18 and the Throat Pass. Buying in battle and buying in a shop
  should probably be made together.
- Systems are frozen and the slice comes first, so this waits for Nick's word.
