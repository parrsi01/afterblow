# Hand-off

State on 23 December 2026, version 0.1.0 (1). Read `AGENTS.md` before changing things.

## Done

Everything listed in `README.md` exists in code. Latest pass:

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
- **Balance.** Health values adjusted: 19 fighters now win 46 to 52% on Hard (before: 40 to 60%).
- **For the store:** texts and answers in `docs/APP_STORE.md`, `PRIVACY.md`, links to both
  addresses in the settings.
- **Questions** ("Give up", "Erase progress") go through `AppModel.question`: SwiftUI showed
  no second alert below the one of the root view, so those two buttons used to do nothing.
- **Website:** `Website/`, plain HTML and CSS, everything on it painted by the game.
  `Website/publish.sh` puts it on a server with nginx; only the owner can log in there.
- **Films:** `Film.swift` paints fights in any size, scripts buttons and finds good moments.

## Checked

| What | Result |
|---|---|
| Package tests, Swift 6.1 on Linux, 23 December | 116 of 116 pass; the 19 on-demand tools skip |
| App compiled against Apple's SDK, Debug and Release | No errors, no warnings |
| UI tests compiled against stand-ins for XCTest | No errors |
| Computer against computer, 2,280 matches on Hard | 46 to 52%, the Warden 64%. Rounds 32 s, no timeouts |
| Long Night played by the computer | Median wins: Easy 3, Normal 5, Hard 8, Master 9 |
| `AfterblowUITests` on the iPhone 18 Pro simulator, 23 December 17:03 | 16 of 17 pass (18 minutes) |
| The 17th, a whole fight played by the test | Took longer than the test allowed. It now has time for three full rounds: pass |
| The shop and test-store tests again at $0.99, 23 December 12:59 | Both pass |
| Buying in Xcode's test store | Buy, still owned after a restart, refund takes it back: pass |
| All pictures of that run | Looked at; every screen fits from 667 x 375 to 832 x 419 points |

## Not checked yet

- The code sheet (`redeemCode`) is not part of the Mac Catalyst build and no test opens it.
- Nothing has run on a real iPhone. Frame rate, heat, memory in long sessions, haptics
  and the feel of the stick need one.
- Nobody has judged the sound.
- iOS 15 and 16: use `-olderSystem` on a current system; an old iPhone is the real test.

## Next priorities

1. Play it on a real iPhone, then a TestFlight round.
2. Sound: per-fighter hits and voices, and a listen on phone speakers.
3. Game controllers, then two players on one device or online. The fight is already deterministic.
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
