"""Sinh hieu ung am thanh (SFX) cho Primal Lands bang tong hop tin hieu.

Khong dung asset ngoai -> khong lo ban quyen, dung duoc thuong mai.
Chay:  python tools/gen_sfx.py
"""

import os
import wave

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "src", "assets")
rng = np.random.default_rng(1337)


def write_wav(name, samples, sr=SR):
    """samples: float -1..1"""
    s = np.clip(samples, -1.0, 1.0)
    data = (s * 32767.0).astype("<i2")
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(data.tobytes())
    print("  ->", name, "%.2fs" % (len(s) / sr))


def t_axis(dur):
    return np.linspace(0, dur, int(SR * dur), endpoint=False)


def env_decay(n, tau):
    return np.exp(-np.arange(n) / (SR * tau))


def lowpass(x, cutoff):
    """Mot cuc RC low-pass don gian."""
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def norm(x, peak=0.85):
    m = np.max(np.abs(x))
    return x if m < 1e-9 else x / m * peak


# --- SFX ---------------------------------------------------------------------

def sfx_chop():
    """Riu chem vao go: thump tram + tieng tac kho + dut gay."""
    dur = 0.22
    t = t_axis(dur)
    n = len(t)
    # than tram
    body = np.sin(2 * np.pi * 118 * t) * env_decay(n, 0.045)
    body += 0.5 * np.sin(2 * np.pi * 74 * t) * env_decay(n, 0.07)
    # tieng tac: noise loc bang
    burst = rng.normal(0, 1, n) * env_decay(n, 0.012)
    burst = lowpass(burst, 2600)
    # dut gay nho
    crack = np.zeros(n)
    for pos in (0.03, 0.075):
        i = int(pos * SR)
        L = int(0.02 * SR)
        if i + L < n:
            crack[i:i + L] += rng.normal(0, 1, L) * np.linspace(1, 0, L) ** 2 * 0.6
    mix = 0.9 * body + 1.1 * burst + 0.5 * crack
    return norm(mix)


def sfx_hit():
    dur = 0.13
    t = t_axis(dur)
    n = len(t)
    body = np.sin(2 * np.pi * 190 * t) * env_decay(n, 0.03)
    body += 0.6 * np.sin(2 * np.pi * 95 * t) * env_decay(n, 0.05)
    noise = lowpass(rng.normal(0, 1, n), 1800) * env_decay(n, 0.02)
    return norm(0.8 * body + 0.7 * noise)


def sfx_pickup():
    """2 not di len, ngan va gon."""
    dur = 0.14
    t = t_axis(dur)
    n = len(t)
    out = np.zeros(n)
    for start, freq in ((0.0, 880.0), (0.055, 1320.0)):
        i = int(start * SR)
        seg = n - i
        if seg <= 0:
            continue
        tt = np.arange(seg) / SR
        out[i:] += np.sin(2 * np.pi * freq * tt) * np.exp(-tt / 0.045) * 0.5
    return norm(out, 0.6)


def sfx_craft():
    """Arpeggio 3 not -> cam giac 'che tao xong'."""
    dur = 0.45
    t = t_axis(dur)
    n = len(t)
    out = np.zeros(n)
    for start, freq in ((0.0, 523.25), (0.09, 659.25), (0.18, 783.99)):
        i = int(start * SR)
        seg = n - i
        tt = np.arange(seg) / SR
        # them hai hoa am de day tieng
        wave_ = np.sin(2 * np.pi * freq * tt) + 0.35 * np.sin(2 * np.pi * freq * 2 * tt)
        out[i:] += wave_ * np.exp(-tt / 0.16) * 0.45
    return norm(out, 0.7)


def sfx_eat():
    dur = 0.30
    t = t_axis(dur)
    n = len(t)
    noise = rng.normal(0, 1, n)
    noise = highpass(lowpass(noise, 3000), 400)
    # nhai: 3 nhip
    chew = (np.sin(2 * np.pi * 9 * t) > 0).astype(float)
    chew = lowpass(chew, 40)
    out = noise * chew * env_decay(n, 0.12)
    return norm(out, 0.55)


def sfx_ui():
    dur = 0.06
    t = t_axis(dur)
    return norm(np.sin(2 * np.pi * 1500 * t) * env_decay(len(t), 0.008), 0.35)


def sfx_hurt():
    dur = 0.25
    t = t_axis(dur)
    n = len(t)
    f = 330 * np.exp(-t / 0.12) + 90
    ph = 2 * np.pi * np.cumsum(f) / SR
    out = np.sin(ph) * env_decay(n, 0.08)
    out += 0.3 * lowpass(rng.normal(0, 1, n), 900) * env_decay(n, 0.04)
    return norm(out, 0.7)


def sfx_fire_loop():
    """Tieng lua chay: brown noise + pop ngau nhien, loop 3s."""
    dur = 3.0
    n = int(SR * dur)
    base = rng.normal(0, 1, n)
    base = lowpass(base, 700) * 0.5 + lowpass(base, 160) * 0.5
    # pop
    pops = np.zeros(n)
    for _ in range(70):
        i = rng.integers(0, n - 400)
        L = int(rng.integers(80, 380))
        pops[i:i + L] += rng.normal(0, 1, L) * np.linspace(1, 0, L) ** 2 * rng.uniform(0.2, 0.9)
    out = base * 0.55 + highpass(pops, 600) * 0.8
    # crossfade dau/cuoi de loop lien mach
    fade = int(0.12 * SR)
    out[:fade] *= np.linspace(0, 1, fade)
    out[-fade:] *= np.linspace(1, 0, fade)
    return norm(out, 0.5)


def sfx_wind_loop():
    """Gio dem: noise rat tram, loop 5s."""
    dur = 5.0
    n = int(SR * dur)
    x = rng.normal(0, 1, n)
    x = lowpass(x, 260)
    # dao dong bien do cham
    t = np.arange(n) / SR
    mod = 0.55 + 0.45 * np.sin(2 * np.pi * 0.13 * t) * np.sin(2 * np.pi * 0.07 * t + 1.1)
    out = x * mod
    fade = int(0.5 * SR)
    out[:fade] *= np.linspace(0, 1, fade)
    out[-fade:] *= np.linspace(1, 0, fade)
    return norm(out, 0.4)


if __name__ == "__main__":
    print("Dang sinh SFX...")
    write_wav("sfx_chop.wav", sfx_chop())
    write_wav("sfx_hit.wav", sfx_hit())
    write_wav("sfx_pickup.wav", sfx_pickup())
    write_wav("sfx_craft.wav", sfx_craft())
    write_wav("sfx_eat.wav", sfx_eat())
    write_wav("sfx_ui.wav", sfx_ui())
    write_wav("sfx_hurt.wav", sfx_hurt())
    write_wav("sfx_fire_loop.wav", sfx_fire_loop())
    write_wav("sfx_wind_loop.wav", sfx_wind_loop())
    print("Xong.")
