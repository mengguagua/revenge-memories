"""Build the original fanfares and pack the PixelFX stage layers."""
from pathlib import Path
from PIL import Image
import json
import math
import subprocess
import sys
import wave
from array import array

fx_dir = Path(sys.argv[1])
out = Path("actual/assets/promotion-ceremony-20261126")
out.mkdir(exist_ok=True)
tracks = {}
entries = {}
# Key, sound family, transposition, three-note motto, reveal motion, colour, PixelFX layer.
rows = [
    ("1", "horn", 0, (0, 7, 12), "ride", "dbbc87", "pickups/collect-burst"),
    ("2", "brass", -3, (0, 3, 7), "brace", "9cb9de", "fire/fire-ring"),
    ("4", "horn", 2, (0, 4, 9), "ride", "c6e1f5", "holy/blessing"),
    ("5", "flute", 4, (0, 7, 14), "rise", "e9ecf9", "holy/feather-burst"),
    ("6", "brass", -1, (0, 5, 12), "brace", "c6d6ea", "pickups/collect-burst"),
    ("7", "horn", -2, (0, 7, 11), "ride", "f2ce8e", "holy/blessing"),
    ("8", "pluck", -1, (0, 3, 10), "draw", "e5b69d", "arcane/blink-in"),
    ("9", "strings", 0, (0, 4, 7), "draw", "aecff8", "pickups/collect-burst"),
    ("10", "strings", 3, (0, 7, 16), "draw", "e1c0a5", "arcane/blink-in"),
    ("11", "harp", 1, (0, 3, 12), "focus", "d5b9f4", "arcane/mana-burst"),
    ("12", "pluck", 2, (0, 5, 9), "aim", "c8deb1", "pickups/collect-burst"),
    ("13", "flute", -2, (0, 2, 7), "aim", "84d2bf", "arcane/blink-in"),
    ("15", "harp", -4, (0, 5, 10), "focus", "b6b1eb", "arcane/rune-circle"),
    ("17", "flute", 5, (0, 4, 12), "focus", "b9ebd6", "holy/heal"),
    ("19", "harp", -2, (0, 4, 11), "focus", "c8b5e8", "arcane/mana-burst"),
    ("20", "pluck", 5, (0, 7, 16), "ride", "9fddc4", "holy/feather-burst"),
    ("22", "brass", -4, (0, 5, 8), "brace", "c6d2e3", "fire/fire-ring"),
    ("dawn_warrior", "brass", 2, (0, 7, 12), "draw", "ffd496", "fire/fire-ring"),
    ("light_guide", "harp", 4, (0, 5, 12), "focus", "b7d9fd", "holy/blessing"),
]
for effect in dict.fromkeys(row[-1] for row in rows):
    name = effect.split("/")[-1]
    base = fx_dir / effect / name
    specs = json.loads(base.with_suffix(".json").read_text())
    sheet = Image.open(base.with_suffix(".png")).convert("RGBA")
    frames = []
    for entry in specs["frames"]:
        r = entry["frame"]
        frames.append(sheet.crop((r["x"], r["y"], r["x"] + r["w"], r["y"] + r["h"])))
    w, h = frames[0].size
    atlas = Image.new("RGBA", (8 * w, math.ceil(len(frames) / 8) * h))
    for i, frame in enumerate(frames):
        atlas.paste(frame, ((i % 8) * w, (i // 8) * h))
    atlas.save(out / f"{name}.png", optimize=True)
    entries[name] = [w, h, len(frames)]

rate = 32000
seconds = 3.45
instruments = {
    "horn": ((1, .60), (2, .30), (3, .10)),
    "brass": ((1, .58), (2, .32), (3, .16), (5, .06)),
    "flute": ((1, .86), (2, .13), (3, .03)),
    "pluck": ((1, .65), (2, .25), (3, .17), (5, .09)),
    "strings": ((1, .68), (2, .32), (3, .16), (4, .09)),
    "harp": ((1, .78), (2, .20), (4, .10), (7, .025)),
}
jobs = {}
for key, voice, transpose, motto, motion, color, effect in rows:
    cue = "rm_promotion_" + key
    jobs[key] = {"effect": effect.split("/")[-1], "motion": motion, "color": color, "cue": cue}
    mix = [[0.0] * int(rate * seconds) for _ in range(2)]

    def note(midi, at, length, strength, timbre, pan):
        hz = 440 * 2 ** ((midi - 69) / 12)
        harmonics = instruments[timbre]
        plucked = timbre in ("pluck", "harp")
        attack = .018 if plucked else .067
        end = min(len(mix[0]), int(rate * (at + length + .25)))
        start = int(at * rate)
        for i in range(start, end):
            t = (i - start) / rate
            phase = t * hz * math.tau + .055 * math.sin(33 * t)
            decay = math.exp(-t * (3.2 if plucked else .76))
            envelope = min(1, t / attack) * decay * max(0, 1 - max(0, t - length) / .25)
            signal = sum(weight * math.sin(phase * harmonic) for harmonic, weight in harmonics)
            sample = signal * envelope * strength
            mix[0][i] += sample * (1 - .27 * pan)
            mix[1][i] += sample * (1 + .27 * pan)

    root = 60 + transpose
    for i, interval in enumerate(motto):
        at = (.10, .51, 1.04)[i]
        note(root + interval, at, (.34, .32, 1.33)[i], .26, voice, -.38)
        note(root + interval + 12, at + .027, (.26, .29, .79)[i], .065, "harp", .57)
    third = 3 if voice in ("brass", "strings") and key != "dawn_warrior" else 4
    for octave, gain in [(-24, .18), (-12, .10)]:
        note(root + octave, .08, .58, gain, "flute", 0)
        note(root + octave, 1.04, 1.4, gain, "horn", 0)
    for i, interval in enumerate([7, third + 12, 12, 19]):
        note(root + interval, 1.07 + .146 * i, 1.25 - .15 * i, .09, "harp", (-1) ** i * .7)
    note(root + 12, 2.03, .69, .125, voice, .26)
    note(root + 19, 2.08, .66, .045, "harp", -.65)

    peak = max(max(map(abs, channel)) for channel in mix)
    gain = .74 / peak
    sample_data = array("h", (round(32767 * gain * s) for frame in zip(*mix) for s in frame))
    wav_path = fx_dir / (cue + ".wav")
    with wave.open(str(wav_path), "wb") as wav:
        wav.setparams((2, 2, rate, 0, "NONE", ""))
        wav.writeframes(sample_data.tobytes())
    ogg = out / (cue + ".ogg")
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(wav_path),
                    "-c:a", "vorbis", "-strict", "experimental", "-q:a", "4", str(ogg)], check=True)
    tracks[cue] = {"kind": "jingle", "path": "res://" + str(ogg.relative_to("actual")),
                   "loop": False, "asset_ready": True, "duration": seconds, "bytes": ogg.stat().st_size}

(out / "ceremony.json").write_text(json.dumps({"jobs": jobs, "effects": entries}, indent=2) + "\n")
score_path = Path("actual/data/soundtrack.json")
score = json.loads(score_path.read_text())
score["additional_tracks"].update(tracks)
score_path.write_text(json.dumps(score, ensure_ascii=False, indent=2) + "\n")
