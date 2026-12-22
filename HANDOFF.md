# Hand-off

State on 22 December 2026, version 0.1.0 (1). Read `AGENTS.md` before changing things.

## Done

Everything listed in `README.md` exists in code: the engine with 20 fighters and the
echo, the art, sound, menus, story, freestyle, daily bout, settings, saving, and the
prepared but switched-off layers for purchases and Game Center.

Latest pass: fighters and all six stages redrawn in a lit, N64-era pixel style, with
crowds and moving scenery (`Sculpt`, `Stages`, `Scenery`); new app icon.

## Checked

| What | Result |
|---|---|
| Package tests, Swift 6.1 on Linux | 74 pass (7 more are on-demand tools) |
| The package compiled for macOS 12, which is what `make test` builds | No errors (the tests themselves only on Linux) |
| Every source file compiled for iOS 15 against Apple's SDK (Mac Catalyst) | No errors, no warnings |
| Computer against computer, 380 matches on Hard | Rounds about 30 s, 4 echo hits a round, no timeouts |
| Xcode build and run on the owner's Mac (Mac Catalyst), 22 December 20:50 | Built and launched; the owner reports it runs smoothly |

## Not checked yet

- The running screens have not been reviewed one by one, and sound has not been checked.
  The art was checked from renders made by the game's own drawing code (`make sprites`).
- Nothing has run on an iPhone or a simulator; this Mac has no simulator installed.
- The tests have not run in Xcode, and no `make` target has been run on a Mac.
- iOS 15 and 16: use `-olderSystem` on a current system; an old iPhone is the real test.

## Next priorities

1. Play a full story chapter and a freestyle match, check every menu over the new
   stages (text stays readable), and fix what looks or sounds wrong.
2. Play it on a real iPhone: stick and button positions, sizes, haptics, frame rate,
   memory during a long session.
3. Balance with human hands. In computer play Sable wins 71% of matches, and Dex, Kato,
   Nova and Ines only 29 to 34%.
4. Hit feel: a few frames of anticipation and recovery per move, per-fighter hit sounds.
5. UI tests that walk every screen, so layouts are checked on each size.
6. Two players: a second keyboard or game controller on one device, later online. The
   fight is already deterministic.
7. Game controller support.

## Waiting for the owner

| Needed | For |
|---|---|
| An iOS simulator download, or an iPhone | Testing as a phone app |
| Apple developer team and bundle identifier | Running on an iPhone, TestFlight |
| App Store Connect products | Turning purchases on (`AFTERBLOW_PURCHASES`) |
| Game Center capability and leaderboard `afterblow.daily` | Turning it on |
| A trademark check of the name | Anything public |

The name "Afterblow" had no match in App Store and web searches on 22 December 2026.
That is not a legal clearance.
