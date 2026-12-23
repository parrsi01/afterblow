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
| Age rating: cartoon or fantasy violence | Frequent. Everything else: none |
| Loot boxes, gambling, contests | No |
| User-generated content, messaging, web access, ads | No |
| App privacy: do you collect data | No, "Data Not Collected" |
| Encryption (export compliance) | Only what the system provides; already answered in `Info.plist` |
| Content rights: third-party content | No, all of it was made for this game |
| Sign-in needed for review | No |

**Notes for review:** "The game needs no account and works offline. It is played in
landscape with a stick on the left and buttons on the right; chapter 1 of the story teaches
the controls. In-app purchases are cosmetic and found under Shop on the title screen."

## Screenshots

Apple needs at least one in the size of an iPhone with Dynamic Island: 2622 × 1206 pixels
lying down, without transparency, up to ten. The UI tests take them in that size on the
iPhone 18 Pro simulator (`Screenshots/`).

## Before pressing Submit

- [ ] Apple Developer Program membership
- [ ] The name checked as a trademark, and the app created in App Store Connect
- [ ] Bundle identifier and team in `Config/Local.xcconfig`
- [ ] Played on a real iPhone: controls, heat, frame rate, sound
- [ ] A TestFlight round with a few people
- [ ] Paid Apps Agreement, bank, tax; the six products
- [ ] EU trader status declared
- [ ] Privacy and support addresses open in a browser
- [ ] `AFTERBLOW_PURCHASES_Release = YES`
