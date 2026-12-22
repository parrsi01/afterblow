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
- **Six stages** in a bright retro style, with floors seen in depth, crowds that cheer
  the big hits, and birds, steam and turning gears. Reduced motion holds them still.
- Synthesised music and effects, haptics, button size and opacity, and progress saved
  on the device with a backup.

All art, lettering, music and sound are made by code in this repository.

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

`make test` runs the rules, data, store, sound and art tests without a simulator. In
Xcode, Product > Test runs the same tests through `Afterblow.xctestplan`.

## Debug switches

Launch arguments, all off in the shared scheme (debug builds only):

| Argument | Does |
|---|---|
| `-unlockAll` | Opens every chapter and the Warden |
| `-temporaryProfile` | Starts empty and saves nothing |
| `-watch` | Opens straight into two computer players fighting |
| `-mockStore succeeds` | A pretend store: `pending`, `cancelled`, `offline`, `notAllowed`, `unverified` |
| `-window 667x375` | Size of the Mac preview window |
| `-olderSystem` | Takes the iOS 15 fallbacks |

## Folders

```
Afterblow/            the app: screens, fight rendering, controls, services
Packages/AfterblowKit/
  AfterblowEngine     the fight itself: rules, fighters, echo, computer player
  AfterblowArt        pixel art and lettering, drawn by code
  AfterblowData       story, lessons, daily bout, settings, saving
  AfterblowStore      StoreKit 2 behind a backend that can be faked
  AfterblowSound      synthesised effects and music
Config/               build settings, Info.plist, StoreKit test file
Scripts/, Tools/      simulator picker and picture helper
```

`AGENTS.md` has the rules for changing things, `HANDOFF.md` the current state.
