"""Package current PC captures for the November update."""
import hashlib
import json
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'source/november-20261118'
FRAMES = Path('/private/tmp/website-november-pc-frames')
FFMPEG = '/opt/homebrew/bin/ffmpeg'
MAGICK = '/opt/homebrew/bin/magick'


def run(*args):
    subprocess.run(args, check=True, stdout=subprocess.DEVNULL)


def streams(path):
    return subprocess.check_output([
        FFMPEG, '-v', 'error', '-i', str(path), '-map', '0', '-c', 'copy',
        '-f', 'streamhash', '-hash', 'sha256', '-',
    ])


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


capture = json.loads((SOURCE / 'capture.json').read_text())
assert capture['passed'] and capture['background_guard'] and not capture['errors']
assert 'SCRIPT ERROR' not in Path('/private/tmp/website-november-capture.log').read_text()
battle = [row for row in capture['movies'] if 'contact_count' in row]
assert len(battle) == 6 and all(row['contact_count'] == 1 and row['target_hp'] == row['expected_hp'] for row in battle)
assert {row['slash_profile'] for row in battle if row['visible_arc_frames']} == {'blue', 'red', 'silver'}
healing = [row for row in capture['movies'] if row['movie'] == 'healing']
assert [row['reach'] for row in healing] == [8, 10]
assert all(row['healed'] > 0 and row['strong_body_turns'] == 2 for row in healing)

images = []
for row in capture['shots']:
    name = row['id']
    source = SOURCE / (name + '.png')
    dest = ROOT / 'assets/images' / f'november-{name}-20261118.webp'
    run(MAGICK, str(source), '-strip', '-define', 'webp:lossless=true',
        '-define', 'webp:method=6', str(dest))
    run(MAGICK, 'compare', '-metric', 'AE', str(source), str(dest), 'null:')
    images.append({
        'id': name, 'asset': str(dest.relative_to(ROOT)), 'pixels': '1278x720',
        'source': str(source.relative_to(ROOT)), 'bytes': dest.stat().st_size,
        'pixel_identical': True, 'purpose': 'Current production PC capture',
        'method': 'Lossless WebP, native 3x capture, no resize',
    })

videos = []
for name in ['attack', 'slash', 'memory', 'healing']:
    segments = [row for row in capture['movies'] if row['movie'] == name]
    count = sum(row['frames'] for row in segments)
    cues = [cue for row in segments for cue in row['audio'] if cue['path'] and cue['at'] >= 0]
    master = SOURCE / (name + '-pc.mp4')
    dest = ROOT / 'assets/video' / f'november-{name}-20261118.mp4'
    args = [FFMPEG, '-y', '-loglevel', 'error', '-framerate', '30',
            '-i', str(FRAMES / name / 'frame-%04d.png')]
    filters = []
    for i, cue in enumerate(cues, 1):
        args += ['-i', str(ROOT.parent / 'actual' / cue['path'].removeprefix('res://'))]
        trim = f'atrim=duration={cue["duration"]},' if 'duration' in cue else ''
        filters.append(f'[{i}:a]{trim}asetpts=PTS-STARTPTS,volume={cue["gain"]},'
                       f'adelay={round(cue["at"] * 1000)}:all=1[a{i}]')
    if cues:
        filters.append(''.join(f'[a{i}]' for i in range(1, len(cues) + 1))
                       + f'amix=inputs={len(cues)}:normalize=0,apad,atrim=duration={count / 30},'
                         'alimiter=limit=0.95:level=false[audio]')
        args += ['-filter_complex', ';'.join(filters), '-map', '0:v:0', '-map', '[audio]',
                 '-c:a', 'aac', '-b:a', '160k']
    args += ['-frames:v', str(count), '-c:v', 'libx264', '-preset', 'slow', '-crf', '16',
             '-pix_fmt', 'yuv420p', '-movflags', '+faststart', str(master)]
    run(*args)
    run(FFMPEG, '-y', '-loglevel', 'error', '-i', str(master), '-map', '0',
        '-c', 'copy', '-movflags', '+faststart', str(dest))
    assert streams(master) == streams(dest)
    videos.append({'id': name, 'asset': str(dest.relative_to(ROOT)), 'seconds': count / 30,
                   'audio_cues': len(cues), 'pixels': '1278x720', 'bytes': dest.stat().st_size,
                   'sha256': digest(dest), 'delivery_streams_preserved': True})

report = {'date': '2026-11-18', 'background_guard': True, 'layout_errors': capture['errors'],
          'images': images, 'videos': videos, 'combat': battle, 'healing': healing}
(ROOT / 'reports/november-assets-20261118.json').write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n')
inventory = ROOT / 'reports/image-assets.json'
paths = {row['asset'] for row in images}
existing = [row for row in json.loads(inventory.read_text()) if row['asset'] not in paths]
inventory.write_text(json.dumps(existing + images, ensure_ascii=False, indent=2) + '\n')
print(json.dumps({'images': len(images), 'largest_image': max(x['bytes'] for x in images),
                  'videos': [(x['id'], round(x['seconds'], 2), x['bytes']) for x in videos]}))
