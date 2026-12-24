# The App Store page

Texts to copy into App Store Connect, and what is still missing. In-app purchases have
their own page: `IN_APP_PURCHASES.md`.

## Texts

**Name** (max 30): `Afterblow: Echo Fighter`

**Subtitle** (max 30): `Your last 3 seconds hit back`

**Promotional text** (max 170, can be changed without review):

> 20 fighters, a town stuck three seconds before midnight, and a ghost that repeats whatever you just did. Send your past back into the fight.

**Keywords** (max 100): `fighting,pixel,retro,arcade,2d,brawler,combo,versus,offline,story,ghost,survival,duel,martial,1v1`

**Description:**

> In Tollhaven the great clock stopped three seconds before midnight. Now everybody's last three seconds play again beside them, and some have learned to hit with them.
>
> Afterblow is a pixel-art fighting game with one new idea: the echo. When your echo is ready, call it, and a ghost repeats exactly what you just did, blows included, while you keep fighting. Set a trap, step aside, and let your past arrive from the other side.
>
> • 20 fighters: a courier, a baker, a firefighter, a stage magician, a delivery robot. Each with their own specials, surge and way of moving
> • Story: 16 chapters that teach you the game and find out who stopped the clock
> • Freestyle: any two fighters, any stage, your rules
> • The Long Night: one bar of health against the whole town, with a gift after every win
> • Daily Bout: the same fight for everybody, one new every day
> • Six stages that move, six power-ups, about 190 drawings for every fighter
> • Plays offline, needs no account, and never shows an ad you did not ask for
>
> The whole game is free. The shop sells colors and echoes to wear, paid once, and nothing in it makes a fighter stronger.

**What's New:** `First version. Welcome to Tollhaven.`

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

**Notes for review:** "Afterblow is a fighting game for one player. It needs no account and
works offline; only the shop talks to the App Store. It is played in landscape with a stick
on the left and buttons on the right, and chapter 1 of the story teaches the controls. The
ECHO button lets a ghost repeat the player's last three seconds. There are six in-app
purchases, all non-consumable and cosmetic: Afterblow Premium, Midnight Colors, Ink Colors,
Candy Colors, Phosphor Colors and Echo Styles. They are under Shop on the title screen;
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
- **What is sold has to be called that** (guideline 2.3.2). Use pictures in colors and echoes
  everybody has, or write "sold separately" on the others (`Look - …`, `Title - dressed`).
- **An app preview** may only be a recording of the running app (guideline 2.3.4). Films made
  with `Film.swift` are painted outside the app: good for the website, not for the App Store.

## Before pressing Submit

- [ ] Apple Developer Program membership
- [ ] The name checked as a trademark, and the app created in App Store Connect
- [ ] Bundle identifier and team in `Config/Local.xcconfig`; `MARKETING_VERSION` 1.0.0 (Apple
      takes no betas)
- [ ] Built with Xcode 27: from April 2027 Apple only takes apps built with the iOS 27 SDK or later
- [ ] Played on a real iPhone: controls, heat, frame rate, sound
- [ ] On that iPhone, a Daily Bout shared with Save Image: iOS asks, the picture is in Photos
- [ ] Every screen looked at on an iPad, where iPhone apps run too
- [ ] A TestFlight round with a few people
- [ ] Paid Apps Agreement, bank, tax; the six products
- [ ] `AFTERBLOW_PURCHASES_Release = YES`. Without it there is no shop, and the description and
      the notes for review promise one
- [ ] All six products show a price in the TestFlight build, and are submitted with the version
- [ ] EU trader status declared
- [ ] Availability: without China mainland and Vietnam, where a game needs a license first
- [ ] Privacy and support addresses open in a browser that is signed in nowhere, and the
      support page has a way to write that needs no account
