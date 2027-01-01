"""Makes the calm music in ../music. Run: python3 tools/make_music.py [name] (needs numpy and ffmpeg).
Every piece is written below as chords and notes. Everything wraps around the end, so it loops without a gap."""
import os, subprocess, sys
import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "music")
NOTES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
rng = np.random.default_rng(5)

def freq(note):
    half = NOTES[note[0]] + note.count("#") - note[1:].count("b") + 12 * (int(note[-1]) + 1)
    return 440.0 * 2 ** ((half - 69) / 12)

def band(x, low, high):
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    return np.fft.irfft(np.fft.rfft(x) * (1 / (1 + (f / high) ** 4)) * (1 - 1 / (1 + (f / max(low, 1)) ** 4)), len(x))

def t(sec): return np.arange(int(RATE * sec)) / RATE

def fade(x, attack, release):
    a, r = int(RATE * attack), int(RATE * release)
    x[:a] *= np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    x[-r:] *= np.cos(np.linspace(0, np.pi / 2, r)) ** 2
    return x

# --- Instruments: (frequency, seconds) -> sound ---

def pad(f, sec, bright=1.9):
    x = t(sec + 1.6); out = np.zeros(len(x))
    for cents in (-7, 0, 6):
        g = f * 2 ** (cents / 1200); start = rng.uniform(0, 6.28, 9)
        for k in range(1, 9):
            if g * k < 5000: out += np.sin(2 * np.pi * g * k * x + start[k]) / k ** bright
    return fade(out * (1 + 0.12 * np.sin(2 * np.pi * 0.23 * x + rng.uniform(0, 6))) / 3, 1.1, 1.6)

def harp(f, sec):
    x = t(min(sec + 2.2, 4)); out = np.zeros(len(x))
    for k in range(1, 9):
        if f * k < 9000: out += np.sin(2 * np.pi * f * k * 1.0004 ** k * x) * np.exp(-x * (1.3 + 0.9 * k)) / k ** 1.5
    return fade(out, 0.004, 0.3)

def keys(f, sec):     # a soft electric piano
    x = t(sec + 1.2)
    out = np.sin(2 * np.pi * f * x + 1.1 * np.exp(-x * 2.6) * np.sin(2 * np.pi * f * x)) * np.exp(-x * 0.9)
    out += 0.05 * np.sin(2 * np.pi * f * 7 * x) * np.exp(-x * 14)
    return fade(out * (1 + 0.10 * np.sin(2 * np.pi * 4.1 * x)), 0.006, 0.9)

def kalimba(f, sec):
    x = t(1.8)
    return fade(np.sin(2 * np.pi * f * x) * np.exp(-x * 3.2) + 0.22 * np.sin(2 * np.pi * f * 3 * x) * np.exp(-x * 9)
            + 0.10 * np.sin(2 * np.pi * f * 5.4 * x) * np.exp(-x * 24), 0.003, 0.3)

def bell(f, sec):
    x = t(4.5); out = np.zeros(len(x))
    for k, a, d in ((1, 1, 0.9), (2, 0.45, 1.5), (3, 0.22, 2.4), (4.2, 0.09, 4.5), (6.8, 0.04, 8)):
        out += a * np.sin(2 * np.pi * f * k * x) * np.exp(-x * d)
    return fade(out, 0.006, 1.2)

def pan_drum(f, sec):     # a steel hand drum
    x = t(2.6)
    return fade(np.sin(2 * np.pi * f * x) * np.exp(-x * 1.9) + 0.5 * np.sin(2 * np.pi * f * 2.003 * x) * np.exp(-x * 2.8)
            + 0.25 * np.sin(2 * np.pi * f * 2.997 * x) * np.exp(-x * 4.5), 0.005, 0.5)

def flute(f, sec):
    x = t(sec + 0.25); shake = np.clip((x - 0.35) / 0.5, 0, 1) * 0.0045 * np.sin(2 * np.pi * 4.8 * x)
    turn = 2 * np.pi * np.cumsum(f * (1 + shake)) / RATE
    out = np.sin(turn) + 0.22 * np.sin(2 * turn) + 0.10 * np.sin(3 * turn) + 0.03 * np.sin(4 * turn)
    out += 0.05 * band(rng.normal(0, 1, len(x)), f * 0.9, f * 2.5)
    return fade(out, min(0.09, sec / 3), 0.25)

def strings(f, sec): return fade(pad(f, max(sec - 0.9, 0.2), 1.45), 0.25, 0.5)

def bass(f, sec):
    x = t(sec + 0.15)
    return fade((np.sin(2 * np.pi * f * x) + 0.35 * np.sin(4 * np.pi * f * x) + 0.08 * np.sin(6 * np.pi * f * x)) * np.exp(-x * 0.8), 0.012, 0.15)

def drum(low, high, sec, speed, click):
    x = t(sec)
    out = np.sin(2 * np.pi * np.cumsum(low + (high - low) * np.exp(-x * 28)) / RATE) * np.exp(-x * speed)
    return fade(out + click * band(rng.normal(0, 1, len(x)), 200, 1800) * np.exp(-x * 60), 0.002, 0.05)

def kick(): return drum(46, 105, 0.45, 9, 0.10)
def skin(): return drum(82, 140, 0.55, 8, 0.25)
def tom(): return drum(64, 120, 0.7, 6, 0.18)
def shaker(): return fade(band(rng.normal(0, 1, int(RATE * 0.10)), 5000, 9500) * np.exp(-t(0.10) * 34), 0.012, 0.03)
def brush(): return fade(band(rng.normal(0, 1, int(RATE * 0.24)), 1200, 5200) * np.exp(-t(0.24) * 17), 0.006, 0.08)

# --- A piece ---

class Song:
    def __init__(self, bpm, bars, beats=4):
        self.beat, self.bars, self.beats = 60.0 / bpm, bars, beats
        self.n = int(round(bars * beats * self.beat * RATE))
        self.dry, self.wet = np.zeros((2, self.n)), np.zeros((2, self.n))

    def add(self, sound, at, volume, side=0.0, echo=0.35, loose=0.006):
        start = int((at * self.beat + rng.uniform(-loose, loose)) * RATE)
        where = (start + np.arange(len(sound))) % self.n
        for c, gain in enumerate((np.cos((side + 1) * np.pi / 4), np.sin((side + 1) * np.pi / 4))):
            self.dry[c][where] += sound * volume * gain
            self.wet[c][where] += sound * volume * gain * echo

    def chords(self, make, chords, bars, volume, echo=0.5, long=1.0):
        for bar in bars:
            notes = chords[bar % len(chords)].split()
            for i, note in enumerate(notes):
                self.add(make(freq(note), self.beats * self.beat * long), bar * self.beats, volume / len(notes) ** 0.6, (i / max(len(notes) - 1, 1) - 0.5) * 1.1, echo)

    def tune(self, make, text, bar, volume, side=0.0, echo=0.5):
        at = bar * self.beats
        for part in text.replace("|", " ").split():
            note, long = part.split(":")
            if note != "r":
                self.add(make(freq(note), float(long) * self.beat), at, volume * rng.uniform(0.88, 1.0), side, echo, 0.010)
            at += float(long)
        assert abs(at / self.beats - round(at / self.beats)) < 1e-6, "the tune does not fill its bars"

    ## steps: which note of the chord at each step, "." = nothing
    def pattern(self, make, chords, bars, steps, volume, side=0.25, echo=0.45, up=0):
        long = self.beats / len(steps)
        for bar in bars:
            notes = chords[bar % len(chords)].split()
            for i, step in enumerate(steps):
                if step != ".":
                    f = freq(notes[int(step) % len(notes)]) * 2 ** (int(step) // len(notes) + up)
                    self.add(make(f, long * self.beat), bar * self.beats + i * long, volume * rng.uniform(0.75, 1.0) * (1.12 if i == 0 else 1), side * np.sin(i * 1.3), echo)

    def beat_on(self, make, bars, places, volume, side=0.0, echo=0.12):
        for bar in bars:
            for at, strong in places:
                self.add(make(), bar * self.beats + at, volume * strong * rng.uniform(0.85, 1.0), side, echo)

    def save(self, name, loud=0.085):
        x = t(3.2); n = len(x); out = np.zeros((2, self.n))
        for c in range(2):
            room = band(rng.normal(0, 1, n), 180, 3800) * np.exp(-x * 2.1) * np.clip(x / 0.02, 0, 1)
            room = np.pad(room / np.sqrt(np.sum(room ** 2)), (0, self.n - n))
            mixed = self.dry[c] + np.fft.irfft(np.fft.rfft(self.wet[c]) * np.fft.rfft(room), self.n)
            out[c] = band(mixed, 32, 8500)
        out *= loud / np.sqrt(np.mean(out ** 2))
        out = np.tanh(out * 1.1) / 1.1
        os.makedirs(OUT, exist_ok=True)
        path = os.path.join(OUT, name + ".ogg")
        # The encoder can only end at some lengths and fills up with silence, which would click at the loop.
        # So the piece is stretched by a few thousandths of a second until it fits.
        for attempt in range(40):
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1", path],
                    input=out.T.astype("<f4").tobytes(), check=True)
            back = np.frombuffer(subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "f32le", "-"], capture_output=True, check=True).stdout, "<f4").reshape(-1, 2)
            step = np.abs(back[0] - back[-1]).max()
            if len(back) == out.shape[1] and step < 0.015: break
            if len(back) != out.shape[1]: out = np.fft.irfft(np.fft.rfft(out), len(back)) * len(back) / out.shape[1]
            if attempt % 3 == 2: out = np.roll(out, 7001, axis=1)     # or another place to begin
        else: print("WARNING: a click at the loop of", name, step, len(back) - out.shape[1])
        with open(path + ".import", "w", newline="\n") as f:
            f.write('[remap]\n\nimporter="keep"\n')
        loud_parts = [np.sqrt(np.mean(out[:, i:i + RATE * 8] ** 2)) for i in range(0, self.n - RATE * 4, RATE * 8)]
        print("%-7s %5.1f s  peak %.2f  quietest/loudest 8 s %.2f  %d KB" % (name, self.n / RATE, np.abs(out).max(), min(loud_parts) / max(loud_parts), os.path.getsize(path) // 1024))

# --- The pieces ---

def home():     # the hideout and the menu: warm, by the fire
    s = Song(72, 32)
    c = ["D3 A3 C#4 F#4 E4", "B2 F#3 A3 D4", "G2 D3 F#3 B3 A3", "A2 E3 G3 B3 D4", "F#2 C#3 E3 A3", "B2 F#3 A3 D4", "E2 B2 D3 G3 F#3", "A2 E3 G3 C#4"]
    s.chords(pad, c, range(32), 0.34)
    for at, long, vol in ((0, .5, 1), (1.5, .3, .6), (2.5, .4, .7)):
        for bar in range(32):
            for i, note in enumerate(c[bar % 8].split()[1:]):
                s.add(keys(freq(note) * (2 if freq(note) < 190 else 1), long * 4 * s.beat), bar * 4 + at + i * 0.03, 0.13 * vol, i * 0.25 - 0.35, 0.4)
    for bar in range(32):
        root = freq(c[bar % 8].split()[0]); root = root / 2 if root > 100 else root
        s.add(bass(root, 1.6 * s.beat), bar * 4, 0.42, 0, 0.03); s.add(bass(root, 0.8 * s.beat), bar * 4 + 2.5, 0.30, 0, 0.03)
    first = "F#5:2 A5:1 E5:1 | D5:3 r:1 | B4:1 D5:1 F#5:1.5 E5:.5 | E5:3 r:1 | C#5:1 E5:1 A5:2 | F#5:1.5 D5:.5 B4:2 | G5:1.5 F#5:.5 E5:1 D5:1 | E5:2 r:2"
    second = "A5:1.5 F#5:.5 E5:2 | F#5:1 D5:1 B4:2 | D5:1 E5:1 F#5:1 A5:1 | B5:2 A5:2 | A5:1 E5:1 C#5:2 | D5:1 F#5:1 D5:2 | B4:1 E5:1 G5:1 F#5:1 | E5:3 r:1"
    s.tune(flute, first, 8, 0.15, -0.15); s.tune(harp, second, 16, 0.26, 0.2); s.tune(flute, second, 24, 0.10, -0.15); s.tune(harp, first, 24, 0.12, 0.25)
    s.pattern(harp, c, range(16, 24), ".3.1.4.2", 0.07, 0.6)
    s.beat_on(kick, range(4, 32), ((0, 1), (2.5, .6)), 0.34); s.beat_on(brush, range(4, 32), ((1, .8), (3, 1)), 0.055, 0.1, 0.3)
    s.beat_on(shaker, range(8, 32), [(i / 2, .5 if i % 2 == 0 else 1) for i in range(8)], 0.035, -0.3)
    s.save("home")

def meadow():     # meadow, beach, autumn: a light waltz
    s = Song(96, 48, 3)
    c = ["G2 D3 B3 F#4", "C3 G3 B3 E4", "E3 B3 D4 G4", "D3 A3 D4 F#4", "G2 D3 B3 G4", "A2 E3 C4 G4", "C3 G3 C4 E4", "D3 A3 C4 F#4"]
    s.chords(pad, c, range(48), 0.26)
    s.pattern(harp, c, range(48), "012321", 0.15, 0.35)
    s.pattern(harp, c, range(24, 40), ".2.3.1", 0.07, -0.6, 0.5, 1)
    for bar in range(8, 48): s.add(bass(freq(c[bar % 8].split()[0]) / (2 if c[bar % 8][0] in "CDE" else 1), 2.2 * s.beat), bar * 3, 0.30, 0, 0.03)
    first = "B4:2 D5:1 | E5:2 G5:1 | F#5:1 E5:1 B4:1 | D5:3 | D5:1 G5:1 B5:1 | A5:2 E5:1 | G5:1 E5:1 D5:1 | A4:3"
    second = "B5:2 A5:1 | G5:2 E5:1 | G5:1 F#5:1 E5:1 | F#5:3 | G5:1 D5:1 B4:1 | C5:2 E5:1 | D5:1 E5:1 G5:1 | F#5:3"
    s.tune(kalimba, first, 8, 0.30, 0.15); s.tune(kalimba, second, 16, 0.28, 0.15); s.tune(flute, first, 24, 0.11, -0.2)
    s.tune(flute, second, 32, 0.11, -0.2); s.tune(kalimba, first, 32, 0.14, 0.3); s.tune(kalimba, "r:2 D5:1 | G5:3 | r:2 B4:1 | A4:3 | r:2 D5:1 | E5:3 | r:3 | r:3", 40, 0.24, 0.15)
    s.beat_on(shaker, range(16, 40), ((1, .7), (2, 1), (2.5, .5)), 0.04, -0.3); s.beat_on(skin, range(16, 40), ((0, 1), (2, .35)), 0.13)
    s.save("meadow")

def frost():     # snow and caves: wide and quiet, glass bells
    s = Song(60, 24)
    c = ["E2 B2 G3 D4 F#4", "C3 G3 B3 E4", "G2 D3 B3 F#4", "D3 A3 B3 F#4", "E2 B2 G3 D4", "A2 E3 G3 C4", "C3 G3 B3 D4", "B2 F#3 A3 D4"]
    s.chords(pad, c, range(24), 0.42, 0.8)
    s.chords(lambda f, sec: pad(f * 2, sec, 2.6), c, range(8, 24), 0.12, 1.0)
    for bar in range(24): s.add(bass(freq(c[bar % 8].split()[0]) / (2 if c[bar % 8][0] in "CDAB" else 1), 3.5 * s.beat), bar * 4, 0.26, 0, 0.1)
    s.pattern(bell, c, range(0, 24), "2..3.4.1", 0.055, 0.7, 0.9, 1)
    first = "B4:2 F#5:2 | G5:3 E5:1 | D5:2 B4:2 | A4:4 | B4:2 G5:2 | E5:2 C5:2 | B4:1 E5:1 G5:2 | F#5:4"
    s.tune(bell, first, 4, 0.16, 0.1, 0.8); s.tune(flute, "r:4 | B4:3 D5:1 | F#5:4 | E5:2 D5:2 | B4:4 | C5:2 E5:2 | D5:4 | r:4", 12, 0.09, -0.2, 0.9)
    s.beat_on(tom, range(8, 20), ((0, 1), (3.5, .4)), 0.12, 0, 0.6)
    s.save("frost", 0.075)

def embers():     # desert, swamp, lava: hand drums and a low flute
    s = Song(80, 32)
    c = ["D3 A3 C4 F4", "Bb2 F3 A3 D4", "G2 D3 Bb3 F4", "D3 A3 D4 F4", "D3 A3 C4 E4", "C3 G3 C4 E4", "Bb2 F3 A3 D4", "A2 E3 G3 C4"]
    s.chords(pad, c, range(32), 0.32)
    for bar in range(32): s.add(pad(freq("D2"), 4 * s.beat, 2.2), bar * 4, 0.13, 0, 0.3)
    s.pattern(pan_drum, c, range(32), "0.2.13.2", 0.20, 0.4)
    s.pattern(pan_drum, c, range(16, 32), "...3...1", 0.10, -0.7, 0.6, 1)
    first = "A4:3 G4:1 | F4:3 D4:1 | G4:1.5 A4:.5 Bb4:1 G4:1 | A4:4 | r:1 D5:1 C5:1 A4:1 | G4:2 E4:2 | F4:1 A4:1 D5:2 | C5:3 r:1"
    s.tune(flute, first, 8, 0.15, -0.1, 0.7); s.tune(flute, "r:4 | D5:2 C5:1 A4:1 | Bb4:3 r:1 | A4:1 F4:1 D4:2 | r:4 | E4:1 G4:1 C5:2 | A4:3 r:1 | G4:2 E4:2", 20, 0.13, -0.1, 0.7)
    s.beat_on(skin, range(4, 32), ((0, 1), (1.5, .45), (2, .7), (3.5, .5)), 0.22, 0.1, 0.25); s.beat_on(shaker, range(8, 28), [(i / 2, 1 if i % 2 else .45) for i in range(8)], 0.032, -0.35)
    s.beat_on(tom, range(0, 32, 2), ((0, 1),), 0.16, -0.1, 0.5)
    s.save("embers")

def boss():     # a boss is awake: more drive, still not loud
    s = Song(104, 40)
    c = ["A2 E3 A3 C4", "A2 E3 B3 C4", "F2 C3 A3 E4", "G2 D3 B3 D4", "A2 E3 A3 C4", "C3 G3 C4 E4", "D3 A3 D4 F4", "E3 B3 D4 G4"]
    s.chords(pad, c, range(40), 0.30)
    for bar in range(40):
        root = freq(c[bar % 8].split()[0]); root = root / 2 if root > 120 else root
        for i, strong in enumerate((1, .5, .7, .5, .9, .5, .7, .6)): s.add(bass(root, 0.42 * s.beat), bar * 4 + i / 2, 0.34 * strong, 0, 0.03)
    s.pattern(harp, c, range(40), "0231023103210231", 0.085, 0.5)
    first = "A4:3 C5:1 | B4:2 E5:2 | C5:3 A4:1 | B4:2 D5:2 | E5:3 C5:1 | G5:2 E5:2 | F5:2 D5:1 A4:1 | B4:4"
    second = "E5:2 A5:2 | G5:2 E5:2 | F5:2 C5:2 | D5:4 | C5:2 E5:2 | G5:3 E5:1 | D5:1 F5:1 A5:2 | G5:2 E5:2"
    s.tune(strings, first, 8, 0.19, -0.2); s.tune(strings, second, 16, 0.19, -0.2); s.tune(strings, first, 32, 0.19, -0.2); s.tune(flute, second, 32, 0.07, 0.3)
    s.beat_on(tom, range(40), ((0, 1), (1.5, .7), (2, .5), (3, .8), (3.5, .55)), 0.30, 0, 0.3); s.beat_on(kick, range(8, 40), ((0, 1), (2, .9)), 0.30)
    s.beat_on(brush, range(8, 40), ((1, .8), (3, 1)), 0.06, 0.1, 0.3); s.beat_on(shaker, range(16, 40), [(i / 2, .5 if i % 2 == 0 else 1) for i in range(8)], 0.04, -0.3)
    s.save("boss", 0.095)

for make in (home, meadow, frost, embers, boss):
    if len(sys.argv) < 2 or sys.argv[1] == make.__name__: make()
