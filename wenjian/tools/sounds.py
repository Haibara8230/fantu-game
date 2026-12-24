# Sounds made from nothing: thunder near and far, sparks, fire, ice, a plucked thread, the end of a tribulation.
#   python tools/sounds.py OUTDIR      needs numpy and scipy
import sys, wave
import numpy as np
from scipy.signal import butter, sosfilt
R = 44100
rng = np.random.default_rng(7)
def t(s): return np.arange(int(R * s)) / R
def noise(s): return rng.standard_normal(int(R * s))
def band(x, lo, hi, o=2):
    if lo <= 0: return sosfilt(butter(o, hi, "low", fs=R, output="sos"), x)
    if hi >= R / 2: return sosfilt(butter(o, lo, "high", fs=R, output="sos"), x)
    return sosfilt(butter(o, [lo, hi], "band", fs=R, output="sos"), x)
def slow(s, rate):                                  # a wandering level between 0 and 1
    n = max(4, int(s * rate) + 3)
    return np.interp(t(s) * rate, np.arange(n), rng.random(n))
def echo(x, s=1.2, wet=0.25, dark=2600):
    k = band(noise(s), 0, dark) * np.exp(-t(s) * 4.5 / s); k /= np.sqrt((k ** 2).sum())
    n = len(x) + len(k); y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(k, n), n)
    y[:len(x)] = y[:len(x)] * wet + x; y[len(x):] *= wet
    return y
def save(name, x, peak=0.9, out=0.06):
    x = band(x, 24, R)
    x = np.tanh(x / np.abs(x).max() * 1.6); x = x / np.abs(x).max() * peak
    k = int(R * out); x[-k:] *= np.linspace(1, 0, k)
    w = wave.open(f"{sys.argv[1]}/{name}.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
    w.writeframes((x * 32767).astype("<i2").tobytes()); w.close(); print(name, round(len(x) / R, 2))
def thunder(s, crack):
    u = t(s); x = np.zeros(len(u))
    for k in range(rng.integers(5, 9)):             # the tearing: short bursts that crowd into the blow
        a = int(R * rng.uniform(0, 0.13)); n = int(R * rng.uniform(0.01, 0.05)); b = band(noise(0.06), 900, 9000)[:n] * np.exp(-np.arange(n) / (n * 0.3))
        x[a:a + n] += b * crack * rng.uniform(0.5, 1.4)
    blow = band(noise(s), 0, 170) * 7 * np.exp(-np.maximum(0, u - 0.10) * 3.2) * np.clip((u - 0.07) / 0.03, 0, 1)
    sub = np.sin(2 * np.pi * (58 * u - 9 * u ** 2)) * np.exp(-np.maximum(0, u - 0.1) * 5) * np.clip((u - 0.08) / 0.02, 0, 1) * 1.6
    roll = band(noise(s), 40, 420) * 3.2 * slow(s, 9) ** 1.5 * np.exp(-u * 1.7) * np.clip((u - 0.14) / 0.15, 0, 1)
    return x + blow + sub + roll
for i in range(3): save(f"thunder{i}", echo(thunder(2.3, 1.5 - 0.3 * i), 1.4, 0.35))
for i in range(2):
    s = 4.2; u = t(s); x = band(noise(s), 25, 210) * slow(s, 5 + i) ** 1.8 * np.sin(np.pi * np.clip(u / s, 0, 1)) ** 0.7 * np.exp(-u * 0.5)
    save(f"far{i}", echo(x, 1.6, 0.5, 500), 0.8, 0.5)
for i in range(2):
    s = 0.42; u = t(s); f = np.cumsum(np.interp(u * 60, np.arange(30), rng.uniform(300, 2600, 30))) / R
    x = np.sign(np.sin(2 * np.pi * f)) * 0.35 + band(noise(s), 1800, 12000) * 0.8
    x *= (slow(s, 90) > 0.42) * np.exp(-u * 8); save(f"zap{i}", echo(band(x, 300, 11000), 0.4, 0.2), 0.8)
for i in range(2):
    s = 0.95; u = t(s); env = np.clip(u / 0.09, 0, 1) * np.exp(-np.maximum(0, u - 0.09) * 4.2)
    x = band(noise(s), 90, 700) * 2.6 * env * (0.6 + 0.6 * slow(s, 26)) + band(noise(s), 700, 3600) * env ** 1.6
    n = len(u)
    for k in range(26): a = int(rng.uniform(0.1, 0.85) * n); c = min(n - a, 260); x[a:a + c] += band(noise(0.02), 1500, 9000)[:c] * np.exp(-np.arange(c) / 45) * rng.uniform(0.4, 1.4)
    save(f"fire{i}", x, 0.85)
for i in range(2):
    s = 1.0; u = t(s); x = np.zeros(len(u))
    for k in range(22):
        a = int(R * rng.exponential(0.10)); f = rng.uniform(1900, 7600)
        if a < len(u) - 400: v = u[:len(u) - a]; x[a:] += np.sin(2 * np.pi * f * v) * np.exp(-v * rng.uniform(9, 34)) * rng.uniform(0.2, 1)
    x += band(noise(s), 2500, 12000) * np.exp(-u * 26) * 1.6; save(f"ice{i}", echo(x, 0.9, 0.22, 7000), 0.75)
for i in range(2):                                  # a thread pulled tight: a plucked string whose pitch slips
    s = 0.6; f = 392 * (1.0 + 0.19 * i); n = int(R / f); buf = rng.uniform(-1, 1, n); x = np.zeros(int(R * s))
    for k in range(len(x)): x[k] = buf[k % n]; buf[k % n] = 0.497 * (buf[k % n] + buf[(k + 1) % n])
    save(f"string{i}", echo(x, 0.5, 0.2, 5000), 0.7)
s = 5.0; u = t(s); x = np.zeros(len(u))             # 渡劫: a great bell, and five voices that open above it
for r, a, d in ((1, 1, .7), (2.0, .6, 1.0), (2.76, .5, 1.3), (4.1, .3, 2.0), (5.4, .22, 2.8), (6.8, .14, 4)): x += a * np.sin(2 * np.pi * 98 * r * u + rng.random()) * np.exp(-u * d)
for j, m in enumerate((196, 220, 294, 330, 440)):
    e = np.clip((u - 0.25 * j) / 0.9, 0, 1) * np.exp(-np.maximum(0, u - 2.2) * 1.1)
    for det in (-0.004, 0, 0.005): x += 0.13 * e * sum(np.sin(2 * np.pi * m * (1 + det) * h * u + 5 * np.sin(2 * np.pi * 4.6 * u) * 0.02 * h) / h ** 1.7 for h in range(1, 7))
save("ascend", echo(x, 2.2, 0.4, 4200), 0.85, 0.8)
