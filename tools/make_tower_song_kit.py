#!/usr/bin/env python3
"""Build a kit of sampled sounds for the tower song (commons/audio/tower_song).

    python tools/make_tower_song_kit.py fetch     download the files named in kits/sampled_sources.json (Palle said yes on 18 Dec 2026)
    python tools/make_tower_song_kit.py build     write kits/sampled/*.wav and kits/sampled/index.json from them

The raw files stay in ada_run/tower_song_sources (ignored by git). `build` cuts each one at its first sound,
finds its true pitch and tunes it to the nearest note, makes it mono at the song's rate, gives it the 60 ms of
silence every file of the song begins with, and sets its level against the baked voice it stands in for
(the loudest quarter second of each is made equal). The player takes the kit with --tower-song-kit=sampled.
All sources are CC0; kits/sampled/SOURCES.md names each file.
"""
from __future__ import annotations

import json
import sys
import urllib.parse
import urllib.request
import wave
from fractions import Fraction
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
SONG = ROOT / "commons/audio/tower_song"
MANIFEST = SONG / "kits/sampled_sources.json"
RAW = ROOT / "ada_run/tower_song_sources"
KIT = SONG / "kits/sampled"
HEAD = 0.06
#          rate, longest (s after the first sound), kind of level reference
PLAN = {
    "kick_soft": (32000, 0.50), "kick_hard": (32000, 0.50), "rim": (32000, 0.30), "clap": (32000, 0.50),
    "hat": (32000, 0.25), "hat_open": (32000, 0.70), "crash": (32000, 2.20), "rise": (32000, 1.31),
    "bass_a": (24000, 1.60), "bass_b": (24000, 1.60), "keys": (32000, 2.60), "bell": (32000, 2.50),
    "lead": (32000, 1.20), "arp_a": (32000, 0.60), "arp_b": (32000, 0.60), "pad": (24000, 6.00),
}
PITCHED = {"bass_a", "bass_b", "keys", "bell", "lead", "arp_a", "arp_b", "pad"}
BAKED_FAMILY = {"lead": "lead_mid"}
# After the levels were matched, the roof came out with 60% of its energy under 120 Hz (the study: 34%) and the
# deep floors with less than the study. These four trims come from that measurement, not from listening.
TRIM = {"kick_soft": 0.7, "bass_a": 0.7, "kick_hard": 1.25, "bass_b": 1.25}


def raw_path(row: dict) -> Path:
    return RAW / row["repo"].split("/")[1] / row["path"]


def fetch() -> int:
    rows = json.loads(MANIFEST.read_text(encoding="utf-8"))["files"]
    got = 0
    for row in rows:
        target = raw_path(row)
        if target.exists() and target.stat().st_size == row["bytes"]:
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        url = "https://raw.githubusercontent.com/%s/HEAD/%s" % (row["repo"], urllib.parse.quote(row["path"]))
        request = urllib.request.Request(url, headers={"User-Agent": "sample-fetch"})
        with urllib.request.urlopen(request, timeout=120) as response:
            data = response.read()
        if len(data) != row["bytes"]:
            print("WRONG SIZE", row["path"], len(data), "expected", row["bytes"])
            return 1
        target.write_bytes(data)
        got += 1
    total = sum(raw_path(r).stat().st_size for r in rows)
    print(f"fetched {got} new, {len(rows)} files present, {total / 1e6:.1f} MB in {RAW}")
    return 0


def read_any(path: Path) -> tuple[np.ndarray, int]:
    import soundfile
    data, rate = soundfile.read(str(path), always_2d=True, dtype="float64")
    return data.mean(axis=1), rate


def read_wav(path: Path) -> tuple[np.ndarray, int]:
    with wave.open(str(path)) as w:
        rate, n = w.getframerate(), w.getnframes()
        x = np.frombuffer(w.readframes(n), dtype=np.int16).astype(np.float64) / 32767.0
    return x, rate


def write_wav(path: Path, x: np.ndarray, rate: int) -> None:
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes((np.clip(x, -1, 1) * 32767.0).round().astype(np.int16).tobytes())


def first_sound(x: np.ndarray, rate: int) -> int:
    level = np.abs(x)
    over = np.nonzero(level > level.max() * 0.01)[0]
    return max(int(over[0]) - int(0.002 * rate), 0) if len(over) else 0


def pitch_of(x: np.ndarray, rate: int) -> float:
    """The fundamental, in hertz: the repeat found by laying the sound over itself, then the nearest peak of its spectrum."""
    a = int(0.08 * rate)
    seg = x[a: a + int(0.7 * rate)]
    if len(seg) < int(0.2 * rate):
        seg = x
    seg = seg * np.hanning(len(seg))
    n = len(seg)
    power = np.abs(np.fft.rfft(seg, 2 * n)) ** 2
    ac = np.fft.irfft(power)[:n]
    ac /= ac[0] + 1e-18
    lo, hi = int(rate / 4500.0), min(int(rate / 28.0), n - 2)
    best = ac[lo:hi].max()
    lag = lo
    for i in range(lo + 1, hi - 1):
        if ac[i] > 0.88 * best and ac[i] >= ac[i - 1] and ac[i] >= ac[i + 1]:
            lag = i
            break
    rough = rate / lag
    big = np.abs(np.fft.rfft(seg, 8 * n))
    freq = np.fft.rfftfreq(8 * n, 1 / rate)
    near = np.nonzero((freq > rough * 0.94) & (freq < rough * 1.06))[0]
    k = near[np.argmax(big[near])]
    y0, y1, y2 = np.log(big[k - 1] + 1e-18), np.log(big[k] + 1e-18), np.log(big[k + 1] + 1e-18)
    shift = 0.5 * (y0 - y2) / (y0 - 2 * y1 + y2 + 1e-18)
    return float((k + shift) * rate / (8 * n))


def loudest(x: np.ndarray, rate: int) -> float:
    """The loudness of the loudest quarter second."""
    win = min(int(0.25 * rate), len(x))
    power = np.convolve(x ** 2, np.ones(win) / win, mode="valid")
    return float(np.sqrt(power.max()))


def fall_of(x: np.ndarray, rate: int) -> float:
    """How fast the sound dies away by itself, in decibels a second."""
    frame = int(0.02 * rate)
    count = len(x) // frame
    level = np.array([np.sqrt((x[i * frame:(i + 1) * frame] ** 2).mean() + 1e-12) for i in range(count)])
    t = (np.arange(count) + 0.5) * 0.02
    use = (t > 0.08) & (t < min(1.5, t[-1] - 0.5)) & (level > level.max() * 0.003)
    if use.sum() < 5:
        return -30.0
    return float(min(np.polyfit(t[use], 20 * np.log10(level[use]), 1)[0], -0.5))


def shape(x: np.ndarray, rate: int, longest: float) -> np.ndarray:
    x = x[: int(longest * rate)]
    tail = max(int(len(x) * 0.15), int(0.02 * rate))
    x = x.copy()
    x[-tail:] *= 0.5 * (1 + np.cos(np.linspace(0, np.pi, tail)))
    return x


def resample(x: np.ndarray, rate: int, to: int, tune: float = 1.0) -> np.ndarray:
    from scipy.signal import resample_poly
    frac = Fraction(to / rate * tune).limit_denominator(3000)
    return resample_poly(x, frac.numerator, frac.denominator)


def build() -> int:
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    baked = json.loads((SONG / "samples/index.json").read_text(encoding="utf-8"))["voices"]
    KIT.mkdir(parents=True, exist_ok=True)
    for old in KIT.glob("*.wav"):
        old.unlink()
    voices: dict = {}
    credits: list[str] = []
    seen: dict = {}

    def baked_for(voice: str, midi: int | None) -> tuple[str, dict]:
        if midi is None:
            return voice, baked[voice]
        family = BAKED_FAMILY.get(voice, voice)
        names = [n for n in baked if n.rsplit("_", 1)[0] == family]
        name = min(names, key=lambda n: abs(int(n.rsplit("_", 1)[1]) - midi))
        return name, baked[name]

    def level_of_baked(name: str) -> float:
        x, rate = read_wav(SONG / "samples" / (name + ".wav"))
        return loudest(x, rate)

    rows = list(manifest["files"])
    # the glockenspiel begins at the G above the staff; under it the arp takes the three lowest vibraphone bars
    for row in manifest["files"]:
        if row["voice"] == "bell" and any(("Vibes_soft_%s_" % n) in row["path"] for n in ("B3", "D4", "F4")):
            rows.append(dict(row, voice="arp_a"))
            rows.append(dict(row, voice="arp_b"))
    for row in rows:
        voice = row["voice"]
        rate_to, longest = PLAN[voice]
        x, rate = read_any(raw_path(row))
        if voice == "rise":
            # a swell on a real cymbal: keep the last 1.27 s before its loudest moment, so it ends where the baked one ends
            win = int(0.05 * rate)
            env = np.convolve(np.abs(x), np.ones(win) / win, mode="same")
            peak = int(np.argmax(env))
            a = max(peak - int(1.27 * rate), 0)
            x = x[a: peak + int(0.04 * rate)].copy()
            rise = int(0.15 * rate)
            x[:rise] *= np.linspace(0, 1, rise)
            x[-int(0.04 * rate):] *= np.linspace(1, 0, int(0.04 * rate))
            x = resample(x, rate, rate_to)
            midi = None
        else:
            x = x[first_sound(x, rate):]
            midi = None
            tune = 1.0
            cents = 0.0
            if voice in PITCHED:
                hz = pitch_of(x, rate)
                exact = 69 + 12 * np.log2(hz / 440.0)
                midi = int(round(exact))
                cents = (exact - midi) * 100
                tune = 2 ** (cents / 1200.0) # flat: fewer samples, so it plays higher
            x = shape(resample(x, rate, rate_to, tune), rate_to, longest)
        if voice == "clap" and "clap" in seen: # the second take lies 9 ms behind the first: two pairs of hands
            first = seen["clap"]
            late = np.concatenate([np.zeros(int(0.009 * rate_to)), x])
            n = max(len(first), len(late))
            x = np.pad(first, (0, n - len(first))) + 0.8 * np.pad(late, (0, n - len(late)))
        elif voice == "hat" and "hat" in seen:
            continue # one closed hat is used; the second take is kept in the sources for later
        seen[voice] = x
        name = voice if midi is None else "%s_%d" % (voice, midi)
        if name in voices and voice != "clap":
            print("TWICE", name, row["path"])
            continue
        ref_name, ref = baked_for(voice, midi)
        x = x / (np.abs(x).max() + 1e-12) * 0.9
        gain = float(ref["gain"]) * level_of_baked(ref_name) / (loudest(x, rate_to) + 1e-12)
        gain = min(gain, float(ref["gain"]) * 2.0) # never more than 6 dB over the baked voice's own peak
        gain *= TRIM.get(voice, 1.0)
        out = np.concatenate([np.zeros(int(HEAD * rate_to)), x])
        write_wav(KIT / (name + ".wav"), out, rate_to)
        entry = {"rate": float(rate_to), "frames": len(out), "gain": round(gain, 5), "ref": ref.get("ref", 1.0), "source": row["repo"] + "/" + row["path"]}
        if midi is not None:
            entry["midi"] = midi
            entry["length"] = round(len(x) / rate_to, 4)
            entry["tuned_cents"] = round(-cents, 1)
            entry["named"] = Path(row["path"]).stem
        if voice in ("keys", "bell"):
            entry["fall"] = round(fall_of(x, rate_to), 2)
        if voice == "pad":
            entry["hertz"] = round(440.0 * 2 ** ((midi - 69) / 12.0), 3)
        voices[name] = entry
        credits.append("| %s | %s | %s |" % (name, row["repo"], row["path"]))
    # The Clavisynth sounds two octaves above its name: the files fetched begin at the A flat above the staff, and
    # the hot tune lives below that. Until lower files are here the hot tune keeps its baked voice.
    leads = [n for n in voices if n.rpartition("_")[0] == "lead"]
    if leads and min(voices[n]["midi"] for n in leads) > 66:
        for n in leads:
            del voices[n]
            (KIT / (n + ".wav")).unlink()
        print("the hot tune keeps its baked voice: the sampled notes begin too high")
    # the hot tune has two files in the baked kit and one here; a slid bass note is the plain note
    for name in list(voices):
        family, _, number = name.rpartition("_")
        for alias_of, alias in (("lead", "lead_mid"), ("lead", "lead_deep"), ("bass_a", "slide_a"), ("bass_b", "slide_b")):
            if family == alias_of:
                entry = dict(voices[name])
                entry["file"] = name + ".wav"
                voices["%s_%s" % (alias, number)] = entry
    for name in [n for n in voices if n.rpartition("_")[0] == "lead"]:
        del voices[name] # the player asks for lead_mid and lead_deep; the file keeps its name
    (KIT / "index.json").write_text(json.dumps({"lead": HEAD, "about": "Sampled sounds for the tower song, made by tools/make_tower_song_kit.py. All CC0.", "voices": voices}, indent=1), encoding="utf-8")
    (KIT / "SOURCES.md").write_text("# Where the sampled sounds come from\n\nAll three libraries are CC0 1.0 (public domain): no credit is owed, this is a record.\n\n"
        + "\n".join("- %s: %s" % kv for kv in manifest["sources"].items()) + "\n\n| file | library | original |\n|---|---|---|\n" + "\n".join(credits) + "\n", encoding="utf-8")
    # the three.js study plays the same files
    web = ROOT.parent / "ada_encyclopedia/public/studies/nd-clock"
    if web.is_dir():
        import shutil
        (web / "kit").mkdir(exist_ok=True)
        for old in (web / "kit").glob("*.wav"):
            old.unlink()
        for f in list(KIT.glob("*.wav")) + [KIT / "index.json", KIT / "SOURCES.md"]:
            shutil.copy2(f, web / "kit" / f.name)
        print("copied to", web / "kit")
    size = sum(p.stat().st_size for p in KIT.glob("*.wav"))
    print(f"{len(list(KIT.glob('*.wav')))} files, {size / 1e6:.1f} MB, {len(voices)} voices in the index")
    for name, e in sorted(voices.items(), key=lambda kv: (kv[0].rpartition('_')[0], kv[1].get('midi', 0))):
        if "file" in e and not name.startswith("lead_mid"):
            continue
        print(f"  {name:14} {e.get('named', ''):34} tuned {e.get('tuned_cents', 0):+6.1f} c  gain {e['gain']:.3f}  {e['frames'] / e['rate']:.2f} s" + (f"  falls {e['fall']:.1f} dB/s" if 'fall' in e else ""))
    return 0


if __name__ == "__main__":
    raise SystemExit(fetch() if sys.argv[1:] == ["fetch"] else build() if sys.argv[1:] == ["build"] else (print(__doc__) or 1))
