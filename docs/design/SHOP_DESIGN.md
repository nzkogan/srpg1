# Al-San's shop

Not built. This page collects what Nick has decided (story ledger, Q373 to Q381, 2026-12-24), so it can be built in one go.

## Decided

- **How you get in:** the boss of Jost's gang drops "a member card to a secret shop later in the game" (Q373) if he is caught
  on the grain road. The game already remembers it: `flag_d03_boss` is `caught`.
- **What it is:** it "holds unique weapons, tomes, and items, and is run by a Sarnian named Al-San" (Q375).
- **Where and when:** Sarn, chapter 18 (`ch_r16`, `loc_sarn`), "around mid game" (Q376).
- **Showing the card** (Q377): "Al-San says 'well friends, you either have interesting allies or interesting enemies. Right
  this way.' And then you get the enhanced shopping menu".
- **On the shelves** (Q378): "Class upgrade items, rare combination weapons (requires skill in multiple weapon types),
  accessories, permanent stat boosts".
- **New combination weapons** (Q379): "Tiger Shuriken are a new combination item sold there (gauntlet + sword), the bardiche
  (axe + sword), the slingshot (gauntlet + bow)". In the workbook with drafted numbers; nothing hands them out yet.
- **Accessories** (Q379): "named after demons enhancing each main stat type, we'll research the demon associated with each".
- **Who made them** (Q380): "acolytes of the demons made the accessories".
- **Class upgrade items are class crests** (Q380): "Al-San sells class crests that open up weapon possibilities".
- **The shuriken** (Q380) "are the go-to weapon of the Tigers". Al-San has them by "resale, Al-San knows lots of people" (Q381).

## Research: a demon for each stat (2026-12-24)

Source: the Ars Goetia as edited by Joseph H. Peterson, http://www.esotericarchives.com/solomon/goetia.htm (British Library
Sloane MS 3825). Quotes keep its spelling. A proposal for Nick to choose from, not canon. All eight are among canon's 72.

| Stat | Demon | Why |
|---|---|---|
| HP | Buer (10) | "healeth all distempers in Man" |
| Strength | Marchosias (35) | "is a strong fighter" |
| Magic | Paimon (9) | "can teach all arts and siences, and other secret Things" |
| Dexterity | Leraje (14) | "in the likeness of an archer, cladd in green carring a Bow and quiver" |
| Speed | Seere (70) | "can pass over the whole world in the Twinckling of an Eye" |
| Luck | Bune (26) | "giveth Riches to a man". Also the spirit drafted for Sarn itself |
| Defense | Sabnock (43) | "an armed souldier with a Lyons head"; builds castles "to furnish them with armour" |
| Resistance | Flauros (64) | "will not suffer him to be Tempted by any spirit or otherwise" |

- Best fits: Leraje, Seere, Sabnock. Loosest: Bune (riches, not luck) and Paimon (knowledge, not magic power).
- Left out on purpose: Haagenti, Samigina and Belial, who already have parts in the story.

## What the game already has for each

- **Combination weapons:** built (`weapons.req_arts`). Three existed before Q379: the Halberd (axe and lance), the Maul (axe and brawl) and
  the Censer (reason and faith). The Maul and the Censer can't be found anywhere in the game today.
- **Accessories:** only Tyra's amulet, as a gift that always applies and takes no slot (`Progression.gifts`). An accessory you
  buy and hand to anyone needs a slot and a way to move it.
- **Class crests:** none. Certifying costs gold from level 15 and nothing else. A crest opens a class that gold alone can't.
- **Permanent stat boosts:** none.

## To settle before building

- What everything costs, and how many of each there are.
- **Who can use the combination weapons.** A unit's weapon types come from its class. Every pair has one but lance + rite, which the Templar left (Q383). The class crests need classes to open; Nick named them
  from the grid in `WEAPON_PAIRS.md` (Q382). The Spellblade, Arcane Knight, Battlemage, Sagittarian,
  Chevalier, Monk, Cestus, Guardian, Warden, Kyudoka and Vanguard exist now, and open after the Sarn chapter until crests are built.
- "Enhanced" suggests an ordinary shopping menu too, for a company without the card. The game has no shop of any kind yet.
- Chapters 15 and 18 have the objective `purchase`, which was never built: neither can be won (tested 2026-12-24: every enemy
  beaten, 30 turns waited). Chapter 15 also blocks chapter 18 and the Throat Pass. Buying in battle and buying in a shop
  should probably be made together.
- Systems are frozen and the slice comes first, so this waits for Nick's word.
