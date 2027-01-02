---
name: verify
description: Check a change to Afterblow for real, from the package tests to playing it on the simulator. Use before saying that something works, and before every pull request.
---

# Check Afterblow for real

Reading the code is not a check. Go down the list as far as the change reaches.

| Changed | Run | Takes |
|---|---|---|
| `Packages/AfterblowKit` | `make test` | Seconds |
| A pose of a blow | `python reach.py` in `Tools/Blender`, then `make test` | Minutes |
| Fighters, damage, computer player | Also `make balance`, and `AFTERBLOW_BEGINNERS=120 swift test --package-path Packages/AfterblowKit -c release -Xswiftc -enable-testing --filter beginnersReport` | Minutes |
| `Afterblow/` | `make check`, then the tests that play the game | 20 minutes |
| Sound | `make test`, then listen on a phone's own speaker | |

## The tests that play the game

1. In Xcode, open `Afterblow.xcodeproj`, choose an iPhone simulator and press Product > Test.
   From a terminal: `make test-ui`. One test alone: the diamond next to it. Without a Mac: every
   push to a pull request runs them on GitHub, in five parts (`.github/workflows/tests.yml`).
2. They write a picture of every screen to `Screenshots/<device>/`; GitHub puts smaller ones on the
   branch `pictures`. **Look at them.** A test
   notices a missing button, not an ugly one.

What to look for in the pictures: words cut off or too small to read, something covering a
fighter or a button, an empty screen, a color nobody chose.

## Play one round by hand

`-bout juno,bram,mill` starts a fight, `-temporaryProfile` starts like a new player. Walk,
jump, guard, throw, toward + HEAVY, LIGHT three times and HEAVY, tap AGAIN, land a surge, win once
and lose once. Then the same with `-duel`, for two. Then try to break it: leave the
app in the middle, pull down the Control Center, lock the phone, erase the progress.

## What counts as a pass

- Every test green, and none skipped that ran before.
- No warning from the compiler.
- Pictures looked at, on the smallest and the largest size.
- `HANDOFF.md` says what was run, when, and what was **not** checked. A real iPhone is the only
  judge of frame rate, heat, haptics, the feel of the pad and the sound.
