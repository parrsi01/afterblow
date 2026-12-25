"""Makes videos of real fights, for the website and for social media.

    python3 Tools/film.py Tools/films/one-health.json --stills    # a sheet of pictures, to look at first
    python3 Tools/film.py Tools/films/one-health.json             # the video

The pictures come from the game's own painter, the words are in its own lettering, and the
sounds are those the app plays for what happens in the fight. `Tools/films/README.md` says
what can stand in the JSON file and how to find a good moment.

Needs Swift, ffmpeg, and Python with numpy and opencv-python-headless. AFTERBLOW_SWIFT can hold
another command that runs the package's tests; more words and settings are added to it.
"""
import hashlib, json, math, os, re, shlex, subprocess, sys, wave
from pathlib import Path
from typing import NamedTuple

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
PACKAGE = ROOT / "Packages/AfterblowKit"
# As in the Makefile, nothing is built or written into the project on a Mac.
CACHE = Path.home() / "Library/Caches/Afterblow"
WORK = CACHE / "films" if sys.platform == "darwin" else ROOT / ".preview/films"
SWIFT = f"swift test --scratch-path '{CACHE}/package' -c release -Xswiftc -enable-testing"
FPS, RATE = 30, 44100
# Even loudness, and peaks cut at four times the rate, where those between two samples show up.
LOUDNESS = "loudnorm=I=-14:TP=-2:LRA=9,aresample=176400,alimiter=limit=0.75:level=false:attack=1:release=60,aresample=44100"
COLORS = dict(white="F4F1FF", cyan="7FE8FF", gold="F2C14E", red="FF5A76", violet="A99FD6")
NIGHT, EDGE = "0E0B1C", (108, 97, 156)


class Layout(NamedTuple):
    canvas: tuple       # width and height of the video
    view: tuple         # the part of the stage it shows, in pixels of the art
    zoom: int
    top: int            # where that part starts
    words: int          # the middle of the words, from the top
    size: int           # how big they are


LAYOUTS = dict(
    close=Layout((1080, 1920), (360, 560), 3, 0, 470, 4),       # the fight fills the phone
    apart=Layout((1080, 1920), (540, 568), 2, 500, 222, 4),     # more of the stage, words above it
    wide=Layout((1920, 1080), (640, 300), 3, 0, 993, 3),        # words in a bar below
)


# What the game gives

def swift(tool, **settings):
    """Runs one of the tools among the package's tests, in the package's folder."""
    command = shlex.split(os.environ.get("AFTERBLOW_SWIFT", SWIFT)) + ["--filter", tool]
    done = subprocess.run(command, cwd=PACKAGE, env={**os.environ, **settings}, capture_output=True, text=True)
    if done.returncode:
        sys.exit((done.stdout + done.stderr)[-3000:])


def inside(path):
    """A path for Swift. Within the project it is relative: Swift may run in a container that has only that."""
    return os.path.relpath(path, PACKAGE) if path.is_relative_to(ROOT) else str(path)


def stamp():
    """Changes with the package's sources, so that nothing old is shown after a change."""
    newest = max(p.stat().st_mtime for part in ("Sources", "Tests") for p in (PACKAGE / part).rglob("*") if p.is_file())
    return str(newest)


def key(*parts):
    return hashlib.md5("|".join(map(str, (*parts, stamp()))).encode()).hexdigest()[:12]


class Fight:
    """A stretch of a fight: for every tick a picture and what happened."""

    def __init__(self, settings, layout, bars):
        settings = {name.upper(): value for name, value in settings.items()}
        name = key(sorted(settings.items()), layout.view, bars)
        pictures, log = WORK / f"{name}.rgb", WORK / f"{name}.tsv"
        if not log.exists():
            for old in WORK.glob("*.rgb"):      # a gigabyte each: only the last one is kept
                old.unlink()
                old.with_suffix(".tsv").unlink(missing_ok=True)
            if "KEYS" in settings:
                (WORK / "keys.txt").write_text("\n".join(settings["KEYS"]))
                settings["KEYS"] = inside(WORK / "keys.txt")
            pictures.touch()
            swift("filmAFight", AFTERBLOW_FILM=inside(pictures), LOG=inside(log), BARS=str(int(bars)),
                  VIEW="{}x{}".format(*layout.view), **{k: str(v) for k, v in settings.items()})
        w, h = layout.view
        self.pictures = np.memmap(pictures, np.uint8, "r").reshape(-1, h, w, 3)
        self.names = settings["WHO"].split(",")
        self.left, self.events = [], []
        for line in log.read_text().splitlines():
            column = line.split("\t")
            self.left.append([math.ceil(float(column[k]) - 1e-6) for k in (5, 10)])
            self.events.append([re.sub(r"AfterblowEngine\.\w+\.", "", e) for e in column[14].split(";") if e])


class Letters:
    """Words in the game's lettering. All of them are drawn in one go, because each run takes seconds."""

    def __init__(self, wanted):
        folder = WORK / "letters"
        folder.mkdir(exist_ok=True)
        self.files = {item: folder / f"{key(*item)}.rgba" for item in wanted}
        missing = {item: file for item, file in self.files.items() if not file.exists()}
        if missing:
            lines = [f"{file.stem}|{size}|{color}|-|{outline}|{text}" for (text, size, color, outline), file in missing.items()]
            (WORK / "letters.txt").write_text("\n".join(lines))
            swift("writeLetters", AFTERBLOW_PREVIEW=inside(folder), AFTERBLOW_LETTERS=inside(WORK / "letters.txt"))
        self.pictures = {}

    def __call__(self, text, size, color="white", outline=NIGHT):
        item = (text, size, COLORS[color], outline)
        if item not in self.pictures:
            raw = self.files[item].read_bytes()
            end = raw.index(b"\n")
            w, h = map(int, raw[:end].split())
            self.pictures[item] = np.frombuffer(raw[end + 1:], np.uint8).reshape(h, w, 4)
        return self.pictures[item]


def sound_of(event):
    """What the app plays for an event, and how loud: the same table as in FightController.react."""
    if event == "timeUp":
        return "bell", 1
    if event.startswith("attack"):
        return ("swing", 0.7) if re.search(r"slot: (light|heavy|sweep|air|low)", event) else None
    if event.startswith("hit"):
        return ("heavy" if "heavy: true" in event else "light"), 1
    for start, sound, volume in (
            ("roundStart", "bell", 1), ("fight", "fight", 1), ("special", "special", 1), ("surge", "surge", 1),
            ("jump", "jump", 0.7), ("land", "land", 0.7), ("blocked", "block", 1), ("countered", "counter", 1),
            ("knockdown", "knockdown", 1), ("launch", "launch", 0.8), ("clash", "clash", 1), ("warp", "warp", 1),
            ("heal", "heal", 1), ("echo(", "echo", 1), ("pickup(", "pickup", 1), ("knockedOut", "knockout", 1)):
        if event.startswith(start):
            return sound, volume


# The video

class Sound:
    """One track of sound, as long as the video."""

    def __init__(self, seconds):
        self.folder = WORK / f"sounds-{key('sounds')}"
        if not self.folder.exists():
            swift("writeSounds", AFTERBLOW_SOUNDS=inside(self.folder))
        self.track = np.zeros(int(seconds * RATE) + RATE, np.float32)

    def sample(self, name):
        half = np.fromfile(self.folder / f"{name}.f32", np.float32)      # 22,050 a second
        return np.interp(np.arange(len(half) * 2) / 2, np.arange(len(half)), half).astype(np.float32)

    def add(self, name, second, volume):
        sample, start = self.sample(name) * volume, int(second * RATE)
        stop = min(len(self.track), start + len(sample))
        self.track[start:stop] += sample[:stop - start]

    def music(self, name, seconds, volume=0.42, fade=1.2):
        loop, n = self.sample(f"music-{name}"), int(seconds * RATE)
        part = np.tile(loop, n // len(loop) + 1)[:n] * volume
        part[-int(fade * RATE):] *= np.linspace(1, 0, int(fade * RATE), dtype=np.float32) ** 1.5
        self.track[:n] += part

    def write(self, path, seconds):
        soft = np.tanh(self.track[:int(seconds * RATE)] * 1.15) * 0.92      # rounds off peaks instead of clipping
        with wave.open(str(path), "wb") as file:
            file.setnchannels(1), file.setsampwidth(2), file.setframerate(RATE)
            file.writeframes((soft * 32767).astype(np.int16).tobytes())


def enlarge(picture, times):
    return cv2.resize(np.ascontiguousarray(picture), None, fx=times, fy=times, interpolation=cv2.INTER_NEAREST)


def put(canvas, picture, x, y, alpha=1.0):
    """Lays lettering over the canvas, centered on a point. Its colors are multiplied with their opacity already."""
    h, w = picture.shape[:2]
    left, top = max(0, round(x - w / 2)), max(0, round(y - h / 2))
    under = canvas[top:top + h, left:left + w]
    picture = picture[:under.shape[0], :under.shape[1]]
    under[:] = np.clip(picture[..., :3] * alpha + under * (1 - picture[..., 3:] / 255 * alpha), 0, 255)


def stage(picture, layout):
    """The fight on the canvas, with what goes around it."""
    (w, h), top, tall = layout.canvas, layout.top, layout.view[1] * layout.zoom
    canvas = np.empty((h, w, 3), np.uint8)
    canvas[:] = tuple(bytes.fromhex(NIGHT))
    canvas[top:top + tall] = enlarge(picture, layout.zoom)
    rest = h - top - tall
    if h > w:       # portrait: the ground goes on below the picture
        ground = canvas[h - 2 * rest:h - rest][::-1]
        canvas[h - rest:] = ground * np.linspace(0.62, 0.12, rest)[:, None, None]
        canvas[max(0, top - 6):top] = EDGE
    else:
        canvas[h - rest:h - rest + 6] = EDGE
    return canvas


class Film:
    def __init__(self, path):
        plan = json.loads(path.read_text())
        self.name, self.layout = path.stem, LAYOUTS[plan["layout"]]
        self.fight = Fight(plan["fight"], self.layout, bars=plan["layout"] == "wide")
        self.words = [(*line, "white")[:4] for line in plan["words"]]
        if plan["layout"] == "wide":        # the bar has room for one line
            self.words = [(a, b, text.replace("/", " "), color) for a, b, text, color in self.words]
        self.music, self.end = plan["music"], plan.get("end")
        self.call = plan.get("call", "Coming 2027/on iPhone").split("/")
        self.ticks = []         # which tick every picture of the video shows
        for shot in plan["shots"]:
            if "hold" in shot:
                self.ticks += [self.ticks[-1]] * round(shot["hold"] * FPS)
            else:
                self.ticks += list(np.arange(shot["from"], shot["to"], 2 * shot.get("speed", 1)).astype(int))
        self.numbers = plan["layout"] == "apart"
        self.card = round(plan.get("card", 2.2) * FPS)
        self.length = len(self.ticks) + self.card
        self.letters = Letters(self.lettering())
        for text, color in [(w[2], w[3]) for w in self.words] + ([(self.end, "white")] if self.end else []):
            wide = self.letters(text, 3 if text == self.end else self.layout.size, color).shape[1] * 3
            if wide > self.layout.canvas[0] - 40:
                sys.exit(f"Too wide: {text}. A / starts a new line.")

    def lettering(self):
        """Everything that will be written, so that it can be drawn in one go."""
        size = self.layout.size
        wanted = [(text, size, COLORS[color], NIGHT) for _, _, text, color in self.words]
        wanted += [(self.call[0], 4, COLORS["gold"], NIGHT)]
        wanted += [(text, 3, COLORS["white"], NIGHT) for text in [self.end, *self.call[1:]] if text]
        wanted += [("AFTERBLOW", 6, COLORS["white"], NIGHT), ("AFTERBLOW", 6, COLORS["cyan"], "-")]
        if self.numbers:
            wanted += [(name.capitalize(), 2, COLORS["violet"], NIGHT) for name in self.fight.names]
            left = {n for tick in set(self.ticks) for n in self.fight.left[tick]}
            wanted += [(str(n), 3, COLORS["white" if n else "red"], NIGHT) for n in left]
        return list(dict.fromkeys(wanted))

    def write(self, canvas, text, y, size, color="white", alpha=1.0, outline=NIGHT, x=None, zoom=3):
        if alpha > 0:
            put(canvas, enlarge(self.letters(text, size, color, outline), zoom), canvas.shape[1] / 2 if x is None else x, y, min(1, alpha))

    def picture(self, i):
        """Picture `i` of the video."""
        tick, layout = self.ticks[min(i, len(self.ticks) - 1)], self.layout
        canvas = stage(self.fight.pictures[tick], layout)
        if i >= len(self.ticks):
            return self.last(canvas, i - len(self.ticks))
        for start, stop, text, color in self.words:
            a, b = round(start * FPS), round(stop * FPS)
            if a <= i < b:
                self.write(canvas, text, layout.words, layout.size, color, alpha=min((i - a + 1) / 4 if a else 1, (b - i) / 4))
        if self.numbers:
            self.health(canvas, tick)
        return canvas

    def health(self, canvas, tick):
        """What is left of both, in numbers."""
        for side, (name, left) in enumerate(zip(self.fight.names, self.fight.left[tick])):
            who, n = self.letters(name.capitalize(), 2, "violet"), self.letters(str(left), 3, "white" if left else "red")
            wide = (who.shape[1] + n.shape[1]) * 3 + 14
            x = 60 if side == 0 else canvas.shape[1] - 60 - wide
            put(canvas, enlarge(who, 3), x + who.shape[1] * 1.5, 438)
            put(canvas, enlarge(n, 3), x + wide - n.shape[1] * 1.5, 430)

    def last(self, canvas, i):
        """The name of the game with its two echoes, as on the title screen."""
        canvas = cv2.convertScaleAbs(canvas, alpha=max(0.3, 1 - i * 0.12))
        middle, share = canvas.shape[0] * 0.47, min(1, (i + 1) / 8)
        away, zoom = 1 - (1 - share) ** 3, 3 if canvas.shape[1] < canvas.shape[0] else 4
        for step, alpha in ((14, 0.3), (7, 0.55)):
            self.write(canvas, "AFTERBLOW", middle + step * zoom * 0.43 * away, 6, "cyan", alpha * share, "-", canvas.shape[1] / 2 - step * zoom * away, zoom)
        self.write(canvas, "AFTERBLOW", middle, 6, alpha=share, zoom=zoom)
        if self.end:
            self.write(canvas, self.end, middle - 90 * zoom, 3, alpha=(i + 1) / 4)
        self.write(canvas, self.call[0], middle + 51 * zoom, 4, "gold", alpha=(i - 5) / 4)
        for n, text in enumerate(self.call[1:]):
            self.write(canvas, text, middle + (82 + 24 * n) * zoom, 3, alpha=(i - 9) / 4)
        return canvas

    def sound(self):
        seconds, sound, heard = self.length / FPS, Sound(self.length / FPS), self.ticks[0] - 1
        for i, tick in enumerate(self.ticks):
            for passed in range(heard + 1, tick + 1):
                for event in self.fight.events[passed]:
                    if found := sound_of(event):
                        sound.add(found[0], i / FPS, found[1])
            heard = max(heard, tick)
        sound.music(self.music, seconds)
        sound.write(WORK / "sound.wav", seconds)

    def make(self):
        self.sound()
        out, (w, h) = WORK / f"{self.name}.mp4", self.layout.canvas
        ffmpeg = subprocess.Popen([
            "ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{w}x{h}", "-r", str(FPS), "-i", "-", "-i", str(WORK / "sound.wav"),
            "-vf", "scale=out_color_matrix=bt709:out_range=tv", "-c:v", "libx264", "-preset", "veryfast", "-crf", "21", "-pix_fmt", "yuv420p",
            "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-af", LOUDNESS, "-ar", str(RATE), "-ac", "2",
            # The slower coder, ffmpeg's default, distorts the square waves of the music at times.
            "-c:a", "aac", "-aac_coder", "fast", "-b:a", "256k", "-movflags", "+faststart", str(out)], stdin=subprocess.PIPE)
        for i in range(self.length):
            ffmpeg.stdin.write(self.picture(i).tobytes())
        ffmpeg.stdin.close()
        if ffmpeg.wait():
            sys.exit("ffmpeg could not write the video")
        print(f"{out}: {self.length / FPS:.1f} seconds, {out.stat().st_size / 1e6:.1f} MB")

    def stills(self, across=6):
        """A sheet of small pictures: a moment of all the words, and in between."""
        moments = {round((min(b, len(self.ticks) / FPS) + a) / 2 * FPS) for a, b, *_ in self.words} | set(range(0, self.length, self.length // 12)) | {self.length - 1}
        small = [cv2.resize(self.picture(i), None, fx=0.25, fy=0.25, interpolation=cv2.INTER_AREA) for i in sorted(moments)]
        small += [np.zeros_like(small[0])] * (-len(small) % across)
        rows = [np.concatenate(small[k:k + across], 1) for k in range(0, len(small), across)]
        out = WORK / f"{self.name}.png"
        cv2.imwrite(str(out), cv2.cvtColor(np.concatenate(rows), cv2.COLOR_RGB2BGR))
        print(f"{out}: {self.length / FPS:.1f} seconds")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    WORK.mkdir(parents=True, exist_ok=True)
    film = Film(Path(sys.argv[1]))
    film.stills() if "--stills" in sys.argv else film.make()
