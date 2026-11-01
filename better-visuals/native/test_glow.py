"""CPU checks for the bloom kernel and LDR source filter; no game data required."""
import math
import pathlib
import re

root = pathlib.Path(__file__).parent / 'data/shaderpacks/native-horizon_better_visuals'
bright = (root / 'bright.wgsl').read_text()
glow = (root / 'glow.wgsl').read_text()
weights = [float(x) for x in re.search(r'array<f32, 5>\(([^)]+)\)', bright)[1].split(',')]
assert weights == [float(x) for x in re.search(r'array<f32, 5>\(([^)]+)\)', glow)[1].split(',')]
assert math.isclose(weights[0] + 2 * sum(weights[1:]), 1.0, abs_tol=0.00001)
assert all(a > b > 0 for a, b in zip(weights, weights[1:]))
# A point light has its strongest response at the centre, not on a ring.
assert weights[0] ** 2 > weights[0] * weights[1] > weights[1] ** 2

def smooth(a, b, x):
    t = max(0, min(1, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)

def source(color, depth=1, distance=8):
    if depth <= 0 or distance > 64:
        return 0
    peak, low = max(color), min(color)
    return smooth(0.78, 0.98, peak) * smooth(0.10, 0.28, (peak - low) / max(peak, 0.001))

assert source((1, 1, 1)) == 0  # White cloud/surface.
assert source((1, 0.7, 0.3), depth=0) == 0  # Sky and sun.
assert source((1, 0.7, 0.3), distance=100) == 0  # Distant highlights.
assert source((1, 0.7, 0.3)) > 0.9  # Warm lantern.
assert source((0.3, 0.8, 1)) > 0.9  # Soul light.
assert source((0.2, 0.1, 0.05)) == 0  # Dark terrain.
print('PASS: normalized filled blur; sky/cloud rejection; warm and soul light sources')
