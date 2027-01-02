# Afterblow

[![Tests](https://github.com/parrsi01/afterblow/actions/workflows/tests.yml/badge.svg)](https://github.com/parrsi01/afterblow/actions/workflows/tests.yml)

A pixel-art fighting game for iPhone with one new idea: your last three seconds can hit back.

![Juno calls her afterblow: a ghost repeats her last three seconds while she keeps fighting](docs/images/echo.gif)

The game records your last three seconds. Tap **AGAIN** and a ghost does them once more, blows
included, while you keep fighting. That is your afterblow; in the code it is called an echo.

Swift 6, SwiftUI, SpriteKit and StoreKit 2. No third-party code and no server. Runs on iOS 15
and later. In development, not on the App Store yet.

![Juno hits Bram into the air, jumps after him, and lands her surge: a cutscene follows](docs/images/combo.gif)

![The 20 fighters](docs/images/fighters.png)

## What is interesting in the code

**The fight is deterministic.** [`Match`](Packages/AfterblowKit/Sources/AfterblowEngine/Match.swift)
moves in steps of a sixtieth of a second, brings its own dice and never asks the clock. The
same start and the same buttons give the same fight, on every device. The echo, the daily
fight that is equal for everybody, the balance reports and the picture above depend on it.
Two people on one phone get a picture each of one and the same fight.

**The echo is a recording that can still hurt.** Each fighter keeps a ring of 180 snapshots:
position, pose, the box a blow covers and whatever was thrown. Calling the echo plays them
against the fight as it is now, so an old punch lands only if somebody walks into it.

**Rules, pictures and screens do not know each other.** The engine has no Foundation, let
alone UIKit. A [`Director`](Packages/AfterblowKit/Sources/AfterblowArt/Director.swift) watches
the fight and lists what to show; SpriteKit only puts that list on screen. That is why whole
fights can be painted, filmed and tested on a Linux machine without a phone.

**The computer plays by the player's rules.** It presses the same buttons and sees the same
state. 7,600 matches of everybody against everybody take two minutes and show who is too
strong; another tool then looks for the health and the strength at which nobody is. Now all 20
win between 44% and 55%.

**Beginners are simulated too.** One hammers every button, one only knows LIGHT, one has
understood the lessons, and all three are far worse than any computer player. In the first
version of the story one of the first kind won chapter 5 in 8 tries out of 100. Now it is 90,
later rivals tire a little when somebody keeps losing, and the tests fail if the way in ever gets
that steep again. They also found the opposite: once close hits landed, tapping LIGHT alone beat
the hard computer in 7 fights out of 10. Now it notices, guards and hits back.

**A blow that looks like a hit is one.** Close fights felt unfair, so a test compared the
drawings with the rules: 39% of the blows that visibly touched somebody did not count. Now a
script measures how far every drawn fist, foot and rolling pin goes, and the hit boxes come from
that. The test plays all 400 pairings at every distance and fails if a blow that touches misses,
or if thin air hits.

**3D models become pixel art.** Fighters and stages are modeled by Python scripts in Blender,
rendered in about 4,200 poses and turned into pixel drawings with outlines and a small
palette. Eight color sets are computed from two palettes in a fraction of a millisecond, so
new clothes cost no download.

![The same model as a 3D render and as a pixel drawing](docs/images/model-to-pixels.png)

**Purchases that can be tested.** StoreKit 2 sits behind a small protocol with a pretend store
next to it. Ownership is read from the store and never saved, and the tests go through
pending, canceled, offline, refunded and unverified purchases. What helps in a fight helps only
against the computer: the daily fight and two people on one phone never hear about it. Ads that
only the player can start are built the same way, with a pretend network; no real one is
connected.

**Sound without sound files.** Every effect and all three pieces of music are computed from
simple waves when the game starts. A test mixes whole fights the way the phone does and fails
if the sum would crackle; another one counts flashes, because more than three in a second can
hurt people with photosensitive epilepsy.

## How it fits together

```mermaid
flowchart TD
    Input[Touch, keyboard, game controller] --> Session
    Pilot[Computer player] --> Session
    subgraph Kit[AfterblowKit, plain Swift]
        Session[FightSession<br>story, daily, night] --> Match[Match<br>60 steps a second]
        Match --> Director[Director<br>what to show]
        Art[(Rendered art)] --> Director
        Store[Store<br>StoreKit 2 or pretend] --> Wardrobe
        Wardrobe --> Session
        Profile[(Profile<br>on the device)] --> Session
    end
    Director --> Scene[FightScene<br>SpriteKit]
    Match -- events --> Sound[Sound, haptics]
```

| Folder | Holds | Lines |
|---|---|---|
| `Afterblow/` | The app: SwiftUI screens, SpriteKit scene, controls, services | 7,000 |
| `Packages/AfterblowKit/Sources/` | Engine, art, data, store and sound, without UIKit | 10,500 |
| `Packages/AfterblowKit/Tests/` | 172 tests, and tools that film and draw fights | 3,700 |
| `AfterblowUITests/` | 30 tests that play the game on a simulator and take pictures | 800 |
| `Website/` | The game's website: HTML, CSS, and the scripts that publish it | 600 |
| `Tools/Blender/` | Models, poses, scenes, and the way from there to pixel art (Python, C) | 9,500 |
| `Config/`, `docs/` | Build settings, StoreKit test file; what the game wants to be, purchases, store page | |

## What is in the game

- **20 fighters,** each with a big swing of their own (a mailbag, a rolling pin, a tuna), three
  specials, and a surge that gets a cutscene when it lands
- **Combos** on the ground and in the air: LIGHT three times and HEAVY, a launcher and a jump after
  it, a special out of every hit and the surge out of every special
- **Story** with 16 chapters, **Freestyle** with your own rules, and training
- **Two players on one iPhone:** it lies flat between them, and each half of the screen faces
  one of them, with a pad and buttons of its own
- **The Long Night:** one bar of health against everybody, with a gift after every win
- **Daily Bout:** the same fight for everyone, one new each day
- **Twelve power-ups,** from a warm bun that heals until somebody hits you to a cat that trips
  your rival, and one that calls your rival's last three seconds instead of yours
- **Six stages** that move, eight color sets and nine kinds of afterblow
- **A locker** with six perks to earn, for fights against the computer

![The six stages](docs/images/stages.png)

## Run it

You need Xcode 27 or later and an iPhone simulator (Xcode > Settings > Components).

1. Open `Afterblow.xcodeproj`.
2. Choose an iPhone and press Run. From a terminal: `make run`.

For your own iPhone, copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig` and enter
your bundle identifier and team. Without a simulator the game also runs on a Mac: add
`AFTERBLOW_MAC_PREVIEW = YES` to that file and choose My Mac (Mac Catalyst).

| Action | Touch | Keyboard | Game controller |
|---|---|---|---|
| Walk, jump, crouch | Pad under the left thumb; it stays put, or follows the thumb if you like | Arrows or WASD | Left stick or cross |
| Quick step | Twice in one direction | Twice in one direction | Twice in one direction |
| Light, heavy | LIGHT, HEAVY | J, K | X, Y |
| The fighter's own big swing | Toward them + HEAVY, or HEAVY at the end of a combo | K | Y |
| Special (hold down for the second one) | SPECIAL | L | A |
| Guard (add down against low attacks) | GUARD | H or Space | Left shoulder or trigger |
| Throw | GUARD + LIGHT | H + J | Left shoulder + X |
| Afterblow, surge | AGAIN, SURGE | U, I | B, right shoulder or trigger |
| Pause | Button under the clock | Esc or P | Menu |

Outside of a fight, A does what the golden button does and B goes back.

## Test it

| Command | Runs |
|---|---|
| `make test` | Rules, data, store, sound and art, in seconds and without a simulator. Also on Linux |
| `make test-ui` | The tests that play the game: every menu, whole fights, a cutscene, buying in Xcode's test store |
| `make balance` | Everybody against everybody, played by the computer |

In Xcode, Product > Test does the first two. GitHub does both on every pull request, the second
one on a simulated iPhone; the pictures it takes of every screen are on the branch
[`pictures`](https://github.com/parrsi01/afterblow/tree/pictures).
[`HANDOFF.md`](HANDOFF.md) says what was last run and what is still open;
[`AGENTS.md`](AGENTS.md) has the rules for changing things.

## Rights

The source is here to be read. Code, art, music and story are not under an open-source
license: please ask before you use them.
