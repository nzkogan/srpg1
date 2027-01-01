# Chapter 4, the ambush at the capital: a plan

**Not built.** Nick, 2027-01-01: "Are we sure this shouldn't just be chapter 4? Do we have something better?" Nothing better exists: the slot has been
empty since 2026-11-17, when the old chapter 4 (Thessala Harbour, drafted, no story) was cut. Read as: make the ambush chapter 4. He hasn't said yes
in so many words. The title is his to give.

## What Nick has settled

- Hedron's raven goes to his liaison in the capital: "Tigers far from jungle. Bait the hook" (ledger Q510). The company doesn't know.
- The bait: "The grain destination intel; informing the known double agent will lead to an ambush" (Q511).
- The double agent: "A Tiger named Eldos" (Q512). He (Q513).
- The battle: "The company is present but split in two; one group has to stay alive, the second group can either try to re-join or take out Eldos
  themselves, should be roughly equivalent difficulty. We see the Tigers take out a few city guardsmen pretty easily." (Q513)
- Correcting the line above: "You don't win by reaching the other group, it just makes the final portion of the fight easier. Goal remains to capture Eldos, he'll have dialogue after battle." (Q513) So there is one way to win, and Eldos is he.
- What splits them: "The Avatar is signing documents, Hedron knows they are about to ambush and stays separate." (Q514)
- Why Hedron doesn't warn the Avatar: "He needs to corner Eldos and kill as many tigers as possible, the party would object to being bait" (Q515) The company doesn't know that yet.
- Eldos's first line once he's captured: “You bastard. What do you want now?” (Q516)
- Hedron answers: “Come now Eldos, you've met my father! But to answer your question, you'll tell me why the Tigers are here, what interest they have in Filus, and why I shouldn't cut out your tongue, in that order.” (Q517)
- Eldos answers: “The Tigers want the west distracted, they think something big is coming, but I don't know why. Filus has his hands in many cookie jars, it doesn't look like he was caught this time. And my tongue? Well, it's the only path to having your cake and eating it too.” (Q518)
- Afterwards: "Hedron meets with Filus, they agree to ship Eldos back to the River Kingdoms." (Q519) "Everyone sees Hedron and Filus's deal." (Q522) So it's a scene, before the Avatar's argument with Hedron.
- Filus's first line, in that scene: “Ah, here are my weary travelers. It is good to see you all in one piece. Hedron was right to speak highly of you.” (Q523, with "hear" read as "here")
- Hedron: “I trust you are well Filus. You may also note the rattle of the snake in our company. I would prefer we let my people…adjudicate properly.” Filus: “I see Hedron. I can accept that…for a price. This little band has done quite a job with this last task, and we both know good people are hard to find. I could use some good people a little longer.” (Q524) Read, not confirmed: Eldos goes to Hedron's side in Cyrgus, and Filus's price is the company's service, which leads to chapter 5.
- The end of the scene: The Avatar steps up. “Excuse me, may I join this cattle auction? I can't speak for everyone-“. Filus: “10,000.” The Avatar- Excuse me? Filus- “10000 gold. 2000 up front, 8000 upon successful delivery. I believe that should be appropriate, don't you agree?” The Avatar- eyes grow big. “Ah yes.” Looks around. “Perhaps I can speak for everyone…sold” (Q525) Read, not confirmed: the Avatar's argument with Hedron comes after Filus has gone.
- Who is in each group: "the split of the party can be RNG, I don't really care, whatever is balanced" (Q522) Read as: random but balanced, with the Avatar always in the first group and Hedron always in the second.
- Hedron can't be dead by then: he's "just retired from use in battle permanently" (Q522). If he has retired, he still sends the raven and is in the scenes, but the second group fights without him.
- The Avatar, to Hedron: “What are you playing at man? We could've been killed! And we're not even killing this, this…” Hedron: “Take it as a compliment, I assessed your skills, and found you worthy. No need for complications.” (Q520) Read, not confirmed: once the company knows Eldos is being sent away alive.
- How it ends: The Avatar: “Hedron, I need you to be straight with me when the team is in danger.” Hedron: “And I absolutely will, when the danger is real, and I suspect it soon shall be.” (Q521)

## Reading, to confirm

- The Avatar's group is the one that has to stay alive, caught while signing for the grain. Hedron is with the second group.
- The battle is lost if the Avatar falls, as every battle already is. So no new rule is needed.
- Beating Eldos wins. He is captured in the scene after the battle, where he speaks, so the battle needs no new capture rule.
- The guards fall in the scene before the battle.

## What the game can do already

| Part | Today | For this battle |
|---|---|---|
| A split start | Yes: `maps.start_tiles` puts named people anywhere (The Drowned March) | It needs a small addition: deal the company between two sets of tiles at random, evenly by strength |
| Beat Eldos to win | Yes: `objective_verb` = `beat_bosses` | Enough |
| Rejoining makes the end easier | Yes, without any rule: more of the company is there to fight | Enough |
| One group has to stay alive | Yes: the Avatar's death loses any battle, and the Avatar is in that group | Enough |
| The Tigers cut down the guards | In a scene, as words: yes. As fighters on the map: no, there is no third side | The scene |

Nothing here needs a new rule for the player to learn.

## What it would take

- A chapter and a map on the Diadem route only, at level 7 or 8. Chapter 5 would open after it. The Dove Colony stays open after chapter 3.
- Suggested ground: the chapter 1 docks, reworked, because the Avatar was a clerk there. DRAFTED idea.
- Tiger fighters: none exist. Their weapon does ("the go-to weapon of the Tigers", the Tiger Shuriken, Q380).
- Going straight for Eldos and rejoining first should be about as hard as each other ("roughly equivalent difficulty"), measured with `autoplay_run.gd`.

## What it still needs from Nick before it can be built

1. A yes that this is chapter 4, and its title.
2. The scene before the battle: what the company says on arriving, who the Avatar signs for, and what anyone says as the guards fall.
3. Where in the capital it happens. Claude's suggestion is the docks from chapter 1.

## Filus's 10,000, if it were paid as the game's gold (checked 2027-01-01, not built)

- Winning chapters 1 to 10 pays about 4,200 gold, or 6,100 with Hedron in every battle he can be in. The wagons add up to 2,000, and side chapters more.
- So 2,000 after chapter 4 and 8,000 after chapter 5 would more than double the company's money by chapter 10.
- There is little to spend it on by then: iron and steel weapons (150 and 300) and a warhorse (400). Silver comes after chapter 20, and class
  changes start at level 15, while the company reaches chapter 10 at about level 12.
- Later it would pay for about 33 class changes at 300 each, so money would stop mattering for most of Act 2.

## Open, but it can be built without these

- Whether the 10,000 is gold or crowns, and how much of it the player gets (Q525).

- How long Hedron and Filus have known each other (Q523).
- Who Hedron's father is, and how Eldos met him (Q517).
- Who Hedron's liaison is.
- What the Tigers think is coming (Q518), and what danger Hedron suspects (Q521).
- On the map, the grain road is farther from the capital than Minix is. Swapping the two would fix it. Waiting for Nick's yes.
