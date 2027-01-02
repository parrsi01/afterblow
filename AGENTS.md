# Working on Afterblow

For Claude Code, Codex and people. Read `HANDOFF.md` for the current state.

## Check your work

- `make test` after any change in `Packages/AfterblowKit`. Takes seconds.
- `make check` after any change in `Afterblow/`. Needs no simulator.
- `make run` or the Mac preview (`AFTERBLOW_MAC_PREVIEW = YES` in
  `Config/Local.xcconfig`) before you say a screen works.
- `make balance` after changing a fighter, damage or the computer player
  (`SEEDS=6 SKILL=2`). Look for win rates far from 50% and for timeouts. A fighter's health
  is the gentlest thing to change.
- `make sprites WHO=juno,bram` after changing art or effects, then look at the pictures:
  whole fight scenes, painted by the code that decides what the app shows.
- `make test-ui` after changing a screen or a control. Look at `Screenshots/` too: the
  tests notice a missing button, not an ugly one. GitHub runs the same tests on every pull
  request; smaller pictures of its latest run are on the branch `pictures`.
- Say what you ran. Do not report a build or a test you did not see succeed.

**Done means:** the package tests and the tests that play the game are green, their pictures
have been looked at, and `HANDOFF.md` says what was checked and what was not. The whole way is
in `.claude/skills/verify/SKILL.md`.

## What the game wants to be

`docs/PRODUCT.md`, `docs/DESIGN.md` and `docs/SECURITY.md`, a page each. Read them before the
first change, and change them when a decision changes.

## Where things go

| Change | Place |
|---|---|
| Rules, damage, afterblow (`Echo` in the code), power-ups, computer player | `AfterblowEngine` |
| A fighter's numbers, moves and what they shout | `AfterblowEngine/Roster.swift` |
| How far a blow reaches | `Reach.swift`, written by `Tools/Blender/reach.py` from the drawings; the limits in `FighterSpec.fitted` |
| Which buttons lead to what, and which blow goes over into which | `AfterblowEngine/Match+Control.swift` |
| What happens when a surge gets through | Damage and beats in `Cinema.swift`, who stands where in `AfterblowArt/Cutscene.swift` |
| Which drawing shows when, and for how long | `AfterblowArt/Animation.swift` |
| Shaking, flashes, after-images, camera, weather | `AfterblowArt/Director.swift` |
| Sparks, beams, bursts, echoes | `AfterblowArt/Effects.swift` |
| What flies about when a signature blow lands | `AfterblowArt/Flourish.swift` |
| The pad and the pictures on the buttons | `AfterblowArt/ControlArt.swift` |
| How a fighter looks or moves, stages, objects, the icon | `Tools/Blender` (its README) |
| Color sets and afterblow styles | `AfterblowEngine/Looks.swift`, `AfterblowArt/Dye.swift` |
| How a look or a perk is earned, what everybody wears, what is in the bag | `AfterblowData/Wardrobe.swift` |
| What a perk does | `AfterblowEngine/Perk.swift` |
| What is sold | `AfterblowStore/Products.swift`; steps in `docs/IN_APP_PURCHASES.md` |
| Ads the player asks for | `AfterblowStore/Ads.swift`; rules and steps in `docs/ADS.md` |
| Story lines and chapters, lessons, daily, Long Night, saving | `AfterblowData` |
| How hard it is for somebody new | `StoryDifficulty` and `Chapter.vigor` in `Story.swift`; measured by `Beginners.swift` |
| What a defeat teaches | `AfterblowData/Advice.swift` |
| What a moment of a fight sounds like, and how loud | `AfterblowSound/Cues.swift` |
| Two players on one screen | `Seat` in `Fight/FightInput.swift`; the first picture moves the fight on, the second follows |
| Game controllers | `Services/GamePads.swift`. A golden button (`primary`) is A by itself; other places use `onPad` |
| Anything with UIKit, SwiftUI or SpriteKit | the app target |

New files in `Afterblow/` join the build by themselves. Build settings live in
`Config/*.xcconfig`, not in Xcode's settings editor.

## Rules that keep the game right

1. **Deterministic fights.** `Match.step` is one sixtieth of a second. The same setup and
   the same buttons give the same fight. The engine uses its own `Dice`, never the
   system's randomness or a clock. The daily bout and the echo depend on it.
2. **Renderers only read.** The `Director` watches `Match` and its `events` and lists what
   to show (`Prop`); `FightScene` puts that on nodes. Neither changes the fight.
3. **The files and the table agree.** `PoseKey.parts` says how many drawings each kind of
   move has, and `Tools/Blender/acts.py` renders exactly those. Change both, or the tests
   fail.
4. **Whole pixels.** Art has 1.8 pixels to a unit of the engine (`ArtScale`), and each
   shows as a whole number of screen pixels. Bars and buttons are laid out in units of two
   art pixels. Keep positions rounded.
5. **Words use `PixelText`.** It only has the characters in `PixelFont`; a new character
   needs a glyph. Prices come from the App Store in any currency: use `PriceText`.
6. **Saved data stays readable.** New fields in `PlayerProfile` or `GameSettings` need a
   default when missing (see the decoders).
7. **Purchases:** ownership is always read from the store, never saved in the profile. A look
   that is no longer owned comes off. Three products help against the computer, and only there:
   what the player carries goes through `FightPlan.carrying`, which leaves the Daily Bout and
   fights between two people alone. Every perk that is sold can also be earned.
8. **The game's English is American** (color, honor), on screen and in the store. It is also
   plain: say what a thing is or does, the way you would tell a friend. No slogans, no moods in
   threes, no riddles. On screen the skill is the afterblow and its button AGAIN, never "echo".
9. **What touches hits.** `CloseRange.swift` plays every pairing at every distance and fails if a
   blow whose drawing touches somebody misses. After changing a pose of a blow, run `reach.py`.
10. **The version is 1.0.0** (`Config/Shared.xcconfig`) and stays there until the owner says otherwise.

## Debug switches

Launch arguments, all off in the shared scheme (debug builds only):

| Argument | Does |
|---|---|
| `-unlockAll` | Opens every chapter and the Warden |
| `-temporaryProfile` | Starts empty and saves nothing |
| `-bout juno,bram,mill` | Opens straight into one round of 30 seconds: two fighters and a stage. `juno,bram,mill,99` makes it longer |
| `-watch` | Opens straight into two computer players fighting; also with `-bout` |
| `-duel` | Together with `-bout`: the same fight for two players on one screen |
| `-training` | Together with `-bout`: the rival only stands there, and the bars fill by themselves |
| `-night juno,4` | A Long Night that has been going on for four bouts |
| `-days 6` | The Daily Bout was played on six days before today: the next one brings a new look |
| `-mockStore succeeds` | A pretend store: `pending`, `cancelled`, `offline`, `notAllowed`, `unverified` |
| `-owned all` | What that store has sold already, or some of it: `gymBag,lunchBox,nightKit,supporter,emberPrism,staticVoid,midnight,ink,candy,phosphor` |
| `-gear tape,laces,millCat` | Perks in the bag and a power-up in the lunch box, if owned |
| `-mockAds watched` | Offers ads and shows none; also `closed`, `nothingToShow`, `offline`, `broken` |
| `-wear ink,ember` | Everybody starts in this color set and afterblow, if owned |
| `-canvas 667x375` | Lays the game out for a screen of this size. With a second one, as in `-canvas 678x466,951x669`, a button in the corner opens and closes the phone |
| `-virtualPad` | Shows Apple's game controller on the screen, to play with it without a real one |
| `-window 667x375` | Size of the Mac preview window |
| `-olderSystem` | Takes the iOS 15 fallbacks |

## Films and pictures of fights

`make film FILM=Tools/films/last-boss.json` makes a finished video of a real fight, with the
game's lettering, sounds and music; `Tools/films/README.md` explains the file. Underneath are
the tools in `AfterblowArtTests/Film.swift` and `Preview.swift`. They run on demand, on a Mac
or on Linux, and paint exactly what the app shows: `filmAFight` writes frames for ffmpeg in
any size, `scoutHighlights` and `scoutNarrowWins` find good moments, `KEYS` scripts the
buttons. The comments there list the settings.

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
- `AfterblowArt` is compiled with `-O` even in Debug (`Package.swift`): unoptimised,
  unpacking the pictures takes seconds. The unsafe flag is allowed because the package is
  local.
- SpriteKit's buttons are invisible to VoiceOver and to the UI tests unless
  `FightFrame.describeControls` lists them.
- In Swift `>>` binds tighter than `*`. Write `a * b / 256`, or add brackets.
- Crashes in package tests after a change to a type's fields: delete the build folder. Stale
  objects have survived such changes.

## Ask the owner first

Publishing, App Store Connect, signing and accounts, turning on purchases in release builds or
Game Center, new dependencies, an ad network, any ad that a player has not asked for,
subscriptions, and anything that costs money.
