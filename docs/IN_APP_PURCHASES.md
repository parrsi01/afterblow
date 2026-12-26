# In-app purchases

Six products, all **non-consumable**: paid once, kept for good, shared with the family.
They are things to wear. Nothing sold changes a fight, there is no currency, nothing
random, no subscription, and the whole game is free without them.

## What to enter in App Store Connect

Apps > Afterblow > Monetization > In-App Purchases > +, type **Non-Consumable**.
Copy the values exactly. A product ID can never be changed or used again.

| Reference name | Product ID | Display name (max 30) | Description (max 45) | Price (USD) |
|---|---|---|---|---|
| Premium | `afterblow.premium` | Afterblow Premium | Every color set and afterblow in the shop. | 0.99 |
| Midnight Colors | `afterblow.colors.midnight` | Midnight Colors | Navy and gold for all 20 fighters. | 0.99 |
| Ink Colors | `afterblow.colors.ink` | Ink Colors | Black, white and red for all 20 fighters. | 0.99 |
| Candy Colors | `afterblow.colors.candy` | Candy Colors | Pink and mint for all 20 fighters. | 0.99 |
| Phosphor Colors | `afterblow.colors.phosphor` | Phosphor Colors | An old green screen, for all 20 fighters. | 0.99 |
| Afterblow Styles | `afterblow.echoes` | Afterblow Styles | Ember, Prism, Static and Void afterblows. | 0.99 |

For each one also:

- **Family Sharing:** on. It cannot be switched off again.
- **App Review screenshot:** the matching `Shop - ….png` from `Screenshots/iPhone 18 Pro`,
  taken by the UI tests. Only reviewers see it.
- **Review notes:** "Cosmetic only. Open the game, tap Shop on the title screen, choose the
  product, tap Buy. Restore purchases is at the top right of the same screen."

Every product costs $0.99, as the owner decided on 23 December 2026. The game shows whatever
the App Store says, in the player's currency. Premium holds everything the other five hold,
so the shop shows it first. It also unlocks every fighter's second colors, which are
otherwise earned with three wins.

## Going live

1. In App Store Connect > Business: sign the Paid Apps Agreement, add bank and tax details.
   Without it the App Store sells nothing and the shop shows "No answer".
2. Create the six products as above, until each says *Ready to Submit*.
3. Set the bundle identifier and team in `Config/Local.xcconfig`.
4. Try it with a Sandbox Apple Account on a real iPhone: buy, cancel, delete the game,
   restore.
5. Set `AFTERBLOW_PURCHASES_Release = YES` in `Config/Shared.xcconfig`.
6. Open the shop in a TestFlight build: all six must show a price. A product the App Store
   does not know shows a dash and "No answer", and Apple refuses a version with a purchase
   that does not work (guideline 2.1).
7. Submit the products **together with** the app version. Apple wants the first in-app
   purchase to arrive with a new version.

Until step 5 a release build has no shop and never contacts StoreKit.

## Testing without money

| How | What it does |
|---|---|
| Press Run in Xcode | Buys in Xcode's own test store, with the products of `Config/Afterblow.storekit`. Debug > StoreKit > Manage Transactions refunds, approves and deletes |
| `-mockStore succeeds` | A pretend store inside the game: also `pending`, `cancelled`, `offline`, `notAllowed`, `unverified` |
| `-mockStore succeeds -owned premium -wear ink,ember` | Everything bought already, and everybody dressed |
| `make test` | Products, limits of the texts, ownership, refunds, codes; compares the StoreKit file with the code |
| `GameTests` in Xcode | Buys, wears and restores on the simulator; `testBuyingInXcodesTestStore` runs Apple's real purchase code |

## How it works

| Part | Place |
|---|---|
| Products, their names and what is in them | `AfterblowStore/Products.swift` |
| State for the screens, notices | `AfterblowStore/StoreModel.swift` |
| StoreKit 2, codes, purchases started in the App Store | `AfterblowStore/StoreKitBackend.swift` |
| Which colors and afterblows exist | `AfterblowEngine/Looks.swift` |
| How they are earned, what is worn | `AfterblowData/Wardrobe.swift` |
| What they look like | `AfterblowArt/Dye.swift`, `EffectArt.ghost` |
| The shop, the wardrobe | `Screens/ShopScreen.swift`, `Screens/FightersScreen.swift` |

Ownership is read from StoreKit at every start and after every change, never saved. A
refund takes the colors off everybody who wears them.

**A new color set:** a case at the end of `ColorSet`, its colors in `Dye`, its accent in
`FighterArt.accent`, its origin in `Wardrobe.swift`, a product in `ProductID`, and the same
product in `Config/Afterblow.storekit`. The compiler and the tests name what is missing.
