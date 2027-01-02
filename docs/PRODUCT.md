# What Afterblow is

Lines marked *(guess)* come from the code and from watching the game, not from the owner.
Correct them here; everything else follows from this page.

**In one sentence:** a pixel-art fighting game for iPhone in which your last three seconds can
hit back.

## Who it is for

- People who like the look and the pace of arcade fighting games and have a phone with them.
- Many of them have never finished a match against a person *(guess)*. Even somebody who only
  taps LIGHT should have a good chance in the first fight.
- They play for a few minutes at a time *(guess)*: a round takes about half a minute, and a
  fight can wait at any moment.

## What it does

| | |
|---|---|
| The afterblow | A ghost repeats what you just did, blows included. Everything else supports this idea. The code calls it an echo |
| A blow of one's own | Toward + HEAVY: every fighter swings the tool of their trade. Rows of blows end in it |
| Cutscenes | A surge that gets through has the screen to itself for two and a half seconds |
| Story | 16 chapters that teach the game and end it |
| Freestyle | Any two fighters, any stage, your rules, training, and two people on one phone |
| Power-ups | Twelve. The best ones play with time, like the idea itself |
| Long Night, Daily Bout | Reasons to come back tomorrow |
| Wardrobe, locker | Looks and perks: earned by playing, or bought once |

## What it will not do

- Sell an advantage over other people. What is sold is a look, or a little help against the
  computer. The Daily Bout and two players on one phone are the same for everybody.
- Hold anything back from people who do not pay: the whole game is free, and every perk can be
  earned.
- Show an ad nobody asked for, sell a subscription, coins or anything random.
- Need an account, a server or a connection.
- Copy anybody else's characters, stages, moves or lettering. Before a new mode, power-up or name
  goes in, somebody looks for games that have it already, and says what is different here.
- Take away progress: no lives to wait for, no streaks to lose *(guess)*.

## How to tell that it works

Simulated beginners play it before people do (`Beginners.swift`). `AFTERBLOW_BEGINNERS=120`
prints their table; `DifficultyTests.swift` fails when a share of wins falls below its limit.

| Who | Where | Wins at least |
|---|---|---|
| Hammers every button | Chapter 1 | 9 of 10 |
| Only taps LIGHT | Chapter 1 | 1 of 2 |
| Hammers every button | Chapter 2 | 8 of 10 |
| Hammers every button | Freestyle on Easy | 7 of 10 |
| Has understood the lessons | Chapter 16 on Relaxed | 7 of 10 |
| Has understood the lessons | Chapter 16 on Standard, after six defeats | 4 of 10 |

Taps on LIGHT alone win hardly anything on Hard (3 of 20 at the most): the computer notices when
somebody does nothing else.

Tough never gets easier: there the rivals keep their full strength.
