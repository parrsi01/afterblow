# Working on Afterblow

For Claude Code, Codex and people. Read `HANDOFF.md` for the current state.

## Check your work

- `make test` after any change in `Packages/AfterblowKit`. Takes seconds.
- `make check` after any change in `Afterblow/`. Needs no simulator.
- `make run` or the Mac preview (`AFTERBLOW_MAC_PREVIEW = YES` in
  `Config/Local.xcconfig`) before you say a screen works.
- `make balance` after changing a fighter, damage or the computer player
  (`SEEDS=3 SKILL=2`). Look for win rates far from 50% and for timeouts.
- `make sprites WHO=juno,bram` after changing art, then look at the pictures.
- Say what you ran. Do not report a build or a test you did not see succeed.

## Where things go

| Change | Place |
|---|---|
| Rules, damage, echo, power-ups, computer player | `AfterblowEngine` |
| A fighter's numbers and moves | `AfterblowEngine/Roster.swift` |
| How a fighter looks or moves | `AfterblowArt` (`Cast`, `Look`, `Poses`) |
| Shading and colour ramps | `AfterblowArt` (`Sculpt`, `Ramp`) |
| A stage's layers and what moves on it | `AfterblowArt` (`Stages`, `Scenery`) |
| Story lines and chapters, lessons, daily, unlocks, saving | `AfterblowData` |
| Anything with UIKit, SwiftUI or SpriteKit | the app target |

New files in `Afterblow/` join the build by themselves. Build settings live in
`Config/*.xcconfig`, not in Xcode's settings editor.

## Rules that keep the game right

1. **Deterministic fights.** `Match.step` is one sixtieth of a second. The same setup and
   the same buttons give the same fight. The engine uses its own `Dice`, never the
   system's randomness or a clock. The daily bout and the echo depend on it.
2. **Renderers only read.** `FightScene`, the HUD and the sounds react to `Match` and its
   `events`; they never change the fight.
3. **No Foundation in `AfterblowArt`.** It draws plain pixel buffers; the app turns them
   into images (`Design/Images.swift`). Hot loops stay simple.
4. **Whole pixels.** The fight scene is measured in game pixels, each a whole number of
   screen pixels. Keep positions rounded and use `SKSpriteNode.show(_:)` when changing a
   texture, so that scaled nodes keep their size.
5. **Words use `PixelText`.** It only has the characters in `PixelFont`; a new character
   needs a glyph.
6. **Saved data stays readable.** New fields in `PlayerProfile` or `GameSettings` need a
   default when missing (see the decoders).
7. **Purchases:** ownership is always read from the store, never saved in the profile.
   Nothing bought may change a fight.

## iOS 15

The minimum is iOS 15.0, the oldest Xcode 27 can build for. Newer API goes into
`Design/Compatibility.swift` with a fallback. Not available: `@Observable`, two-value
`onChange`, `NavigationStack`, `ShareLink`, `ImageRenderer`, `Task.sleep(for:)`, `Grid`,
the `Layout` protocol.

## Traps

- Open only `Afterblow.xcodeproj`. If the package is open in a second window, Xcode
  reports missing package products.
- Keep `AfterblowKit` as a file reference in the project. As a plain package dependency
  its tests disappear from the test plan.
- SwiftUI type names can clash with ours (`Expression` did); prefer specific names.
- Never build into this folder.
- `AfterblowArt` is compiled with `-O` even in Debug (`Package.swift`): unoptimised, the
  drawing takes seconds. The unsafe flag is allowed because the package is local.

## Ask the owner first

Publishing, App Store Connect, signing and accounts, turning on purchases or Game
Center, new dependencies, ads, subscriptions, and anything that costs money.
