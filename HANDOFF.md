# Hand-off

State on 26 December 2026, version 0.1.0 (1). Read `AGENTS.md` before changing things.

## Done

Everything listed in `README.md` exists in code. Latest pass:

- **Two players on one iPhone.** Freestyle > Mode > 2 players. The phone lies between them, each
  end shows the same fight upright, with a stick and buttons of its own. No records, no health
  help, its own running score. `Seat` in `FightInput.swift`; try it with `-duel -bout juno,rook,fair`.
- **Six more power-ups,** twelve now: Warm Bun, Spring Heels, Thistle Coat, Slow Hour, Borrowed
  Time (the next afterblow is made of the rival's last three seconds) and the Mill Cat, which
  runs across the stage and trips the rival.
- **The skill has its own name.** The button says AGAIN and what it calls is an afterblow. Another
  fighting game has an ECHO button with a related idea, so the word is gone from the screen;
  the code still says `echo`. What is ours: it always records, the copy starts where you
  really were three seconds ago, and a power-up takes the rival's past instead.
- **The result waits a second** before its buttons appear. With two players MENU lay under the
  LIGHT button of whoever still hammered it, and both were in the main menu before they saw who had won.
- **"Wear it"** beside what a fight has just earned (`Arrival`, `Unlocks.news`).
- **Plain words** on every screen, in the story's opening, the fighters' lines and the store page.
- **Game controllers** work in every fight, and in the menus for the golden button and Back.
- **Easier for beginners.** Weaker rivals in the first chapters and after defeats, tips that fit
  the defeat, shorter lessons. `Beginners.swift` measures it, `DifficultyTests.swift` guards it.
- **The thirteen bugs** listed here on 24 December are fixed.
- **In-app purchases.** Six one-time products at $0.99 (`docs/IN_APP_PURCHASES.md`): four color sets,
  the echo styles, and Premium with everything. A shop with a fitting room, a wardrobe for
  every fighter, restore, codes, and purchases started in the App Store. On in debug builds,
  off in release builds until the products exist in App Store Connect.
- **Ads the player asks for, switched off.** "Watch an ad: once more" when a Long Night ends, and
  "Wear it today" in the shop. No ad network is in the project; debug builds pretend with
  `-mockAds`. What is left to do is in `docs/ADS.md`.
- **Things to earn:** second colors after 3 wins with a fighter, gold after 25, frozen for the
  story, clockwork and meadow echoes for echo hits and daily days.
- **The Long Night:** one bar of health against everybody, a gift after every win, the Warden
  every tenth bout.
- **Balance.** Health values adjusted: 19 fighters now win 44 to 52% on Hard (first version: 40 to 60%).
- **For the store:** texts and answers in `docs/APP_STORE.md`, `PRIVACY.md`, links to both
  addresses in the settings.
- **Questions** ("Give up", "Erase progress") go through `AppModel.question`: SwiftUI showed
  no second alert below the one of the root view, so those two buttons used to do nothing.
- **Website:** `Website/`, plain HTML and CSS, everything on it painted by the game.
  `Website/publish.sh` puts it on a server with nginx; only the owner can log in there.
- **Films:** `Film.swift` paints fights in any size, scripts buttons and finds good moments.
- **Bug hunt in the engine, 24 December.** Both sides start with half an echo again (the
  player's was empty), a draw in the Long Night no longer heals, and six smaller ones.
  Fights from a seed run differently since then. `FuzzTests.swift` plays wild fights and
  compares each with its mirror image; `AFTERBLOW_FUZZ=500` plays more of them.

## Checked

| What | Result |
|---|---|
| Package tests, Swift 6.1 on Linux, 25 December | All 161 pass; the 22 on-demand tools skip |
| App compiled against Apple's SDK, Debug and Release, 25 December | No errors, no warnings |
| `AfterblowUITests` on the iPhone 18 Pro simulator, 25 December 21:46 | 21 of 21 pass (22 minutes) |
| The two that tap a result again, with a helper that waits for the button, 26 December | Pass. One run of `testWhatAFightBringsIsWornAtOnce` ended in the main menu half a second after "Wearing it", without a tap of the test; the two after it passed. If it comes back, look there first |
| Pictures of those runs: two players in five sizes, their result, a new look, the menus on the smallest, shop, lesson, pause | Looked at |
| The website in Chrome at 1280 and 390 points | Nothing wider than the screen, no errors. Not online |
| Computer against computer, 7,600 matches on Hard (`SEEDS=20`) with the new power-ups | 44 to 52%, the Warden 63% |
| All twelve power-ups in 150 fights | Each between 29 and 53 times |
| Buying in Xcode's test store | Buy, still owned after a restart, refund takes it back: pass |

## Not checked yet

- The code sheet (`redeemCode`) is not part of the Mac Catalyst build and no test opens it.
- Daily Bout > Share > Save Image. The text iOS wants for it (`NSPhotoLibraryAddUsageDescription`)
  was missing until 24 December; without it iOS may end the app. Try it on a simulator or an iPhone.
- Nothing has run on a real iPhone. Frame rate, heat, memory in long sessions, haptics
  and the feel of the stick need one. Above all two players: does the glass of a real phone
  follow both sticks and four buttons at once, and do two people have room for their thumbs?
- Nobody has judged the sound.
- iOS 15 and 16: use `-olderSystem` on a current system; an old iPhone is the real test.

## Known bugs

None that anybody has written down.

## Next priorities

1. Play it on a real iPhone, then a TestFlight round.
2. Sound: per-fighter hits and voices, and a listen on phone speakers.
3. Two controllers for two players; then two phones or online. The fight is already deterministic.
4. App size: the art is 20 MB of the download. `pack.py` could share colors between
   drawings if that matters.

## Waiting for the owner

| Needed | For |
|---|---|
| Apple's agreements, on developer.apple.com and in App Store Connect. Both sites stay locked while a new version waits | Everything below |
| Team and bundle identifier in `Config/Local.xcconfig` | Running on an iPhone, TestFlight |
| App Store Connect: the app, the Paid Apps Agreement, the six products | `AFTERBLOW_PURCHASES_Release = YES` |
| Game Center capability and leaderboard `afterblow.daily` | Turning it on |
| An account with an ad network, if there are to be ads | `docs/ADS.md` |
| A trademark check of the name | Anything public |

The name "Afterblow" had no match in App Store and web searches on 22 December 2026.
That is not a legal clearance.
