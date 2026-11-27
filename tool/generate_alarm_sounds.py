"""Generates the royalty-free alarm tones bundled with the app.

Run:  python3 tool/generate_alarm_sounds.py
Writes WAV files to assets/sounds/ and android/app/src/main/res/raw/.
Every tone is designed to loop seamlessly.
"""
import math, os, struct, wave

RATE = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIRS = [os.path.join(ROOT, "assets", "sounds"),
            os.path.join(ROOT, "android", "app", "src", "main", "res", "raw")]


def square(phase):
    # soft-clipped square: loud but less harsh than a pure square
    return math.tanh(4 * math.sin(phase))


def siren(seconds=4.0):
    """Rising/falling wail (classic emergency siren)."""
    out, phase = [], 0.0
    for i in range(int(RATE * seconds)):
        t = i / RATE
        f = 650 + 550 * (0.5 - 0.5 * math.cos(2 * math.pi * t / seconds * 2))
        phase += 2 * math.pi * f / RATE
        out.append(0.9 * square(phase))
    return out


def emergency(seconds=2.0):
    """Fast two-tone hi-lo alert."""
    out, phase = [], 0.0
    for i in range(int(RATE * seconds)):
        t = i / RATE
        f = 960 if int(t * 4) % 2 == 0 else 770
        phase += 2 * math.pi * f / RATE
        out.append(0.9 * square(phase))
    return out


def beacon(seconds=2.0):
    """Urgent triple beep then pause."""
    out = []
    for i in range(int(RATE * seconds)):
        t = i / RATE
        slot = t % 1.0
        on = any(s <= slot < s + 0.12 for s in (0.0, 0.18, 0.36))
        env = 1.0 if on else 0.0
        out.append(0.95 * env * square(2 * math.pi * 2200 * t))
    return out


def klaxon(seconds=2.0):
    """Harsh industrial horn (buzzing pulses)."""
    out = []
    for i in range(int(RATE * seconds)):
        t = i / RATE
        on = (t % 1.0) < 0.7
        tone = 0.5 * square(2 * math.pi * 420 * t) + 0.5 * square(2 * math.pi * 525 * t)
        out.append(0.9 * tone if on else 0.0)
    return out


def write(name, samples):
    # 4 ms fades at edges to avoid clicks at loop boundaries
    fade = int(RATE * 0.004)
    for k in range(fade):
        g = k / fade
        samples[k] *= g
        samples[-1 - k] *= g
    data = b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32000)) for s in samples)
    for d in OUT_DIRS:
        os.makedirs(d, exist_ok=True)
        with wave.open(os.path.join(d, f"{name}.wav"), "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(data)


if __name__ == "__main__":
    for name, fn in [("alarm_siren", siren), ("alarm_emergency", emergency),
                     ("alarm_beacon", beacon), ("alarm_klaxon", klaxon)]:
        write(name, fn())
        print("wrote", name)
