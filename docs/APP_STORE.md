# The App Store page

Texts to copy into App Store Connect, and what is still missing. In-app purchases have
their own page: `IN_APP_PURCHASES.md`.

## Texts

**Name** (max 30): `Afterblow: Pixel Fighting Game`

**Subtitle** (max 30): `Your last 3 seconds hit back`

**Promotional text** (max 170, can be changed without review):

> 20 fighters, alone or with two people on one iPhone. Tap AGAIN and a copy of you does your last 3 seconds once more, punches included.

**Keywords** (max 100): `retro,arcade,2d,brawler,combo,versus,offline,two,player,local,multiplayer,ghost,survival,duel,1v1`

**Description:**

> The game records your last 3 seconds. Tap AGAIN and a copy of you does them once more, punches included, while you keep fighting. That's your afterblow. Hit somebody, jump over them, tap AGAIN: now they are between the two of you.
>
> • 20 fighters, among them a baker, a firefighter, a ferry captain and a delivery robot. Each has a big swing of their own, three specials, and a super with its own cutscene
> • Combos on the ground and in the air, each of them three or four taps long
> • Two players on one iPhone: put it flat between you and each of you gets one end
> • Story with 16 chapters, which also teach you the game
> • Freestyle: any two fighters, any stage, your rules
> • The Long Night: one health bar against the whole town, and a gift after every win
> • Daily Bout: one fight a day, the same for everybody
> • 12 power-ups, from a warm bun to a cat that trips people
> • Works offline, needs no account, and never shows an ad you did not ask for
>
> The whole game is free. The shop has new looks, and three things that help you against the computer. You pay once for each and keep it. You can earn every perk by playing, too, and the Daily Bout and two players are the same for everybody.

**What's New:** `First version.`

**Category:** Games, with the subcategories Action and Adventure.
**Price:** free. **Support and privacy addresses:** see `Config/Shared.xcconfig`.

## Questions Apple asks

| Question | Answer |
|---|---|
| Age rating: cartoon or fantasy violence | Frequent |
| Age rating: guns or other weapons | Infrequent: a fencer's foil, an anchor, thrown gears. Apple counts every object that can hurt somebody |
| Age rating: all other content, loot boxes, gambling | None |
| Contests | None. With the Game Center leaderboard on: Frequent, there is one every day |
| User-generated content, messaging, web access, ads | No |
| Social media, parental controls, age assurance | No |
| App privacy: do you collect data | No, "Data Not Collected" |
| Encryption (export compliance) | Only what the system provides; already answered in `Info.plist` |
| Content rights: third-party content | No, all of it was made for this game |
| Sign-in needed for review | No |

These answers give 13+, 12+ on systems older than iOS 26
([Apple's table](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/),
read on 24 December 2026).

**Notes for review:** "Afterblow is a fighting game for one player, or for two on the same
device (Freestyle > Mode > 2 players: put the iPhone flat between you). It needs no account and
works offline; only the shop talks to the App Store. It is played in landscape with a pad
on the left and buttons on the right, or with a game controller, and chapter 1 of the story
teaches the controls. The AGAIN button lets a ghost repeat the player's last three seconds.
There are ten in-app purchases, all non-consumable. Three help in fights against the computer:
Gym Bag and Lunch Box (used in the Locker, on the title screen) and Night Kit (used in the Long
Night). Seven are cosmetic: Supporter Pack, Ember and Prism, Static and Void, Midnight Colors, Ink
Colors, Candy Colors and Phosphor Colors. All are under Shop on the title screen;
Restore purchases is at the top right of the shop and in Settings. The 20th fighter, the
Warden, joins after chapter 16. The game asks for one permission: to add a picture to
Photos, when the player shares a Daily Bout and chooses Save Image."

## Screenshots

Apple needs at least one in the size of an iPhone with Dynamic Island: 2622 × 1206 pixels
lying down, without transparency, up to ten. The UI tests take them in that size on the
iPhone 18 Pro simulator (`Screenshots/`). Save them as JPEG before uploading: PNG files may
carry an alpha channel, which App Store Connect refuses.

- **The large display too:** further down, the same page of Apple asks for pictures of the large
  iPhone (2736 × 1260, 2796 × 1290 or 2868 × 1320). With both sets nothing can be missing:
  `make test-ui DEVICE="iPhone 18 Pro Max"` takes them.
- **iPhone Duo:** from April 2027 Apple also wants its screenshots from every app built with
  the iOS 27.1 SDK or later: 2034 × 1398 (outer display) and 2853 × 2007 (inner display) lying
  down ([Apple](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/),
  read on 24 December 2026). No test has shown the game in these proportions yet. A third of
  the pixels is a first try: `-canvas 678x466` and `-canvas 951x669`.
- **No prices in screenshots** (guideline 2.3.7). The pictures of the shop show some, so they
  only go with the products, where reviewers see them.
- **What is sold has to be called that** (guideline 2.3.2). Use pictures in colors and afterblows
  everybody has, or write "sold separately" on the others (`Look - …`, `Title - dressed`).
- **An app preview** may only be a recording of the running app (guideline 2.3.4). Films made
  with `Film.swift` are painted outside the app: good for the website, not for the App Store.

## Before pressing Submit

- [ ] Apple Developer Program membership
- [ ] The name checked as a trademark, and the app created in App Store Connect
- [ ] Bundle identifier and team in `Config/Local.xcconfig`. The version is 1.0.0 and stays there
      until the owner says otherwise; every upload needs a new `CURRENT_PROJECT_VERSION`
- [ ] Built with Xcode 27: from April 2027 Apple only takes apps built with the iOS 27 SDK or later
- [ ] Played on a real iPhone: controls, heat, frame rate, sound
- [ ] On that iPhone, a Daily Bout shared with Save Image: iOS asks, the picture is in Photos
- [ ] Every screen looked at on an iPad, where iPhone apps run too
- [ ] A TestFlight round with a few people
- [ ] Paid Apps Agreement, bank, tax; the ten products
- [ ] `AFTERBLOW_PURCHASES_Release = YES`. Without it there is no shop, and the description and
      the notes for review promise one
- [ ] All ten products show a price in the TestFlight build, and are submitted with the version
- [ ] EU trader status declared
- [ ] Availability: without China mainland and Vietnam, where a game needs a license first
- [ ] Privacy and support addresses open in a browser that is signed in nowhere, and the
      support page has a way to write that needs no account
