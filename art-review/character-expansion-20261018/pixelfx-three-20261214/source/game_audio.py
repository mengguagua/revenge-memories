"""Align stereo Godot captures from the old and installed builds to the contact frame."""
import json
from pathlib import Path
import subprocess
import sys

import numpy as np
from scipy.signal import correlate
import soundfile as sf

root = Path(__file__).resolve().parent.parent
runs = Path(sys.argv[1])
original = root.parent / 'pixelfx-runtime-20261106/source/magic-sound-r3-20261107/audio/masters'
current = root.parents[2] / 'actual/assets/sfx/battle-fx'
report = ['take\tmix\toffset_ms\tencoded_error_samples\tpeak_dbfs']
for key, job in json.loads((root/'qa/game.json').read_text()).items():
    name = dict(wind='wind',stone='rockspit',sun='suncrown')[key.split('-')[0]]
    for folder, suffix, bank in [('before','',original), ('final','-new',current)]:
        cue = 'eileen-wind' if name == 'wind' and suffix else name
        src, rate = sf.read(runs/folder/(job['recording']+'.wav'), always_2d=True)
        hit, hz = sf.read(bank/(cue+'-resolve.wav'), always_2d=True)
        assert rate == hz == 44100 and src.shape[1] == 2
        hit = hit.mean(axis=1)
        def peak(signal):
            corr = correlate(signal.mean(axis=1),hit,mode='valid')
            assert corr.max()/np.dot(hit, hit) > 0.15, (key,folder,corr.max()/np.dot(hit,hit))
            return int(corr.argmax())
        time = job['contactFrame'] * 735
        shift = time - peak(src)
        assert abs(shift) < rate * .20, (key, folder, shift)
        mix = np.zeros((job['frames']*735,2))
        start = max(0,shift)
        take = src[max(0,-shift):][:len(mix)-start]
        mix[start:start+len(take)] = take
        path = root/'game'/(key+suffix+'.m4a')
        ff = ['ffmpeg','-v','error','-y']
        subprocess.run(ff+['-f','f32le','-ar','44100','-ac','2','-i','pipe:0','-c:a','aac','-b:a','192k','-movflags','+faststart',path],check=True,input=mix.astype('<f4').tobytes())
        decoded = np.frombuffer(subprocess.check_output(ff+['-i',path,'-f','f32le','pipe:1']), '<f4').reshape(-1,2)
        error = peak(decoded)-time
        db = 20*np.log10(np.abs(decoded).max())
        assert abs(error) < 441 and db < 0, (key,folder,error,db)
        report.append(f'{key}\t{folder}\t{shift/44.1:.2f}\t{error}\t{db:.2f}')
(root/'qa/game-audio.tsv').write_text('\n'.join(report)+'\n')
print('\n'.join(report))
