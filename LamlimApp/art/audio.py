"""Lamlim's music and sound effects, rendered offline (numpy) and shipped as audio files.

    python3 art/audio.py        -> Sources/Audio/music.m4a and sfx_*.wav

Everything is synthesised here (no samples to license): marimba and kalimba (additive partials), a soft plucked
bass, a warm pad, darbuka (doum and tek) and a shaker, with a stereo reverb. The music is an 80-second loop at 96 BPM:
a bright part in C major (Ajam) and a Hijaz-coloured bridge in A minor, with the reverb tail wrapped round so it loops
without a seam. Effects are short, soft and tuned to the same scale so they sit with the music.
"""
import os, subprocess, tempfile
import numpy as np
from scipy.signal import fftconvolve, butter, sosfilt
from scipy.io import wavfile

SR = 44_100
OUT = os.path.join(os.path.dirname(__file__), '..', 'Sources', 'Audio')
rng = np.random.default_rng(7)


def hz(m): return 440.0 * 2 ** ((m - 69) / 12)
def t_(d): return np.arange(int(SR * d)) / SR
def lp(x, f, order=2): return sosfilt(butter(order, f, 'low', fs=SR, output='sos'), x)
def hp(x, f, order=2): return sosfilt(butter(order, f, 'high', fs=SR, output='sos'), x)
def bp(x, lo, hi, order=2): return sosfilt(butter(order, [lo, hi], 'band', fs=SR, output='sos'), x)


def env(n, attack, release_at=None, release=0.05):
    e = np.ones(n)
    a = max(1, int(attack * SR)); e[:a] = np.linspace(0, 1, a)
    if release_at is not None:
        r0 = int(release_at * SR); r = max(1, int(release * SR))
        if r0 < n:
            e[r0:r0 + r] *= np.linspace(1, 0, len(e[r0:r0 + r])); e[r0 + r:] = 0
    return e


# ---------------- instruments ----------------

def marimba(f, dur=1.0, vel=1.0):
    t = t_(dur)
    x = (np.sin(2 * np.pi * f * t) * np.exp(-t * 5.5)
         + 0.32 * np.sin(2 * np.pi * f * 3.93 * t) * np.exp(-t * 16)
         + 0.08 * np.sin(2 * np.pi * f * 9.2 * t) * np.exp(-t * 40))
    click = lp(rng.standard_normal(len(t)), 3000) * np.exp(-t * 300) * 0.15
    return (x + click) * env(len(t), 0.002) * vel


def kalimba(f, dur=1.4, vel=1.0):
    t = t_(dur)
    x = (np.sin(2 * np.pi * f * t) * np.exp(-t * 3.2)
         + 0.22 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 12)
         + 0.12 * np.sin(2 * np.pi * f * 2.0 * t) * np.exp(-t * 7))
    return x * env(len(t), 0.003) * vel


def bell(f, dur=1.6, vel=1.0):
    t = t_(dur)
    parts = [(1, 1, 2.2), (2.0, 0.45, 3.5), (2.76, 0.3, 5), (5.4, 0.12, 9), (8.9, 0.05, 14)]
    x = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * d) for r, a, d in parts)
    return x * env(len(t), 0.002) * vel


def pluck_bass(f, dur=0.7, vel=1.0):
    t = t_(dur)
    x = sum((1 / k) * np.sin(2 * np.pi * f * k * t) * np.exp(-t * (3 + 4 * k)) for k in range(1, 9))
    x += 0.5 * np.sin(2 * np.pi * f * t) * np.exp(-t * 2.5)       # round low body
    return x * env(len(t), 0.004, dur - 0.06, 0.06) * vel


def pad(freqs, dur, vel=1.0):
    t = t_(dur)
    x = np.zeros(len(t))
    for f in freqs:
        for det in (-0.12, 0.0, 0.11):                              # three gently detuned voices
            ff = f * 2 ** (det / 12)
            for k in range(1, 7):
                x += (1 / k ** 1.6) * np.sin(2 * np.pi * ff * k * t + rng.uniform(0, 6.28))
    x = lp(x, 1400)
    return x * env(len(t), 0.35, dur - 0.4, 0.4) * vel / len(freqs)


def doum(vel=1.0):
    t = t_(0.45)
    f = 62 + 70 * np.exp(-t * 28)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9)
    return x * vel


def tek(vel=1.0):
    t = t_(0.12)
    x = bp(rng.standard_normal(len(t)), 1800, 6500) * np.exp(-t * 60) * 0.7
    x += np.sin(2 * np.pi * 1350 * t) * np.exp(-t * 80) * 0.5
    return x * vel


def shaker(vel=1.0):
    t = t_(0.09)
    x = hp(rng.standard_normal(len(t)), 6000) * np.minimum(1, t * 400) * np.exp(-t * 55)
    return x * vel


def reverb_ir(seconds=2.2, tone=5000):
    t = t_(seconds)
    irs = []
    for _ in range(2):
        n = rng.standard_normal(len(t)) * np.exp(-t * 3.0 / seconds * 2.3)
        irs.append(lp(n, tone))
    ir = np.stack(irs)
    return ir / np.abs(ir).sum(axis=1, keepdims=True) * 18


# ---------------- music ----------------

BPM = 96
BEAT = 60 / BPM
BAR = 4 * BEAT

C, Dm, Em, F, G, Am, E = [60, 64, 67], [62, 65, 69], [64, 67, 71], [53, 57, 60], [55, 59, 62], [57, 60, 64], [52, 56, 59]

A_CHORDS = [C, Am, F, G, C, Am, (F, G), C]
A_MEL = [[(76, 1), (79, 1), (81, 1), (79, 1)], [(76, 1.5), (72, .5), (74, 1), (76, 1)], [(77, 1), (81, 1), (84, 1), (81, 1)],
         [(79, 2), (77, .5), (76, .5), (74, 1)], [(76, 1), (79, 1), (84, 1), (79, 1)], [(81, 1), (79, 1), (76, 1), (72, 1)],
         [(74, 1), (76, 1), (77, 1), (74, 1)], [(72, 3), (None, 1)]]
B_CHORDS = [Am, Am, Dm, E, Am, F, E, E]
B_MEL = [[(81, 1), (83, 1), (84, 1), (83, 1)], [(81, 1.5), (80, .5), (81, 1), (76, 1)], [(77, 1), (76, 1), (74, 1), (77, 1)],
         [(76, 2), (80, 1), (83, 1)], [(84, 1), (83, 1), (81, 1), (76, 1)], [(77, 1), (81, 1), (84, 1), (81, 1)],
         [(80, 1), (81, 1), (83, 1), (80, 1)], [(76, 3), (None, 1)]]
# the four parts: A on marimba (light drums), A on kalimba with a bell an octave up, the Hijaz bridge, A again, full
PARTS = [('A', marimba, 0.0, True), ('A', kalimba, 0.35, False), ('B', marimba, 0.3, False), ('A', marimba, 0.4, False)]


def render_music():
    bars = 8 * len(PARTS)
    total = int((bars * BAR + 4) * SR)
    L, R = np.zeros(total), np.zeros(total)

    def put(x, at, gain, pan=0.0):
        i = int(at * SR); j = min(total, i + len(x))
        g_l, g_r = gain * np.sqrt((1 - pan) / 2), gain * np.sqrt((1 + pan) / 2)
        L[i:j] += x[:j - i] * g_l; R[i:j] += x[:j - i] * g_r

    bar0 = 0
    for part, lead, bells, light in PARTS:
        chords, mel = (A_CHORDS, A_MEL) if part == 'A' else (B_CHORDS, B_MEL)
        for b in range(8):
            t0 = (bar0 + b) * BAR
            ch = chords[b]
            halves = [ch] if isinstance(ch[0], int) else list(ch)
            for h, c in enumerate(halves):
                span = BAR / len(halves); th = t0 + h * span
                put(pad([hz(m) for m in c], span + 0.3), th, 0.16, 0.0)
                root = c[0] - 12 if c[0] >= 55 else c[0]
                root -= 12
                put(pluck_bass(hz(root), 0.8), th, 0.3, -0.1)
                if span > 2 * BEAT:
                    put(pluck_bass(hz(root + 7), 0.6), th + 2 * BEAT, 0.24, -0.1)
                    put(pluck_bass(hz(root + 12), 0.3), th + 3.5 * BEAT, 0.16, -0.1)
            # melody
            when = t0
            for m, d in mel[b]:
                if m is not None:
                    put(lead(hz(m), min(1.6, d * BEAT + 0.6)), when, 0.42, 0.18)
                    if bells > 0 and d >= 1:
                        put(bell(hz(m + 12), 1.2), when, 0.42 * bells * 0.5, 0.35)
                when += d * BEAT
            # maqsum: D T . T D . T .  (eighths), shaker on every eighth
            for s in range(8):
                ts = t0 + s * BEAT / 2
                put(shaker(), ts, 0.10 if s % 2 else 0.06, 0.4)
                if not light:
                    if s in (0, 4): put(doum(), ts, 0.36, -0.05)
                if s in (1, 3, 6): put(tek(), ts, 0.16 if light else 0.22, 0.15)
        bar0 += 8

    loop = int(bars * BAR * SR)
    dry = np.stack([L, R])
    ir = reverb_ir(2.4, 4500)
    wet = np.stack([fftconvolve(dry[0], ir[0])[:total], fftconvolve(dry[1], ir[1])[:total]])
    mix = dry + wet * 0.22
    # wrap the tail round so the loop has no seam
    tail = mix[:, loop:]
    mix = mix[:, :loop].copy(); mix[:, :tail.shape[1]] += tail[:, :loop]
    mix = hp(mix, 70)
    mix = np.tanh(mix / np.abs(mix).max() * 1.6) / np.tanh(1.6)      # gentle glue
    return (mix / np.abs(mix).max() * 0.89).T


# ---------------- effects ----------------

PENTA = [72, 74, 76, 79, 81, 84, 86, 88]


def room(x, wet=0.12, seconds=0.9):
    ir = reverb_ir(seconds, 6000)[0]
    y = np.concatenate([x, np.zeros(int(seconds * SR))])
    y = y + fftconvolve(y, ir)[:len(y)] * wet
    return y


def norm(x, peak):
    # trim silence at the end, fade the last 20 ms, scale to the peak
    a = np.abs(x); idx = np.where(a > a.max() * 0.002)[0]
    x = x[:idx[-1] + 1] if len(idx) else x
    f = min(len(x), int(0.02 * SR)); x[-f:] *= np.linspace(1, 0, f)
    return x / np.abs(x).max() * peak


def at(x, seconds, n=None):
    y = np.concatenate([np.zeros(int(seconds * SR)), x])
    return y


def mixl(*xs):
    n = max(len(x) for x in xs); y = np.zeros(n)
    for x in xs: y[:len(x)] += x
    return y


def sfx():
    out = {}
    t = t_(0.012)
    out['click'] = norm(room(np.sin(2 * np.pi * 2400 * t) * np.exp(-t * 500) + 0.3 * hp(rng.standard_normal(len(t)), 3000) * np.exp(-t * 900), 0.05), 0.35)
    t = t_(0.16)
    f = 480 + 620 * (1 - np.exp(-t * 35))
    bloop = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 26) * np.minimum(1, t * 900)
    out['pick'] = norm(room(bloop + 0.25 * np.sin(2 * np.pi * np.cumsum(2 * f) / SR) * np.exp(-t * 40), 0.08), 0.6)
    knock = marimba(hz(55), 0.25) * np.exp(-t_(0.25) * 14) + lp(rng.standard_normal(int(0.25 * SR)), 1800) * np.exp(-t_(0.25) * 90) * 0.4
    out['tray'] = norm(room(knock, 0.08), 0.55)
    for n in range(8):
        m = PENTA[n]
        out[f'basket{n}'] = norm(room(mixl(marimba(hz(m), 0.9), 0.35 * bell(hz(m + 12), 1.0)), 0.14), 0.6)
    arp = mixl(*[at(mixl(bell(hz(m), 1.3), 0.6 * marimba(hz(m), 0.8)), i * 0.06) for i, m in enumerate([72, 76, 79, 84, 88])])
    out['basketDone'] = norm(room(arp, 0.2, 1.4), 0.7)
    fan = mixl(*[at(mixl(marimba(hz(m), 0.9), 0.5 * bell(hz(m + 12), 1.2)), i * 0.09) for i, m in enumerate([60, 64, 67, 72, 76, 79, 84])],
               at(mixl(mixl(*[bell(hz(m), 2.2) for m in (72, 76, 79, 84)]) * 0.6, pad([hz(m) for m in (60, 64, 67)], 1.8) * 1.5), 0.66))
    out['win'] = norm(room(fan, 0.25, 1.8), 0.75)
    def wah(m, d):
        t = t_(d); f = hz(m) * (1 - 0.06 * t / d)
        return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 4) * np.minimum(1, t * 60) + 0.3 * np.sin(2 * np.pi * np.cumsum(2 * f) / SR) * np.exp(-t * 7)
    out['fail'] = norm(room(mixl(wah(64, 0.35), at(wah(60, 0.7), 0.28)), 0.15), 0.55)
    t = t_(0.35)
    noise = rng.standard_normal(len(t))
    sweep = np.concatenate([bp(noise[i:i + 512], 300 + 5000 * (i / len(t)), 600 + 7000 * (i / len(t))) for i in range(0, len(t), 512)])[:len(t)]
    out['whoosh'] = norm(sweep * np.sin(np.pi * t / 0.35) ** 2, 0.4)
    out['coin'] = norm(room(mixl(bell(hz(95), 0.5), at(bell(hz(100), 0.9), 0.07)), 0.15), 0.5)
    t = t_(1.2)
    sparkle = mixl(*[at(bell(hz(m), 0.6) * 0.5, i * 0.05) for i, m in enumerate([84, 88, 91, 96, 100, 103])])
    out['unlock'] = norm(room(mixl(sparkle, at(mixl(bell(hz(72), 1.6), bell(hz(79), 1.6), bell(hz(84), 1.6)) * 0.5, 0.3)), 0.25, 1.4), 0.65)
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, x in sfx().items():
        wavfile.write(os.path.join(OUT, f'sfx_{name}.wav'), SR, (x * 32767).astype(np.int16))
        print('sfx', name, f'{len(x) / SR:.2f}s')
    m = render_music()
    with tempfile.TemporaryDirectory() as d:
        w = os.path.join(d, 'music.wav')
        wavfile.write(w, SR, (m * 32767).astype(np.int16))
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', w, '-c:a', 'aac', '-b:a', '160k', os.path.join(OUT, 'music.m4a')], check=True)
    print('music', f'{len(m) / SR:.1f}s')


if __name__ == '__main__':
    main()
