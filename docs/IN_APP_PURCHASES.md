# In-app purchases

Ten products, all **non-consumable**: paid once and kept for good. There is no currency, nothing
random and no subscription, and the whole game is free without them.

- **Three upgrades** help in fights against the computer. The Daily Bout and fights between two
  people never know about them (`FightPlan.takesGear`), and every perk in the Gym Bag can also be
  earned by playing.
- **Seven looks** change nothing about a fight. Each color set also has sparks of its own.

Nothing is in two products, and no product holds all the others: the owner chose this on
26 December 2026.

## What to enter in App Store Connect

Apps > Afterblow > Monetization > In-App Purchases > +, type **Non-Consumable**.
Copy the values exactly. A product ID can never be changed or used again.

| Reference name | Product ID | Display name (max 30) | Description (max 45) | Price (USD) |
|---|---|---|---|---|
| Gym Bag | `afterblow.upgrade.gymbag` | Gym Bag | All six perks, and two of them in a fight. | 0.99 |
| Lunch Box | `afterblow.upgrade.lunchbox` | Lunch Box | Bring one power-up of your choice along. | 0.99 |
| Night Kit | `afterblow.upgrade.nightkit` | Night Kit | A better start into every Long Night. | 0.99 |
| Supporter Pack | `afterblow.supporter` | Supporter Pack | Aurora afterblow, second colors and a star. | 0.99 |
| Ember and Prism | `afterblow.styles.emberprism` | Ember and Prism | Two afterblow styles: fire and rainbow. | 0.99 |
| Static and Void | `afterblow.styles.staticvoid` | Static and Void | Two afterblow styles: TV noise and space. | 0.99 |
| Midnight Colors | `afterblow.colors.midnight` | Midnight Colors | Navy and gold for all 20, and star sparks. | 0.99 |
| Ink Colors | `afterblow.colors.ink` | Ink Colors | Black, white and red for all 20, and blots. | 0.99 |
| Candy Colors | `afterblow.colors.candy` | Candy Colors | Pink and mint for all 20, and sprinkles. | 0.99 |
| Phosphor Colors | `afterblow.colors.phosphor` | Phosphor Colors | A green screen for all 20, and pixels. | 0.99 |

For each one also:

- **Family Sharing:** off to begin with. It can be switched on later, but never off again.
- **App Review screenshot:** the matching `Shop - ….png` from `Screenshots/iPhone 18 Pro`,
  taken by the UI tests. Only reviewers see it.
- **Review notes:** "Open the game, tap Shop on the title screen, choose the product, tap Buy.
  Restore purchases is at the top right of the same screen." For the first three also where they
  work: "Gym Bag and Lunch Box: Locker on the title screen. Night Kit: Long Night."

Every product costs $0.99, as the owner decided on 23 December 2026. The game shows whatever
the App Store says, in the player's currency.

## What the upgrades do

| Product | In the game | Where |
|---|---|---|
| Gym Bag | All six perks at once, and two of them in a fight instead of one | Story, freestyle, training, Long Night |
| Lunch Box | A power-up of one's choice. It opens by itself once a fight, below 35% health | Story, freestyle, Long Night |
| Night Kit | A gift before the first bout, four to pick from instead of three, and one more try a night | Long Night |

The perks, and how they are earned without paying (`Perk.swift`, `Wardrobe.swift`):

| Perk | Does | Earned with |
|---|---|---|
| Thick Sweater | 12% more health | 5 fights won |
| Knuckle Tape | 8% more damage | 25 knockouts |
| New Laces | 12% faster steps | A combo of 8 hits |
| Stopwatch | The afterblow is ready a third sooner | 40 hits with it |
| Hot Sauce | The surge fills a third faster | 15 surges |
| Big Pockets | Power-ups last half as long again | The Daily Bout on 3 days |

## Going live

1. In App Store Connect > Business: sign the Paid Apps Agreement, add bank and tax details.
   Without it the App Store sells nothing and the shop shows "No answer".
2. Create the ten products as above, until each says *Ready to Submit*.
3. Set the bundle identifier and team in `Config/Local.xcconfig`.
4. Try it with a Sandbox Apple Account on a real iPhone: buy, cancel, delete the game,
   restore.
5. Set `AFTERBLOW_PURCHASES_Release = YES` in `Config/Shared.xcconfig`.
6. Open the shop in a TestFlight build: all ten must show a price. A product the App Store
   does not know shows a dash and "No answer", and Apple refuses a version with a purchase
   that does not work (guideline 2.1).
7. Submit the products **together with** the app version. Apple wants the first in-app
   purchase to arrive with a new version.

Until step 5 a release build has no shop and never contacts StoreKit. The locker is there all the
same, with the perks that have been earned.

## Testing without money

| How | What it does |
|---|---|
| Press Run in Xcode | Buys in Xcode's own test store, with the products of `Config/Afterblow.storekit`. Debug > StoreKit > Manage Transactions refunds, approves and deletes |
| `-mockStore succeeds` | A pretend store inside the game: also `pending`, `cancelled`, `offline`, `notAllowed`, `unverified` |
| `-mockStore succeeds -owned all -wear ink,ember` | Everything bought already, and everybody dressed |
| `-mockStore succeeds -owned gymBag,lunchBox -gear tape,laces,millCat` | A full bag, and the cat in the lunch box |
| `make test` | Products, limits of the texts, ownership, refunds, codes; compares the StoreKit file with the code |
| `GameTests` in Xcode | Buys, wears, packs and restores on the simulator; `testBuyingInXcodesTestStore` runs Apple's real purchase code |

## How it works

| Part | Place |
|---|---|
| Products, their names and what is in them | `AfterblowStore/Products.swift` |
| State for the screens, notices | `AfterblowStore/StoreModel.swift` |
| StoreKit 2, codes, purchases started in the App Store | `AfterblowStore/StoreKitBackend.swift` |
| Which colors, afterblows and extras exist | `AfterblowEngine/Looks.swift` |
| What perks do | `AfterblowEngine/Perk.swift` |
| How things are earned, what is worn and what is packed | `AfterblowData/Wardrobe.swift` |
| Which fights take them along | `FightPlan.takesGear` in `AfterblowData/FightSession.swift` |
| What they look like | `AfterblowArt/Dye.swift`, `EffectArt.ghost`, `Tools/Blender/goods.py` |
| The shop, the locker, the wardrobe | `Screens/ShopScreen.swift`, `LockerScreen.swift`, `FightersScreen.swift` |

Ownership is read from StoreKit at every start and after every change, never saved. A
refund takes the colors off everybody who wears them, and the second perk out of the bag.

**A new color set:** a case at the end of `ColorSet`, its colors in `Dye`, its accent in
`FighterArt.accent`, its origin in `Wardrobe.swift`, a product in `ProductID`, and the same
product in `Config/Afterblow.storekit`. The compiler and the tests name what is missing.
