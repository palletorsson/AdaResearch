#!/usr/bin/env python3
"""Measure a recording of the tower song, for a session that cannot hear it.

  python tools/measure_tower_song.py [folder]        (default ada_run/improve/tower_song_listen)

Reads session.json, session.wav and pump.wav as tools/probes/tower_song_listen.gd writes them, and prints:
  timing   where each kick really fell against the step it was planned on (found by laying the kick's own
           file over the recording). Only true on a real sound driver: the Dummy one works in 93 ms blocks.
  level    for every floor: peak and loudness (dB below full scale, before the song's own trim), how the
           energy is spread over five bands, and how much of it is in the sides of the stereo picture.
           Beside it the same numbers from the three.js study, where there are any.
  pump     how far a steady tone steps back under one kick, against how far it was asked to.
Writes measure.json beside the recording.
"""
from __future__ import annotations

import json
import sys
import wave
from fractions import Fraction
from pathlib import Path

import numpy as np
from scipy.signal import resample_poly

ROOT = Path(__file__).resolve().parent.parent
SAMPLES = ROOT / "commons/audio/tower_song/samples"
BANDS = [(0, 120), (120, 500), (500, 2000), (2000, 8000), (8000, 30000)]
# The study's own page, rendered offline for eight bars on 18 Dec 2026: peak, loudness, band shares in %, side %.
STUDY = {
    0: (-2.4, -15.1, [34.2, 56.8, 8.4, 0.6, 0.0], 4.3),
    20: (-2.4, -14.3, [39.5, 35.4, 24.0, 1.1, 0.0], 4.8),
    40: (-2.4, -14.2, [47.7, 24.8, 26.4, 1.1, 0.1], 4.7),
    100: (-2.4, -14.2, [52.8, 19.7, 20.8, 6.5, 0.2], 5.1),
    160: (-2.4, -13.7, [41.1, 31.2, 19.8, 7.6, 0.3], 7.1),
    210: (-2.4, -14.0, [36.9, 30.2, 23.6, 8.8, 0.4], 8.4),
    213: (-2.4, -15.2, [29.0, 24.9, 45.0, 1.2, 0.0], 5.4),
}


def read_wav(path: Path) -> tuple[np.ndarray, int]:
    with wave.open(str(path)) as w:
        rate, channels, n = w.getframerate(), w.getnchannels(), w.getnframes()
        x = np.frombuffer(w.readframes(n), dtype=np.int16).astype(np.float64) / 32767.0
    return x.reshape(-1, channels), rate


def db(x: float) -> float:
    return 20 * np.log10(max(x, 1e-9))


KIT = next((a.split("=", 1)[1] for a in sys.argv if a.startswith("--kit=")), "") # the kit the recording was played with


def kick_template(rate: int, name: str, head: float) -> np.ndarray:
    own = SAMPLES.parent / "kits" / KIT / f"{name}.wav"
    x, sr = read_wav(own if KIT and own.exists() else SAMPLES / f"{name}.wav")
    x = x[int(head * sr):, 0]
    frac = Fraction(rate, sr)
    return resample_poly(x, frac.numerator, frac.denominator)[: int(0.06 * rate)]


def main() -> int:
    places = [a for a in sys.argv[1:] if not a.startswith("--")]
    folder = Path(places[0]) if places else ROOT / "ada_run/improve/tower_song_listen"
    session = json.loads((folder / "session.json").read_text(encoding="utf-8"))
    audio, rate = read_wav(folder / "session.wav")
    mono = audio.mean(axis=1)
    began = session["tap_began"]
    head = json.loads((SAMPLES / "index.json").read_text(encoding="utf-8"))["lead"]
    out: dict = {"driver": session.get("driver"), "threaded": session.get("threaded"), "telemetry": session.get("telemetry")}
    print(f"driver {session.get('driver')}, {'the song has its own thread' if session.get('threaded') else 'timing on the game thread'}, "
          f"longest frame {session.get('frame_longest', 0) * 1000:.0f} ms")
    print(f"notes started {session['telemetry']['started']}, left out as too late {session['telemetry']['dropped']}, "
          f"refused for want of a free voice {session['telemetry']['refused']}, "
          f"longest the song's thread was away {session['telemetry'].get('pump_gap_max', 0) * 1000:.1f} ms")

    # ---- timing: lay the kick over the recording near every planned kick
    templates = [kick_template(rate, n, head) for n in ("kick_soft", "kick_hard")]
    kicks = [k for k in session.get("kicks", []) if any(t["start"] - 0.01 <= k <= t["end"] for t in session["takes"])]

    def look(around: float, before: float, after: float) -> list:
        hits = []
        for k in kicks:
            centre = int(round((k - began + around) * rate))
            lo, hi = centre - int(before * rate), centre + int(after * rate)
            if lo < 0 or hi + len(templates[0]) >= len(mono):
                continue
            seg = mono[lo: hi + len(templates[0])]
            best = (0.0, 0)
            for tpl in templates:
                c = np.correlate(seg, tpl, mode="valid")
                norm = np.sqrt(np.convolve(seg ** 2, np.ones(len(tpl)), mode="valid") * np.sum(tpl ** 2)) + 1e-12
                c = c / norm
                i = int(np.argmax(c))
                if c[i] > best[0]:
                    best = (float(c[i]), i)
            if best[0] > 0.5:
                hits.append((k, (lo + best[1]) / rate - (k - began), best[0]))
        return hits

    # first wide, to learn the delay of the way out; then narrow, so that the next kick is not taken for this one
    wide = look(0.0, 0.04, 0.16)
    found = look(float(np.median([h[1] for h in wide])), 0.045, 0.045) if wide else []
    offset = 0.0
    delays: dict = {}
    if found:
        # each floor against its own delay: the recording itself can slip between floors (frames lost on the way)
        resid = []
        for take in session["takes"]:
            mine = [f[1] for f in found if take["start"] - 0.01 <= f[0] <= take["end"]]
            if mine:
                delays[take["start"]] = float(np.median(mine))
                resid += [(v - delays[take["start"]]) * 1000 for v in mine]
        resid = np.array(resid)
        offset = float(np.median(list(delays.values())))
        slips = np.diff(list(delays.values())) * 1000
        timing = {"kicks_planned": len(kicks), "kicks_found": len(found),
                  "spread_ms": round(float(resid.std()), 2), "worst_ms": round(float(np.abs(resid).max()), 2),
                  "within_1ms": round(float((np.abs(resid) <= 1).mean() * 100), 1), "within_2ms": round(float((np.abs(resid) <= 2).mean() * 100), 1),
                  "within_5ms": round(float((np.abs(resid) <= 5).mean() * 100), 1),
                  "recording_slipped_ms": [round(float(v), 1) for v in slips if abs(v) > 3]}
        out["timing"] = timing
        print(f"timing: {len(found)} of {len(kicks)} kicks found. Around their step they scatter {timing['spread_ms']} ms, the worst {timing['worst_ms']} ms; "
              f"{timing['within_1ms']}% within 1 ms, {timing['within_2ms']}% within 2 ms, {timing['within_5ms']}% within 5 ms"
              + (f". The recording itself slipped between floors by {timing['recording_slipped_ms']} ms" if timing["recording_slipped_ms"] else ""))
    else:
        print("timing: no kicks found")

    # ---- level and balance, floor by floor
    print(f"{'floor':>5} {'kind':5} {'peak':>6} {'loud':>6}   {'<120':>5} {'-500':>5} {'-2k':>5} {'-8k':>5} {'>8k':>5}  {'side':>5}   the study: loud, bands, side")
    out["floors"] = []
    for take in session["takes"]:
        own = delays.get(take["start"], offset)
        a = int(round((take["start"] - began + own) * rate))
        b = int(round((take["end"] - began + own) * rate))
        part = audio[max(a, 0): b]
        if len(part) < rate:
            continue
        m = part.mean(axis=1)
        peak, loud = db(np.abs(part).max()), db(np.sqrt((part ** 2).mean()))
        spec = np.abs(np.fft.rfft(m)) ** 2
        freq = np.fft.rfftfreq(len(m), 1 / rate)
        total = spec.sum() + 1e-18
        shares = [round(float(spec[(freq >= lo) & (freq < hi)].sum() / total * 100), 1) for lo, hi in BANDS]
        side = (part[:, 0] - part[:, 1]) / 2 if part.shape[1] > 1 else np.zeros(len(part))
        side_share = round(float((side ** 2).sum() / ((m ** 2).sum() + (side ** 2).sum() + 1e-18) * 100), 1)
        clipped = int((np.abs(part) >= 0.999).sum())
        row = {"floor": take["floor"], "kind": take["kind"], "peak_db": round(peak, 1), "loud_db": round(loud, 1), "bands": shares, "side": side_share, "full_scale": clipped}
        out["floors"].append(row)
        ref = STUDY.get(take["floor"]) if take["kind"] == "stay" else None
        beside = f"   {ref[1]:6.1f}  {' '.join(f'{v:4.1f}' for v in ref[2])}  {ref[3]:4.1f}" if ref else ""
        print(f"{take['floor']:5d} {take['kind']:5} {peak:6.1f} {loud:6.1f}   {' '.join(f'{v:5.1f}' for v in shares)}  {side_share:5.1f}{beside}"
              + (f"   {clipped} samples at full scale" if clipped else ""))

    # ---- the pump
    if session.get("pump") and (folder / "pump.wav").exists():
        tone, prate = read_wav(folder / "pump.wav")
        env = np.abs(tone.mean(axis=1))
        win = int(prate * 0.006)
        env = np.convolve(env, np.ones(win) / win, mode="same")
        out["pump"] = []
        for p in session["pump"]:
            if "kick_at" not in p:
                continue
            at = int((p["kick_at"] - session["duck_began"]) * prate)
            before = env[max(at - int(0.3 * prate), 0): max(at - int(0.03 * prate), 1)].mean()
            after = env[at: at + int(0.45 * prate)]
            low = after.min()
            back = np.argmax(after[np.argmin(after):] > before * 0.9) / prate * 1000
            got = float(low / before) if before > 0 else 0.0
            out["pump"].append({"asked": p["duck"], "ratio": round(p["ratio"], 3), "got": round(got, 3), "back_ms": round(float(back), 0)})
            print(f"pump: asked to step back to {p['duck']:.2f} of its level, stepped back to {got:.2f}; nine tenths back after {back:.0f} ms")
    (folder / "measure.json").write_text(json.dumps(out, indent=1), encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
