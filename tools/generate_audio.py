"""
Alpha — Generador procedural de audio survival horror (.wav 16-bit mono 22050 Hz).
No requiere dependencias externas (usa solo stdlib: math, random, struct, wave).
"""
import math
import os
import random
import struct
import wave

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "assets", "audio"))
os.makedirs(OUT_DIR, exist_ok=True)
SR = 22050


def save_wav(filename, samples):
    path = os.path.join(OUT_DIR, filename)
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        frames = bytearray()
        for s in samples:
            clamped = max(-1.0, min(1.0, s))
            frames.extend(struct.pack("<h", int(clamped * 32767)))
        wf.writeframes(bytes(frames))
    print(f"[Alpha Audio] Exportado: {path} ({len(samples)/SR:.2f}s)")


def make_ambient_drone(duration=6.0):
    rng = random.Random(101)
    n = int(SR * duration)
    samples = []
    lp = 0.0
    for i in range(n):
        t = i / SR
        # Seamless loop with integer cycle counts over 6s
        hum1 = math.sin(2 * math.pi * 48.0 * t) * 0.28
        hum2 = math.sin(2 * math.pi * 51.0 * t) * 0.16
        sub = math.sin(2 * math.pi * 32.0 * t) * 0.22
        lfo = 0.65 + 0.35 * math.sin(2 * math.pi * (1.0 / duration) * t)
        white = rng.uniform(-1.0, 1.0)
        lp = lp * 0.96 + white * 0.04
        samples.append((hum1 + hum2 + sub) * lfo * 0.55 + lp * 0.35)
    save_wav("ambient_drone.wav", samples)


def make_radio_static(duration=2.5):
    rng = random.Random(202)
    n = int(SR * duration)
    samples = []
    prev = 0.0
    for i in range(n):
        t = i / SR
        burst = 0.5 + 0.5 * math.sin(2 * math.pi * 3.6 * t) * math.sin(2 * math.pi * 1.2 * t)
        raw = rng.uniform(-1.0, 1.0)
        # Mild band-pass feel
        hp = raw - prev * 0.65
        prev = raw
        crackle = 0.0
        if rng.random() < 0.015:
            crackle = rng.uniform(-0.9, 0.9)
        samples.append(hp * 0.42 * burst + crackle * 0.35)
    save_wav("radio_static.wav", samples)


def make_flashlight_click(duration=0.09):
    rng = random.Random(303)
    n = int(SR * duration)
    samples = []
    for i in range(n):
        t = i / SR
        env1 = math.exp(-t * 95.0)
        env2 = math.exp(-max(0.0, t - 0.032) * 120.0) if t >= 0.032 else 0.0
        s = (math.sin(2 * math.pi * 1250.0 * t) * 0.5 + rng.uniform(-0.5, 0.5) * 0.5) * env1
        s += (math.sin(2 * math.pi * 1950.0 * t) * 0.4 + rng.uniform(-0.4, 0.4) * 0.4) * env2
        samples.append(s * 0.8)
    save_wav("flashlight_click.wav", samples)


def make_footstep(duration=0.18):
    rng = random.Random(404)
    n = int(SR * duration)
    samples = []
    lp = 0.0
    for i in range(n):
        t = i / SR
        env = math.exp(-t * 28.0)
        thud = math.sin(2 * math.pi * (110.0 - 45.0 * t) * t) * env
        scuff = rng.uniform(-1.0, 1.0) * math.exp(-t * 40.0)
        lp = lp * 0.72 + scuff * 0.28
        samples.append((thud * 0.55 + lp * 0.45) * 0.75)
    save_wav("footstep.wav", samples)


def make_key_pickup(duration=0.9):
    n = int(SR * duration)
    samples = []
    for i in range(n):
        t = i / SR
        env = math.exp(-t * 3.8)
        s = (
            math.sin(2 * math.pi * 587.33 * t) * 0.35
            + math.sin(2 * math.pi * 880.0 * t) * 0.25
            + math.sin(2 * math.pi * 1174.66 * t) * 0.15
        ) * env
        samples.append(s * 0.7)
    save_wav("key_pickup.wav", samples)


def make_siren_distant(duration=4.0):
    n = int(SR * duration)
    samples = []
    for i in range(n):
        t = i / SR
        env = math.sin(math.pi * (t / duration))
        freq = 165.0 + 38.0 * math.sin(math.pi * (t / duration))
        s = (
            math.sin(2 * math.pi * freq * t) * 0.45
            + math.sin(2 * math.pi * (freq * 1.498) * t) * 0.22
            + math.sin(2 * math.pi * (freq * 0.5) * t) * 0.25
        )
        samples.append(s * env * 0.45)
    save_wav("siren_distant.wav", samples)


if __name__ == "__main__":
    make_ambient_drone()
    make_radio_static()
    make_flashlight_click()
    make_footstep()
    make_key_pickup()
    make_siren_distant()
    print("[Alpha Audio] Todos los sonidos generados con éxito.")
