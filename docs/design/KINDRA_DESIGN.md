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
5. At the monastery, the Avatar takes the herb and sees the past (Q286), confronts the old monk and forgives him (Q287).
   "The avatar receives a boon following the revelation" (Q288).

## Nick's scene: the dam (Q286)

> Solveig: Your memory will stay with us forever, you may now rest
>
> The gargoyle: Protect those below and you may have your wish. Know that this stone binds my nature, you may be in danger.
>
> Solveig: We must accept risk if we are to put fate in our own hands.
>
> The gargoyle: perhaps we are both ready for our sunset

## Nick's scene: the talk after the vision (Q320 to Q322)

Nick's words, with the three changes from Q321 and the line added in Q322. The ledger keeps the first version.

> The Avatar- I'm not sure I can believe what I just saw. Old monk- what's that, child? The Avatar- a village
> ablaze...men covered in...runes?...bells and an impossible figure, that somehow... I feel ...is you. Old monk-
> I've always thought I cut a fine figure, but I don't know that I'd call it impossible. The Avatar- was that you?
> That bull? Old monk- not in so many words, we'll call it a mutual benefactor. It's hard to tell anymore. The
> Avatar- why didn't you tell me any of this? Old Monk- can't say you've ever asked me if I made any pacts with the
> Old Ones as far as I remember. Avatar- you know what I mean! With how I've struggled with direction, who I should
> be... The old monk- a scout let me know they were on the move and I knew we couldn't reach you in time. But I
> knew someone who could, someone who has watched you longer than I, I suppose. Some of what you have heard of the
> Old Ones is true, some is not. Haagenti saved you on my behalf. Old Monk- to what end? Dedicate your life to
> revenge against shadowy figures you've never seen, likely as old as me? I've known those on that path. I wanted
> you to live, and that is not living.

Then: "The Avatar says he understands and embraces him" (Q321).

## Nick's scene: the last lesson (Q293)

At the monastery, after the Avatar has forgiven him. Verbatim. Nick will revise some of it (Q294).

> Old Monk- (smiling) what a blessing it is to see you shining on this day where I might teach you one final
> lesson. Avatar- As long as you aren't worried about throwing out your back master, I am happy to learn. Old Monk:
> This lesson is built on one I taught you long ago. Do you recall the chi riposte? Avatar- Of course, I use a
> defensive stance to absorb my target's force and reverse it. Old Monk - good, then you are ready. Sense the power
> that you have used in response, concentrate it within yourself, This rhythm will let you extract it in Soul
> Induction like so, assume your stance." The old monk performs the routine, extracts the power from himself,
> delivers a version of the blow. The avatar dutifully copies it. Old Monk - you learn far faster now than as a
> stubborn child. I'm glad that I could see you in this state before the bill came due. Avatar - bill came do? What
> do you mean? Aren't you done hiding things from me at this point? Old monk - I will after today young one. My
> toughest choices are behind me, and I hope I have lent you the strength to make yours. I will see you on the
> other side some day, don't judge me or our patron too harshly, we have all played our part. The monk steps back-
> "As drink to my lips, my blood is bound, Haagenti I am yours, as then as is now". Haagenti materializes from
> behind the monk, gives him a dark embrace and the old monk vanishes in to a portal to that heaven.

Afterwards: "The Avatar keeps the secret, the monk's knowledge remains, people mourn but life moves on" (Q295).

## Who meets the company (Q296)

"Bijou greets the party at the entrance of Kindra; they operate as a pure Marxist democracy." Bijou needs a row and a
portrait when the chapter is built. "Solveig presents to the town council, then they
vote. The council is a big circle of folks sitting down around a fire" (Q305). "She tells them
the truth, including what she stands to gain" (Q306). "Bijou speaks first, they ask
where the town will go" (Q307). "The Avatar answers, they tell them the monks took
them in" (Q308). The vote: "They stand up one
by one, Bijou stands last" (Q309). Open: Solveig's and the Avatar's words at the fire. Freeing Haagenti is for
an ending or a sequel (Q327), so this chapter only hints at it.
Haagenti had been watching the Avatar because "Haagenti was one of the gods Sargath bound" (Q323).
"He wants to be freed from the book" (Q324), which is "in the library of the capital city" (Q325).
"Sargath's heir has to strike his name out" (Q326). The talk with the old monk is written (Q319 to Q322, below).
The vision itself is written (Q317, in the ledger): Haagenti came because "the old monk called him to save the village" (Q318).
What they won't leave behind: "Their elderly, they have to get elaborate wagons" (Q310). The wagons can be escort cargo, as
in Diadem 3, so this needs no new rules. In the first wagon: "Bijou's grandmother Anjuli", the oldest person in Kindra (Q311). "She was in favor of
leaving; she tells Bijou to fetch her good boots" (Q312). At the monastery door: "The old monk opens it, he says 'come in'" (Q313). Then
"the weather is bad and they can't travel for a few days" (Q314), which is when the Avatar takes Kindred.
"The old monk suggests it, thinks he would benefit" (Q315). "He suspects enough and he's at peace with
it" (Q316).

## What the game already has

- Escorting civilians: a count, how many are needed, and people who must survive (`cargo_units`, `maps.cargo_needed`;
  The Drowned March).
- A unit whose death loses the map (`maps.must_live_ids`): Solveig would need it here.
- Healing at a distance, from level 10 (`HEAL_DESIGN.md`).
- Kindra on the world map (`loc_kindra`), with no chapter.

## What it would need

- **The three touches:** an action only Solveig has, beside the gargoyle, counted to three. The first one turns him
  from neutral to hostile.
- **A gargoyle who isn't killed by damage.** Open: what happens if his HP reaches 0 before the third touch.
- Rows for the chapter, the map and the scenes; art for the gargoyle (a brief for Antigravity).

## To settle

- Solveig is on the Assembly route only. Settled: "it's ok if some lore is route exclusive" (Q287). A Diadem run never
  learns that the old monk lied. Open: a run where she has died.
- **The Avatar's boon.** Nick: "not sure if it should open up a class or just improve might or add a combat skill"
  (Q288), then: "a combat skill that uses HP to increase damage". Not built: nothing can award it until this chapter
  exists. Proposal: the player chooses it before an attack; it costs 5 HP and adds 5 damage to each blow, the forecast
  shows both, and it can't be used if it would kill the Avatar. Given the way Tyra's amulet is (`gift:<map>:<unit>`: no slot).
  Paying HP on purpose is new code; the nearest thing today is a weapon's recoil. "The old monk teaches it to
  them, his last lesson" (Q289); "he's dying, the demon's pact is coming due" (Q290), and it takes "his soul, and all the wisdom he gained with it" (Q291), but "what he taught can't be taken back" (Q292), so the Avatar keeps the skill. Its
  name is Soul Induction (Q293). In the scene it builds on Chi Riposte, which the Avatar has
  from the start (`RIPOSTE_DESIGN.md`).
- When the chapter opens. It has to come after the party can heal at a distance.
- ~~The herb's name.~~ Settled: Kindred (Q287).
