"""Synthesize a seamless alpine pass sound bed with NumPy and FFmpeg."""
from pathlib import Path
import subprocess

import numpy as np

OUT = Path(__file__).resolve().parents[1] / "game" / "home" / "wind.ogg"
SR = 44100
SECONDS = 21.6
N = round(SR * SECONDS)
RNG = np.random.default_rng(51782)
T = np.arange(N) / SR
F = np.fft.rfftfreq(N, 1 / SR)


def air(center, width):
    # The FFT basis is periodic over the entire clip. Broad spectral shapes
    # avoid pitched whistles, and the steep low cut removes sub-bass rumble.
    spectrum = np.fft.rfft(RNG.standard_normal(N))
    shape = np.exp(-.5 * (np.log2(np.maximum(F, 1) / center) / width)**2)
    shape *= np.clip((F - 82) / 74, 0, 1) * np.clip((11000 - F) / 4000, 0, 1)
    x = np.fft.irfft(spectrum * shape, n=N)
    return x / x.std()


def gust(center, width):
    # Circular distance. The wind is already moving at the loop point.
    d = (T - center + SECONDS / 2) % SECONDS - SECONDS / 2
    return np.exp(-.5 * (d / width)**2)


def main():
    mix = np.zeros((N, 2))
    flow = .52 + .42*gust(2.1,1.62) + .25*gust(7.8,1.26) + .57*gust(13.3,2.3) + .25*gust(18.2,.89)
    # Far wall, throat of the pass, then powder scudding past the listener.
    for center, width, level, spread in [
        (210,.64,.59,.39), (386,.57,.65,.51), (731,.48,.44,.6),
        (1330,.49,.31,.74), (2520,.48,.185,.78), (5540,.43,.09,.79)
    ]:
        middle = air(center,width)
        lag = RNG.uniform(-.24,.22)
        for ch in range(2):
            layer = (np.sqrt(1-spread**2)*middle + spread*air(center,width))
            env = np.roll(flow,round(SR*(lag+ch*.24)))
            mix[:,ch] += level*layer*env**(1.0 + center/5000)
    # Uneven, passing gusts over the ridge. Each gust has a different azimuth.
    for pos, span, center in [(1.85,.79,1280), (4.41,.38,3530), (7.08,1.29,627),
                              (11.77,1.12,1050), (13.61,.64,2770), (17.85,.76,819)]:
        pan = RNG.uniform(-.48,.48)
        for ch in range(2):
            start = pos + (ch-.5)*.42
            pulse = gust(start,span) + .43*gust(start+.82*span,.39*span)
            mix[:,ch] += .32*(1+(2*ch-1)*pan)*pulse*air(center,.335)
    mix -= mix.mean(axis=0)
    mix *= .019 / np.sqrt(np.mean(mix**2))
    cut = np.argmin(np.max(abs(mix[:SR])+abs(np.roll(mix,1,axis=0)[:SR]),axis=1))
    mix = np.roll(mix,-cut,axis=0)
    OUT.parent.mkdir(parents=True,exist_ok=True)
    subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ar",str(SR),"-ac","2","-i","pipe:0",
                    "-c:a","libvorbis","-q:a","5","-bitexact",str(OUT)],
                   input=mix.astype("<f4").tobytes(),check=True)
    raw = subprocess.check_output(["ffmpeg","-v","error","-i",str(OUT),"-f","f32le","pipe:1"])
    audio = np.frombuffer(raw, "<f4").reshape(-1,2)
    jump = abs(audio[-1]-audio[0])
    peak = np.max(abs(audio))
    print(f"{len(audio)/SR:.3f} s stereo, peak {20*np.log10(peak):.2f} dBFS, "
          f"RMS {10*np.log10(np.mean(audio**2)):.2f} dBFS")
    print("Seam delta", jump, "median delta", np.median(abs(np.diff(audio,axis=0)),axis=0))
    assert len(audio)==N and peak < .35
    assert np.all(jump < np.quantile(abs(np.diff(audio,axis=0)),.95,axis=0))


if __name__ == "__main__":
    main()
