# Ads

The game never shows an ad by itself. In two places a player can choose to watch one and
gets something for it:

| Button | Where | What it brings | How often |
|---|---|---|---|
| Watch an ad: once more | When a Long Night ends | The last bout again: same rival, same health, same gifts | Once a night. Whoever owns the Night Kit gets it without an ad |
| Try it today, Wear it today | In the shop, below Buy | That product until midnight | One thing a day; not the Supporter Pack |

The button says that it is an ad and what it brings. It is only there while an ad is ready,
and nobody misses anything without it. There are no ads before, during or after fights.

## Where it stands

There is **no ad network in the project**. `AppConfiguration.makeAds()` returns a model without
one, so no build offers an ad. Debug builds show the buttons with a pretend network:

| Argument | What happens |
|---|---|
| `-mockAds watched` | The player watches to the end and gets the bonus |
| `-mockAds closed` | Closed early: no bonus |
| `-mockAds nothingToShow`, `offline` | No ad, so no buttons |
| `-mockAds broken` | It loads and then fails: no bonus |

| Part | Place |
|---|---|
| What a network has to do | `AfterblowStore/Ads.swift`, `AdBackend` |
| The pretend network | `AfterblowStore/MockAds.swift` |
| The second try and the day pass | `AfterblowData/Profile.swift`, `DayPass.swift` |
| Buttons | `FightScreen`, `ShopScreen` |

## Switching ads on

The owner decides this, and only the owner can open the account.

1. **Account.** For example [Google AdMob](https://admob.google.com): add the app and one ad unit
   of the type *Rewarded*. The network wants the owner's payment and tax details.
2. **Consent.** People in the EEA, the UK and Switzerland have to be asked before they get
   personalized ads, with a certified consent tool
   ([Google](https://support.google.com/admob/answer/13554116)). Google's own comes with its SDK:
   write the message in AdMob under *Privacy & messaging*.
3. **Package.** `https://github.com/googleads/swift-package-manager-google-mobile-ads.git`, for iOS 13
   and later ([Google](https://developers.google.com/admob/ios/quick-start)). The Info.plist needs
   `GADApplicationIdentifier` and `SKAdNetworkItems`.
4. **Code.** One new type in `Afterblow/Services` that conforms to `AdBackend`: `load()` asks for
   consent and loads the next ad, `show()` presents it and says whether the reward was earned.
   Hand it to `AdModel` in `AppConfiguration.makeAds()`. Use Google's test ad units while working
   on it; tapping on real ads of one's own can close the account.
5. **Tell people.** The App Privacy answers and `docs/APP_STORE.md` (ads, data collected),
   `PRIVACY.md` and the same page in `Website/`, and `app-ads.txt` with the line from AdMob at the
   root of the website named in the store. If ads are to use the device's advertising identifier,
   Apple wants the tracking question too.
6. **Try it** with test ads on a real iPhone: with consent, without, offline, closed early.
