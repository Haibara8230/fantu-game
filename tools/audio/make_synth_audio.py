"""Synthesizes the ambience loops and the bell-type cues that need no recording (docs/AUDIO_ASSETS.md):
pine wind, mountain wind with eaves bells, river, valley insects, cave drips, a town street, a market crowd, a
furnace; a temple bell, a small
bell, a stone chime (磬), a wooden fish (木鱼) and the breakthrough swell.

Every ambience is built periodic — noise shaped in the frequency domain over exactly one loop, slow
envelopes from the same kind of noise, events wrapped around the end, reverb as circular convolution —
so the loop has no seam. Ambience is normalized to about -24 LUFS (BS.1770 gating), cues to a -3 dBFS
peak. Fixed seeds: the same files every run.

Needs numpy, scipy and soundfile (libsndfile with Vorbis). Install them outside the system drive, e.g.
  python -m pip install --target .tmp/pylib numpy scipy soundfile
  PYTHONPATH=.tmp/pylib python tools/audio/make_synth_audio.py <project root>"""
import os, sys, json, hashlib
import numpy as np
import soundfile as sf
from scipy import signal

ROOT = sys.argv[1]
ONLY = sys.argv[2:]   # names of the files to make; all of them when none is given
SR = 44100
AMBIENCE = os.path.join(ROOT, 'assets', 'audio', 'ambience')
CUES = os.path.join(ROOT, 'assets', 'audio', 'sfx', 'synth')

# --- Building blocks -------------------------------------------------------------------------------
def band_noise(rng, n, lo, hi, order=2, tilt=0.0):
    """Noise of period n samples between lo and hi Hz (Butterworth-like skirts); tilt -0.5 is pink."""
    f = np.fft.rfftfreq(n, 1.0 / SR)
    f[0] = 1e-3
    shape = np.ones_like(f)
    if lo > 0:
        shape /= np.sqrt(1 + (lo / f) ** (2 * order))
    if hi > 0:
        shape /= np.sqrt(1 + (f / hi) ** (2 * order))
    shape *= (f / 1000.0) ** tilt
    spectrum = (rng.standard_normal(f.size) + 1j * rng.standard_normal(f.size)) * shape
    spectrum[0] = 0
    x = np.fft.irfft(spectrum, n)
    return x / (np.sqrt(np.mean(x ** 2)) + 1e-12)

def envelope(rng, n, cutoff, lo, hi, sharpness=1.2):
    """A slow random level between lo and hi, periodic over n samples, changing at about `cutoff` Hz."""
    e = band_noise(rng, n, 0, cutoff, order=3)
    return lo + (hi - lo) * (0.5 + 0.5 * np.tanh(e * sharpness))

def stereo(left, right):
    return np.stack([left, right], axis=1)

def wide(rng, n, lo, hi, correlation=0.5, **kw):
    common = band_noise(rng, n, lo, hi, **kw)
    a, b = np.sqrt(correlation), np.sqrt(1 - correlation)
    return stereo(a * common + b * band_noise(rng, n, lo, hi, **kw), a * common + b * band_noise(rng, n, lo, hi, **kw))

def pan_gains(pan):
    angle = (pan + 1) * np.pi / 4
    return np.cos(angle), np.sin(angle)

def place(buf, start, sound, pan=0.0, gain=1.0):
    """Adds a mono sound at `start`, wrapping past the end of the loop."""
    n = buf.shape[0]
    left, right = pan_gains(pan)
    index = (start + np.arange(sound.size)) % n
    np.add.at(buf[:, 0], index, sound * gain * left)
    np.add.at(buf[:, 1], index, sound * gain * right)

def room(rng, seconds, decay, lowpass=6000, predelay=0.01):
    """A stereo impulse response: decorrelated noise under an exponential tail."""
    n = int(seconds * SR)
    t = np.arange(n) / SR
    tail = np.exp(-t * 6.9 / decay)
    ir = []
    for _ in range(2):
        x = band_noise(rng, n, 80, lowpass) * tail
        x[: int(predelay * SR)] = 0
        ir.append(x / np.sqrt(np.sum(x ** 2)))
    return ir

def circular_reverb(dry, ir, wet):
    n = dry.shape[0]
    out = dry.copy() * (1 - wet)
    for ch in range(2):
        out[:, ch] += wet * np.fft.irfft(np.fft.rfft(dry[:, ch], n) * np.fft.rfft(ir[ch], n), n)
    return out

def modal(partials, seconds, f0, rng=None, beat=0.0):
    """Sum of decaying sines: partials are (ratio, amplitude, decay seconds). `beat` Hz splits each in two."""
    t = np.arange(int(seconds * SR)) / SR
    out = np.zeros_like(t)
    for ratio, amp, tau in partials:
        f = f0 * ratio
        if f >= SR / 2.2:
            continue
        phase = rng.uniform(0, 2 * np.pi) if rng is not None else 0.0
        tone = np.sin(2 * np.pi * f * t + phase)
        if beat > 0:
            tone = 0.5 * (tone + np.sin(2 * np.pi * (f + beat * ratio ** 0.5) * t + phase * 1.7))
        out += amp * tone * np.exp(-t / tau)
    attack = np.minimum(1.0, t / 0.002)
    return out * attack

def strike(rng, seconds, lo, hi, tau):
    t = np.arange(int(seconds * SR)) / SR
    return band_noise(rng, t.size, lo, hi) * np.exp(-t / tau) * np.minimum(1, t / 0.0005)

def lowpass(x, hz, order=2):
    """Lowpass applied over the loop as a circle, so the filter adds no seam."""
    f = np.fft.rfftfreq(x.shape[0], 1.0 / SR)
    gain = 1 / np.sqrt(1 + (f / hz) ** (2 * order))
    return np.fft.irfft(np.fft.rfft(x, axis=0) * gain[:, None], x.shape[0], axis=0)

# --- Loudness (ITU-R BS.1770: K-weighting, 400 ms blocks, absolute and relative gates) --------------
def k_weight(x):
    a_db, q, fc = 4.0, 1 / np.sqrt(2), 1681.97
    A = 10 ** (a_db / 40)
    w0 = 2 * np.pi * fc / SR
    alpha = np.sin(w0) / (2 * q)
    c = np.cos(w0)
    b = [A * ((A + 1) + (A - 1) * c + 2 * np.sqrt(A) * alpha), -2 * A * ((A - 1) + (A + 1) * c), A * ((A + 1) + (A - 1) * c - 2 * np.sqrt(A) * alpha)]
    a = [(A + 1) - (A - 1) * c + 2 * np.sqrt(A) * alpha, 2 * ((A - 1) - (A + 1) * c), (A + 1) - (A - 1) * c - 2 * np.sqrt(A) * alpha]
    y = signal.lfilter(b, a, x, axis=0)
    w0 = 2 * np.pi * 38.13 / SR
    alpha = np.sin(w0) / (2 * 0.5003)
    c = np.cos(w0)
    return signal.lfilter([(1 + c) / 2, -(1 + c), (1 + c) / 2], [1 + alpha, -2 * c, 1 - alpha], y, axis=0)

def lufs(x):
    y = k_weight(x if x.ndim == 2 else x[:, None])
    block, step = int(0.4 * SR), int(0.1 * SR)
    if y.shape[0] <= block:   # shorter than one block: ungated
        return -0.691 + 10 * np.log10(np.sum(np.mean(y ** 2, axis=0)) + 1e-20)
    powers = np.array([np.sum(np.mean(y[i:i + block] ** 2, axis=0)) for i in range(0, y.shape[0] - block, step)])
    loud = -0.691 + 10 * np.log10(powers + 1e-20)
    kept = powers[loud > -70]
    relative = -0.691 + 10 * np.log10(np.mean(kept)) - 10
    kept = powers[(loud > -70) & (loud > relative)]
    return -0.691 + 10 * np.log10(np.mean(kept))

LISTED = os.path.join(ROOT, 'assets', 'audio', 'synth_manifest.json')
MANIFEST = json.load(open(LISTED, encoding='utf-8'))['files'] if ONLY else {}

def save(path, x, note, target_lufs=None, peak_db=-3.0):
    if target_lufs is not None:
        x = x * 10 ** ((target_lufs - lufs(x)) / 20)
        peak = np.max(np.abs(x))
        if peak > 10 ** (-1 / 20):   # keep ambience under -1 dBFS
            x *= 10 ** (-1 / 20) / peak
    else:
        x = x * 10 ** (peak_db / 20) / np.max(np.abs(x))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    # In small blocks: one large write overflows libsndfile's stack in its Vorbis encoder on Windows.
    with sf.SoundFile(path, 'w', SR, 1 if x.ndim == 1 else x.shape[1], format='OGG', subtype='VORBIS') as out:
        for i in range(0, x.shape[0], 8192):
            out.write(x[i:i + 8192].astype(np.float32))
    data = open(path, 'rb').read()
    rel = os.path.relpath(path, ROOT).replace('\\', '/')
    MANIFEST[rel] = {'note': note, 'seconds': round(x.shape[0] / SR, 2), 'channels': 1 if x.ndim == 1 else x.shape[1],
                     'lufs': round(lufs(x), 1), 'peak_dbfs': round(20 * np.log10(np.max(np.abs(x))), 1),
                     'sha256': hashlib.sha256(data).hexdigest()}
    print('%-52s %5.1f s  %6.1f LUFS  peak %5.1f dBFS  %4d KB' % (rel, x.shape[0] / SR, MANIFEST[rel]['lufs'], MANIFEST[rel]['peak_dbfs'], len(data) // 1024))

# --- Ambience --------------------------------------------------------------------------------------
def wind_bed(rng, n, lo, hi, gust_rate, gust_lo, brightness):
    gust = envelope(rng, n, gust_rate, gust_lo, 1.0)
    flutter = envelope(rng, n, 0.7, 0.85, 1.0)
    low = wide(rng, n, lo, (lo + hi) / 2, 0.6, tilt=-0.4)
    high = wide(rng, n, (lo + hi) / 2, hi, 0.4, tilt=-0.4)
    level = (gust * flutter)[:, None]
    # Stronger gusts sound brighter.
    bed = low * level + high * level ** 1.6 * brightness
    return bed, gust

def pine_wind(seconds=48):
    rng = np.random.default_rng(101)
    n = seconds * SR
    bed, gust = wind_bed(rng, n, 160, 1400, 0.09, 0.22, 0.8)
    needles = wide(rng, n, 2200, 7500, 0.2, tilt=-0.3) * (gust ** 2.2)[:, None] * 0.35
    rumble = wide(rng, n, 35, 140, 0.8) * gust[:, None] * 0.5
    return bed + needles + rumble

def eaves_bell(rng, f0):
    partials = [(1.0, 1.0, 1.9), (1.51, 0.45, 1.1), (2.74, 0.35, 0.6), (4.17, 0.18, 0.3), (5.6, 0.08, 0.18)]
    tone = modal(partials, 3.0, f0, rng, beat=0.6)
    return tone + 0.25 * strike(rng, 3.0, 2500, 9000, 0.004)

def mountain_wind_bells(seconds=60):
    rng = np.random.default_rng(202)
    n = seconds * SR
    bed, gust = wind_bed(rng, n, 110, 900, 0.07, 0.25, 0.5)
    bells = np.zeros((n, 2))
    pitches = [1245.0, 1397.0, 1661.0]   # three bells under the eaves, a little out of tune with each other
    t = 0.6
    while t < seconds - 0.2:
        level = gust[int(t * SR)]
        if rng.random() < 0.15 + 0.85 * level ** 2:
            bell = int(rng.integers(len(pitches)))
            f0 = pitches[bell] * rng.uniform(0.997, 1.003)
            gain = rng.uniform(0.3, 1.0) * (0.5 + 0.5 * level)
            pan = (-0.5, 0.15, 0.55)[bell] + rng.uniform(-0.08, 0.08)
            place(bells, int(t * SR), eaves_bell(rng, f0), pan, gain)
            if rng.random() < 0.45:   # the clapper falls back
                place(bells, int((t + rng.uniform(0.12, 0.22)) * SR), eaves_bell(rng, f0), pan, gain * 0.4)
        t += rng.exponential(2.6)
    bells = lowpass(bells, 6000)
    bells = circular_reverb(bells, room(rng, 2.2, 2.0, 5000, 0.03), 0.45)
    return bed + bells * 1.2

def bubble(rng, f0, tau):
    t = np.arange(int(tau * 6 * SR)) / SR
    freq = f0 * (1 + 0.6 * t / tau)
    return np.sin(2 * np.pi * np.cumsum(freq) / SR) * np.exp(-t / tau) * np.minimum(1, t / 0.0005)

def bird_call(rng):
    out = []
    base = rng.uniform(2600, 3300)
    for i in range(int(rng.integers(3, 6))):
        d = rng.uniform(0.06, 0.11)
        t = np.arange(int(d * SR)) / SR
        sweep = base * (1 + rng.uniform(0.2, 0.45) * np.sin(np.pi * t / d)) * (1 + 0.03 * np.sin(2 * np.pi * 38 * t))
        phase = 2 * np.pi * np.cumsum(sweep) / SR
        tone = (np.sin(phase) + 0.25 * np.sin(2 * phase)) * np.sin(np.pi * t / d) ** 2
        out += [tone, np.zeros(int(rng.uniform(0.04, 0.09) * SR))]
        base *= rng.uniform(0.94, 1.08)
    return np.concatenate(out)

def river_egrets(seconds=50):
    rng = np.random.default_rng(303)
    n = seconds * SR
    swell = envelope(rng, n, 0.12, 0.7, 1.0)[:, None]
    flow = wide(rng, n, 180, 3200, 0.3, tilt=-0.5) * swell
    lap = wide(rng, n, 70, 320, 0.6) * envelope(rng, n, 1.8, 0.2, 1.0, 2.0)[:, None] * 0.6
    burble = np.zeros((n, 2))
    t = 0.0
    while t < seconds:
        f0 = rng.uniform(350, 1600)
        place(burble, int(t * SR), bubble(rng, f0, rng.uniform(0.004, 0.012)), rng.uniform(-0.8, 0.8), rng.uniform(0.05, 0.3))
        t += rng.exponential(1 / 45.0)
    birds = np.zeros((n, 2))
    for start in (7.5, 29.0, 41.5):
        place(birds, int(start * SR), bird_call(rng), rng.uniform(-0.7, 0.7), 1.5)
    birds = circular_reverb(lowpass(birds, 7000), room(rng, 1.6, 1.4, 6000, 0.04), 0.5)
    return flow * 0.45 + lap + burble * 6.0 + birds

def cricket(rng):
    """One cricket's song: chirps of a few pulses, repeated with a little drift, fading in and out."""
    f = rng.uniform(3900, 5200)
    pulses = int(rng.integers(3, 6))
    pulse = int(rng.uniform(0.012, 0.018) * SR)
    gap = int(rng.uniform(0.008, 0.014) * SR)
    t = np.arange(pulse) / SR
    one = (np.sin(2 * np.pi * f * t) + 0.15 * np.sin(4 * np.pi * f * t)) * np.sin(np.pi * np.arange(pulse) / pulse) ** 2
    chirp = np.concatenate([np.concatenate([one, np.zeros(gap)]) for _ in range(pulses)])
    period = rng.uniform(0.45, 1.1)
    return chirp, period

def valley_insects(seconds=45):
    rng = np.random.default_rng(404)
    n = seconds * SR
    air = wide(rng, n, 90, 1800, 0.5, tilt=-0.6) * 0.25
    song = np.zeros((n, 2))
    for i in range(6):
        chirp, period = cricket(rng)
        pan = rng.uniform(-0.8, 0.8)
        presence = envelope(rng, n, 0.05, 0.0, 1.0, 1.8)
        gain = rng.uniform(0.35, 1.0)
        t = rng.uniform(0, period)
        while t < seconds:
            place(song, int(t * SR), chirp, pan, gain * presence[int(t * SR)])
            t += period * rng.uniform(0.96, 1.04)
    t = np.arange(n) / SR
    trill_rate = 32.0 * round(seconds * 32.0) / (seconds * 32.0)
    trill = np.sin(2 * np.pi * 6400 * t) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * trill_rate * t))) * envelope(rng, n, 0.04, 0.0, 1.0, 1.5)
    song[:, 0] += 0.12 * trill
    song[:, 1] += 0.08 * trill
    song = circular_reverb(song, room(rng, 1.2, 0.9, 9000, 0.02), 0.35)
    return air + song * 0.5

def drip(rng, f0):
    tau = rng.uniform(0.012, 0.03)
    t = np.arange(int(tau * 7 * SR)) / SR
    freq = f0 * (1 + 1.4 * (1 - np.exp(-t / (tau * 0.8))))
    tone = np.sin(2 * np.pi * np.cumsum(freq) / SR) * np.exp(-t / tau) * np.minimum(1, t / 0.0004)
    click = band_noise(rng, t.size, 2000, 8000) * np.exp(-t / 0.0015) * 0.15
    return tone + click

def cave_drips(seconds=45):
    rng = np.random.default_rng(505)
    n = seconds * SR
    tone = wide(rng, n, 30, 260, 0.7, tilt=-0.6) * envelope(rng, n, 0.05, 0.7, 1.0)[:, None] * 0.35
    drops = np.zeros((n, 2))
    for source in range(5):   # a few places in the cave that keep dripping, each with its own pitch and pace
        f0 = rng.uniform(700, 2300)
        pan = rng.uniform(-0.8, 0.8)
        period = rng.uniform(1.6, 4.5)
        gain = rng.uniform(0.35, 1.0)
        t = rng.uniform(0, period)
        while t < seconds:
            place(drops, int(t * SR), drip(rng, f0 * rng.uniform(0.98, 1.02)), pan, gain * rng.uniform(0.8, 1.0))
            t += period * rng.uniform(0.85, 1.15)
    drops = circular_reverb(drops, room(rng, 3.5, 3.2, 4500, 0.035), 0.65)
    return tone + drops * 0.6

# The vowels a crowd is made of: the first three formants, for a grown man.
VOWELS = [(730, 1090, 2440), (570, 840, 2410), (300, 870, 2240), (270, 2290, 3010), (530, 1840, 2480), (440, 1020, 2240), (490, 1350, 1690)]

def syllable(rng, base, size):
    """One syllable nobody can make out: harmonics of a voice under the formants of a vowel gliding to the next,
    on one of the four tones."""
    d = rng.uniform(0.11, 0.24)
    t = np.arange(int(d * SR)) / SR
    p = t / d
    tone = (1.12 + 0 * p, 0.88 + 0.28 * p, 0.94 - 0.5 * p * (1 - p), 1.2 - 0.38 * p)[int(rng.integers(4))]
    f0 = base * tone * rng.uniform(0.96, 1.04)
    a, b = (np.array(VOWELS[int(rng.integers(len(VOWELS)))]) * size for _ in range(2))
    phase = 2 * np.pi * np.cumsum(f0) / SR
    out = np.zeros_like(t)
    mix = np.clip(p * 1.6 - 0.3, 0, 1)
    for k in range(1, int(3200 / base) + 1):
        gain = 0
        for formant, (weight, width) in enumerate(((1.0, 90), (0.55, 120), (0.2, 180))):
            centre = a[formant] * (1 - mix) + b[formant] * mix
            gain = gain + weight / (1 + ((k * f0 - centre) / width) ** 2)
        out += gain * np.sin(k * phase) / k ** 0.6
    out *= np.minimum(1, t / 0.018) * np.minimum(1, (d - t) / 0.05)
    # The breath of a consonant ahead of it.
    puff = int(rng.uniform(0.015, 0.05) * SR)
    burst = band_noise(rng, max(puff, 64), 1500, 5000) * np.hanning(max(puff, 64)) * rng.uniform(0, 0.12)
    return np.concatenate([burst, out])

def murmur(rng, n, voices, talk=(1.2, 4.0), rest=(0.6, 5.0)):
    """Many people talking at once, some way off. Each has a voice, a place and pauses of their own."""
    out = np.zeros((n, 2))
    seconds = n / SR
    for _ in range(voices):
        woman = rng.random() < 0.45
        base, size = (rng.uniform(175, 235), 1.16) if woman else (rng.uniform(92, 140), 1.0)
        pan, gain = rng.uniform(-0.9, 0.9), rng.uniform(0.45, 0.85)
        t = rng.uniform(0, 4)
        while t < seconds:
            stop = min(seconds, t + rng.uniform(*talk))
            lively = rng.uniform(0.9, 1.15)
            while t < stop:
                s = syllable(rng, base * lively, size)
                place(out, int(t * SR), s, pan, gain * rng.uniform(0.6, 1.0))
                t += s.size / SR * rng.uniform(0.85, 1.15)
            t += rng.uniform(*rest)
    return out

def sparrow(rng):
    """A few short falling cheeps."""
    out = []
    for _ in range(int(rng.integers(2, 6))):
        d = rng.uniform(0.035, 0.07)
        t = np.arange(int(d * SR)) / SR
        f = rng.uniform(3600, 4800) * (1.15 - 0.4 * t / d)
        out += [np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / d) ** 1.5, np.zeros(int(rng.uniform(0.07, 0.2) * SR))]
    return np.concatenate(out)

def knocks(rng, count, gap, f0, tau):
    """Wood on wood: count knocks, gap seconds apart."""
    out = np.zeros(int((count * gap + 0.4) * SR))
    for i in range(count):
        s = modal([(1.0, 1.0, tau), (1.9, 0.4, tau * 0.5), (3.2, 0.15, tau * 0.3)], 0.35, f0 * rng.uniform(0.98, 1.02), rng) + 0.3 * strike(rng, 0.35, 1200, 5000, 0.003)
        at = int((i * gap + rng.uniform(-0.012, 0.012) + 0.02) * SR)
        out[at:at + s.size] += s[:out.size - at] * rng.uniform(0.75, 1.0)
    return out

def anvil(rng):
    """A smith two streets away: one heavy blow and two light ones, a few times over."""
    out = np.zeros(int(6.0 * SR))
    at = 0.0
    for _ in range(int(rng.integers(2, 5))):
        for wait, gain in ((0.0, 1.0), (0.42, 0.45), (0.21, 0.4)):
            at += wait
            s = (modal([(1.0, 1.0, 0.16), (2.71, 0.6, 0.1), (5.1, 0.3, 0.05)], 0.6, 1480 * rng.uniform(0.995, 1.005), rng) + 0.4 * strike(rng, 0.6, 700, 4000, 0.006)) * gain
            i = int(at * SR)
            out[i:i + s.size] += s[:out.size - i]
        at += 0.62
    return out

def abacus(rng):
    out = np.zeros(int(1.6 * SR))
    at = 0.0
    while at < 1.3:
        s = modal([(1.0, 1.0, 0.012), (2.3, 0.5, 0.006)], 0.08, rng.uniform(1900, 2600), rng)
        i = int(at * SR)
        out[i:i + s.size] += s * rng.uniform(0.4, 1.0)
        at += rng.choice([0.06, 0.07, 0.09, 0.16, 0.24])
    return out

def cart(rng, seconds=9.0):
    """A cart going by: a rumble that comes and goes, and the wheel knocking on every joint of the paving."""
    n = int(seconds * SR)
    t = np.arange(n) / SR
    near = np.sin(np.pi * t / seconds) ** 2
    out = band_noise(rng, n, 40, 220) * near * 0.8 + band_noise(rng, n, 300, 1500) * near ** 2 * 0.12
    at = 0.3
    while at < seconds - 0.5:
        s = modal([(1.0, 1.0, 0.03), (2.2, 0.3, 0.015)], 0.2, rng.uniform(150, 210), rng)
        i = int(at * SR)
        out[i:i + s.size] += s * near[i] * rng.uniform(0.6, 1.2)
        at += rng.uniform(0.3, 0.36)
    return out

def town_street(seconds=56):
    """青石镇: a quiet street under a light wind. Sparrows on the tiles, a smith far off, a peddler's rattle, a few people."""
    rng = np.random.default_rng(707)
    n = seconds * SR
    bed, _gust = wind_bed(rng, n, 120, 1000, 0.08, 0.35, 0.4)
    far = np.zeros((n, 2))
    for start, pan in ((6.0, -0.55), (37.0, -0.5)):
        place(far, int(start * SR), anvil(rng), pan, 0.55)
    for start, pan in ((19.0, 0.6), (21.2, 0.52), (47.5, 0.1)):
        place(far, int(start * SR), knocks(rng, 6, 0.115, 540, 0.03), pan, 0.5)
    place(far, int(26.0 * SR), cart(rng), 0.1, 0.35)
    # Never one voice by itself: a single made-up voice is the first thing an ear catches.
    people = lowpass(murmur(rng, n, 18, rest=(1.0, 5.0)), 1100)
    people /= np.sqrt(np.mean(people ** 2)) + 1e-12
    birds = np.zeros((n, 2))
    t = 1.0
    while t < seconds - 1:
        place(birds, int(t * SR), sparrow(rng), rng.uniform(-0.8, 0.8), rng.uniform(0.15, 0.6))
        t += rng.exponential(2.2)
    ir = room(rng, 1.6, 1.3, 4200, 0.03)
    return bed * 0.5 + circular_reverb(lowpass(far, 3800), ir, 0.55) * 1.3 + circular_reverb(people, ir, 0.7) * 0.15 + circular_reverb(lowpass(birds, 7500), ir, 0.3) * 0.7

def market_crowd(seconds=60):
    """云溪坊市: a crowd nobody can make a word of, abacuses, a watchman's clapper, carts and one small gong."""
    rng = np.random.default_rng(808)
    n = seconds * SR
    ir = room(rng, 1.5, 1.2, 3500, 0.02)
    crowd = lowpass(murmur(rng, n, 34), 1900)
    crowd = circular_reverb(crowd / (np.sqrt(np.mean(crowd ** 2)) + 1e-12), ir, 0.55)
    air = wide(rng, n, 90, 900, 0.5, tilt=-0.5) * envelope(rng, n, 0.08, 0.6, 1.0)[:, None]
    near = np.zeros((n, 2))
    for start, pan in ((3.5, 0.65), (14.0, 0.6), (15.9, 0.62), (33.0, -0.7), (44.5, 0.6), (52.0, -0.65)):
        place(near, int(start * SR), abacus(rng), pan, 0.5)
    for start, pan in ((10.0, -0.3), (39.5, 0.35)):
        place(near, int(start * SR), knocks(rng, 3, 0.34, 620, 0.04), pan, 0.7)
    for start, pan in ((20.0, -0.2), (48.0, 0.3)):
        place(near, int(start * SR), cart(rng, 8.0), pan, 0.4)
    gong = modal([(1.0, 1.0, 0.9), (1.42, 0.6, 0.6), (2.1, 0.5, 0.4), (2.9, 0.3, 0.25), (4.2, 0.15, 0.12)], 3.0, 420, rng, beat=1.2)
    place(near, int(29.0 * SR), gong, 0.45, 0.4)
    t = 2.0
    while t < seconds - 1:
        place(near, int(t * SR), sparrow(rng), rng.uniform(-0.8, 0.8), rng.uniform(0.08, 0.25))
        t += rng.exponential(5.0)
    return crowd * 0.8 + air * 0.35 + circular_reverb(lowpass(near, 5000), ir, 0.4) * 1.1

def furnace_fire(seconds=40):
    """A furnace burning: the draught under it, the flames, and wood that cracks now and then."""
    rng = np.random.default_rng(909)
    n = seconds * SR
    draught = wide(rng, n, 45, 260, 0.7, tilt=-0.4) * envelope(rng, n, 0.5, 0.6, 1.0)[:, None]
    flame = wide(rng, n, 250, 1600, 0.4, tilt=-0.5) * envelope(rng, n, 3.5, 0.3, 1.0, 1.6)[:, None]
    cracks = np.zeros((n, 2))
    t = 0.0
    while t < seconds:
        gain = 0.2 + rng.pareto(1.9) * 0.6
        place(cracks, int(t * SR), strike(rng, 0.06, rng.uniform(700, 1800), rng.uniform(3500, 8000), rng.uniform(0.001, 0.006)), rng.uniform(-0.45, 0.45), min(gain, 5.0))
        # They come in flurries.
        t += rng.exponential(0.035) if rng.random() < 0.6 else rng.exponential(0.5)
    ir = room(rng, 0.7, 0.5, 5000, 0.008)
    return draught * 0.9 + flame * 0.4 + circular_reverb(lowpass(cracks, 7000), ir, 0.25) * 1.4

# --- Cues ------------------------------------------------------------------------------------------
TEMPLE = [(0.5, 0.55, 5.0), (1.0, 1.0, 4.0), (1.19, 0.55, 3.2), (1.5, 0.45, 2.6), (2.0, 0.7, 2.0), (2.5, 0.28, 1.5),
          (2.97, 0.32, 1.1), (4.0, 0.18, 0.75), (5.2, 0.1, 0.45), (6.4, 0.06, 0.3)]

def temple_bell(seconds=7.0, f0=196.0, seed=601):
    rng = np.random.default_rng(seed)
    tone = modal(TEMPLE, seconds, f0, rng, beat=0.45)
    thump = modal([(1.0, 1.0, 0.12)], seconds, f0 * 0.5, rng) * 0.4
    hit = strike(rng, seconds, 150, 2500, 0.012) * 0.5
    x = tone + thump + hit
    x[-int(0.3 * SR):] *= np.linspace(1, 0, int(0.3 * SR))
    return x

def small_bell(seconds=2.4, f0=988.0, seed=602):
    rng = np.random.default_rng(seed)
    x = modal([(1.0, 1.0, 1.1), (2.0, 0.35, 0.6), (2.76, 0.25, 0.4), (5.4, 0.08, 0.15)], seconds, f0, rng, beat=0.8)
    x += 0.15 * strike(rng, seconds, 3000, 9000, 0.003)
    x[-int(0.2 * SR):] *= np.linspace(1, 0, int(0.2 * SR))
    return x

def two_bells():
    first = small_bell(seed=603)
    second = small_bell(f0=880.0, seed=604)
    gap = int(0.42 * SR)
    out = np.zeros(gap + second.size)
    out[:first.size] += first
    out[gap:] += second * 0.85
    return out

def stone_chime(f0=523.0, seed=605):
    rng = np.random.default_rng(seed)
    x = modal([(1.0, 1.0, 1.4), (2.76, 0.45, 0.55), (5.40, 0.22, 0.25), (8.93, 0.1, 0.12)], 2.6, f0, rng, beat=0.3)
    x += 0.3 * strike(rng, 2.6, 800, 6000, 0.004)
    x[-int(0.2 * SR):] *= np.linspace(1, 0, int(0.2 * SR))
    return x

def wooden_fish(f0, seed):
    rng = np.random.default_rng(seed)
    x = modal([(1.0, 1.0, 0.045), (1.87, 0.35, 0.025), (3.1, 0.12, 0.012)], 0.32, f0, rng)
    x += 0.35 * strike(rng, 0.32, 1500, 6000, 0.0025)
    return x

def breakthrough(seed=606):
    rng = np.random.default_rng(seed)
    rise, total = 1.3, 4.5
    n = int(total * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    # Qi gathering: noise bands coming in from low to high, and a rising hum.
    for i, (lo, hi) in enumerate([(200, 600), (500, 1400), (1200, 3200), (2800, 7000)]):
        band = band_noise(rng, n, lo, hi)
        start = rise * i / 5
        env = np.clip((t - start) / (rise - start), 0, 1) ** 2 * (t < rise)
        out += band * env * 0.18
    glide = 110 * 2 ** (2.0 * np.clip(t / rise, 0, 1))
    hum = np.sin(2 * np.pi * np.cumsum(glide) / SR)
    hum = (hum + 0.4 * np.sin(2 * 2 * np.pi * np.cumsum(glide) / SR)) * np.clip(t / rise, 0, 1) ** 1.5 * (t < rise)
    out += hum * 0.25
    # The release: a bell, a deep boom and a shower of sparkles.
    at = int(rise * SR)
    bell = modal(TEMPLE[1:], total - rise, 330.0, rng, beat=0.5)
    boom = modal([(1.0, 1.0, 0.5)], total - rise, 55.0, rng)
    sparkle = np.zeros(n - at)
    for _ in range(26):
        f = rng.uniform(2500, 6500)
        d = int(rng.uniform(0.05, 1.2) * SR)
        s = modal([(1.0, 1.0, rng.uniform(0.08, 0.3))], 0.9, f, rng)
        end = min(sparkle.size, d + s.size)
        sparkle[d:end] += s[:end - d] * rng.uniform(0.1, 0.3)
    out[at:] += bell * 0.8 + boom * 0.7 + sparkle * 0.5
    out[-int(0.3 * SR):] *= np.linspace(1, 0, int(0.3 * SR))
    return out

def stones(count, seed):
    """灵石 changing hands: a few small hard clicks, glassy and quite dry."""
    rng = np.random.default_rng(seed)
    out = np.zeros(int(0.7 * SR))
    at = 0.0
    for i in range(count):
        s = modal([(1.0, 1.0, 0.05), (1.63, 0.6, 0.035), (2.71, 0.45, 0.02), (4.3, 0.2, 0.01)], 0.3, rng.uniform(2100, 2900), rng) + 0.25 * strike(rng, 0.3, 3000, 9000, 0.0015)
        i0 = int(at * SR)
        out[i0:i0 + s.size] += s[:out.size - i0] * rng.uniform(0.55, 1.0)
        at += rng.uniform(0.045, 0.11)
    return out

def herbs(seed):
    """A handful of herbs pulled and dropped in the basket: leaves, the root giving, leaves."""
    rng = np.random.default_rng(seed)
    n = int(0.62 * SR)
    t = np.arange(n) / SR
    leaves = band_noise(rng, n, 1800, 7000, tilt=-0.4) * np.abs(band_noise(rng, n, 5, 45)) * (np.exp(-((t - 0.12) / 0.07) ** 2) + 0.6 * np.exp(-((t - 0.42) / 0.08) ** 2))
    snap = np.zeros(n)
    s = modal([(1.0, 1.0, 0.012), (2.4, 0.4, 0.006)], 0.08, 520, rng) + 0.5 * strike(rng, 0.08, 500, 2500, 0.004)
    i = int(0.2 * SR)
    snap[i:i + s.size] = s
    return leaves * 0.5 + snap * 0.55

def pluck(f0, seconds, rng, bright=0.5):
    """A silk string plucked (Karplus-Strong)."""
    n = int(seconds * SR)
    period = SR / f0
    size = int(period)
    line = band_noise(rng, max(size, 64), 60, 5200)[:size]
    line = line - line.mean()
    out = np.zeros(n)
    out[:size] = line
    # Averaged with its neighbour each time round, it darkens as it dies.
    frac = period - size
    for i in range(size + 1, n):
        a = out[i - size] * (1 - frac) + out[i - size - 1] * frac
        b = out[i - size - 1]
        out[i] += 0.9965 * (a * (1 - bright * 0.5) + b * bright * 0.5)
    return out * np.minimum(1, np.arange(n) / (0.002 * SR))

def three_strings(seed=701):
    """What one worked at is understood: three notes of a 琴, rising."""
    rng = np.random.default_rng(seed)
    out = np.zeros(int(2.6 * SR))
    for at, f0, gain in ((0.0, 196.0, 0.8), (0.17, 261.6, 0.85), (0.36, 392.0, 1.0)):
        s = pluck(f0, 2.2, rng)
        i = int(at * SR)
        out[i:i + s.size] += s[:out.size - i] * gain / (np.max(np.abs(s)) + 1e-9)
    # Silk, not steel.
    out = lowpass(out[:, None], 1100, 1)[:, 0]
    out[-int(0.4 * SR):] *= np.linspace(1, 0, int(0.4 * SR))
    return out

def link(f0, seed):
    """连击: two bright notes hard upon each other."""
    rng = np.random.default_rng(seed)
    out = np.zeros(int(0.7 * SR))
    for at, k in ((0.0, 1.0), (0.075, 1.5)):
        s = modal([(1.0, 1.0, 0.16), (2.76, 0.3, 0.06), (5.4, 0.12, 0.03)], 0.55, f0 * k, rng) + 0.12 * strike(rng, 0.55, 2500, 8000, 0.002)
        i = int(at * SR)
        out[i:i + s.size] += s[:out.size - i]
    return out

# --- Write -----------------------------------------------------------------------------------------
AMBIENT = {
    'pine_wind.ogg': (pine_wind, '松涛：分层风声，阵风越强越亮，松针高频沙沙'),
    'mountain_wind_bells.ogg': (mountain_wind_bells, '山风与远处三只檐铃，阵风时铃声多，带回响'),
    'river_egrets.ogg': (river_egrets, '流水、细碎水泡与拍岸，三次远处鸟鸣'),
    'valley_insects.ogg': (valley_insects, '六只蟋蟀各自的鸣唱与一层远处虫声，夜气'),
    'cave_drips.ogg': (cave_drips, '洞中五处滴水各有音高与节奏，长混响，低沉的空洞底噪'),
    'town_street.ogg': (town_street, '镇街：微风、檐上麻雀、远处打铁与拨浪鼓、一辆车、听不清的几句人声'),
    'market_crowd.ogg': (market_crowd, '坊市：三十四个人声叠成的低语（没有一个可辨的字）、算盘、梆子、车轮、一声小锣'),
    'furnace_fire.ogg': (furnace_fire, '炉火：炉底的风、火舌、一阵一阵的柴爆'),
}
for name, (make, note) in AMBIENT.items():
    if ONLY and name not in ONLY:
        continue
    save(os.path.join(AMBIENCE, name), make(), note, target_lufs=-24.0)

SOUNDS = {
    'temple_bell.ogg': (temple_bell(), '寺钟：长鸣，钟声拍频'),
    'small_bell.ogg': (small_bell(), '小铃一声'),
    'two_bells.ogg': (two_bells(), '小铃两声'),
    'stone_chime.ogg': (stone_chime(), '磬一声'),
    'wooden_fish_1.ogg': (wooden_fish(760.0, 607), '木鱼'),
    'wooden_fish_2.ogg': (wooden_fish(690.0, 608), '木鱼（低）'),
    'stones_a.ogg': (stones(3, 711), '灵石相碰，三枚'),
    'stones_b.ogg': (stones(4, 712), '灵石相碰，四枚'),
    'stones_c.ogg': (stones(2, 713), '灵石相碰，两枚'),
    'herbs_a.ogg': (herbs(721), '拔一把草药放进篓里'),
    'herbs_b.ogg': (herbs(722), '拔一把草药放进篓里'),
    'three_strings.ogg': (three_strings(), '琴弦三声，渐高'),
    'link_a.ogg': (link(740.0, 731), '连击，两记脆响'),
    'link_b.ogg': (link(830.0, 732), '连击，两记脆响'),
    'breakthrough.ogg': (breakthrough(), '突破：灵气聚拢渐强，钟声、低鸣与星屑释放'),
}
for name, (x, note) in SOUNDS.items():
    if ONLY and name not in ONLY:
        continue
    save(os.path.join(CUES, name), x, note)

json.dump({'generator': 'tools/audio/make_synth_audio.py', 'sample_rate': SR, 'files': MANIFEST},
          open(LISTED, 'w', encoding='utf-8', newline='\n'), ensure_ascii=False, indent=1)
