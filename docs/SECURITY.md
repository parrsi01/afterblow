# What Afterblow protects, and from whom

The game has no server, no accounts and no third-party code, so most of what usually goes wrong
cannot. Lines marked *(guess)* are judgments nobody has confirmed.

## Worth protecting

| What | From | How |
|---|---|---|
| The player's progress | A crash, a full disk, a broken file | Every save replaces the file in one step and keeps the one before; an older state never overwrites a newer one (`ProfileStore`) |
| What the player bought | Losing it, or paying twice | Read from the App Store every time, never stored. Nothing is lost with the save |
| The player's privacy | Us | Nothing is collected, so nothing can leak. `PRIVACY.md` is the promise |
| The owner's accounts and server | Anybody who reads this repository | Team, bundle identifier and server addresses live in files that git ignores |

## Not worth protecting

- **Cheating in single player.** Whoever edits their save cheats themselves *(guess)*. That
  changes with a leaderboard: scores sent to Game Center would then have to be plausible.
- **Purchases on a jailbroken phone.** StoreKit checks signatures; more would only annoy people
  who paid *(guess)*.
- **Requests, sessions, injections.** There is no network code of our own.

## Before anything is published

1. No keys, passwords, addresses, team or account identifiers in the files or in the history.
2. A new dependency or an ad network changes this page, `PRIVACY.md` and Apple's privacy
   questions. The owner decides first.
3. The privacy manifest lists every system interface that needs a reason (`PrivacyInfo.xcprivacy`).
