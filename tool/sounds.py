#!/usr/bin/env python3
"""Builds assets/sfx/*.wav from real marimba and hand chime recordings.

Source: Versilian Community Sample Library (https://github.com/sgossner/VCSL), CC0 1.0 (public domain).
Usage: python3 tool/sounds.py FOLDER_WITH_THE_SAMPLES   (names below; '#' in a file name is not used)
"""
import array, math, os, sys, wave

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'sfx')
STEP = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}


def midi(n):
    return STEP[n[0]] + 12 * (int(n[-1]) + 1)


# Sounding pitch -> file. The recordings sound one octave above the note in their names.
MARIMBA = {midi(p): f'Marimba_hit_Outrigger_{f}_med_01.wav' for p, f in
           [('F4', 'F3'), ('C5', 'C4'), ('G5', 'G4'), ('B5', 'B4'), ('F6', 'F5'), ('C7', 'C6')]}
CHIME = {midi(p): f'sus_{f}_r01_main.wav' for p, f in
         [('C5', 'C4'), ('E5', 'E4'), ('C6', 'C5'), ('D6', 'D5'), ('E6', 'E5'), ('C7', 'C6')]}
_cache = {}


def sample(name):
    """Mono, from just before the strike, peak 1."""
    if name not in _cache:
        with wave.open(os.path.join(sys.argv[1], name)) as w:
            assert w.getframerate() == RATE and w.getsampwidth() == 3
            c, b = w.getnchannels(), w.readframes(min(w.getnframes(), RATE * 4))
        a = [int.from_bytes(b[i:i + 3], 'little', signed=True) for i in range(0, len(b), 3)]
        a = [sum(a[i:i + c]) for i in range(0, len(a), c)]
        peak = max(map(abs, a))
        on = next(i for i, x in enumerate(a) if abs(x) > peak * .06)
        _cache[name] = [x / peak for x in a[max(0, on - 90):]]
    return _cache[name]


def note(bank, pitch, length, fade):
    """The nearest recorded note, retuned, with a smooth fade out."""
    near = min(bank, key=lambda k: abs(k - pitch))
    src, ratio = sample(bank[near]), 2 ** ((pitch - near) / 12)
    n = min(int(length * RATE), int((len(src) - 2) / ratio))
    out = []
    for i in range(n):
        x = i * ratio
        j = int(x)
        left = (n - i) / (fade * RATE)
        g = min(1, i / 60) * (.5 - .5 * math.cos(math.pi * left) if left < 1 else 1)
        out.append((src[j] * (1 - x + j) + src[j + 1] * (x - j)) * g)
    return out


def render(name, notes, peak):
    """notes: (bank, note, start s, length s, level)"""
    size = int(max(s + d for _, _, s, d, _ in notes) * RATE) + 200
    mix = [0.0] * size
    for bank, n, start, length, level in notes:
        at = int(start * RATE)
        for i, v in enumerate(note(bank, midi(n), length, length * .7)):
            mix[at + i] += v * level
    # Take off rumble below 120 Hz and the hiss and mallet click above 6 kHz.
    lo = hp = lp1 = lp2 = 0.0
    a_lo, a_hi = 1 - math.exp(-2 * math.pi * 120 / RATE), 1 - math.exp(-2 * math.pi * 6000 / RATE)
    for i, v in enumerate(mix):
        lo += a_lo * (v - lo)
        lp1 += a_hi * (v - lo - lp1)
        lp2 += a_hi * (lp1 - lp2)
        mix[i] = lp2 * min(1, (size - i) / 800)
    top = max(map(abs, mix))
    pcm = array.array('h', [round(v / top * peak * 32767) for v in mix])
    if sys.byteorder == 'big':
        pcm.byteswap()
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setparams((1, 2, RATE, 0, 'NONE', ''))
        w.writeframes(pcm.tobytes())


M, H = MARIMBA, CHIME
os.makedirs(OUT, exist_ok=True)
# Everything is in C major pentatonic, so sounds that overlap still agree with each other.
render('tap', [(M, 'G5', 0, .09, 1)], .10)
render('match', [(M, 'G5', 0, .25, .8), (M, 'C6', .07, .35, 1)], .28)
# Right answers rise, wrong ones fall: the same interval, lower and quieter.
render('wrong', [(M, 'F4', 0, .28, 1), (M, 'C4', .13, .42, .9)], .22)
SCALE = ['G4', 'A4', 'C5', 'D5', 'E5', 'G5', 'A5', 'C6', 'D6', 'E6']


def rise(name, i):
    a, b = SCALE[i], SCALE[i + 2]
    render(name, [(M, a, 0, .4, .8), (M, b, .1, .75, 1), (H, b, .1, .75, .22)], .42)


rise('correct', 0)
for step in range(7):
    rise(f'combo{step}', step + 1)
render('combo7', [(M, 'G5', 0, .35, .8), (M, 'C6', .09, .4, .9), (M, 'E6', .18, .8, .9), (H, 'E6', .18, .8, .2)], .42)
render('streak', [(M, 'C5', 0, .4, .8), (M, 'E5', .09, .4, .85), (M, 'G5', .18, .5, .9), (M, 'C6', .27, 1, 1), (H, 'C6', .27, 1.1, .3)], .42)
render('levelUp', [(M, 'G4', 0, .5, .8), (M, 'C5', .1, .5, .8), (M, 'E5', .2, .5, .9), (M, 'G5', .34, 1.1, 1),
                   (H, 'C5', .34, 1.4, .3), (H, 'E5', .34, 1.4, .25), (H, 'C6', .34, 1.5, .25)], .45)
render('lesson', [(M, 'C5', 0, .5, .8), (M, 'E5', .12, .5, .85), (M, 'G5', .24, .5, .9), (M, 'E5', .36, .5, .7), (M, 'C6', .5, 1.4, 1),
                  (M, 'C5', .5, 1.4, .6), (H, 'C5', .5, 1.7, .35), (H, 'E5', .5, 1.7, .25), (H, 'C6', .5, 1.8, .3), (H, 'E6', .62, 1.6, .12)], .48)
