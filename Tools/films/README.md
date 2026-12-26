# Videos of real fights

A JSON file here is a video: a stretch of a fight, how fast it runs, and the words over it.
Fights are deterministic, so the same file always gives the same video, until somebody changes
the rules or a number in the engine: then look at the stills again.

```
make film FILM=Tools/films/last-boss.json ARGS=--stills   # a sheet of pictures: look at it first
make film FILM=Tools/films/last-boss.json                 # the video, with music and sounds
```

On Linux, call `python3 Tools/film.py` and see its first lines. It needs ffmpeg, numpy and
opencv-python-headless.

## Find a moment

The tools print a pair of fighters, a seed and a tick (60 to a second). Run them from
`Packages/AfterblowKit` with `swift test -c release -Xswiftc -enable-testing --filter`:

| Tool | Finds |
|---|---|
| `AFTERBLOW_NARROW=6 … scoutNarrowWins` | Rounds won with almost nothing left, and for how long |
| `AFTERBLOW_HIGHLIGHTS=3 … scoutHighlights` | Stretches where both stay close together and a lot lands |
| `AFTERBLOW_SURGES=3 … scoutSurges` | Surges that hit from close by |
| `AFTERBLOW_POWERUPS=2 WHAT=millCat … scoutPowerUps` | Power-ups that change a round |

`WHO=juno,bram` limits all of them to these fighters.

## The file

| Key | Holds |
|---|---|
| `layout` | `close`: portrait, the fight fills the phone. `apart`: portrait, more of the stage, words and health above it. `wide`: landscape with the game's bars, words below |
| `fight` | `who` (left, right), `where` (mill, cove, fair, garden, frost, clock), `seed`, `from` (first tick), `ticks`. Also `keys`: a list of buttons to press, such as `0 95 3 down+special` (side, tick, how long, buttons) or `1 still` |
| `shots` | `from` and `to` in ticks after the first, `speed` (1 if missing), or `hold`: seconds that the last picture stays |
| `words` | Start, end (seconds of the video), text, and a color: white, cyan, gold, red, violet. `/` starts a new line |
| `end` | A line above the name of the game at the end; leave it out if there is nothing to say. `call` replaces "Coming 2027/on iPhone", `card` its 2.2 seconds |
| `music` | `afterblow`, `midnight` and the other tracks in `AfterblowSound`; without it there are only the sounds of the fight |

## What makes a good one

- The first picture already shows the idea, and the words are true from that picture on.
- One idea to a video, and one line at a time, on screen while it happens.
- Say what is there, the way you would show it to a friend: "Silas has 1 HP". No slogans, no
  mood, no riddle, and no question unless you want the answer.
- Look at the sheet: does the text cover a fighter, does a line come too late?
- Nothing about how the story ends.
