# Afterblow

A pixel-art fighting game for iPhone. In Tollhaven the great clock stopped three seconds
before midnight, and everyone's last three seconds now replay beside them. Fighters can
send that echo back into the fight.

Swift, SwiftUI and SpriteKit. No third-party code, no server, no ads, no purchases
switched on.

## The idea: the echo

The game remembers your last three seconds. Once the cyan bar is full, tap **ECHO**: a
ghost repeats exactly what you just did, hits included, while you keep fighting. Set a
trap, move, and have your past arrive from the other side. A faint outline shows where
the echo would start, and the button blinks when it would connect.

## What is in it

- **20 fighters**, each with their own health, speed, two specials, a surge move and a
  second colour set. The twentieth, the Warden, joins after the story.
- **Moves:** a three-hit light combo, heavy and sweep, air attacks, throw, guard, two
  specials, a surge (full red bar) and the echo.
- **Power-ups** that drop into the arena: Mend, Overdrive, Quicksilver, Bulwark, Double
  Echo and Surge Spark.
- **Story:** prologue, 16 chapters and an epilogue. Chapter 1 teaches the controls.
- **Freestyle:** fight the computer, watch two computer players, or train. Choose both
  fighters, stage, skill, rounds, clock and power-ups.
- **Daily Bout:** one fight a day, the same pairing and dice for everyone, with a score
  and a picture to share.
- **Six stages** rendered from 3D scenes: Miller's Hill, Lantern Cove, Moonrise Fair,
  Maple Garden, Comet Peak and the Heart of the Clock. Layers slide at their own speed,
  the floor is seen in depth, crowds cheer the big hits, and mills, wheels and gears turn.
- **About 190 drawings a fighter,** each with their own way of punching, kicking, throwing
  and celebrating. Blows wind up, land on their strongest drawing and settle; the hardest
  ones freeze, shake and darken the picture. Reduced motion holds all of that still.
- Synthesised music and effects, haptics, button size and opacity, and progress saved
  on the device with a backup.

Everything is original. Fighters, stages and objects are 3D models built by the Python
scripts in `Tools/Blender`, rendered in Blender and turned into pixel art; lettering,
effects, music and sound are made by the game's own code.

## Controls

| Action | Touch | Keyboard (Mac) |
|---|---|---|
| Walk, jump, crouch | Stick under the left thumb | Arrows or WASD |
| Light, heavy | LIGHT, HEAVY | J, K |
| Special (hold down for the second one) | SPECIAL | L |
| Guard (add down against low attacks) | GUARD | H or Space |
| Throw | GUARD + LIGHT | H + J |
| Echo, surge | ECHO, SURGE | U, I |
| Pause | Button under the clock | Esc or P |

## Run it

Needs Xcode 27 or later. Runs on iOS 15.0 and up, in landscape.

**iPhone simulator**

1. Open `Afterblow.xcodeproj`.
2. If no iPhone simulator is listed, get one: the run destination menu, or
   Xcode > Settings > Components (about 8 GB).
3. Choose an iPhone and press Run.

From a terminal: `make run`, or `make run DEVICE="iPhone 17"`.

**On a Mac without a simulator**

Put `AFTERBLOW_MAC_PREVIEW = YES` in `Config/Local.xcconfig`, choose
**My Mac (Mac Catalyst)** and press Run. The game opens in an iPhone-sized window and
plays from the keyboard.

**On your iPhone**

Copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig`, set
`AFTERBLOW_BUNDLE_ID` and `DEVELOPMENT_TEAM`, choose the phone and press Run.

## Test it

`make test` runs the rules, data, store, sound and art tests without a simulator.

In Xcode, choose an iPhone simulator and press Product > Test (Cmd-U). That runs the same
tests and then plays the game: `AfterblowUITests` opens every menu, sets up a match,
starts the story, fights a whole bout with the on-screen buttons and puts every fighter
and stage on screen. It takes about seven minutes. The pictures it takes are in the test report and in
`Screenshots/`. `make test-ui` runs only that part.

## Debug switches

Launch arguments, all off in the shared scheme (debug builds only):

| Argument | Does |
|---|---|
| `-unlockAll` | Opens every chapter and the Warden |
| `-temporaryProfile` | Starts empty and saves nothing |
| `-bout juno,bram,mill` | Opens straight into one short round: two fighters and a stage |
| `-watch` | Opens straight into two computer players fighting; also with `-bout` |
| `-mockStore succeeds` | A pretend store: `pending`, `cancelled`, `offline`, `notAllowed`, `unverified` |
| `-window 667x375` | Size of the Mac preview window |
| `-olderSystem` | Takes the iOS 15 fallbacks |

## Folders

```
Afterblow/            the app: screens, fight rendering, controls, services
AfterblowUITests/     tests that play the game on a simulator
Packages/AfterblowKit/
  AfterblowEngine     the fight itself: rules, fighters, echo, computer player
  AfterblowArt        the rendered pictures, which one to show when, effects, lettering
  AfterblowData       story, lessons, daily bout, settings, saving
  AfterblowStore      StoreKit 2 behind a backend that can be faked
  AfterblowSound      synthesised effects and music
Config/               build settings, Info.plist, StoreKit test file
Tools/Blender/        models, poses and scenes, and the way from there to pixel art
Scripts/, Tools/      simulator picker and picture helper
```

`AGENTS.md` has the rules for changing things, `HANDOFF.md` the current state.
