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

# --- One voice for each kind of skill ---
def tone(f, sec, speed, attack=.004): return np.sin(2 * np.pi * f * t(sec)) * decay(sec, speed, attack)
def bell(f, sec, speed): return tone(f, sec, speed) + tone(f * 2.76, sec, speed * 1.8) * .35 + tone(f * 5.4, sec, speed * 3) * .15
def air(sec, low, high, peak): return norm(band(noise(sec), low, high)) * bump(sec, peak)
def knock(f, sec=.09): return tone(f, sec, 45, .001) + norm(band(noise(sec), f, f * 5)) * decay(sec, 70, .001) * .5
save("heavy", mix((0, air(.34, 180, 1500, .55)), (0, sweep(210, 80, .34) * bump(.34, .5) * .5), (.05, air(.22, 1200, 4200, .5) * .35)), .55)
save("stab", mix((0, air(.09, 2200, 8000, .25)), (.02, tone(2900, .07, 60) * .25)), .34)
save("knife", mix(*[(i * .028, air(.1, 2600, 9000, .2) * (1 - i * .18)) for i in range(4)], (.01, tone(3400, .12, 40) * .18)), .32)
save("crossbow", mix((0, knock(260)), (.012, norm(band(noise(.13), 900, 5200)) * decay(.13, 28) * .6), (.02, sweep(520, 190, .12) * decay(.12, 26) * .5)), .46)
save("siege", mix((0, sweep(170, 42, .3) * decay(.3, 12)), (0, knock(200) * .8), (.02, air(.36, 500, 3600, .12) * .6)), .62)
save("snipe", mix((0, np.sin(2 * np.pi * 190 * t(.3)) * decay(.3, 14) * .7), (0, air(.42, 1600, 8000, .1) * .8), (.0, sweep(1500, 500, .2) * decay(.2, 18) * .25)), .46)
save("lance", mix((0, sweep(2600, 1100, .16) * decay(.16, 16) * .4), (0, air(.22, 3000, 11000, .15) * .6), (.03, bell(2350, .3, 14) * .3)), .36)
save("bone", mix((0, knock(620)), (.035, knock(480) * .7), (.0, air(.2, 700, 3000, .3) * .5)), .42)
save("bones", mix(*[(d, knock(f) * g) for d, f, g in [(0, 520, 1), (.05, 760, .7), (.09, 430, .9), (.15, 640, .6), (.2, 820, .5), (.27, 390, .8), (.33, 560, .4)]]), .42)
save("wisp", mix((0, sweep(520, 980, .22) * bump(.22, .3) * .6), (0, sweep(530, 1010, .22) * bump(.22, .4) * .5), (0, air(.22, 1200, 4000, .3) * .2)), .28)
save("blink", mix((0, sweep(380, 2300, .13) * bump(.13, .8) * .6), (.1, norm(band(noise(.24), 1500, 9000)) * decay(.24, 16, .001) * .7), (.1, sweep(1800, 240, .2) * decay(.2, 14) * .5)), .44)
save("leap", mix((0, air(.4, 200, 1400, .3)), (0, sweep(130, 330, .32) * bump(.32, .4) * .5)), .46)
save("dash", mix((0, air(.24, 900, 5200, .25)), (0, sweep(900, 260, .2) * bump(.2, .3) * .3)), .4)
save("rocket", mix((0, sweep(150, 38, .4) * decay(.4, 9)), (0, air(.6, 150, 1800, .12)), (.05, sweep(200, 520, .45) * bump(.45, .4) * .3)), .62)
save("throw", mix((0, air(.2, 500, 2600, .4)), (.02, sweep(300, 520, .16) * bump(.16, .5) * .3)), .34)
save("glass", mix(*[(d, bell(f, .3, 22) * g) for d, f, g in [(0, 2700, 1), (.015, 3600, .7), (.04, 4400, .5), (.08, 3100, .4), (.13, 5100, .3)]], (0, norm(band(noise(.14), 2500, 10000)) * decay(.14, 32, .001) * .8)), .32)
save("build", mix((0, knock(240)), (.09, knock(310)), (.19, knock(200) * 1.1), (.24, norm(band(noise(.12), 700, 2600)) * decay(.12, 30) * .4)), .5)
save("buff", mix(*[(i * .035, tone(f, .7, 4.5, .05) * .4) for i, f in enumerate([294, 440, 587, 740])], (0, air(.6, 1500, 6000, .35) * .12)), .36)
save("shade", mix((0, sweep(420, 130, .6) * bump(.6, .3) * .6), (0, air(.6, 200, 1200, .35) * .6), (.05, sweep(425, 126, .55) * bump(.55, .4) * .5)), .42)
save("wind", mix((0, air(.7, 500, 2600, .35)), (.05, sweep(500, 860, .5) * bump(.5, .5) * .16)), .36)
save("pact", mix((0, sweep(110, 92, .8) * bump(.8, .25)), (0, sweep(165, 138, .8) * bump(.8, .3) * .6), (.05, sweep(233, 196, .7) * bump(.7, .3) * .4), (0, air(.7, 300, 1400, .3) * .3)), .52)
save("crit", mix((0, norm(band(noise(.05), 2500, 9000)) * decay(.05, 70, .001)), (0, bell(1480, .22, 22) * .6), (0, sweep(260, 90, .12) * decay(.12, 26) * .7)), .42)
save("legendary", mix(*[(i * .11, bell(f, 1.3, 3.4) * .45) for i, f in enumerate([523, 784, 1047, 1319, 1568])], (0, air(1.3, 3000, 9000, .4) * .1)), .5)
save("boss_down", mix((0, sweep(150, 28, 1.5) * decay(1.5, 2.6)), (0, norm(band(noise(1.4), 40, 600)) * decay(1.4, 3, .01) * .7), (.5, tone(196, 1.2, 3, .05) * .3), (.62, tone(294, 1.1, 3, .05) * .3), (.74, tone(392, 1.0, 3, .05) * .3)), .72)
