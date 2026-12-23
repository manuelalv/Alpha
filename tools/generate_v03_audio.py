"""
Alpha v0.3.0 — Sonidos adicionales de terror psicológico sutil (sin jumpscares baratos):
  - room_silence.wav: aire silencioso y opresivo para el despertar en la cama
  - distant_thud.wav: golpe metálico lejano y amortiguado en otro pasillo
  - water_drip.wav: gota de agua con eco en pasillo húmedo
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


def make_room_silence(duration=5.0):
    rng = random.Random(501)
    n = int(SR * duration)
    samples = []
    lp = 0.0
    for i in range(n):
        t = i / SR
        sub = math.sin(2 * math.pi * 38.0 * t) * 0.14
        breath = 0.5 + 0.5 * math.sin(2 * math.pi * (1.0 / duration) * t)
        lp = lp * 0.985 + rng.uniform(-1.0, 1.0) * 0.015
        samples.append((sub + lp * 0.85) * (0.45 + 0.35 * breath))
    save_wav("room_silence.wav", samples)


def make_distant_thud(duration=2.4):
    rng = random.Random(602)
    n = int(SR * duration)
    samples = []
    lp = 0.0
    for i in range(n):
        t = i / SR
        # Golpe profundo amortiguado + resonancia metálica lejana
        env = math.exp(-t * 2.4)
        thud = math.sin(2 * math.pi * (56.0 - 14.0 * min(t, 1.0)) * t) * env * 0.55
        clang = math.sin(2 * math.pi * 142.0 * t) * math.exp(-t * 3.8) * 0.22
        clang2 = math.sin(2 * math.pi * 219.0 * t) * math.exp(-t * 5.2) * 0.14
        lp = lp * 0.90 + rng.uniform(-1.0, 1.0) * 0.10
        samples.append((thud + clang + clang2 + lp * env * 0.25) * 0.8)
    save_wav("distant_thud.wav", samples)


def make_water_drip(duration=0.45):
    n = int(SR * duration)
    samples = []
    for i in range(n):
        t = i / SR
        # Pitch sweep ascendente clásico de gota + pequeño eco
        f1 = 780.0 + 920.0 * min(t * 14.0, 1.0)
        s1 = math.sin(2 * math.pi * f1 * t) * math.exp(-t * 26.0) * 0.55
        t2 = max(0.0, t - 0.16)
        s2 = math.sin(2 * math.pi * 1350.0 * t2) * math.exp(-t2 * 30.0) * 0.22 if t >= 0.16 else 0.0
        samples.append(s1 + s2)
    save_wav("water_drip.wav", samples)


if __name__ == "__main__":
    make_room_silence()
    make_distant_thud()
    make_water_drip()
    print("[Alpha Audio v0.3.0] Sonidos psicológicos generados.")
