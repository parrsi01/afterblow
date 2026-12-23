# Hand-off

State on 23 December 2026, version 0.1.0 (1). Read `AGENTS.md` before changing things.

## Done

Everything listed in `README.md` exists in code. Latest pass:

- **In-app purchases.** Six one-time products (`docs/IN_APP_PURCHASES.md`): four color sets,
  the echo styles, and Premium with everything. A shop with a fitting room, a wardrobe for
  every fighter, restore, codes, and purchases started in the App Store. On in debug builds,
  off in release builds until the products exist in App Store Connect.
- **Things to earn:** second colors after 3 wins with a fighter, gold after 25, frozen for the
  story, clockwork and meadow echoes for echo hits and daily days.
- **The Long Night:** one bar of health against everybody, a gift after every win, the Warden
  every tenth bout.
- **Balance.** Health values adjusted: 19 fighters now win 46 to 52% on Hard (before: 40 to 60%).
- **For the store:** texts and answers in `docs/APP_STORE.md`, `PRIVACY.md`, links to both
  addresses in the settings.
- **Films:** `Film.swift` paints fights in any size, scripts buttons and finds good moments.

## Checked

| What | Result |
|---|---|
| Package tests, Swift 6.1 on Linux, 23 December | 108 of 108 pass; the 14 on-demand tools skip |
| App compiled against Apple's SDK, Debug and Release | No errors, no warnings |
| UI tests compiled against stand-ins for XCTest | No errors |
| Computer against computer, 2,280 matches on Hard | 46 to 52%, the Warden 64%. Rounds 32 s, no timeouts |
| Long Night played by the computer | Median wins: Easy 3, Normal 5, Hard 8, Master 9 |
| `AfterblowUITests` on the iPhone 18 Pro simulator, iOS 27.3 | 8 of 8 passed before this pass. **The 6 new ones have not run yet** |

## Not checked yet

- The shop, the wardrobe and the Long Night have not been seen on a simulator, and nothing has
  been bought in Xcode's test store. Run Product > Test and look through `Screenshots/`;
  `testEveryMenuFitsOnSmallAndLargeScreens` covers small and large iPhones.
- The code sheet (`redeemCode`) is not part of the Mac Catalyst build, so only Xcode's iPhone
  build compiles it.
- Nothing has run on a real iPhone. Frame rate, heat, memory in long sessions, haptics
  and the feel of the stick need one.
- Nobody has judged the sound.
- iOS 15 and 16: use `-olderSystem` on a current system; an old iPhone is the real test.

## Next priorities

1. Run all UI tests in Xcode and fix what the pictures show.
2. Play it on a real iPhone, then a TestFlight round.
3. Sound: per-fighter hits and voices, and a listen on phone speakers.
4. Game controllers, then two players on one device or online. The fight is already deterministic.
5. App size: the art is 20 MB of the download. `pack.py` could share colors between
   drawings if that matters.

## Waiting for the owner

| Needed | For |
|---|---|
| Apple developer team and bundle identifier | Running on an iPhone, TestFlight |
| App Store Connect: agreements, the six products | `AFTERBLOW_PURCHASES_Release = YES` |
| Game Center capability and leaderboard `afterblow.daily` | Turning it on |
| A trademark check of the name | Anything public |

The name "Afterblow" had no match in App Store and web searches on 22 December 2026.
That is not a legal clearance.
