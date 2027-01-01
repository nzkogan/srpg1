# His Lake: a plan

**Built on 2027-01-01 with stand-in art:** the trial's map, the heads and the door, and every scene below. Rules, numbers and guesses are in `HEADS_AND_DOOR_DESIGN.md`; the art
is briefed in `docs/briefs/2027-01-01-his-lake-shrine.md`. Where a section below says "not built" it was written before that. The lines still missing show in the game as TK.
It opens after chapter 7 on the Diadem's road (The Stranded Harbour) and after chapter 7 on the Assembly's (The Upper Scar). It's optional.

## What is Nick's

- Why the company goes: "They want to know why the remaining hermits have not gone insane" (ledger Q555). Claude's reading, not confirmed: after Forneus is beaten, his
  worshippers flee in hysterics (Q551), and the hermits who worship the Venerated (Q541) stay calm.
- Who Pambo is: he and the Venerated are "one and the same" (Q438). The company doesn't know. "they only put it together after they leave the islands and the
  sanctification is about to occur; you talk to the various villagers to get the clues that he checks all of the boxes" (Q439)
- The clues: "he always wears long sleaves covering his wrists and throat, even in a seemingly tropical environment; very few in the village remember a time before
  his presence, but he clearly doesn't resemble the native inhabitants; he speaks in riddles, always encouraging people to take their own thoughts to the furthest
  possible 'logical' conclusion; animals seem oddly charmed by him, and his presence feels vaguely narcotic to the party" (Q440)
- The talk:
  1. Pambo: "Does your journey follow what you actually seek?" (Q441)
  2. The Avatar: "well, right now as best as I can tell I'm seeking you" (Q442)
  3. Pambo: "then surely you have succeeded. What shall you do next?" (Q443)
  4. The Avatar: "We have seen a sea change among many of the people here following…certain circumstances changing. Yet some remain unaffected, perhaps even…encouraged? And they seem to orbit you, even if at a distance. Do you know why?" (Q444). On the Diadem's road only; the Assembly's version is
     `TK: what does the Avatar say to Pambo if the company never saw the harbor?`
  5. Pambo: "I can only assume they follow their heart's content, just as I hope the same for you." (Q556). The wording is left alone; he has been asked about "follow their heart's content".
- Why him: the calm hermits "seem to orbit you, even if at a distance" (Q444).
- If the company slew the Karkadann, the shining bird nests near him (Q437).

- The battle: "I think we bust out a soul trial that shows something like a flashback to the time of the venerated. I want something like the vibe of Shirley's
  Shrine in Legend of Dragoon as a setting." (Q557)

- The level: "So I think the level design should be fighting in the foreground, trying to reach the condemned saint who is locked behind a door of some sort towards the back of the level. Clearing enemies lets the character interact with a giant head that recites charges towards the saint in different corners of the map. Completing all opens the door, and then you see the saint martyred anyway." (Q558)

## The level (approved: "Yes build all of it", 2027-01-01)

The door rule below is an approved exception to the systems freeze. It's being built with stand-in art in a separate thread, on its own branch. Maps, scenes and game data for
the lake belong to that thread; this plan keeps the story.

Claude's reading: the saint is behind a door at the back. Giant heads stand around the map (no longer only in the corners, see below). Beat a head's guards and a character can use it, and it
recites a charge. When all have spoken, the door opens, and the saint is martyred anyway.

| Piece | In the game now | What's missing | Smallest version |
|---|---|---|---|
| Use a head | Stopping on a gold-framed tile does something once: a family's gift at the weighbridge, the root at the Dove Colony | The tile can only give an item or be the one prize | The same tile, which marks a head as having spoken |
| Only after its guards are beaten | Units block each other's squares, so a guard standing on the tile keeps everyone off | Nothing ties a group of enemies to a place | No new rule: a boss stands on each head's tile. Only bosses keep their post; ordinary enemies walk off to attack. A map can have several. Fuller version: name each head's guards, and it stays silent until they're down |
| The head speaks | One line of text in the panel during a battle | Scenes play only before and after a battle | One line per head in the panel; more would need a new kind of scene |
| The door opens | A Sapper can turn a wall into a way through, for good. At the Dove Colony the way out opens once the root is taken | Nothing opens when several things are done | Count the heads; when the last one speaks, the door's wall tiles open the same way |
| The win | Getting to a tile wins (24 maps) | It doesn't wait for the door, but the closed door does that by itself | None needed |
| The martyrdom | A scene after the battle | Nothing | A normal scene after the win |

So there is one new rule: several tiles that each speak once, and a door that opens after the last. The Retrieve goal got the same kind of exception (Q434).

Where the heads stand: "Doesn't have to be corners, can generally distribute around the map" (Q558, changed). Claude's reading, not confirmed: seven heads, one
charge each. The charges (Q559) come in this order, whichever head the player starts with:

| Head used | Charge | Whose |
|---|---|---|
| 1st | Conspiracy against the church | Nick's |
| 2nd | Idolatry | Nick's |
| 3rd | Unlawful use of state property | Nick's |
| 4th | Feeding the condemned | Claude's, approved |
| 5th | Refusing to name an accomplice | Claude's, approved |
| 6th | Showing no fear before the court | Claude's, approved |
| 7th | Evading a lawful death | Claude's, approved |

The order needs nothing beyond the one new rule above, because the map has to count the heads anyway: the count picks the line, not the head.

Claude's suggestion, not confirmed: three heads have a boss standing on them, and four don't.

- **An unguarded head works with what the game has.** It's like the family's door at the weighbridge: anyone who stops on it uses it, without losing their action.
  Nick's design says "Clearing enemies lets the character interact", so put ordinary enemies around those heads. They'd leave to attack, so a fast unit
  or a flier could reach a head without a fight.
- **Seven isn't too long if most are unguarded.** Claude's estimate is 7 to 10 turns with six people splitting up, in line with the game's longer maps (8 to 10). Seven guarded
  heads would be seven boss fights, which is too many. Check it with the auto-player once it's built; it doesn't know how to use heads, so it would have to learn.

- "Refusing to name an accomplice" is about the Venerated, who was hidden alive (Q403). The head mustn't say who, or the company learns it too early (Q439).
- "Evading a lawful death" points to the blood that saved Pintra (Q387). It implies Pintra was already condemned when the Venerated saved him, which canon doesn't say.

The full lines the heads say are `TK: how does each head put its charge?`

Claude's notes for the map, not Nick's: put the heads at different distances, the guarded ones nearest the door; six people can go, so the company has to split up; the door should be in sight from the start.

### The ghost soldiers (DRAFTED, not built)

Nick: “Ghost soldiers of varying classes” (Q568). Nobody in the game explains who they were. Every one is an enemy the game already has, so there are no new classes or rules, and no brigands.
The company arrives at about level 12.

| Ghost | Where | Level | Weapon | What it asks of the player |
|---|---|---|---|---|
| Sentinel | Guards the head nearest the door | 14 | Sword, heavy armor | Nobody slips past it; bring magic |
| Sniper | Guards a head | 14 | Bow | Shoots from two tiles, helpless up close |
| Warlock | Guards a head | 14 | Magic | Burns armor; falls to a blade |
| Swordmaster | Roams | 12 | Sword | Quick, strikes twice |
| Falcon knight | Roams | 12 | Lance, flies | Over any wall, so the back line isn't safe |
| Billman | Roams | 12 | Halberd | Hard on anyone mounted |
| Soldier | Roams | 12 | Lance | The plain one |
| Bishop | Roams, near the others | 12 | Faith | Heals the rest; take it first |

- Eight is more than the other maps around this level, which have three to five. Six people splitting up over seven heads need that many, but check it with the auto-player.
- Armored enemies have so far been kept for chapter 19 on (Claude's guess at the time). One here would be the first.
- Looking like ghosts is art: a tint on the battle tokens, for Antigravity.

## When the door opens

- Pintra says: "Thank you" (Q560). **Claude's reading, not confirmed:** Nick may only have been thanking Claude.
- Then "you see the saint martyred anyway" (Q558): "a pillar rises from the earth, Pintra falls from it, and then the pillar crumbles and buries him" (Q561).

What canon says about executions: almost nothing, and nothing from Pintra's time.

- Maren's gang "was hanged" (Q398), in the present.
- The Hierophant can be executed after his trial in Act 3. The workbook doesn't show how; its model is Jan Hus, who was burned.

How it's shown: Nick asked for characters who act during scenes ("do number 2", Q561). It's built on the branch `claude/project-thread-gcbgk7`, not merged here or to
main. It includes a try-out of this death in stand-in shapes (`game/dialogue/tryouts/pillar.txt`; how it works: `docs/design/SCENE_ACTING_DESIGN.md` on that branch).
The try-out assumes Pintra is standing where the pillar rises, falls to one side, and the pillar comes down that way. The final pillar and rubble are art for Antigravity.

The pillar: "It's supernatural, it doesn't need explaining" (Q562). Closed. Nobody in the game explains it, and no scene should hint at a cause.

Echoes to know about: the Hierophant is "buried alive by what appears to be an avalanche" (Q181), so he and Pintra are both buried by the earth. And the lake's
old reward, Svyatogor's Grip, is named for a giant the earth couldn't bear.

## Back on the island with Pambo

- Pambo speaks first: “I believe you have seen enough to guide you and understand this place; you will find your time more precious elsewhere” (Q563). The wording is left alone; he has been asked about it.
- The Avatar answers, then turns to the company: “I see. I don't know if understand is the word, but certainly feel something.” [TK: what the Avatar calls the company, if anything] “I think we've seen enough here by any reckoning. We ship off tomorrow.” (Q564). "Team" is to be replaced; the clipped "I" before "certainly" is deliberate (Q565).
- So there is one evening left before they sail.

Claude's reading of the order, not confirmed: the talk (Q441 to Q556) comes before the trial, and a short scene with him follows it. The draft has the whole talk after
the battle. The game can play scenes on both sides of a battle, so either works.

What Pambo can't give away yet, because the company only works it out after leaving the islands (Q439):

- That he's the Venerated (Q438), or that the Venerated is alive.
- That Pintra was his disciple, that he bled for him (Q387), or that he's the accomplice Pintra wouldn't name (Q559).
- His wrists and throat, which he keeps covered (Q440).
- So he can't correct a detail of the trial, say Pintra's name as a friend would, or grieve more than a hermit would. The player may notice that he says too little.

How it could end: nothing in canon fixes a parting. What it has to leave in place:

- The villagers of Pelagos still have to be talked to for the clues (Q439, Q440). Pambo is sending the company away, so that fits either before they reach him or on
  the way out. The lines aren't written, and nothing lets the player talk to villagers yet: the smallest version is a scene.
- After that, nothing of Nick's is set on the islands. They work out who he is only when "the sanctification is about to occur" (Q439), which is on the Enlightened
  One's road, in Act 3. On other roads they may never know. Who works it out isn't said.
- The company came to learn why some hermits are calm (Q555). He has only said "I can only assume" (Q556).
- If the company slew the Karkadann, the shining bird nests near him (Q437).
- The next main chapter on the Diadem's road is Vashti Gate.

## The last evening, on Pelagos

- First villager: “whatever you believe yourself capable of, Pambo believes in you tenfold” (Q565).
- Second villager: “We used to keep cats on our fishing boats, but they all seemed to find their way to Pambo.” (Q566). It plants the animals clue.
- Claude's reading, not confirmed: the chapter ends here. The sleeves, and how few remember a time before him, aren't planted yet.

Claude's placing, not confirmed: the villagers talk about Pambo here. Pelagos is a fishing village on the next island; "the saint lives on the next island and they
feed him" (workbook). So they know him by bringing him food.

| Clue (Q440) | Could a villager know it? | Risk of giving him away |
|---|---|---|
| Long sleeves over his wrists and throat, in the heat | Yes, they see him often | Low as an odd habit. High if anyone mentions scars or a wound |
| Few remember a time before him, and he doesn't look native | Yes, the oldest best of all | Low if vague. High if anyone says what year he came, that he came hurt, or who brought him |
| He speaks in riddles and pushes people's thoughts to the furthest conclusion | Yes | Low |
| Animals are oddly charmed by him | Yes, fishers would notice | Low |
| His presence feels vaguely narcotic | Nick gives this one to the party, not the villagers | Low. Better felt by the company than told to them |

Too early from anyone here: scars, a wound, how or when he arrived, who hid him (Q403), the Venerated's name beside his, or Pintra's.

The soul trial comes just before this, so "wrists" is already a little riskier: the Venerated slashed his wrist to save Pintra (Q387), if the company knows that story.

## Pintra, the saint (Q559)

- A disciple of the Venerated, later made a saint by the Continuing Word, in the Drowned March (Q388).
- The Venerated "supposedly slashed his wrist to use his blood to save a disciple" (Q387). "Supposedly": the story is told, not confirmed.
- That blood, turned to crystal, is in the Reliquary Sword (Q386).
- He is he (Q561). Before this chapter, canon didn't say how, when or where he died.
- The Continuing Word rebaptises the dead by name (Q58). Rebaptism "is something of a curse": it makes the soul's trial harder. So a saint of theirs could well still
  be on trial. Claude's link, not Nick's.

### "The church" and "the state" in Pintra's time

- The old church held the one realm together for seven centuries. The workbook ends its age about 90 years ago, the same time the Venerated appears, and "The last
  court of the Long Reign" shows the day people stopped believing in it. No exact year is given for that day.
- The Venerated's time is about 90 to 40 years ago. The realm hadn't split yet, so there was still one state.
- The old church didn't make Pintra a saint. The Continuing Word did (Q388), and it sees itself as the old church's replacement.
- So the charge works if the old church was still standing, weaker, when Pintra was tried. Nothing in canon says so or rules it out.
- "idolatry" fits a follower of someone whose picture no two sects agree on.

## The soul trial (not built)

What canon says about soul trials, all Nick's:

- They're how the dead leave a heaven and go back to the cycle of rebirth (Q57). Trials are "shaped by their own behavior" and "visible via temporary portals to the
  various underworlds" (Q70).
- They judge "virtu and ethos" (Q197), in Aristotle's sense (Q202). "'right' mostly means the willingness to improve oneself and be better" (Q211). One theft
  "wouldn't be a defining characteristic" (Q139).
- The one trial with a story is the Hierophant's: touching the flame "transports you to the underworld", and the company fights the souls of the thieves who believed
  him (Q181, Q186). Beaten, "They're released to the cycle" (Q191). It isn't built, and it has no chapter in the workbook.

### Getting in

- “The party all passes out and appear in the soul trial” (Q567). Claude's reading: no portal, nobody is seen causing it, and the company goes in as themselves.
- It's an exception to "visible via temporary portals" (Q70). The Hierophant's trial has its own way in too, the flame (Q181).
- It pairs with Pambo's presence feeling "vaguely narcotic to the party" (Q440), so the player can suspect him without proof. He shouldn't comment on it.
- To build it: a scene before the battle that ends on the company passing out, then the map. Nothing new is needed.
- Open: whether someone who falls in there is gone for good. By the game's rules today they would be, on any map the company plays. If it should feel like a dream, that
  needs the small change below.

What the game has:

- No soul trial exists in the game. "The Kaisareia Trial" (chapter 32) is a court case played as a choice on a screen, not a battle.
- Flashbacks exist (the prologue, The scribes' quarter, The last court). Nobody dies for good in them, they use their own cast, not the company, and each has a small
  rule of its own. The last court can be lost and still count.
- Since the company goes in as themselves (Q567), it plays like any other map. Making it so nobody can die for good in there would need a small code change.

The setting, mood only. Players' descriptions of the Shrine of Shirley: "a time-worn temple full of white stone, overgrown vegetation, and crystal clear water"
(https://legendofdragoon.org/wiki/Shrine_of_Shirley). It's quiet, warns people away, and its spirit questions the party about "their purpose, beliefs, and ambitions"
before she gives her blessing. Don't take its people, layout, traps or puzzles.

- Useful: Pambo already asks that kind of question (Q441).
- Map templates: none is a shrine or a temple. `map_t_castle` has stairs, ramparts and water; `map_t_cave` has halls and a river. The tiles for stairs, rubble, water,
  shallows, trees, walls and indoor halls all exist, so a shrine can be laid out now.
- Looks: the painter has three palettes (balkan, maghreb, cave). White stone with green growing over it would need a new one, which is a brief for Antigravity.
- Chapter 7 is also an old temple with water. Keep them apart: that one is dark, flooded and under the sea; this one is pale, still and open to the sky.

## What the company carries away

“The company now believes they are living in a world with supernatural stakes, and they may be some of the few equipped to handle it” (Q569).

Claude's reading, not confirmed: the reward is a belief, not an object. The company says it in its own words.

The talk, on the Diadem's road (Q570):

1. Jost: [TK: how Jost opens, if anything] “I can't be the only one here…I mean…this isn't just about grain anymore is it?” "Hey guys" is to be replaced (Q571).
2. The Avatar: “hah, you're right Jost, now it's about grain, visions, and demons, give or take.”
3. Hedron, who isn't laughing: “I told you I would let you know when I see trouble on the horizon. I can only tell you the sky is moving fast, and the danger may not soon leave, but we will be ready.” (Q571). He keeps the promise he made the Avatar (Q521).

That completes the lake's story on the Diadem's road.

Claude's placing, not confirmed: on the last evening, before the two villagers, so the cats still close the chapter.

Two other versions are needed:

- `TK: who says it on the Assembly's road, and what does the Avatar answer?` Jost never joins on that road by then, and "demons" doesn't work there, because they haven't met Forneus.
- `TK: who opens the talk if Jost has died?` The scene player can run a second script when he's dead (`<scene_id>.without_u_jost.txt`).

Who is certain to be there on the Diadem's road:

- The Avatar, because their death ends the game, and Hedron, who never dies. If he falls he only retires from battle and still speaks in scenes (Q522).
- Everyone else may have died: Jost, Ricberta, Waldrada, Kest, Dietmar, Sigrun, Emmerich and Tancred. Nobody leaves of their own accord before this chapter; Waldrada goes
  after chapter 12.
- A speaker who can die needs a second version of the line. Hedron doesn't. He already expects real danger soon (Q521).
- On the Assembly's road only the Avatar is certain. The workbook doesn't say how Hedron joins there.

What the company has seen by then (ordinary magic is normal in this world, so "supernatural" means gods, demons and the dead):

| Road | Before this chapter | What that means here |
|---|---|---|
| Diadem | Forneus rises and leaves by a portal in chapter 7, which always comes first (Q549, Q550) | They already know something is out there. The trial adds that it concerns them |
| Assembly | No demon that the whole company sees. The Avatar sees Haagenti take the old monk in the Kindra side chapter, and "keeps the secret" (Q295). When that chapter opens isn't decided | For the company this would be the first sight of it. The Avatar may already know more than they say |
| Either | The Karkadann and the doves, if they went (Q416) | A beast and a marvel, but nobody called on them |

If the player skips His Lake:

- Nothing later depends on this turn. No written scene after chapter 7 says what the company believes about gods or demons, so nothing breaks.
- But chapters 31 to 36 on the Enlightened One's road (the circlet, the 72) play as if the company takes such things in its stride. "People should be pretty loyal to the avatar
  at this point" (Q452) covers part of it. Ozun, who joins at chapter 20, is the one who dismisses miracles.
- On the Diadem's road, chapter 7 could carry a smaller version: a line or two after Forneus leaves and before Waldrada finds the report. That leaves the first half
  ("supernatural stakes") there, and keeps the second half ("some of the few equipped") for the lake. The report itself says nothing about Forneus (Q552), which fits people who
  aren't ready to say it. Suggested, not confirmed.
- On the Assembly's road, no chapter does this job yet.

Loot: the old drops (the Silver Axe or Svyatogor's Grip) have no link to Pintra. The chapter can still drop a weapon, and it still unlocks the Ash Ascetic class. Not the Reliquary
Sword: the Enlightened One made its crystal (Q386), and it could tie Pambo to the Venerated too early.

## Before it can be built

From Nick:

- Whether someone who falls in there is gone for good.
- What each head says.
- What replaces "hey guys" (Q570), the Assembly's version of the last talk, and the one without Jost.
- Small: what replaces "Team" (Q564), whether "Thank you" is Pintra's (Q560), and the Assembly road's reason to come.

From Claude, once those are settled: a new map to replace the old battle, the ghosts (drafted above), a new home for the two axes the old battle drops, the scenes
before and after, and tests. The Ash Ascetic class is unlocked by this map, so that has to carry over.

From elsewhere: characters who act in scenes (built on its own branch, to be merged first), and art from Antigravity for the shrine, the heads, the door and the pillar. Plain stand-ins
work until then.

## What is drafted

- The place: his island on the north shore of the water, Pelagos on the south, with one ford the company can hold. Pelagos feeds him.
- **Out of date (Q557):** the battle as built. Last 8 turns against a warlord and four stock fighters, company at about level 12, six people. They drop the
  Silver Axe and Svyatogor's Grip, which need a new home. Nothing else depends on this fight.
- The talk with Pambo comes after the battle. He refuses to judge anything, and his silence reads darker if the company has lost people.

## To watch

- No scene may say, or let the company guess, that Pambo is the Venerated.
- A soul trial is for the dead, and the Venerated is alive (Q230). A dead saint's trial (Q558) fits the rule.
- A soul trial doesn't weigh single offences (Q139), but the heads recite charges. That works if the charges are how people judged the saint, not how the trial does.
- Nick planned to have the Venerated on screen "only a chapter or two before sanctification" (Q225). Showing him in the trial would be earlier, and his face would give Pambo away.
- The map is painted in the Balkan style; Q440 says "seemingly tropical".
- If the calm hermits stayed because of Pambo's teaching, his link to the harbor fits "he wanted to blend in in an undesirable locale" (Q541). Claude's link, not Nick's.

## Open

- Whether "Thank you" is Pintra's line (Q560).
- Who condemned Pintra.
- What replaces "Team" in the Avatar's order (Q564).
- Who works out that he's the Venerated (Q439).
- Which church the second charge means (see below).
- When it happens, and whether the Venerated is seen.
- The two other versions of the last talk (Q570), and what carries this turn if the player skips the lake.
- Whether the talk with Pambo comes before the trial, after it, or around it. In the draft it comes after the battle.
- Whether the talk ends on Pambo's answer (Q556).
- What the Avatar says instead on the Assembly's road.
- Why the company goes on the Assembly's road, which never plays The Stranded Harbour.
- How the company notices that the calm hermits orbit Pambo.
- Whether they ever get their answer about the calm hermits.
- Whether the other clues (the sleeves, how long he's been there) get a villager's line too.
