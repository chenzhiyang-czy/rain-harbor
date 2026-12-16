"""Original menu score for a still lake at dusk.

Run python3 scripts/make_menu_theme.py with numpy, scipy and ffmpeg (libvorbis).
No sample files, presets or external instrument banks are needed.
"""
from pathlib import Path
import subprocess

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

OUT = Path(__file__).resolve().parents[1] / "game" / "home" / "theme.ogg"
SR = 44100
DURATION = 56.8
N = round(SR * DURATION)
TAU = np.pi * 2
RNG = np.random.default_rng(171226)
U = RNG.uniform


def timebase(duration):
    return np.arange(round(duration * SR)) / SR


def pitch(note):
    return 440 * 2 ** ((note - 69) / 12)


def band(t, low, high):
    sos = butter(2, [low, high], btype="bandpass", fs=SR, output="sos")
    noise = sosfilt(sos, RNG.standard_normal(len(t)))
    return noise / np.std(noise)


def drift(t, rate):
    nodes = np.arange(-1, t[-1] * rate + 2)
    return np.interp(t * rate, nodes, RNG.standard_normal(len(nodes)))


def insert(track, start, wave, pan):
    """Wrap every note, including its decay, around the end of the score."""
    i = round(start * SR) % N
    a = np.pi / 4 + pan * np.pi / 4
    n = min(N - i, len(wave))
    for ch, scale in enumerate([np.cos(a), np.sin(a)]):
        track[i:i+n, ch] += wave[:n] * scale
        if n < len(wave):
            track[:len(wave)-n, ch] += wave[n:] * scale


def piano(track, at, midi, touch, pedal):
    """Felt hammer, unequal string coupling, stretched partials and pedal decay."""
    f = pitch(midi)
    t = timebase(pedal + 1.75)
    hammer = np.exp(-t / .022) - np.exp(-t / .0016)
    wave = (.068 * band(t, 390, 2760) + .061 * band(t, 70, 430)) * hammer
    bend = (1 - np.exp(-t / .048)) * .000085
    stretched = (.000155 + .00023 * (f / 930) ** 2) * U(.91, 1.15)
    tone = (t + bend) * TAU * f
    decay = 1.96 * (295 / f) ** .39
    attack = -np.expm1(-t / U(.0028, .006))
    for k, strength in enumerate([1, .53, .259, .114, .096, .059, .029, .012, .005], 1):
        phase = tone * k * np.sqrt(1 + stretched * (k*k-1))
        struck = np.sin(phase)
        if k <= 4:
            unison = k * TAU * f * U(.00046, .00124)
            struck = .58*struck + .27*np.sin(phase + t*unison) + .15*np.sin(phase - .86*t*unison)
        ring = .61 * np.exp(-t * (1 + (k-1)*.46) / decay)
        ring += .39 * np.exp(-t * (3.6 + k*.88) / decay)
        wave += strength * U(.92, 1.08) * touch ** (.086*k) * attack * struck * ring
    wave *= np.exp(-np.maximum(t - pedal, 0) / .23)
    insert(track, at, wave * touch, (midi-62)*.013 + U(-.06, .06))


def strings(track, at, length, midi, strength, seat):
    """Independent bow envelopes, slow pitch wandering and staggered vibrato."""
    f = pitch(midi)
    t = timebase(length)
    for voice in range(4):
        attack = U(1.15, 2.51)
        release = U(1.91, 3.04)
        swell = np.minimum(t / attack, 1) * np.minimum((length-t) / release, 1)
        swell = np.sin(np.pi * .5 * swell) ** 2
        vibrato = U(4.14, 5.55) * t + .2 * drift(t, .81)
        cents = U(-5.7, 5.7) + drift(t, 1.8)*2.1 + drift(t, 21)*.62
        cents += np.sin(TAU * vibrato) * U(2.1, 6.45) * swell
        phase = TAU * f/SR * np.cumsum(1 + cents*.00057762)
        phase += U(0, TAU)
        # The distant desks lose their upper partials first.
        tone = np.zeros_like(t)
        for j, weight in enumerate([.79,.48,.31,.223,.137,.082,.056,.023,.017], 1):
            formant = 1 / (1 + (j*f/1290)**2)
            tone += U(.84,1.15)*weight*formant*np.sin(phase*j+U(0,TAU))
        bow = .018 * band(t, 520, 2610) + .014 * band(t, 92, 581)
        tone = (tone + bow) * swell * np.clip(.91+.09*drift(t,2.8),.52,1.22)
        insert(track, at+U(-.27,.27), strength*.5*tone, seat + (voice-1.5)*.129)


def glint(track, at, midi, strength, pan):
    t = timebase(6.8)
    f = pitch(midi)
    env = np.sin(np.pi*np.minimum(t/.38,1)/2)**2*np.exp(-t/1.39)
    env *= np.minimum(1, (t[-1]-t)/1.5)
    wave = np.zeros_like(t)
    for ratio, weight in [(1,1), (1.0019,.39), (2.012,.17), (3.983,.056)]:
        wave += weight*np.sin(TAU*f*ratio*t) * np.exp(-.36*t*(ratio-1))
    insert(track, at, wave*env*strength, pan)


def compose():
    piano_track = np.zeros((N,2))
    bowed = np.zeros_like(piano_track)
    glass = np.zeros_like(piano_track)
    # A rising fifth answered a step below. The second phrase passes to the
    # inner voices before the answer returns above a suspended dominant.
    # Events are in seconds to leave the silences and rubato intact.
    notes = [
        (.61,50,.32,5.7), (.74,57,.22,4.6), (1.09,69,.66,4.1),
        (2.83,76,.47,2.6), (3.66,74,.54,4.8), (5.73,69,.24,2.4),
        (7.49,46,.31,5.1), (7.62,53,.27,4.7), (8.66,65,.46,4.3),
        (10.51,69,.44,3.9), (11.13,72,.31,4.1),
        (14.28,45,.29,5.1), (14.47,60,.29,5.7), (15.31,67,.43,4.2),
        (17.02,65,.39,2.8), (18.22,64,.33,2.5),
        (20.84,48,.29,5.2), (21.21,55,.26,4.9), (22.45,62,.47,5.1),
        (24.08,60,.25,2.8), (25.97,67,.28,4.3),
        (27.66,43,.35,5.8), (27.86,50,.24,5.6), (28.21,58,.29,4.7),
        (29.13,69,.48,2.8), (30.53,74,.55,4.9), (31.39,77,.39,3.1),
        (34.37,53,.34,4.9), (34.55,60,.26,4.4), (35.14,76,.48,4.8),
        (37.66,72,.35,3.8), (39.15,69,.32,3.4),
        (41.09,48,.33,5.9), (41.22,55,.24,5.5), (41.43,67,.48,3.2),
        (43.38,74,.46,4.4), (44.53,72,.35,4.7), (46.94,67,.19,2.9),
        (48.86,45,.31,6.8), (49.02,52,.215,5.8), (50.43,62,.33,3.8),
        (52.96,64,.266,4.1), (54.38,57,.19,4.8),
    ]
    for note in notes:
        piano(piano_track, *note)
    # Phrases overlap the bar lines. Lowest pitches keep the same seat.
    desks = [
        (-1.75,10.8,50,.62,.17), (.51,8.84,57,.46,-.13), (3.3,6.1,65,.35,-.26),
        (5.94,9.96,46,.69,.21), (6.28,11.2,53,.46,-.04), (8.9,7.9,62,.37,-.31),
        (12.4,10.44,45,.62,.21), (12.63,10.4,60,.48,-.34), (14.1,7.31,65,.34,-.16),
        (18.93,10.76,48,.51,.2), (19.77,10.3,55,.36,-.23), (20.1,8.5,64,.32,-.4),
        (25.86,10.41,43,.75,.24), (26.8,10.1,50,.57,-.07), (26.93,8.8,58,.56,-.31),
        (28.54,10.5,65,.41,-.18), (31.44,10.22,69,.24,-.46),
        (32.75,10.6,41,.61,.21), (34.11,10.23,60,.54,-.11),
        (39.01,11.46,48,.54,.16), (39.4,10.16,55,.4,-.09), (40.6,8.18,64,.37,-.36),
        (46.63,11.99,45,.56,.19), (47.51,11.7,52,.33,-.15), (48.1,7.77,62,.28,-.24),
    ]
    for entry in desks:
        strings(bowed, *entry)
    for note in [(4.2,81,.75,.53), (11.78,84,.53,-.35), (23.59,79,.47,.39),
                 (30.93,81,.59,-.55), (35.52,84,.69,.23), (44.7,79,.52,-.46), (52.01,76,.39,.47)]:
        glint(glass, *note)
    return scale(piano_track, .039) + scale(bowed, .019) + scale(glass, .0034)


def air():
    track = np.zeros((N,2))
    # Wind off the lake and small washes on the far bank, with no literal bird calls.
    for i in range(15):
        t = timebase(U(6.5,12))
        edge = np.sin(np.pi*t/t[-1])**2
        wave = .46*band(t,66,240)+.55*band(t,228,864)+.34*band(t,800,3420)+.167*band(t,3300,7980)
        wave *= edge * np.clip(.67 + drift(t,1.55)*.109,.18,1)
        insert(track, i*DURATION/15 + U(-.5,.5), wave, U(-.89,.89))
    return scale(track, .00204)


def returns(source):
    # Circular convolution puts the reverberation of the last notes under the
    # opening. Frequency-dependent decay keeps high overtones from ringing.
    room = np.zeros_like(source)
    t = timebase(6.4)
    for ch in range(2):
        impulse = np.zeros_like(t)
        for lo,hi,decay,gain in [(75,710,4.9,1), (612,2800,3.5,.79), (2460,6800,2.4,.47)]:
            impulse += gain*band(t,lo,hi)*np.exp(-6.91*t/decay)
        impulse *= np.clip((t-.027)/.085,0,1)
        impulse /= np.linalg.norm(impulse)
        for delay,weight in [(.034,.32),(.071,.27),(.128,.15),(.218,.085)]:
            impulse[int(SR*(delay+U(-.009,.009)))] += weight
        y = fftconvolve(.79*source[:,ch]+.21*source[:,1-ch],impulse)
        room[:,ch] = y[:N]
        room[:len(y)-N,ch] += y[N:]
    return scale(room,.018)


def scale(signal, rms):
    return signal * (rms / np.sqrt(np.mean(signal**2)))


def main():
    music = compose()
    master = music + returns(music) + air()
    master -= master.mean(axis=0)
    master = scale(master,.052)
    # Select a low-energy zero crossing close to the start. No fades to silence.
    candidates = np.arange(-int(.36*SR), int(.18*SR))
    edges = abs(master[candidates]) + abs(master[candidates-1])
    point = candidates[np.argmin(edges.max(axis=1))]
    master = np.roll(master,-point,axis=0)
    master *= min(1,.59/np.max(np.abs(master)))
    OUT.parent.mkdir(parents=True,exist_ok=True)
    subprocess.run(["ffmpeg","-loglevel","error","-y","-f","f32le","-ar",str(SR),"-ac","2",
                    "-i","pipe:0","-c:a","libvorbis","-q:a","6","-bitexact",str(OUT)],
                   input=master.astype("<f4").tobytes(),check=True)
    encoded = subprocess.check_output(["ffmpeg","-loglevel","error","-i",str(OUT),"-f","f32le","pipe:1"])
    decoded = np.frombuffer(encoded,"<f4").reshape(-1,2)
    jump = abs(decoded[-1]-decoded[0])
    slope = np.abs(np.diff(decoded,axis=0))
    peak = abs(decoded).max()
    print(f"Stereo {SR} Hz, {len(decoded)/SR:.5f}s, peak {20*np.log10(peak):.2f} dBFS, "
          f"RMS {10*np.log10(np.mean(decoded**2)):.2f} dBFS")
    print("Loop delta L/R", jump, "median adjacent delta", np.median(slope,axis=0))
    assert len(decoded)==N and peak < .75
    assert np.all(jump < np.quantile(slope,.98,axis=0))


if __name__ == "__main__":
    main()
