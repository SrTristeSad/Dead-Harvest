"""Original synthetic creature effects, reproducible without samples."""
from generate_ambient_audio import RATE, OUT, noise, write
import numpy as np


def growl(seconds, base, descent, grit, attack, release):
    n = round(seconds * RATE)
    t = np.arange(n) / RATE
    f = base * (1 - descent * t / seconds) + 4 * np.sin(2*np.pi*5*t)
    phase = 2*np.pi*np.cumsum(f)/RATE
    voice = sum(np.sin(k*phase + .35*np.sin(phase*.47))/k**.8 for k in range(1, 9))
    breath = noise(n, 140, 2400)
    env = np.minimum(1, t/attack) * np.minimum(1, (seconds-t)/release)
    return (voice*(1-grit) + breath*grit) * env * (.78 + .22*np.sin(2*np.pi*9*t))


if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    for name, args, peak in [
        ('zombie_idle', (1.05, 76, .20, .38, .16, .30), .55),
        ('zombie_alert', (.85, 112, .25, .36, .06, .20), .68),
        ('zombie_attack', (.42, 133, .35, .48, .025, .13), .75),
        ('zombie_hurt', (.34, 151, .43, .52, .012, .16), .68),
        ('zombie_death', (1.12, 96, .57, .53, .025, .45), .65),
    ]:
        write(name, growl(*args), peak)
