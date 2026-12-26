"""Produce soft, padded shoe footsteps; offline only, no runtime dependency."""
from pathlib import Path
import wave

import numpy as np
from scipy.signal import butter, sosfilt

SAMPLE_RATE = 22050
DURATION = 0.38


def generate_soft_steps(out: Path) -> None:
    out.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(1617)
    count = round(DURATION * SAMPLE_RATE)
    t = np.arange(count) / SAMPLE_RATE

    def bed(lo: float, hi: float) -> np.ndarray:
        raw = rng.standard_normal(count)
        filtered = sosfilt(butter(3, [lo, hi], btype="bandpass",
                                  fs=SAMPLE_RATE, output="sos"), raw)
        return filtered / max(np.sqrt(np.mean(filtered ** 2)), 1e-9)

    def pressure(center: float, spread: float) -> np.ndarray:
        # Smooth onset and release; no sharp click or tonal wooden resonator.
        return np.exp(-0.5 * ((t - center) / spread) ** 2)

    settings = {
        # body band, upper pressure band, sole friction band, friction mix, RMS
        "wood": ((53, 180), (135, 390), (380, 1750), 0.085, -25.0),
        "rug": ((45, 155), (100, 280), (250, 1050), 0.060, -27.0),
        "corridor": ((55, 195), (140, 440), (390, 1900), 0.105, -24.8),
    }

    for surface, (low, mid, rub, friction, target_db) in settings.items():
        for variant in range(1, 5):
            heel = rng.uniform(.047, .063)
            roll = heel + rng.uniform(.050, .070)
            toe = roll + rng.uniform(.045, .065)
            body = bed(*low) * (
                .73 * pressure(heel, .022) +
                .36 * pressure(roll, .040) +
                .20 * pressure(toe, .038))
            contact = bed(*mid) * (
                .21 * pressure(heel + .011, .025) +
                .23 * pressure(roll + .008, .042))
            scuff = bed(*rub) * friction * pressure(toe, .047)
            x = body + contact + scuff
            # Blend one-foot contact into a single soft, low thump.
            edge = round(.023 * SAMPLE_RATE)
            window = np.sin(np.linspace(0, np.pi / 2, edge)) ** 2
            x[:edge] *= window
            x[-edge:] *= window[::-1]
            x -= np.mean(x)
            x[:edge] *= window
            x[-edge:] *= window[::-1]
            rms = np.sqrt(np.mean(x * x))
            x *= 10 ** (target_db / 20) / max(rms, 1e-9)
            # Gentle peak control protects against unexpected sharp transients.
            x = .40 * np.tanh(x / .40)
            x[:edge] *= window
            x[-edge:] *= window[::-1]
            with wave.open(str(out / f"step_{surface}_{variant}.wav"), "wb") as wav:
                wav.setnchannels(1)
                wav.setsampwidth(2)
                wav.setframerate(SAMPLE_RATE)
                wav.writeframes(np.round(x * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    generate_soft_steps(Path(__file__).resolve().parents[2] / "assets/audio/level_01")
