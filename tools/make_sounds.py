"""Makes all placeholder sounds in ../sounds. Run: python3 tools/make_sounds.py (needs numpy)."""
import os, wave
import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sounds")
rng = np.random.default_rng(7)

def t(sec): return np.arange(int(RATE * sec)) / RATE
def noise(sec): return rng.uniform(-1, 1, int(RATE * sec))
def decay(sec, speed, attack=0.004):
    x = t(sec); return np.minimum(x / attack, 1) * np.exp(-x * speed)
def sweep(f0, f1, sec, shape=1.0):
    x = np.linspace(0, 1, int(RATE * sec)) ** shape
    return np.sin(2 * np.pi * np.cumsum(f0 * (f1 / f0) ** x) / RATE)
def band(x, low, high):
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    gain = 1 / (1 + (f / high) ** 4) * (1 - 1 / (1 + (f / max(low, 1)) ** 4))
    return np.fft.irfft(np.fft.rfft(x) * gain, len(x))
def norm(x): return x / np.max(np.abs(x))
def bump(sec, peak):
    x = np.linspace(0, 1, int(RATE * sec)); return np.where(x < peak, x / peak, (1 - x) / (1 - peak)) ** 1.5
def mix(*parts):
    out = np.zeros(max(int(RATE * at) + len(p) for at, p in parts))
    for at, p in parts:
        s = int(RATE * at); out[s:s + len(p)] += p
    return out
def save(name, x, level):
    x = norm(x) * level
    n = int(RATE * 0.008); x[-n:] *= np.linspace(1, 0, n)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes((x * 32767).astype("<i2").tobytes())
    # Tells Godot to put the file into the built game as it is.
    with open(os.path.join(OUT, name + ".wav.import"), "w", newline="\n") as f:
        f.write('[remap]\n\nimporter="keep"\n')

save("swing", norm(band(noise(.18), 700, 3200)) * bump(.18, .35), .40)
save("hit", mix((0, sweep(190, 60, .16) * decay(.16, 26)), (0, norm(band(noise(.09), 300, 2800)) * decay(.09, 55, .001) * .8)), .65)
save("kill", mix((0, sweep(240, 45, .32) * decay(.32, 11)), (0, norm(band(noise(.28), 150, 1500)) * decay(.28, 15) * .7)), .65)
save("hurt", mix((0, sweep(150, 70, .22) * decay(.22, 15)), (0, np.sign(sweep(230, 120, .16)) * decay(.16, 22) * .25)), .75)
save("hero_death", mix((0, sweep(220, 40, 1.1) * decay(1.1, 3)), (0, sweep(330, 60, 1.1) * decay(1.1, 4) * .4)), .75)
save("warning", band(np.sign(sweep(85, 130, .25)), 60, 700) * bump(.25, .7), .28)
save("roll", norm(band(noise(.26), 150, 900)) * bump(.26, .3), .42)
save("fire_cast", mix((0, norm(band(noise(.32), 250, 1700)) * bump(.32, .2)), (0, sweep(300, 130, .25) * decay(.25, 12) * .5)), .48)
save("explosion", mix((0, sweep(120, 32, .55) * decay(.55, 7)), (0, norm(band(noise(.55), 40, 900)) * decay(.55, 8, .002) * .9)), .75)
chimes = [(i * .018, np.sin(2 * np.pi * f * t(.5)) * decay(.5, 8, .002) * .3) for i, f in enumerate([1568, 2093, 2637, 3136, 3951])]
save("frost", mix((0, norm(band(noise(.45), 2200, 8000)) * decay(.45, 8, .01) * .6), (0, sweep(420, 110, .3) * decay(.3, 10) * .6), *chimes), .5)
x = t(.32); crackle = np.repeat(rng.uniform(0, 1, len(x) // 180 + 1) > .45, 180)[:len(x)]
save("lightning", mix((0, norm(band(noise(.32), 900, 9000)) * crackle * decay(.32, 11, .001)), (0, sweep(1400, 90, .14) * decay(.14, 22) * .5)), .5)
save("potion", mix(*[(i * .075, sweep(260 + i * 90, 430 + i * 110, .085) * bump(.085, .3)) for i in range(4)]), .42)
save("pickup", mix((0, np.sin(2 * np.pi * 880 * t(.16)) * decay(.16, 18)), (.07, np.sin(2 * np.pi * 1318 * t(.3)) * decay(.3, 13))), .35)
save("socket", mix((0, norm(band(noise(.03), 1500, 6000)) * decay(.03, 130, .001)), (.01, np.sin(2 * np.pi * 990 * t(.2)) * decay(.2, 20) * .6)), .38)
save("cut", mix((0, norm(band(noise(.05), 2500, 9000)) * decay(.05, 80, .001)), *[(.05 + i * .06, np.sin(2 * np.pi * f * t(.4)) * decay(.4, 10) * .5) for i, f in enumerate([1047, 1319, 1568])]), .4)
save("no_mana", sweep(210, 150, .13) * decay(.13, 20), .4)
save("level_up", mix(*[(i * .09, np.sin(2 * np.pi * f * t(.7)) * decay(.7, 5) * .5) for i, f in enumerate([523, 659, 784, 1047])]), .45)
save("bolt", mix((0, sweep(900, 380, .13) * decay(.13, 22)), (0, norm(band(noise(.1), 1500, 6000)) * decay(.1, 40) * .3)), .32)
save("roar", band(np.sign(sweep(95, 48, .9)) * .6 + noise(.9) * .5, 40, 650) * bump(.9, .25), .7)
save("chest", mix((0, norm(band(noise(.25), 200, 1400)) * bump(.25, .6) * .7), (.18, sweep(130, 70, .2) * decay(.2, 18)), *[(.22 + i * .05, np.sin(2 * np.pi * f * t(.4)) * decay(.4, 9) * .3) for i, f in enumerate([784, 988, 1175, 1568])]), .5)
save("comet", mix((0, sweep(1100, 260, .55) * bump(.55, .8) * .5), (0, norm(band(noise(.55), 600, 4000)) * bump(.55, .85) * .5)), .38)
save("arrow", mix((0, norm(band(noise(.16), 1400, 6500)) * bump(.16, .15) * .6), (0, np.sin(2 * np.pi * 210 * t(.12)) * decay(.12, 32) * .7)), .38)
save("slam", mix((0, sweep(105, 30, .5) * decay(.5, 8)), (0, norm(band(noise(.4), 60, 700)) * decay(.4, 11, .002) * .8), (.09, norm(band(noise(.35), 500, 2600)) * decay(.35, 13) * .25)), .75)
save("poison", mix((0, norm(band(noise(.45), 900, 3600)) * bump(.45, .2) * .5), *[(.05 + i * .06, sweep(180 + i * 40, 420 + i * 50, .07) * bump(.07, .4) * .5) for i in range(5)]), .38)
save("spirit", mix((0, sweep(300, 620, .5) * bump(.5, .35) * .45), (0, sweep(306, 640, .5) * bump(.5, .4) * .45), (0, norm(band(noise(.5), 500, 2400)) * bump(.5, .3) * .4)), .42)
