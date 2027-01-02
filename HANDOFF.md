# Hand-off

State on 2 January 2027, version 1.0.0 (1). The version number stays at 1.0.0 until the owner
says otherwise. Read `AGENTS.md` before changing things.

## Done

Everything listed in `README.md` exists in code. Latest pass:

- **Close hits land.** 39% of the ground blows whose drawing touched somebody counted as misses,
  69% for the light punch. The hit boxes now come from the drawings (`Tools/Blender/reach.py`,
  `Reach.swift`), a blow steps in when it would fall short by a little, turns round if the rival
  has slipped past, and goes low by itself against somebody who ducks under it.
- **The pad stays put.** Settings > D-pad > Floating brings back the one that comes to the thumb.
- **A signature blow for everybody.** Toward + HEAVY, with the tool of their trade. Some launch, some
  leave the rival dizzy, some come from above, some reach far. Each has its own effect and sound.
- **Combos.** LIGHT three times and HEAVY; HEAVY twice; low LIGHT into another or a sweep; LIGHT, HEAVY,
  SPECIAL in the air; UP after a launcher. Any hit goes over into a special, a special into the surge.
  Everybody has a special in the air, and a double tap is a quick step.
- **Cutscenes.** A surge that gets through has the screen to itself for two and a half seconds: a
  picture and a line, four blows, the big one. Settings > Cutscenes off keeps the last part only.
- **The view goes up** with two who fight in the air (`Director.lift`). After a launcher they used to be
  behind the bars.
- **The locker,** with six perks to earn and room for one, and **a new shop** (`docs/IN_APP_PURCHASES.md`):
  ten products instead of six. Gym Bag, Lunch Box and Night Kit help against the computer; the
  others are looks, and each color set has sparks of its own.
- **The computer notices jabbers.** Now that the light punch lands, somebody who only taps LIGHT won 7
  of 10 fights on Hard. After five in a row the computer guards and hits back (`Pilot.expectsJabs`),
  and the advice after a defeat says so.
- **Long shadows** on the floor, lighter at night.
- **Seen in the pictures and fixed.** The touch buttons covered the words of a cutscene, the health
  bars had two lengths on a phone with its camera in one corner, and the pad hid whoever stood
  behind it: it turns to glass now, like the buttons.
- **A fight waits as soon as the app loses the screen** (`FightScreen`). It used to wait for the scene's
  phase, which a busy phone may report only once the player is back.
- **Names and ideas looked up** on 26 December: a mouthguard that gives health is in a boxing game, so
  ours is a sweater. Nobody was found with a lunch box that opens by itself, or a cast that fights
  with what they work with in this way. Super moves with a cutscene and a push toward the rival for a
  special blow are as old as the genre.

Before that:

- **Two players on one iPhone.** Freestyle > Mode > 2 players. The phone lies between them, each
  end shows the same fight upright, with a pad and buttons of its own. No records, no health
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
- **In-app purchases.** One-time products at $0.99, a shop with a fitting room, a wardrobe for
  every fighter, restore, codes, and purchases started in the App Store. On in debug builds,
  off in release builds until the products exist in App Store Connect.
- **Ads the player asks for, switched off.** "Watch an ad: once more" when a Long Night ends, and
  "Wear it today" in the shop. No ad network is in the project; debug builds pretend with
  `-mockAds`. What is left to do is in `docs/ADS.md`.
- **Things to earn:** second colors after 3 wins with a fighter, gold after 25, frozen for the
  story, clockwork and meadow echoes for echo hits and daily days.
- **The Long Night:** one bar of health against everybody, a gift after every win, the Warden
  every tenth bout.
- **Balance.** All 20 win 44 to 55% on Hard (first version: 40 to 60%). `Tuning.swift` looks for the
  health and the strength at which nobody stands out: `AFTERBLOW_TUNE=9 SEEDS=14 ... --filter tuneRoster`.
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
| Package tests, Swift 6.1 on Linux, 1 January | All 172 pass; the 24 on-demand tools skip |
| App compiled against Apple's SDK, Debug and Release, 2 January | No errors, no warnings |
| `AfterblowUITests` | For every pull request GitHub plays all 30 on a simulated iPhone with iOS 27, and seven of them again on an iPhone Duo. Two machines at a time; if GitHub has none free for a quarter of an hour it cancels a part, and "Re-run failed jobs" brings it back |
| Their pictures: pad, cutscenes, locker, shop, lunch box, two players, results, the menus from 568 to 956 points wide, and on a phone that folds | Looked at |
| All 20 cutscenes, painted on Linux | Looked at |
| The website in Chrome at 1280 and 390 points, 25 December | Nothing wider than the screen, no errors. Not online |
| Computer against computer, 7,600 matches on Hard (`SEEDS=20`), 26 December | 44 to 55% |
| The same on Normal | 40 to 62% |
| All twelve power-ups in 150 fights | Each between 29 and 53 times |
| Buying in Xcode's test store | Buy, still owned after a restart, refund takes it back: pass |

## Not checked yet

- The code sheet (`redeemCode`) is not part of the Mac Catalyst build and no test opens it.
- Daily Bout > Share > Save Image. The text iOS wants for it (`NSPhotoLibraryAddUsageDescription`)
  was missing until 24 December; without it iOS may end the app. Try it on a simulator or an iPhone.
- The game was installed on an iPhone on 26 December, before the new pad, the combos and the
  cutscenes. Frame rate, heat, memory in long sessions, haptics and the feel of the pad still need
  somebody who writes them down. Above all two players: does the glass of a real phone follow both
  pads and four buttons at once, and do two people have room for their thumbs?
- Nobody has judged the sound.
- iOS 15 and 16: use `-olderSystem` on a current system; an old iPhone is the real test.
- A phone that really folds. The tests see it closed, and change the size of the picture in the middle
  of a fight, but they cannot fold it. Xcode > Open Developer Tool > Device Hub has the buttons for that.

## Known bugs

None that anybody has written down.

## Next priorities

1. Play the new version on a real iPhone, then a TestFlight round.
2. Sound: per-fighter hits and voices, and a listen on phone speakers.
3. Two controllers for two players; then two phones or online. The fight is already deterministic.
4. App size: the art is 20 MB of the download. `pack.py` could share colors between
   drawings if that matters.

## Waiting for the owner

| Needed | For |
|---|---|
| Apple's agreements, on developer.apple.com and in App Store Connect. Both sites stay locked while a new version waits | Everything below |
| Team and bundle identifier in `Config/Local.xcconfig` | Running on an iPhone, TestFlight |
| App Store Connect: the app, the Paid Apps Agreement, the ten products | `AFTERBLOW_PURCHASES_Release = YES` |
| Game Center capability and leaderboard `afterblow.daily` | Turning it on |
| An account with an ad network, if there are to be ads | `docs/ADS.md` |
| A trademark check of the name | Anything public |

The name "Afterblow" had no match in App Store and web searches on 22 December 2026.
That is not a legal clearance.
