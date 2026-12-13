"""Generate original, deterministic non-musical effects (Python 3 + NumPy)."""
from pathlib import Path
import wave
import numpy as np

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / 'assets' / 'sounds'
rng = np.random.default_rng(48048)


def noise(n, low, high):
    freq = np.fft.rfftfreq(n, 1 / RATE)
    spectrum = np.fft.rfft(rng.normal(size=n))
    shape = (freq / (freq + low)) ** 2 / (1 + (freq / high) ** 4)
    spectrum *= shape
    y = np.fft.irfft(spectrum, n)
    return y / max(np.std(y), 1e-9)


def write(name, data, peak):
    data = data * (peak / max(np.max(np.abs(data)), 1e-9))
    with wave.open(str(OUT / (name + '.wav')), 'wb') as f:
        f.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        f.writeframes(np.rint(data * 32767).astype('<i2').tobytes())


def transient(seconds, low, high, decay, frequency):
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    env = np.minimum(1, t / .012) * np.exp(-t / decay) * np.minimum(1, (seconds-t)/.025)
    return (noise(n, low, high)*.55 + np.sin(2*np.pi*frequency*t)*.45) * env


if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    n = RATE * 8
    t = np.arange(n) / RATE
    gust = .65 + .22*np.sin(2*np.pi*t/8) + .12*np.cos(2*np.pi*t/4)
    write('ambient_wind', noise(n, 45, 480)*gust, .42)
    write('ambient_rain', noise(n, 220, 5200)*.85 + noise(n, 90, 760)*.25, .45)
    insects = noise(n, 800, 4800)*.035
    for start in [.3, 1.45, 2.9, 4.1, 5.6, 7.1]:
        for j in range(3):
            offset = int((start + j*.095)*RATE)
            m = int(.065*RATE)
            x = np.arange(m)/RATE
            chirp = np.sin(2*np.pi*(2900*x+850*x*x))*np.sin(np.pi*x/.065)**2
            insects[offset:offset+m] += chirp*.32
    write('ambient_night', insects, .34)
    write('step_dirt', transient(.21, 90, 1100, .065, 115), .55)
    write('step_water', transient(.32, 380, 4800, .09, 220), .50)
    write('fishing_splash', transient(.35, 350, 4500, .11, 160), .48)
    # A short double splash, distinct from the cast and not a UI beep.
    bite = np.zeros(int(.42*RATE))
    a = transient(.17, 400, 3600, .05, 310)
    bite[:len(a)] = a
    offset = int(.16*RATE)
    bite[offset:offset+len(a)] += a*.8
    write('fishing_bite', bite, .62)
