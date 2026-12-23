"""
Alpha v0.5.0 — Sonidos interactivos para puertas y casilleros:
  - door_creak.wav: bisagra metálica abriéndose
  - door_locked.wav: forcejeo / traqueteo metálico de puerta o casillero atascado
  - locker_open.wav: chapa de casillero metálico abriéndose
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
    print(f"[Alpha Audio v0.5] {path}")


def make_door_locked(duration=0.42):
    """Doble clac metálico rápido (forcejeo de puerta o casillero que no abre)."""
    rng = random.Random(701)
    n = int(SR * duration)
    samples = []
    for i in range(n):
        t = i / SR
        e1 = math.exp(-t * 36.0)
        e2 = math.exp(-max(0.0, t - 0.16) * 32.0) if t >= 0.16 else 0.0
        clank = (math.sin(2 * math.pi * 320.0 * t) * 0.4 + math.sin(2 * math.pi * 540.0 * t) * 0.3 + rng.uniform(-0.4, 0.4))
        samples.append(clank * (e1 * 0.8 + e2 * 0.7))
    save_wav("door_locked.wav", samples)


def make_door_creak(duration=0.85):
    """Chirrido oxidado al abrir una puerta del sanatorio."""
    rng = random.Random(702)
    n = int(SR * duration)
    samples = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        env = math.sin(math.pi * (t / duration))
        freq = 280.0 + 180.0 * math.sin(t * 7.5) + 90.0 * (t / duration)
        phase += 2 * math.pi * freq / SR
        creak = (math.sin(phase) * 0.45 + math.sin(phase * 2.13) * 0.25 + rng.uniform(-0.15, 0.15)) * env
        samples.append(creak * 0.65)
    save_wav("door_creak.wav", samples)


def make_locker_open(duration=0.55):
    """Sonido metálico hueco al abrir un casillero."""
    rng = random.Random(703)
    n = int(SR * duration)
    samples = []
    for i in range(n):
        t = i / SR
        latch = math.exp(-t * 50.0) * (math.sin(2 * math.pi * 840.0 * t) * 0.5 + rng.uniform(-0.5, 0.5))
        swing = math.sin(math.pi * min(1.0, t / duration)) * math.sin(2 * math.pi * (210.0 + 90.0 * t) * t) * 0.32
        samples.append((latch * 0.75 + swing) * 0.8)
    save_wav("locker_open.wav", samples)


if __name__ == "__main__":
    make_door_locked()
    make_door_creak()
    make_locker_open()
