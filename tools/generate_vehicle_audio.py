"""Original procedural vehicle effects; NumPy needed only for regeneration."""
from generate_ambient_audio import RATE, OUT, noise, write
import numpy as np


def motor(phase):
    # Rich low harmonics, without trying to reproduce a specific real engine.
    return sum(np.sin(k*phase + .13*k)/k**.92 for k in range(1, 13))


if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    n = RATE * 2
    t = np.arange(n) / RATE
    phase = 2*np.pi*42*t
    engine = motor(phase) * (.86 + .14*np.cos(2*np.pi*4*t)) + .12*noise(n, 80, 850)
    write('vehicle_engine', engine, .58)
    tires = noise(n, 90, 1700) * (.8 + .2*np.cos(2*np.pi*3*t))
    write('vehicle_roll', tires, .45)
    n = round(.68 * RATE)
    t = np.arange(n) / RATE
    f = 22 + 28*np.minimum(1, t/.48)
    phase = 2*np.pi*np.cumsum(f)/RATE
    env = np.minimum(1, t/.025)*np.minimum(1, (.68-t)/.12)
    start = (motor(phase)*.72 + .28*noise(n, 90, 1200)) * env
    write('vehicle_start', start, .58)
