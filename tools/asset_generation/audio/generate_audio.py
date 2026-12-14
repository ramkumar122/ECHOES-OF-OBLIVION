#!/usr/bin/env python3
"""Synthesizes every ART-4 audio file (stdlib only, fixed seeds, deterministic).
Usage: python3 tools/asset_generation/audio/generate_audio.py [project_root]
SFX -> assets/audio/sfx/*.wav (44.1k mono 16-bit). Music/ambience -> WAV in a temp dir
-> assets/audio/{music,ambience}/*.ogg via ffmpeg (-c:a vorbis -strict -2)."""
import math, os, random, struct, subprocess, sys, tempfile, wave, zlib

ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.abspath(os.path.join(os.path.dirname(__file__), "../../.."))
OUT = os.path.join(ROOT, "assets/audio")
SR = 44100   # sfx
MR = 32000   # music + ambience
TAU = 2 * math.pi

def rng_for(name): return random.Random(zlib.crc32(name.encode()))

# ---- primitives (all take/return lists of floats) ----
def sweep(f0, f1, dur, sr=SR, harm=(1.0,)):
    n = int(dur * sr); ph = 0.0; out = []
    for i in range(n):
        f = f0 + (f1 - f0) * i / max(n - 1, 1)
        ph += TAU * f / sr
        out.append(sum(a * math.sin(ph * (k + 1)) for k, a in enumerate(harm)))
    return out
def tone(f, dur, sr=SR, harm=(1.0,)): return sweep(f, f, dur, sr, harm)
def noise(dur, rng, sr=SR): return [rng.uniform(-1, 1) for _ in range(int(dur * sr))]
def lp(x, fc, sr=SR):
    a = 1 - math.exp(-TAU * fc / sr); y = 0.0; o = []
    for v in x: y += a * (v - y); o.append(y)
    return o
def hp(x, fc, sr=SR): return [a - b for a, b in zip(x, lp(x, fc, sr))]
def circ(fn, x): n = len(x); return fn(x + x)[n:]   # filter without a loop seam
def env(x, atk=0.002, decay=0.0, rel=0.004, sr=SR):
    n = len(x); a = max(int(atk * sr), 1); r = max(int(rel * sr), 1)
    return [v * min(i / a, 1.0) * min((n - i) / r, 1.0) * math.exp(-decay * i / sr) for i, v in enumerate(x)]
def curve(x, fn, sr=SR): return [v * fn(i / sr) for i, v in enumerate(x)]
def add(dst, src, at=0.0, g=1.0, sr=SR, wrap=False):
    s = int(at * sr); n = len(dst)
    for i, v in enumerate(src):
        j = s + i
        if wrap: dst[j % n] += v * g
        elif j < n: dst[j] += v * g
        else: break
def mix(dur, parts, sr=SR):
    out = [0.0] * int(dur * sr)
    for p in parts: add(out, p[0], p[1] if len(p) > 1 else 0.0, p[2] if len(p) > 2 else 1.0, sr)
    return out
def norm(x, peak):
    m = max(abs(v) for v in x) or 1.0
    return [v * peak / m for v in x]
def soft(x): return [math.tanh(v * 1.2) for v in x]
def thump(f0=110, f1=40, dur=0.3, decay=14): return env(sweep(f0, f1, dur), 0.002, decay)

def write_wav(path, x, sr):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 32767)) for v in x))

# ---- SFX ----
def sfx_recipes():
    R = {}
    def step(seed):
        r = rng_for("step%d" % seed)
        f = 380 + seed * 70
        return mix(0.22, [(env(lp(noise(0.2, r), f), 0.003, 24), 0, 1.0), (thump(90 - seed * 6, 45, 0.15, 30), 0, 0.8)])
    for i in range(1, 5): R["footstep_%02d" % i] = (lambda i=i: step(i), 0.5)
    r = lambda n: rng_for(n)
    R["land"] = (lambda: mix(0.45, [(thump(100, 38, 0.4, 9), 0, 1.0), (env(lp(noise(0.3, r("land")), 600), 0.002, 14), 0, 0.7)]), 0.7)
    R["pistol_fire"] = (lambda: mix(0.4, [(env(lp(noise(0.15, r("pf")), 4500), 0.001, 28), 0, 0.8), (env(sweep(1100, 140, 0.3, harm=(1, .3)), 0.001, 12), 0, 0.8), (thump(120, 50, 0.2, 18), 0, 0.5)]), 0.75)
    def reload():
        c = lambda n: env(hp(noise(0.03, r(n)), 1500), 0.0005, 90)
        return mix(1.1, [(c("rl1"), 0.05, 0.9), (env(sweep(300, 800, 0.5), 0.1, 2.0, 0.2), 0.2, 0.2), (c("rl2"), 0.8, 1.0), (thump(150, 80, 0.1, 40), 0.82, 0.6)])
    R["pistol_reload"] = (reload, 0.6)
    R["pistol_empty"] = (lambda: mix(0.12, [(env(hp(noise(0.03, r("pe")), 1800), 0.0005, 80), 0, 1.0), (env(tone(240, 0.08), 0.001, 50), 0, 0.4)]), 0.5)
    R["hit_confirm"] = (lambda: env(add_ret(tone(1320, 0.09), tone(880, 0.09)), 0.001, 30), 0.5)
    R["player_hurt"] = (lambda: mix(0.35, [(env(lp(noise(0.3, r("ph")), 900), 0.003, 9), 0, 0.8), (env(sweep(220, 90, 0.3, harm=(1, .4)), 0.003, 8), 0, 0.8)]), 0.7)
    R["player_death"] = (lambda: mix(1.4, [(env(sweep(200, 35, 1.2, harm=(1, .3)), 0.01, 2.5, 0.3), 0, 1.0), (env(lp(noise(1.0, r("pd")), 400), 0.05, 3), 0.05, 0.6)]), 0.7)
    R["takedown"] = (lambda: mix(0.6, [(thump(130, 45, 0.3, 12), 0.15, 1.0), (env(hp(lp(noise(0.3, r("td")), 3000), 600), 0.08, 8), 0, 0.6)]), 0.7)
    R["pickup"] = (lambda: mix(0.4, [(env(tone(660, 0.2), 0.004, 12), 0, 0.7), (env(tone(990, 0.25), 0.004, 10), 0.08, 0.7)]), 0.5)
    R["terminal_beep"] = (lambda: mix(0.3, [(env(tone(1040, 0.08), 0.004, 10), 0, 0.7), (env(tone(1040, 0.08), 0.004, 10), 0.14, 0.7)]), 0.4)
    R["readable_open"] = (lambda: env(hp(lp(noise(0.25, r("ro")), 4000), 800), 0.06, 8, 0.05), 0.4)
    R["keypad_press"] = (lambda: env(tone(1250, 0.05, harm=(1, .3)), 0.001, 55), 0.45)
    R["keypad_ok"] = (lambda: mix(0.5, [(env(tone(f, 0.18), 0.004, 12), t, 0.6) for f, t in ((660, 0), (880, 0.1), (1320, 0.2))]), 0.5)
    R["keypad_error"] = (lambda: mix(0.5, [(env(lp(tone(150, 0.18, harm=(1, .5, .3)), 700), 0.004, 3), t, 0.8) for t in (0, 0.24)]), 0.55)
    R["door_open"] = (lambda: mix(1.0, [(env(lp(noise(0.7, r("do")), 2500), 0.1, 3, 0.2), 0, 0.5), (env(sweep(70, 110, 0.8), 0.1, 2, 0.15), 0, 0.7), (thump(120, 60, 0.1, 40), 0.02, 0.5)]), 0.6)
    R["blast_door_close"] = (lambda: mix(1.8, [(env(lp(noise(1.2, r("bd")), 500), 0.2, 1.5, 0.3), 0, 0.6), (env(sweep(55, 45, 1.2, harm=(1, .5)), 0.1, 0.5, 0.2), 0, 0.5), (thump(90, 28, 0.6, 7), 1.15, 1.2), (env(tone(180, 0.4, harm=(1, .6, .4)), 0.001, 8), 1.15, 0.2)]), 0.8)
    R["vault_door_open"] = (lambda: mix(3.0, [(env(lp(noise(2.6, r("vd")), 350), 0.5, 0.6, 0.5), 0, 0.8), (env(sweep(40, 65, 2.6, harm=(1, .5)), 0.4, 0.4, 0.5), 0, 0.6), (thump(100, 40, 0.4, 10), 0.3, 0.8), (thump(90, 38, 0.4, 10), 1.6, 0.8), (env(hp(noise(1.0, r("vd2")), 3000), 0.1, 3, 0.4), 2.0, 0.15)]), 0.75)
    R["breaker_on"] = (lambda: mix(1.2, [(thump(140, 60, 0.2, 16), 0, 1.0), (env(sweep(50, 120, 0.9, harm=(1, .5)), 0.2, 1.5, 0.3), 0.1, 0.5), (env(hp(noise(0.12, r("bo")), 2500), 0.001, 30), 0.02, 0.4)]), 0.7)
    R["lift_loop"] = (lambda: mix(2.0, [(tone(70, 2.0, harm=(1, .5, .25)), 0, 0.7), (tone(141, 2.0), 0, 0.2), (circ(lambda x: lp(x, 300), noise(2.0, r("ll"))), 0, 0.8)]), 0.45)
    R["lift_stop"] = (lambda: mix(1.0, [(env(sweep(70, 25, 0.9, harm=(1, .5)), 0.01, 3, 0.2), 0, 0.8), (thump(110, 50, 0.2, 20), 0.5, 0.8)]), 0.65)
    R["pod_hiss"] = (lambda: env(hp(noise(1.8, r("hiss")), 2500), 0.12, 2, 0.6), 0.4)
    R["drone_hum_loop"] = (lambda: mix(1.0, [(tone(220, 1.0, harm=(1, .4, .2)), 0, 0.6), (tone(331, 1.0), 0, 0.25)]), 0.3)
    R["drone_alert"] = (lambda: mix(0.6, [(env(tone(f, 0.12, harm=(1, .3)), 0.004, 8), t, 0.7) for f, t in ((700, 0), (940, 0.16), (1180, 0.32))]), 0.5)
    R["drone_beam_charge"] = (lambda: env(sweep(200, 1400, 1.0, harm=(1, .3)), 0.1, 0, 0.1), 0.45)
    R["drone_beam_fire"] = (lambda: mix(0.5, [(env(sweep(1800, 200, 0.4, harm=(1, .5)), 0.002, 6), 0, 0.8), (env(lp(noise(0.3, r("dbf")), 3500), 0.002, 12), 0, 0.5)]), 0.6)
    R["drone_destroyed"] = (lambda: mix(1.0, [(env(lp(noise(0.8, r("dd")), 2500), 0.002, 5), 0, 0.8), (env(sweep(500, 60, 0.9, harm=(1, .5)), 0.002, 4), 0, 0.6), (thump(120, 40, 0.3, 12), 0.05, 0.8)]), 0.7)
    R["guardian_step"] = (lambda: mix(0.8, [(thump(80, 28, 0.6, 7), 0, 1.0), (env(add_ret(tone(210, 0.5), tone(337, 0.5)), 0.001, 9), 0, 0.15), (env(lp(noise(0.3, r("gs")), 800), 0.002, 12), 0, 0.5)]), 0.8)
    R["guardian_beam_charge"] = (lambda: mix(2.0, [(env(sweep(50, 220, 1.8, harm=(1, .5)), 0.2, 0, 0.1), 0, 0.8), (env(sweep(400, 2200, 1.8), 0.5, 0, 0.1), 0, 0.2)]), 0.6)
    R["guardian_beam"] = (lambda: mix(1.4, [(env(lp(noise(1.3, r("gb")), 1800), 0.05, 0, 0.3), 0, 0.7), (env(tone(110, 1.3, harm=(1, .6, .4)), 0.05, 0, 0.3), 0, 0.7)]), 0.7)
    R["guardian_charge"] = (lambda: mix(1.2, [(env(lp(noise(1.1, r("gc")), 300), 0.5, 0, 0.1), 0, 0.9), (env(sweep(40, 90, 1.1, harm=(1, .5)), 0.3, 0, 0.1), 0, 0.6)]), 0.7)
    R["guardian_hurt"] = (lambda: mix(0.7, [(env(add_ret(tone(190, 0.6), tone(512, 0.6), tone(877, 0.6)), 0.001, 6), 0, 0.5), (thump(100, 50, 0.2, 18), 0, 0.8)]), 0.7)
    R["guardian_destroyed"] = (lambda: mix(3.5, [(env(lp(noise(3.0, r("gd")), 700), 0.05, 1.2, 0.8), 0, 0.8), (env(sweep(90, 25, 3.0, harm=(1, .5)), 0.02, 1.0, 0.8), 0, 0.8), (thump(90, 30, 0.5, 8), 0.0, 0.9), (thump(80, 30, 0.5, 8), 1.1, 0.7), (thump(70, 28, 0.6, 7), 2.0, 0.6)]), 0.8)
    R["echo_on"] = (lambda: mix(0.9, [(env(tone(f, 0.8), 0.15, 4, 0.2), 0.03 * k, 0.4) for k, f in enumerate((440, 660, 880, 1320))]), 0.45)
    R["echo_off"] = (lambda: mix(0.7, [(env(sweep(f, f * 0.6, 0.6), 0.01, 6, 0.1), 0.03 * k, 0.4) for k, f in enumerate((1320, 880, 440))]), 0.4)
    R["flicker_sting"] = (lambda: mix(1.8, [(env(tone(f, 1.7, harm=(1, .3)), 0.7, 1.8, 0.4), 0, 0.5) for f in (110, 116.5, 233)] + [(env(tone(1760, 0.3), 0.01, 8), 0.9, 0.12)]), 0.5)
    R["ui_move"] = (lambda: env(tone(820, 0.04), 0.001, 60), 0.35)
    R["ui_confirm"] = (lambda: mix(0.3, [(env(tone(f, 0.12), 0.002, 14), t, 0.7) for f, t in ((660, 0), (990, 0.07))]), 0.4)
    R["ui_back"] = (lambda: mix(0.3, [(env(tone(f, 0.12), 0.002, 14), t, 0.7) for f, t in ((880, 0), (587, 0.07))]), 0.4)
    return R

def add_ret(*xs): return [sum(v) for v in zip(*xs)]

# ---- music ----
N = {"A1": 55.0, "A2": 110.0, "C3": 130.81, "D3": 146.83, "E3": 164.81, "F3": 174.61, "G3": 196.0, "A3": 220.0, "B3": 246.94,
     "C4": 261.63, "D4": 293.66, "E4": 329.63, "F4": 349.23, "G4": 392.0, "A4": 440.0, "B4": 493.88, "C5": 523.25, "E5": 659.25, "A5": 880.0}
MOTIF = ["A4", "C5", "B4", "E4"]        # M-tune, hanging on the dominant
MOTIF_RESOLVED = ["A4", "C5", "B4", "A4"]
# 8 bars, 2 per chord: Am, Fmaj7, C, Em (root, chord tones)
CHORDS = [("A", ["A2", "E3", "A3", "C4"]), ("F", ["F3", "A3", "C4", "E4"]), ("C", ["C3", "G3", "C4", "E4"]), ("E", ["E3", "G3", "B3", "E4"])]

def pad(buf, f, at, dur, g, sr=MR, rel=2.0):
    n = int((dur + rel) * sr); x = []
    w1 = TAU * f / sr; w2 = TAU * f * 1.003 / sr
    for i in range(n):
        t = i / sr
        e = min(t / (dur * 0.4), 1.0) * (1.0 if t < dur else math.exp(-(t - dur) * 3.0))
        x.append(e * (math.sin(w1 * i) + math.sin(w2 * i) * 0.8 + 0.2 * math.sin(2 * w1 * i)))
    add(buf, x, at, g, sr, wrap=True)
def bell(buf, f, at, g, sr=MR, echo=True):
    n = int(4.0 * sr)
    x = [math.exp(-1.6 * i / sr) * min(i / (0.01 * sr), 1) * (math.sin(TAU * f * i / sr) + 0.25 * math.sin(TAU * f * 2.76 * i / sr) * math.exp(-5 * i / sr)) for i in range(n)]
    for k, (d, gg) in enumerate(((0, 1.0), (0.75, 0.45), (1.5, 0.2)) if echo else ((0, 1.0),)): add(buf, x, at + d, g * gg, sr, wrap=True)
def motif(buf, at, g, step, notes=MOTIF, echo=True):
    for k, nm in enumerate(notes): bell(buf, N[nm], at + k * step, g, echo=echo)
def kick(buf, at, g, sr=MR): add(buf, env(sweep(120, 42, 0.3, sr), 0.001, 12, 0.01, sr), at, g, sr, wrap=True)
def hat(buf, at, g, r, sr=MR): add(buf, env(hp(noise(0.05, r, sr), 5000, sr), 0.001, 60, 0.005, sr), at, g, sr, wrap=True)
def bass(buf, f, at, dur, g, sr=MR):
    add(buf, env(lp(tone(f, dur, sr, (1, .5, .3)), 400, sr), 0.005, 6, 0.01, sr), at, g, sr, wrap=True)

def music_bed(buf, bar, g=1.0, sr=MR, low=False):
    for ci, (_, notes) in enumerate(CHORDS):
        for nm in notes: pad(buf, N[nm] * (0.5 if low and nm.endswith("2") is False and False else 1), ci * 2 * bar, 2 * bar, 0.11 * g)

def finish(buf, peak, sr=MR, lowcut=None):
    x = soft(norm(buf, 1.0)); x = lp(x, 7000, sr)
    return norm(x, peak)

def track_explore():
    bpm = 72; beat = 60 / bpm; bar = 4 * beat; buf = [0.0] * int(8 * bar * MR)
    music_bed(buf, bar)
    motif(buf, 2 * bar + beat, 0.22, beat * 1.5)
    motif(buf, 6 * bar + beat * 2, 0.16, beat * 1.5)
    for ci in range(4): bass(buf, N[CHORDS[ci][1][0]] / 2, ci * 2 * bar, 2 * bar - 0.1, 0.5)
    return finish(buf, 0.6)
def track_combat():
    bpm = 72; beat = 60 / bpm; bar = 4 * beat; buf = [0.0] * int(8 * bar * MR); r = rng_for("combat")
    music_bed(buf, bar, 0.7)
    for b in range(8 * 4):
        kick(buf, b * beat, 0.9 if b % 2 == 0 else 0.45)
    for s in range(8 * 8):
        t = s * beat / 2; root = N[CHORDS[s // 16][1][0]] / 2
        bass(buf, root, t, beat / 2 - 0.05, 0.38 if s % 2 == 0 else 0.25)
        hat(buf, t + beat / 4 if s % 2 else t, 0.12, r)
    for b in (3, 7): add(buf, env(lp(noise(1.2, r, MR), 600, MR), 0.8, 2, 0.3, MR), (b * 4 + 2) * beat, 0.3, MR, wrap=True)
    motif(buf, 4 * bar, 0.14, beat, echo=False)
    return finish(buf, 0.65)
def track_boss():
    bpm = 96; beat = 60 / bpm; bar = 4 * beat; buf = [0.0] * int(8 * bar * MR); r = rng_for("boss")
    music_bed(buf, bar, 0.6)
    for b in range(8 * 4): kick(buf, b * beat, 1.0 if b % 4 == 0 else 0.7)
    for s in range(8 * 16):
        t = s * beat / 4; root = N[CHORDS[s // 32][1][0]] / 2
        if s % 2 == 0: bass(buf, root * (2 if s % 8 == 6 else 1), t, beat / 4 - 0.02, 0.4)
        hat(buf, t, 0.1 if s % 4 else 0.16, r)
    for ci in range(4): pad(buf, N[CHORDS[ci][1][0]] / 2, ci * 2 * bar, 2 * bar, 0.35)
    pad(buf, 233.08, 6 * bar, 2 * bar, 0.06)   # Bb: tension against the final chord, resolves back to A on loop
    motif(buf, 0, 0.18, beat, echo=False); motif(buf, 4 * bar, 0.18, beat, echo=False)
    return finish(buf, 0.7)
def track_menu():
    bpm = 60; beat = 1.0; bar = 4.0; buf = [0.0] * int(8 * bar * MR)
    music_bed(buf, bar, 0.9)
    for k in range(8):
        for j, nm in enumerate(CHORDS[k // 2][1][1:]): bell(buf, N[nm] * 2 if N[nm] < 300 else N[nm], k * bar + 1 + j * 0.5, 0.06, echo=False)
    motif(buf, 0.0, 0.2, 1.5); motif(buf, 4 * bar, 0.2, 1.5)
    return finish(buf, 0.55)
def track_ending():   # one-shot, not a loop; M-tune resolves onto the tonic
    bar = 4.0; buf = [0.0] * int((10 * bar) * MR)
    for ci, (_, notes) in enumerate(CHORDS + [("A", ["A2", "E3", "A3", "C4"])]):
        for nm in notes: pad(buf, N[nm], ci * 2 * bar, 2 * bar, 0.1, rel=3.0)
    motif(buf, 2 * bar, 0.22, 1.5); motif(buf, 6 * bar, 0.22, 1.5, MOTIF_RESOLVED)
    bell(buf, N["A5"], 7.2 * bar, 0.08)
    # no wrap needed: tail beyond the buffer end is kept off by the long final rest
    x = finish(buf, 0.6); n = len(x); f = int(MR * 2)
    return [v * min(1.0, (n - i) / f) for i, v in enumerate(x)]
def track_mtune():    # 4-note stinger
    buf = [0.0] * int(7.0 * MR)
    motif(buf, 0.1, 0.4, 0.8, MOTIF_RESOLVED)
    for nm in ("A2", "E3"): pad(buf, N[nm], 0, 3.0, 0.06, rel=2.0)
    x = finish(buf, 0.6); n = len(x); f = int(MR * 1.5)
    return [v * min(1.0, (n - i) / f) for i, v in enumerate(x)]

MUSIC = {"menu": track_menu, "ch01_explore": track_explore, "ch01_combat": track_combat, "ch01_boss": track_boss,
         "ch01_ending": track_ending, "m_tune": track_mtune}

# ---- ambience (all loops, filtered with circ() so the seam is clean) ----
def amb_lab_hum():
    d = 20.0; r = rng_for("lab"); n = int(d * MR)
    base = [0.5 * math.sin(TAU * 60 * i / MR) + 0.25 * math.sin(TAU * 120 * i / MR) + 0.1 * math.sin(TAU * 180 * i / MR) + 0.08 * math.sin(TAU * 2 * i / MR * 3) for i in range(n)]
    air = circ(lambda x: lp(x, 500, MR), noise(d, r, MR))
    x = [b + 0.4 * a for b, a in zip(base, air)]
    return norm(x, 0.35)
def amb_gallery():
    d = 24.0; r = rng_for("gal"); n = int(d * MR)
    x = [0.5 * math.sin(TAU * 45 * i / MR) + 0.2 * math.sin(TAU * 90.0 * i / MR) for i in range(n)]
    add(x, circ(lambda y: lp(y, 250, MR), noise(d, r, MR)), 0, 0.8, MR)
    for k in range(8): add(x, env(sweep(75, 40, 0.5, MR), 0.01, 7, 0.05, MR), k * 3.0, 0.5, MR, wrap=True)
    for k in range(6): add(x, env(hp(lp(noise(0.4, r, MR), 2500, MR), 700, MR), 0.1, 5, 0.1, MR), r.uniform(0, d - 0.5), 0.12, MR, wrap=True)
    return norm(x, 0.4)
def amb_alarm():
    d = 4.0; n = int(d * MR); x = [0.0] * n
    for k in range(2):
        t = k * 2.0
        add(x, env(lp(tone(540, 0.9, MR, (1, .3, .15)), 1500, MR), 0.05, 1.5, 0.3, MR), t, 0.7, MR, wrap=True)
        add(x, env(lp(tone(405, 0.9, MR, (1, .3, .15)), 1500, MR), 0.05, 1.5, 0.3, MR), t + 1.0, 0.7, MR, wrap=True)
    return norm(x, 0.3)
def amb_rain():
    d = 20.0; r = rng_for("rain"); x = circ(lambda y: hp(lp(y, 9000, MR), 600, MR), noise(d, r, MR))
    for _ in range(80): add(x, env(tone(r.uniform(1500, 3500), 0.02, MR), 0.001, 150, 0.003, MR), r.uniform(0, d), r.uniform(0.05, 0.2), MR, wrap=True)
    low = circ(lambda y: lp(y, 150, MR), noise(d, r, MR)); x = [a + 0.4 * b for a, b in zip(x, low)]
    return norm(x, 0.35)
def amb_wind():
    d = 24.0; r = rng_for("wind"); n = int(d * MR)
    a = circ(lambda y: lp(y, 700, MR), noise(d, r, MR)); b = circ(lambda y: hp(lp(y, 1800, MR), 600, MR), noise(d, r, MR))
    x = [a[i] * (0.6 + 0.4 * math.sin(TAU * 2 * i / n)) + b[i] * (0.3 + 0.3 * math.sin(TAU * 3 * i / n + 1)) for i in range(n)]
    return norm(x, 0.35)
AMB = {"lab_hum": amb_lab_hum, "gallery_machinery": amb_gallery, "alarm_loop": amb_alarm, "rain_city": amb_rain, "wind_high": amb_wind}

def to_ogg(x, sr, dest):
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        w = os.path.join(tmp, "t.wav"); write_wav(w, x, sr)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-fflags", "+bitexact", "-i", w, "-map_metadata", "-1", "-flags:a", "+bitexact", "-ac", "2", "-c:a", "vorbis", "-strict", "-2", "-b:a", "128k", "-serial_offset", "1", dest], check=True)

if __name__ == "__main__":
    only = set(sys.argv[2:])
    for name, (fn, peak) in sfx_recipes().items():
        if only and name not in only: continue
        x = fn(); n = len(x); f = int(0.003 * SR)
        loop = name.endswith("_loop")
        if not loop: x = [v * min(1.0, i / f, (n - i) / f) for i, v in enumerate(x)]
        write_wav(os.path.join(OUT, "sfx", name + ".wav"), norm(x, peak), SR); print("sfx", name)
    for name, fn in MUSIC.items():
        if only and name not in only: continue
        to_ogg(fn(), MR, os.path.join(OUT, "music", name + ".ogg")); print("music", name)
    for name, fn in AMB.items():
        if only and name not in only: continue
        to_ogg(fn(), MR, os.path.join(OUT, "ambience", name + ".ogg")); print("ambience", name)
