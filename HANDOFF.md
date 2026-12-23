# Hand-off

State on 23 December 2026, version 0.1.0 (1). Read `AGENTS.md` before changing things.

## Done

Everything listed in `README.md` exists in code: the engine with 20 fighters and the
echo, the art, sound, menus, story, freestyle, daily bout, settings, saving, and the
prepared but switched-off layers for purchases and Game Center.

Latest pass:

- **Graphics from Blender.** 20 fighters, their faces, six completely new stages, objects
  and the app icon are 3D models rendered to pixel art (`Tools/Blender`). They ship as
  packed files of about 20 MB together (`AfterblowArt/Renders`).
- **Fighting animation.** About 190 drawings made for each fighter: blows that wind up,
  strike and settle, trails, entrances and victories of their own. Around them freeze,
  slow motion on the last hit, camera zoom, dust and darkened specials.
- **Menus** show the stages alive, both fighters warming up where they will fight, and any
  move on a tap.
- **Tests that play the game** (`AfterblowUITests`), part of Product > Test.

## Checked

| What | Result |
|---|---|
| Package tests, Swift 6.1 on Linux | 97 run, all pass (8 of them are on-demand tools and skip) |
| App and UI tests compiled against Apple's SDK, Debug and Release | No errors, no warnings |
| Xcode 27, iPhone 18 Pro simulator, iOS 27.3: build and run | Built, played, reviewed on screen |
| Same simulator, `AfterblowUITests`, 23 December 01:51 | 6 of 7 pass. See below |
| Computer against computer, 1140 matches on Hard | Everyone wins 36 to 61%, the Warden 68%. Rounds 31 s, no timeouts |

The seventh UI test looked for a sentence that iOS listed as a picture instead of as text.
`PixelPicture` now marks words as text. The Mac's screen locked before the next run, so
**run Product > Test once more** to confirm it, along with the changes made after 01:51:
the windows with both fighters in Freestyle, Daily Bout and Fighters, outlined names in
the fight, upright pictures from the tests, final renders.

## Not checked yet

- Nothing has run on a real iPhone. Frame rate, heat, memory in long sessions, haptics
  and the feel of the stick need one.
- Only the iPhone 18 Pro size was run. Layouts for small phones exist (`compact`,
  `narrow`) and were last seen in the Mac preview before this pass.
- Nobody has judged the sound.
- iOS 15 and 16: use `-olderSystem` on a current system; an old iPhone is the real test.
- Three fighters got a little more health after the balance run (Ash, Ysolde, Mika).

## Next priorities

1. Run all tests again (above), then on a small and on the largest iPhone simulator, and
   look through `Screenshots/`.
2. Play it on a real iPhone.
3. Balance with human hands; the Warden is meant to be strong, the others are not.
4. Sound: per-fighter hits and voices, and a listen on phone speakers.
5. Two players on one device or online. The fight is already deterministic.
6. Game controller support.
7. App size: the art is 20 MB of the download. `pack.py` could share colours between
   drawings if that matters.

## Waiting for the owner

| Needed | For |
|---|---|
| Apple developer team and bundle identifier | Running on an iPhone, TestFlight |
| App Store Connect products | Turning purchases on (`AFTERBLOW_PURCHASES`) |
| Game Center capability and leaderboard `afterblow.daily` | Turning it on |
| A trademark check of the name | Anything public |

The name "Afterblow" had no match in App Store and web searches on 22 December 2026.
That is not a legal clearance.
