"""Generate original periodic grayscale material maps; runtime needs only the PNGs."""
from pathlib import Path
import numpy as np
from PIL import Image

SIZE = 256
ROOT = Path(__file__).resolve().parents[1] / 'assets' / 'construction'


def noise(rng, horizontal, vertical):
    # Periodic Fourier filter, so repeated tiles do not have a hard seam.
    f = np.fft.fftfreq(SIZE)
    x, y = np.meshgrid(f, f)
    field = np.fft.ifft2(np.fft.fft2(rng.normal(size=(SIZE, SIZE))) *
                         np.exp(-0.5 * ((x / horizontal)**2 + (y / vertical)**2))).real
    return np.clip(field / max(field.std(), 1e-9), -3, 3)


def save(name, values):
    pixels = np.rint(np.clip(values, 0, 255)).astype(np.uint8)
    Image.fromarray(np.repeat(pixels[..., None], 3, axis=2)).save(ROOT / name, optimize=True)


def main():
    ROOT.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(6059)
    x, y = np.meshgrid(np.arange(SIZE) / SIZE, np.arange(SIZE) / SIZE)
    # Grain runs along image V. Broad bands, fine pores and waviness are periodic.
    warp = 0.12 * noise(rng, 0.025, 0.012)
    grain = np.sin(2*np.pi*(11*x + warp + 0.12*np.sin(2*np.pi*y)))
    fine = noise(rng, 0.21, 0.009)
    broad = noise(rng, 0.035, 0.013)
    wood = 225 + 8*grain + 9*fine + 5*broad - 8*np.maximum(-fine-0.7, 0)
    save('wood_grain.png', wood)
    metal = 226 + 6*noise(rng, 0.15, 0.15) + 7*noise(rng, 0.025, 0.025)
    scratches = noise(rng, 0.26, 0.018)
    metal -= 9*np.maximum(scratches-1.2, 0)
    save('weathered_metal.png', metal)


if __name__ == '__main__':
    main()
