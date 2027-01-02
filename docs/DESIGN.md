# How Afterblow looks, reads and feels

**Look.** A seaside town at night and in bright afternoon light, modeled in 3D and turned into
pixels with dark outlines. Colors come from `Theme.swift`. One golden button on a screen is
what most people want next; on a game controller it is A.

**Words.** Short, warm, a little dry. American English. They tell what happens ("Bram is
getting tired"), never blame, and never hurry anybody into buying. Advice after a defeat names
the button as it is written on the screen.

## Limits

| Thing | Limit | Checked by |
|---|---|---|
| Systems | iOS 15 and later, iPhone, landscape | `-olderSystem` |
| Screens | From 568 × 320 to 956 × 440 points, nothing cut off or overlapping | UI test with four sizes |
| Fight | 60 steps a second on every screen; drawing may drop frames, the fight may not | Fixed steps in `FightScene` |
| Flashes | At most three in any second | `theScreenNeverFlashesMoreThanThreeTimesASecond` |
| Sound | The sum of everything stays below full scale | `nothingCracklesInTheBusiestFights` |
| Pixels | Each one a whole number of screen pixels, but for the smallest phones | `ArtScale`, `Sharp` |
| Small print | `scale: 1.5` or more; over a stage always with an outline | Pictures of the UI tests |
| Touch | Buttons in a fight are about 64 points wide, never below 48 | `TouchControls` |
| Blows | One that is seen to touch counts, and thin air does not | `whatTouchesHits`, `thinAirDoesNotHit` |
| Cutscene | Two and a half seconds at the most; a setting leaves only the last blow | `Cinema.total` |

## Rules

- **See the fight.** The camera keeps both fighters between the pad and the buttons. A button
  turns to glass while somebody fights behind it.
- **Controls stay put.** The pad is where the thumb left it. Whoever likes one that comes to the
  thumb finds it in the settings.
- **Motion can be turned off,** in the game or on the iPhone: no shaking, no zoom, no flicker,
  words appear at once.
- **Color is never the only sign.** Buttons have a picture and a word, bars have a place.
- **Whoever loses learns something,** and gets back into the fight with one tap.
- **Every important moment has a sound and a tap** in the hand, and works without both.
- Menus have labels for VoiceOver. Nobody has gone through them with it yet, and a fight cannot
  be played that way *(guess)*.
