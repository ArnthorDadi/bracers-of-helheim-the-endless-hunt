"""Synthesizes every sound and music track in assets/audio. Nothing is sampled.

Run from the project root: python3 tools/make_audio.py [name ...]
Needs numpy, scipy, and ffmpeg with libvorbis. The result is the same every run.
"""
import subprocess
import sys
import tempfile
import zlib
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, sosfiltfilt

RATE = 44100
OUT = Path("assets/audio")


# Building blocks

def seconds(length):
    return np.arange(int(length * RATE)) / RATE


def note(semitones):
    """Frequency, counted in semitones from the D below middle C."""
    return 146.83 * 2.0 ** (semitones / 12.0)


def band(signal, low=None, high=None, order=2, wrap=False):
    if low and high:
        sos = butter(order, [low, high], "band", fs=RATE, output="sos")
    elif low:
        sos = butter(order, low, "high", fs=RATE, output="sos")
    else:
        sos = butter(order, high, "low", fs=RATE, output="sos")
    if not wrap:
        return sosfilt(sos, signal)
    # Filter three copies and keep the middle one, so loops have no seam.
    size = len(signal)
    return sosfiltfilt(sos, np.tile(signal, 3))[size:size * 2]


def fade(signal, attack=0.004, release=0.02):
    a, r = int(attack * RATE), int(release * RATE)
    signal = signal.copy()
    signal[:a] *= np.linspace(0, 1, a)
    signal[-r:] *= np.linspace(1, 0, r)
    return signal


def level(signal, decibels):
    """Sets loudness by RMS over the parts that are not silent."""
    loud = np.abs(signal) > np.max(np.abs(signal)) * 0.02
    return signal * 10 ** (decibels / 20) / np.sqrt(np.mean(signal[loud] ** 2))


def sweep(start, end, length, curve):
    """Sine that slides from one pitch to another."""
    t = seconds(length)
    return np.sin(2 * np.pi * np.cumsum(end + (start - end) * np.exp(-t * curve)) / RATE)


def hiss(rng, length, low, high, decay):
    t = seconds(length)
    return band(rng.standard_normal(len(t)), low, high) * np.exp(-t * decay)


# Instruments

def pluck(freq, length, bright=1.0):
    """Lyre string."""
    t = seconds(length)
    out = np.zeros(len(t))
    for h in range(1, 16):
        f = freq * h * np.sqrt(1 + 0.0004 * h * h)
        if f > 9000:
            break
        out += np.sin(2 * np.pi * f * t) * np.exp(-t * (1.1 + h * 0.75 / bright)) * abs(np.sin(h * 0.9)) / h
    return fade(out, 0.002, 0.05)


def bowed(rng, freq, length, attack=0.18):
    """Horsehair lyre: raw, reedy, with vibrato that comes in late."""
    t = seconds(length + 0.35)
    vibrato = 1 + 0.0055 * np.sin(2 * np.pi * 5.1 * t) * np.clip((t - 0.5) / 0.8, 0, 1)
    out = np.zeros(len(t))
    for detune in (0.9985, 1.0017):
        phase = 2 * np.pi * np.cumsum(freq * detune * vibrato) / RATE + rng.uniform(0, 6)
        for h in range(1, int(min(26, 6500 / freq)) + 1):
            body = 1 + 1.6 * np.exp(-((freq * h - 620) / 260) ** 2) + 1.1 * np.exp(-((freq * h - 1500) / 500) ** 2)
            out += np.sin(phase * h) / h * body
    out += band(rng.standard_normal(len(t)), 900, 3800) * 0.12
    envelope = np.clip(t / attack, 0, 1) ** 1.5 * np.clip((length + 0.35 - t) / 0.4, 0, 1)
    return out * envelope


def choir(rng, freq, length, attack=1.2, release=1.4, vowel=((520, 90, 1.0), (920, 130, 0.5), (2500, 300, 0.09))):
    """Low voices on a dark 'oh'."""
    t = seconds(length + release)
    out = np.zeros(len(t))
    for voice in range(5):
        drift = 1 + 0.004 * np.sin(2 * np.pi * rng.uniform(3.6, 5.2) * t + rng.uniform(0, 6)) + rng.uniform(-0.005, 0.005)
        phase = 2 * np.pi * np.cumsum(freq * drift) / RATE + rng.uniform(0, 6)
        for h in range(1, int(min(30, 3600 / freq)) + 1):
            shape = 0.06 + sum(gain * np.exp(-((freq * h - center) / width) ** 2) for center, width, gain in vowel)
            out += np.sin(phase * h) * shape / h ** 0.45
    return out * np.clip(t / attack, 0, 1) ** 1.3 * np.clip((length + release - t) / release, 0, 1) ** 1.3


def drum(rng, low=50, length=1.3, snap=0.25):
    """Big frame drum."""
    t = seconds(length)
    skin = sweep(low * 2.6, low, length, 26) * np.exp(-t * 4.2) + 0.35 * sweep(low * 4.1, low * 1.6, length, 30) * np.exp(-t * 9)
    return fade(np.tanh(skin * 1.5) + hiss(rng, length, 300, 2600, 38) * snap, 0.001, 0.05)


def horn(rng, freq, length):
    """War horn: opens up as it swells."""
    t = seconds(length + 0.4)
    swell = np.clip(t / 0.35, 0, 1) * np.clip((length + 0.4 - t) / 0.5, 0, 1)
    phase = 2 * np.pi * np.cumsum(freq * (1 - 0.03 * np.exp(-t * 9)) * (1 + 0.003 * np.sin(2 * np.pi * 4.4 * t))) / RATE
    out = sum(np.sin(phase * h + rng.uniform(0, 1)) / h ** 0.8 * swell ** (0.6 + h * 0.28) for h in range(1, 14))
    return out + 0.05 * band(rng.standard_normal(len(t)), 300, 1800) * swell


# Music. Everything is written onto a ring, so tails run over the end into the start.

class Track:
    def __init__(self, beats, tempo, seed):
        self.beat = 60.0 / tempo
        self.size = int(round(beats * self.beat * RATE))
        self.rng = np.random.default_rng(seed)
        self.mix = np.zeros((self.size, 2))
        self.echo = np.zeros((self.size, 2))

    def stem(self, events, loudness, pan=0.0, wet=0.3):
        """events are (beat, signal, gain) or (beat, signal, gain, pan)."""
        stem = np.zeros((self.size, 2))
        for event in events:
            at, signal, gain = event[:3]
            side = event[3] if len(event) > 3 else pan
            spots = (int(at * self.beat * RATE) + np.arange(len(signal))) % self.size
            np.add.at(stem[:, 0], spots, signal * gain * np.cos((side + 1) * np.pi / 4))
            np.add.at(stem[:, 1], spots, signal * gain * np.sin((side + 1) * np.pi / 4))
        self.add(stem, loudness, wet)

    def add(self, stem, loudness, wet):
        stem = stem * 10 ** (loudness / 20) / np.sqrt(np.mean(stem ** 2))
        self.mix += stem * (1 - wet * 0.5)
        self.echo += stem * wet

    def wind(self, loudness, low, high, gusts):
        t = np.arange(self.size) / self.size
        noise = np.stack([band(self.rng.standard_normal(self.size), low, high, wrap=True) for _ in range(2)], 1)
        # Whole numbers of gusts per loop keep the ends equal.
        swell = 0.55 + 0.3 * np.sin(2 * np.pi * gusts * t) + 0.15 * np.sin(2 * np.pi * (gusts * 2 + 1) * t + 1)
        self.add(noise * swell[:, None], loudness, 0.2)

    def finish(self, room=3.2, warmth=3800):
        t = seconds(min(room * 1.6, self.size / RATE))
        out = self.mix
        for side in range(2):
            tail = band(self.rng.standard_normal(len(t)) * np.exp(-t * 6.9 / room), 90, warmth)
            tail /= np.sqrt(np.sum(tail ** 2))
            wet = np.fft.irfft(np.fft.rfft(self.echo[:, side]) * np.fft.rfft(tail, self.size), self.size)
            out[:, side] += wet
        out = np.stack([band(out[:, side], low=28, wrap=True) for side in range(2)], 1)
        # Soft ceiling instead of clipping.
        return np.tanh(out * 1.05) * 0.92


def title():
    """Slow and wide: a lone bowed melody over voices, harp and far drums."""
    song = Track(64, 72, 1)
    rng = song.rng
    song.wind(-37, 250, 1100, 3)
    song.stem([(i * 16, bowed(rng, note(n), 16 * song.beat, 2.0), g) for i in range(4) for n, g in ((-24, 1.0), (-12, 0.7), (-5, 0.35))], -27, wet=0.3)
    chords = [(0, 7, 12, 15), (-4, 3, 8, 12), (-2, 5, 10, 14), (0, 7, 12, 15), (0, 7, 12, 15), (3, 7, 10, 15), (-2, 5, 10, 14), (0, 7, 12, 19)]
    voices = [(i * 8, choir(rng, note(n - 12 if n > 7 else n), 7.4 * song.beat), 1.0, (k - 1.5) * 0.4)
              for i, chord in enumerate(chords) for k, n in enumerate(chord)]
    song.stem(voices, -24, wet=0.6)
    harp = []
    for i, chord in enumerate(chords):
        for step, k in enumerate((0, 1, 2, 3, 2, 1, 2, 1)):
            harp.append((i * 8 + step, pluck(note(chord[k]), 3.0), 1.0 if step == 0 else 0.7, 0.35))
    song.stem(harp, -26, wet=0.45)
    melody = [(8, 3, 12), (11, 1, 14), (12, 2, 15), (14, 2, 14), (16, 3, 10), (19, 1, 12), (20, 2, 14), (22, 2, 10), (24, 6, 12),
              (32, 3, 19), (35, 1, 17), (36, 2, 15), (38, 2, 14), (40, 3, 15), (43, 1, 17), (44, 2, 19), (46, 2, 15),
              (48, 3, 14), (51, 1, 12), (52, 2, 10), (54, 2, 14), (56, 6, 12)]
    song.stem([(at, bowed(rng, note(n), long * song.beat), 1.0) for at, long, n in melody], -22, pan=-0.2, wet=0.5)
    beats = [(bar * 4 + at, drum(rng, 46, 1.8, 0.12), gain) for bar in range(16) for at, gain in ((0, 1.0), (2.5, 0.45), (3, 0.6)) if bar >= 4 or at == 0]
    song.stem(beats, -25, wet=0.5)
    song.stem([(28, horn(rng, note(-12), 3.4), 1.0, 0.5), (60, horn(rng, note(-5), 3.2), 0.8, -0.5)], -40, wet=0.8)
    return song.finish(3.8)


def dungeon():
    """Mostly empty: drone, stone groans, single harp notes, a heartbeat of a drum."""
    song = Track(64, 60, 2)
    rng = song.rng
    song.wind(-35, 140, 620, 2)
    for low, loudness in ((-24, -29), (-17, -35)):
        song.stem([(i * 16, choir(rng, note(low), 17, 4, 4), 1.0) for i in range(4)], loudness, wet=0.4)
    song.stem([(at, choir(rng, note(n), 5, 2.6, 3), 1.0, side) for at, n, side in
               ((10, 0, -0.5), (10, 3, 0.5), (26, 1, 0.4), (26, -4, -0.4), (42, 0, -0.5), (42, 7, 0.5), (56, -2, 0.2), (56, 1, -0.4))], -31, wet=0.8)
    phrases = [(4, (0, 3, 7)), (13, (12, 10)), (20, (7, 8, 7, 3)), (31, (0, -5)), (37, (12, 15, 14)), (47, (3, 1, 0)), (53, (7, 10, 8)), (61, (0,))]
    harp = [(at + i * 1.0 + rng.uniform(-0.04, 0.04), pluck(note(n), 4.5, 0.8), rng.uniform(0.7, 1.0), rng.uniform(-0.6, 0.6))
            for at, notes in phrases for i, n in enumerate(notes)]
    song.stem(harp, -29, wet=0.75)
    song.stem([(bar * 8 + at, drum(rng, 40, 1.8, 0.04), gain) for bar in range(8) for at, gain in ((0, 1.0), (0.55, 0.6))], -30, wet=0.6)
    groans = []
    for at in (7, 23, 34.5, 50):
        t = seconds(4.0)
        groan = bowed(rng, note(-29 + rng.integers(0, 4)), 3.6, 1.5)[:len(t)]
        groans.append((at, band(groan, 120, 900), 1.0, rng.uniform(-0.8, 0.8)))
    song.stem(groans, -37, wet=0.85)
    return song.finish(5.0, 2800)


def dungeon_fight():
    """The dungeon's fight layer: as long as dungeon() and in its key, only war drums and a low bowed pulse. It plays over dungeon()."""
    song = Track(64, 60, 22)
    rng = song.rng
    roots = [0, 0, 0, 0, 3, 3, 0, 0, 0, 0, -5, -5, 3, 3, 0, 0]
    big, small, pulse = [], [], []
    for bar, root in enumerate(roots):
        for at, gain in ((0, 1.0), (1.5, 0.7), (2, 0.9), (3.25, 0.6), (3.5, 0.75)):
            big.append((bar * 4 + at, drum(rng, 50, 0.9, 0.3), gain))
        for step in range(16):
            if step % 4 != 0 and (bar % 4 == 3 or step % 2 == 0):
                small.append((bar * 4 + step / 4, drum(rng, 118, 0.3, 0.7), rng.uniform(0.3, 0.6), rng.uniform(-0.6, 0.6)))
        for step, n in enumerate((0, 0, 12, 0, 3, 0, 7, 0)):
            pulse.append((bar * 4 + step / 2, bowed(rng, note(root + n - 24), 0.2, 0.02), 1.0 if step % 4 == 0 else 0.7))
    song.stem(big, -20, wet=0.3)
    song.stem(small, -26, wet=0.3)
    song.stem(pulse, -23, wet=0.2)
    return song.finish(3.0, 2800)


def boss():
    """Fast war drums and a grinding low riff that leans on the flat second."""
    song = Track(96, 138, 3)
    rng = song.rng
    roots = [0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 3, 3, 1, 1, 0, 0, -4, -4, -2, -2, 0, 0, 1, 1]
    riff = []
    for bar, root in enumerate(roots):
        for step, n in enumerate((0, 0, 12, 0, 3, 0, 1, 0)):
            riff.append((bar * 4 + step / 2, bowed(rng, note(root + n - 24), 0.12, 0.012), 1.0 if step % 4 == 0 else 0.72))
    song.stem(riff, -21, wet=0.15)
    big, small = [], []
    for bar in range(24):
        for at, gain in ((0, 1.0), (0.75, 0.6), (1.5, 0.8), (2.5, 0.9), (3.25, 0.6)):
            big.append((bar * 4 + at, drum(rng, 52, 0.9, 0.3), gain))
        for step in range(16):
            if step % 4 != 0 and (bar % 4 == 3 or step % 2 == 0):
                small.append((bar * 4 + step / 4, drum(rng, 118, 0.3, 0.7), rng.uniform(0.35, 0.7), rng.uniform(-0.6, 0.6)))
    song.stem(big, -19, wet=0.25)
    song.stem(small, -24, wet=0.3)
    stabs = []
    for bar in range(0, 24, 2):
        root = roots[bar]
        for k, n in enumerate((-12, 0, 3 if root in (0, -4, 1) else 5, 7)):
            stabs.append((bar * 4, choir(rng, note(root + n), 1.4 if bar < 16 else 3.0, 0.06, 0.5), 1.0, (k - 1.5) * 0.45))
    song.stem(stabs, -23, wet=0.5)
    call = [(32, 3, 0), (35, 1, 3), (36, 4, 1), (40, 3, 3), (43, 1, 7), (44, 4, 6), (48, 3, 8), (51, 1, 7), (52, 4, 5), (56, 7, 0),
            (64, 4, 8), (68, 4, 7), (72, 4, 5), (76, 4, 10), (80, 6, 12), (88, 4, 13), (92, 3, 7)]
    song.stem([(at, horn(rng, note(n - 12), long * song.beat), 1.0) for at, long, n in call], -25, pan=0.15, wet=0.45)
    return song.finish(2.0)


# Effects

# How far a variant's own numbers stray from the recipe's. 0 while the first of a sound is made, so that file stays as it was.
JITTER = 0.0
# Sounds heard many times a second have more than one take: name -> how many. Take 1 is name.ogg, then name_2.ogg and so on.
VARIANTS = {"throw": 3, "slam": 3, "hit": 3, "draugr_die": 3, "swipe": 3, "bow_shoot": 3, "arrow_hit": 3,
            "draugr_hurt": 3, "wolf_hurt": 3, "brute_hurt": 3}


def j(rng, value):
    """A recipe's number, a little off for a variant: another take of the same sound, not the same take at another pitch."""
    if JITTER == 0.0:
        return value
    return value * (1.0 + JITTER * rng.uniform(-1.0, 1.0))


def mixed(*parts):
    """parts are (start in seconds, signal, gain)."""
    out = np.zeros(max(int(at * RATE) + len(signal) for at, signal, _ in parts))
    for at, signal, gain in parts:
        start = int(at * RATE)
        out[start:start + len(signal)] += signal * gain
    return out


def ring(freqs, length, decay):
    """Struck metal or crystal."""
    t = seconds(length)
    return sum(np.sin(2 * np.pi * f * t) * np.exp(-t * decay * (1 + i * 0.35)) / (1 + i * 0.5) for i, f in enumerate(freqs))


def growl(rng, freq, length, rough=0.6):
    t = seconds(length)
    wobble = 1 + 0.05 * np.sin(2 * np.pi * 27 * t) + band(rng.standard_normal(len(t)), high=30) * 0.5
    phase = 2 * np.pi * np.cumsum(freq * wobble * (1.15 - 0.4 * t / length)) / RATE
    voice = sum(np.sin(phase * h) / h ** 0.7 for h in range(1, 24))
    voice = band(voice, 180, 700) + band(voice, 900, 1500) * 0.5 + band(rng.standard_normal(len(t)), 300, 1800) * rough
    return np.tanh(voice * 0.8) * np.sin(np.pi * np.clip(t / length, 0, 1)) ** 0.6


def grunt(rng, freq, length, rough=0.5, jump=0.35, mouth=((640, 160, 1.0), (1150, 220, 0.6), (2500, 400, 0.18))):
    """A cry knocked out of a throat: loud at once, up and then down in pitch, the mouth closing as it dies away."""
    t = seconds(length)
    p = t / length
    rasp = 1 + band(rng.standard_normal(len(t)), high=60) * 0.35
    phase = 2 * np.pi * np.cumsum(freq * rasp * (1 + jump * np.exp(-((p - 0.14) / 0.16) ** 2) - 0.32 * p)) / RATE
    source = sum(np.sin(phase * h) / h ** 0.8 for h in range(1, int(5000 / freq)))
    source = source + band(rng.standard_normal(len(t)), 300, 4000) * rough * 2.0
    open_, closed = (sum(band(source, max(60, (c - w) * k), (c + w) * k) * g for c, w, g in mouth) for k in (1.0, 0.68))
    return np.tanh((open_ * (1 - p) + closed * p) * 1.1) * np.clip(t / 0.006, 0, 1) * (1 - p) ** 1.3


def arpeggio(notes, gap, length, bright=1.6):
    return mixed(*[(i * gap, pluck(note(n), length, bright), 1.0) for i, n in enumerate(notes)])


def glitter(rng, length, count):
    """Small high bells at random, thinning out: all in the key."""
    notes = (36, 40, 43, 48, 52, 55, 60)
    return mixed(*[(at, ring([note(rng.choice(notes)), note(rng.choice(notes)) * 2.01], 0.4, 13), 1.0 - 0.7 * at / length) for at in np.sort(rng.uniform(0, 1, count) ** 1.4) * length])


def charge(rng, length):
    """A held breath: two tones and air climbing an octave, trembling ever faster, cut off at the top."""
    t = seconds(length)
    p = t / length
    tremble = 0.55 + 0.45 * np.sin(2 * np.pi * np.cumsum(9 + 26 * p * p) / RATE)
    phase = 2 * np.pi * np.cumsum(note(0) * 2 ** (p ** 1.4)) / RATE
    tone = sum(np.sin(phase * h * k) / h for h in (1, 2, 3, 4) for k in (1.0, 1.498))
    air = band(rng.standard_normal(len(t)), 1200, 7000) * p ** 2 * 1.6
    return (tone + air) * tremble * (0.08 + 0.92 * p ** 1.8)


def whoosh(rng, length, low, high):
    t = seconds(length)
    return band(rng.standard_normal(len(t)), low, high) * np.sin(np.pi * t / length) ** 2


EFFECTS = {
    "throw": lambda r: mixed((0, whoosh(r, 0.22, j(r, 500), j(r, 2400)), 1.0), (0, sweep(j(r, 420), j(r, 180), 0.2, 12) * np.exp(-seconds(0.2) * 14), 0.25)),
    "slam": lambda r: mixed((0, drum(r, j(r, 44), 0.9, 0.5), 1.0), (0, sweep(j(r, 420), j(r, 130), 0.35, 16) * np.exp(-seconds(0.35) * 11), 0.8), (0.01, hiss(r, 0.6, j(r, 180), j(r, 1400), j(r, 9)), 3.0), (0.04, hiss(r, 0.5, j(r, 1500), j(r, 5000), j(r, 16)), 0.8)),
    "frost": lambda r: mixed((0, whoosh(r, 0.5, 350, 1500), 1.6), (0, whoosh(r, 0.5, 1800, 7000), 0.4), (0, hiss(r, 0.9, 3000, 9000, 6), 0.4),
                             *[(r.uniform(0, 0.25), ring([r.uniform(1800, 4800)], 0.6, 11), 0.22) for _ in range(9)]),
    "hit": lambda r: mixed((0, sweep(j(r, 240), j(r, 75), 0.18, 30) * np.exp(-seconds(0.18) * 22), 1.0), (0, hiss(r, 0.14, j(r, 700), j(r, 4200), j(r, 42)), 1.0)),
    "draugr_die": lambda r: mixed((0, growl(r, j(r, 92), 0.5, 0.9), 0.8), (0.06, hiss(r, 0.5, j(r, 200), j(r, 1500), j(r, 9)), 0.5),
                                  *[(r.uniform(0.05, 0.3), hiss(r, 0.05, j(r, 1200), j(r, 4000), j(r, 90)), 1.2) for _ in range(6)]),
    # Struck but still standing: the draugr's dry bark with a knock of bone, the wolf's yelp, and a boss's deep grunt.
    "draugr_hurt": lambda r: mixed((0, grunt(r, j(r, 118), j(r, 0.24), 0.6), 1.0), *[(r.uniform(0.0, 0.09), hiss(r, 0.04, j(r, 1300), j(r, 3800), 95), 0.5) for _ in range(3)]),
    "wolf_hurt": lambda r: mixed((0, grunt(r, j(r, 395), j(r, 0.2), 0.15, 0.6, ((900, 300, 1.0), (1900, 400, 0.6), (3100, 500, 0.2))), 1.0), (0, growl(r, j(r, 120), 0.16, 0.6), 0.3)),
    "brute_hurt": lambda r: mixed((0, grunt(r, j(r, 66), j(r, 0.42), 0.55, 0.25, ((430, 130, 1.0), (820, 180, 0.6), (2100, 400, 0.15))), 1.0), (0, growl(r, j(r, 50), 0.4, 0.5), 0.45)),
    "draugr_wake": lambda r: growl(r, 74, 0.85),
    "swipe": lambda r: whoosh(r, 0.16, j(r, 350), j(r, 1700)),
    "bow_draw": lambda r: mixed(*[(i * 0.045 + r.uniform(0, 0.015), hiss(r, 0.05, 500 + 90 * i, 1800 + 200 * i, 70), 0.5 + 0.06 * i) for i in range(10)]),
    "bow_shoot": lambda r: mixed((0, pluck(note(-7) * j(r, 1.0), 0.3, 0.8), 0.9), (0, hiss(r, 0.06, j(r, 900), j(r, 4500), j(r, 60)), 0.9), (0.02, whoosh(r, 0.25, j(r, 900), j(r, 4200)), 0.6)),
    "arrow_hit": lambda r: mixed((0, drum(r, j(r, 160), 0.12, 0.5), 0.9), (0, hiss(r, 0.07, j(r, 700), j(r, 3500), j(r, 60)), 0.8)),
    "hurt": lambda r: mixed((0, drum(r, 80, 0.3, 0.6), 1.0), (0.02, growl(r, 150, 0.26, 0.3), 0.6)),
    "heartbeat": lambda r: mixed((0, drum(r, 58, 0.3, 0.15), 1.0), (0, sweep(210, 120, 0.12, 14) * np.exp(-seconds(0.12) * 26), 0.7), (0.17, drum(r, 50, 0.35, 0.1), 0.75), (0.17, sweep(180, 105, 0.12, 14) * np.exp(-seconds(0.12) * 26), 0.5)),
    "death": lambda r: mixed((0, drum(r, 38, 2.4, 0.3), 1.2), (0.1, choir(r, note(-12), 1.2, 0.1, 1.6), 0.12), (0.1, choir(r, note(-11), 1.2, 0.1, 1.6), 0.12)),
    # The ground tears open and something under it breathes in; it slams shut; and her horn, far down, under the words.
    "hel_opens": lambda r: mixed((0, drum(r, 34, 1.4, 0.7), 1.0), (0, hiss(r, 1.1, 90, 900, 3.2), 2.4), (0.1, choir(r, note(-13), 1.3, 0.5, 0.9), 0.16), (0.1, choir(r, note(-7), 1.3, 0.6, 0.9), 0.1),
                                 *[(r.uniform(0, 0.5), hiss(r, 0.06, j(r, 700), j(r, 3000), 60), 1.3) for _ in range(12)]),
    "hel_shuts": lambda r: mixed((0, drum(r, 30, 1.8, 0.9), 1.5), (0, hiss(r, 0.5, 120, 1600, 9), 3.0), *[(r.uniform(0.05, 0.4), hiss(r, 0.05, 900, 3600, 70), 0.8) for _ in range(8)]),
    "hel_takes": lambda r: mixed((0, drum(r, 36, 3.0, 0.2), 1.1), (0, horn(r, note(-24), 2.6), 0.42), (0.05, horn(r, note(-17), 2.4), 0.2), (0.1, choir(r, note(-12), 2.4, 0.5, 1.6), 0.1), (0.1, choir(r, note(-11), 2.4, 0.5, 1.6), 0.09)),
    # Light and voices from above, her hands closing on his wrists, one beat of great wings, and the horns of Valhalla.
    "valkyrie_comes": lambda r: mixed(*[(i * 0.12, choir(r, note(n), 1.7, 0.9, 1.2, ((640, 120, 1.0), (1150, 160, 0.6), (2700, 350, 0.14))), 0.12) for i, n in enumerate((0, 7, 12, 16))],
                                      *[(0.15 + i * 0.13, pluck(note(n), 2.0, 1.2), 0.5) for i, n in enumerate((12, 16, 19, 24, 28, 31))]),
    "valkyrie_grips": lambda r: mixed((0, ring([1174, 1480, 1760, 2349], 1.4, 3.0), 0.5), (0, drum(r, 90, 0.4, 0.4), 0.5)),
    "valkyrie_wing": lambda r: mixed((0, whoosh(r, 0.55, 90, 900), 2.2), (0.02, whoosh(r, 0.4, 700, 3200), 0.5), (0.1, drum(r, 44, 0.6, 0.1), 0.5)),
    "valkyrie_takes": lambda r: mixed((0, drum(r, 44, 2.0, 0.3), 1.0), (0, horn(r, note(-12), 2.8), 0.5), (0.05, horn(r, note(-5), 2.6), 0.4), (0.3, horn(r, note(4), 2.3), 0.3), (0.55, horn(r, note(12), 2.0), 0.22),
                                      *[(0.1, choir(r, note(n), 2.6, 0.6, 1.6, ((640, 120, 1.0), (1150, 160, 0.6), (2700, 350, 0.14))), 0.08) for n in (0, 7, 12, 16)]),
    "explode": lambda r: mixed((0, drum(r, 58, 0.6, 0.8), 0.9), (0, hiss(r, 0.55, 200, 2600, 8), 2.6)),
    "step": lambda r: mixed((0, hiss(r, 0.09, 180, 1300, 48), 1.0), (0.03, hiss(r, 0.06, 1500, 4500, 60), 0.2)),
    "rattle": lambda r: mixed(*[(i * 0.07, mixed((0, hiss(r, 0.07, 300, 2200, 45), 1.2), (0, drum(r, 150, 0.12, 0.5), 0.5)), 0.4 + 0.12 * i) for i in range(6)]),
    "chest": lambda r: mixed((0, hiss(r, 0.12, 200, 1200, 35), 1.2), (0.05, growl(r, 210, 0.35, 0.1), 0.25), (0.3, arpeggio((12, 15, 19, 24), 0.07, 1.4), 0.6)),
    "drop_rare": lambda r: mixed((0, ring([1174, 1760, 2637, 3520], 1.8, 2.6), 0.5), (0.09, ring([1568, 2349, 3136], 1.7, 2.8), 0.5), (0, drum(r, 60, 0.5, 0.1), 0.4)),
    # The rare drop's two strikes an octave deeper, a third above them, a heavier thud under it, and it rings longer.
    "drop_mythic": lambda r: mixed((0, ring([587, 1174, 1760, 2637, 3520], 2.6, 1.8), 0.5), (0.09, ring([784, 1568, 2349, 3136], 2.5, 2.0), 0.5),
                                   (0.24, ring([2349, 3520, 4698], 2.2, 2.3), 0.35), (0, drum(r, 42, 0.9, 0.3), 0.9)),
    # A boss is down: a horn's rising call over a held chord, a moment after his fall has rung.
    "victory": lambda r: mixed((0.35, horn(r, note(-12), 0.45), 0.8), (0.8, horn(r, note(-5), 0.45), 0.9), (1.25, horn(r, note(0), 1.8), 1.0),
                               *[(1.25, choir(r, note(n), 2.2, 0.08, 1.2), 0.35) for n in (-12, -5, 0, 4)]),
    "pickup": lambda r: arpeggio((24, 31), 0.05, 0.35),
    "pickup_rare": lambda r: arpeggio((12, 19, 24, 27, 31), 0.075, 1.6, 2.2),
    "heal": lambda r: mixed((0, sweep(300, 620, 0.35, 9) * np.sin(np.pi * seconds(0.35) / 0.35), 0.6), (0.05, ring([880, 1318], 0.5, 8), 0.3)),
    "portal": lambda r: mixed((0, whoosh(r, 1.6, 200, 1400), 0.6), *[(i * 0.13, choir(r, note(n), 0.9, 0.3, 0.8), 0.09) for i, n in enumerate((0, 7, 12, 14))]),
    "portal_enter": lambda r: mixed((0, whoosh(r, 0.9, 300, 3800), 0.9), (0, sweep(90, 520, 0.9, 1.4) * np.sin(np.pi * seconds(0.9) / 0.9), 0.5)),
    "bloat_swell": lambda r: mixed((0, sweep(70, 210, 1.0, 1.5) * np.sin(np.pi * seconds(1.0)) , 0.7), (0, hiss(r, 1.0, 400, 2200, 1), 0.35)),
    "bloat_burst": lambda r: mixed((0, drum(r, 58, 0.7, 0.6), 1.1), (0, hiss(r, 0.5, 250, 1900, 9), 2.0), (0.03, hiss(r, 0.35, 1500, 5000, 16), 0.7)),
    "last_stand": lambda r: mixed((0, drum(r, 44, 1.2, 0.5), 1.1), (0, choir(r, note(0), 1.6, 0.05, 1.3), 0.3), (0, choir(r, note(7), 1.6, 0.05, 1.3), 0.25), (0.05, ring([587, 880, 1318], 1.4, 3), 0.4)),
    "axe_spin": lambda r: whoosh(r, 0.3, 180, 900),
    "axe_catch": lambda r: mixed((0, drum(r, 90, 0.3, 0.4), 1.0), (0, ring([620, 1130, 1870], 0.5, 9), 0.3)),
    "block": lambda r: mixed((0, ring((620, 930, 1480), 0.3, 16), 0.8), (0, hiss(r, 0.08, 1500, 6000, 60), 0.7)),
    "chant": lambda r: mixed((0, choir(r, note(-12), 1.4, 0.15, 0.9), 0.5), (0, choir(r, note(-5), 1.4, 0.15, 0.9), 0.35), (0.3, choir(r, note(-9), 1.0, 0.1, 0.7), 0.3)),
    "wolf_growl": lambda r: mixed((0, growl(r, 92, 0.6, 0.9), 0.9), (0.03, growl(r, 141, 0.5, 0.7), 0.5), (0.42, growl(r, 210, 0.22, 0.4), 0.8)),
    "hex": lambda r: mixed((0, bowed(r, note(-5), 0.5, 0.05), 0.5), (0, bowed(r, note(1), 0.5, 0.05), 0.4), (0, ring([410, 733, 1211], 0.6, 8), 0.3)),
    "blink": lambda r: mixed((0, whoosh(r, 0.45, 300, 5200), 0.8), (0.1, sweep(700, 140, 0.4, 5) * np.exp(-seconds(0.4) * 7), 0.5), (0.05, ring([987, 1480], 0.6, 7), 0.25)),
    "crit": lambda r: mixed((0, ring([1870, 2810, 4150], 0.3, 15), 0.7), (0, hiss(r, 0.08, 2600, 9000, 60), 1.3), (0, sweep(340, 62, 0.16, 28) * np.exp(-seconds(0.16) * 20), 1.1)),
    "thunder": lambda r: mixed((0, hiss(r, 0.1, 1800, 9000, 45), 1.7), (0.015, hiss(r, 0.8, 60, 950, 5), 1.5), (0, sweep(1100, 70, 0.45, 10) * np.exp(-seconds(0.45) * 9), 0.5), (0.03, drum(r, 44, 0.7, 0.3), 0.5)),
    "boss_roar": lambda r: mixed((0, growl(r, 52, 1.9, 0.8), 1.0), (0, growl(r, 78, 1.7, 0.6), 0.6), (0, drum(r, 36, 1.6, 0.2), 0.6)),
    "boss_fall": lambda r: mixed((0, drum(r, 32, 2.0, 0.5), 1.3), (0, hiss(r, 1.2, 150, 1800, 4), 2.2), (0.05, choir(r, note(-12), 2.0, 0.08, 1.7), 0.2), (0.05, choir(r, note(-5), 2.0, 0.08, 1.7), 0.17), (0.05, choir(r, note(0), 2.0, 0.08, 1.7), 0.15), (0.1, ring([1174, 1760, 2637], 1.8, 2.4), 0.35)),
    "boss_slam": lambda r: mixed((0, drum(r, 34, 1.5, 0.6), 1.2), (0, sweep(330, 95, 0.6, 9) * np.exp(-seconds(0.6) * 6), 0.9), (0, hiss(r, 1.1, 150, 1100, 5), 3.4), (0.04, hiss(r, 0.5, 1200, 4000, 12), 1.0)),
    "streak": lambda r: mixed((0, drum(r, 70, 0.7, 0.4), 0.9), (0, bowed(r, note(-12), 0.9, 0.05) * np.exp(-seconds(1.25) * 4), 0.7), (0.04, arpeggio((0, 7, 12), 0.05, 0.7), 0.6)),
    "land": lambda r: mixed((0, drum(r, 58, 0.6, 0.35), 1.0), (0, hiss(r, 0.4, 200, 1800, 14), 1.2)),
    "dodge": lambda r: mixed((0, whoosh(r, 0.3, 250, 1500), 1.0), (0.02, whoosh(r, 0.24, 1500, 6000), 0.45), (0, drum(r, 75, 0.2, 0.3), 0.35)),
    "howl": lambda r: mixed((0, growl(r, 128, 0.9, 0.35), 0.9), (0.05, growl(r, 193, 0.8, 0.2), 0.5), (0.1, bowed(r, note(3), 0.7, 0.1), 0.3)),
    "grave": lambda r: mixed((0, hiss(r, 0.6, 120, 900, 6), 1.8), (0, drum(r, 48, 0.5, 0.3), 0.7), *[(r.uniform(0.05, 0.4), hiss(r, 0.06, 800, 3200, 70), 0.9) for _ in range(7)]),
    "ui_move": lambda r: pluck(note(24), 0.12, 0.6),
    "ui_press": lambda r: mixed((0, drum(r, 95, 0.2, 0.4), 0.7), (0, pluck(note(12), 0.35), 0.7)),
    "open": lambda r: mixed((0, whoosh(r, 0.2, 300, 1500), 0.6), (0.1, hiss(r, 0.1, 900, 3500, 50), 0.6)),
    "socket": lambda r: mixed((0, hiss(r, 0.05, 1500, 6000, 80), 1.0), (0.01, ring([1318, 2090, 3270], 0.4, 13), 0.5)),
    "power_up": lambda r: mixed((0, sweep(260, 780, 0.5, 5) * np.sin(np.pi * seconds(0.5) / 0.5), 0.35), (0.08, arpeggio((12, 16, 19, 24), 0.055, 0.9, 1.8), 0.6)),
    "equip": lambda r: mixed((0, hiss(r, 0.1, 400, 2600, 40), 1.0), (0.06, ring([523, 1130, 1720, 2590], 0.6, 9), 0.5), (0, drum(r, 90, 0.25, 0.3), 0.6)),
    "salvage": lambda r: mixed(*[(i * 0.06, ring([r.uniform(700, 1900), r.uniform(2000, 4200)], 0.35, 16), 0.5) for i in range(4)], (0, hiss(r, 0.3, 500, 3000, 14), 0.7)),
    "reroll": lambda r: mixed(*[(at, ring([1046, 2410, 3890], 0.5, 12), 0.6) for at in (0, 0.16, 0.36)], (0.36, arpeggio((12, 17, 19), 0.05, 0.8), 0.6)),
    # The Norns smile: three bright bells climbing, over a breath of voices.
    "norns": lambda r: mixed(*[(i * 0.13, ring([f, f * 2.01, f * 3.02], 1.6, 3.2), 0.5) for i, f in enumerate((1318, 1760, 2637))],
                             (0.1, choir(r, note(12), 1.2, 0.25, 0.9), 0.1), (0.38, arpeggio((24, 28, 31, 36), 0.06, 1.1, 2.2), 0.35)),
    # The quiet road: a long soft breath and one low warm bell.
    "rest": lambda r: mixed((0, whoosh(r, 1.3, 250, 1100), 0.7), (0.25, ring([392, 588, 784], 1.3, 3.5), 0.35),
                            (0.3, sweep(260, 390, 0.8, 3) * np.sin(np.pi * seconds(0.8) / 0.8), 0.18)),
    # Brokk at work: two hammer blows on the anvil, the second ringing out.
    "anvil": lambda r: mixed(*[(at, mixed((0, ring([1240, 2010, 3170, 4460], length, decay), 0.7), (0, hiss(r, 0.05, 1800, 8000, 70), 1.0),
                                          (0, drum(r, 110, 0.18, 0.6), 0.7)), gain) for at, length, decay, gain in ((0, 0.3, 14, 0.8), (0.24, 1.1, 5, 1.0))]),
    # Hel's shrine drinks: a cold low breath falling away, and one glassy bell left hanging.
    "shrine": lambda r: mixed((0, bowed(r, note(-17), 1.1, 0.08), 0.6), (0, sweep(330, 110, 0.9, 4) * np.sin(np.pi * seconds(0.9) / 0.9) ** 2, 0.5),
                              (0.05, whoosh(r, 0.9, 1400, 5200), 0.25), (0.55, ring([932, 1397, 2217], 1.3, 3.0), 0.4)),
    # A fallen hunter's cairn: three stones knocked aside, then a warm rising figure, as of something handed over.
    "cairn": lambda r: mixed(*[(at, mixed((0, drum(r, low, 0.16, 0.7), 1.0), (0, hiss(r, 0.05, 900, 3600, 60), 0.5)), gain)
                               for at, low, gain in ((0, 150, 0.7), (0.13, 120, 0.8), (0.3, 95, 0.9))],
                             (0.5, arpeggio((0, 7, 12, 16), 0.09, 1.3, 1.2), 0.55), (0.5, ring([392, 587, 784], 1.4, 3.0), 0.22)),
    # Cards. One thrown through the air, one slapped on the table, one turned over.
    "card_deal": lambda r: mixed((0, whoosh(r, 0.2, 900, 6500), 1.0), (0.03, whoosh(r, 0.13, 3000, 11000), 0.6)),
    "card_slap": lambda r: mixed((0, hiss(r, 0.09, 700, 9000, 70), 1.5), (0, drum(r, 105, 0.22, 0.7), 1.0), (0.012, hiss(r, 0.14, 250, 1600, 32), 0.9)),
    "card_flip": lambda r: mixed(*[(i * 0.013, hiss(r, 0.035, 1800, 9500, 130), 0.4 + 0.12 * i) for i in range(6)], (0.085, hiss(r, 0.1, 500, 5000, 48), 1.3),
                                 (0.085, pluck(note(12), 0.3), 0.35)),
    # Something is in it: a tremble that climbs and quickens until the card turns.
    "card_charge": lambda r: charge(r, 0.75),
    # What was on it, each greater than the last: three bells; a chord on a drum with voices; and the great one, a blow, a
    # run up two octaves, a choir and a long rain of glitter.
    "card_rare": lambda r: mixed((0, ring([1175, 2350, 3525], 0.9, 5), 0.5), (0.06, arpeggio((12, 19, 24), 0.055, 0.9, 2.0), 0.7)),
    "card_epic": lambda r: mixed((0, drum(r, 62, 0.7, 0.35), 1.0), (0, ring([587, 1175, 1760, 2350], 1.7, 2.6), 0.4), (0.03, arpeggio((12, 16, 19, 24, 28), 0.06, 1.4, 2.2), 0.6),
                                 (0.02, choir(r, note(12), 0.6, 0.12, 0.8), 0.1), (0.25, glitter(r, 1.1, 16), 0.22)),
    "card_legendary": lambda r: mixed((0, drum(r, 44, 1.3, 0.6), 1.5), (0, hiss(r, 0.7, 200, 5000, 7), 0.8), (0, ring([587, 1175, 1760, 2350, 3525], 2.7, 1.6), 0.45),
                                      (0.05, arpeggio((0, 4, 7, 12, 16, 19, 24, 28, 31, 36), 0.055, 1.8, 2.4), 0.75),
                                      (0.04, choir(r, note(0), 1.3, 0.15, 1.2), 0.13), (0.04, choir(r, note(7), 1.3, 0.15, 1.2), 0.1), (0.04, choir(r, note(16), 1.3, 0.2, 1.2), 0.09),
                                      (0.6, ring([1760, 2217, 2637, 3520], 2.0, 2.2), 0.4), (0.3, glitter(r, 2.1, 46), 0.3)),
}
MUSIC = {"title": (title, -19), "dungeon": (dungeon, -23), "dungeon_fight": (dungeon_fight, -21), "boss": (boss, -17)}


def loudness(path):
    """Integrated loudness in LUFS."""
    log = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr
    return float(log.rsplit("I:", 1)[1].split("LUFS")[0])


def encode(signal, target, quality):
    with tempfile.TemporaryDirectory() as folder:
        wav = Path(folder) / "sound.wav"
        wavfile.write(wav, RATE, signal.astype(np.float32))
        # bitexact leaves out random stream numbers, so unchanged sounds give unchanged files.
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-map_metadata", "-1", "-fflags", "+bitexact", "-flags", "+bitexact",
                        "-c:a", "libvorbis", "-q:a", str(quality), target], check=True)


def make(name):
    if name in MUSIC:
        compose, wanted = MUSIC[name]
        signal = compose()
        with tempfile.TemporaryDirectory() as folder:
            wav = Path(folder) / "sound.wav"
            wavfile.write(wav, RATE, signal.astype(np.float32))
            signal = signal * 10 ** ((wanted - loudness(wav)) / 20)
        peak = np.max(np.abs(signal))
        if peak > 0.89:
            signal = np.tanh(signal / peak * 1.4) / np.tanh(1.4) * 0.89
        encode(signal, OUT / "music" / f"{name}.ogg", 4)
    else:
        global JITTER
        # "hit_2" is the second take of "hit": its own dice and its numbers a little off.
        base, _, take = name.rpartition("_")
        varied = base in VARIANTS and take.isdigit()
        JITTER = 0.12 if varied else 0.0
        rng = np.random.default_rng(zlib.crc32(name.encode()))
        signal = fade(EFFECTS[base if varied else name](rng), 0.001, 0.03)
        JITTER = 0.0
        encode(signal / np.max(np.abs(signal)) * 0.8, OUT / "sfx" / f"{name}.ogg", 4)
    return name


if __name__ == "__main__":
    takes = [f"{name}_{take}" for name, count in VARIANTS.items() for take in range(2, count + 1)]
    names = sys.argv[1:] or [*MUSIC, *EFFECTS, *takes]
    with ProcessPoolExecutor(6) as pool:
        for done in pool.map(make, names):
            print("made", done)
