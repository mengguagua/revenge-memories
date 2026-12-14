"""Mix and check stereo samples; the engine's registered events remain unchanged."""
import json,sys
from pathlib import Path
import numpy as np
import soundfile as sf
from scipy import signal
from trial_inputs import prepare_inputs

root=Path(__file__).resolve().parents[1]
prepare_inputs(root)
out=root/'media'
source_dir=Path(sys.argv[1])
stats=json.loads((source_dir/'frames.json').read_text())
recipes=json.loads((root/'sfx/cues.json').read_text())
tick,sr=sf.read('actual/assets/sfx/20261024/rm_sfx_12.ogg')
assert sr==44100
step=sr//60

def db(v):
    return round(20*np.log10(max(1e-12,v)),2)

for key,data in stats.items():
    n=data['frames']*step
    samples=np.zeros((n,2))
    rec=next(row for row in json.loads((source_dir/'run.json').read_text())['records']
             if row['cues'][0][1]==data['events'][0]['key'])
    rec_pcm,r=sf.read(source_dir/(rec['key']+'.wav'))
    assert r==sr
    for entry,cue in zip(data['events'],recipes[key],strict=True):
        x,r=sf.read(root/'sfx'/(entry['key']+'.wav'))
        assert sr==r and abs(len(x)/sr-cue['duration'])<1/sr
        gain=cue['gain']*.65
        # Confirm this exact stem reached the Godot mixer, including low-level tails.
        mono=x.mean(axis=1)
        match=signal.correlate(rec_pcm.mean(axis=1),mono,method='fft')
        measured=float(match.max()/np.dot(mono,mono))
        assert measured>.18, (entry['key'],measured)
        at=entry['frame']*step
        assert at>=0 and at+len(x)<=n
        samples[at:at+len(x)]+=x*gain
        entry.update(engineMatchGain=round(measured,3),peakDBFS=db(abs(x).max()))
    # Ticks are separate from the attack. Preserve each visual decrement and
    # fade the tail only when reusing the same voice two ticks later.
    ui=np.zeros_like(samples)
    for i,frame in enumerate(data['hpFrames']):
        p=frame*step
        stop=data['hpFrames'][i+2]*step if i+2<len(data['hpFrames']) else n
        v=tick[:stop-p].copy()
        v[-88:]*=np.linspace(1,0,88)[:,None]
        ui[p:p+len(v)]+=v*.65*10**(data['hpGainDB']/20)
    samples+=ui
    target=out/(key+'-new.wav')
    sf.write(target,samples,sr,subtype='PCM_16')
    v,r=sf.read(target)
    assert np.isfinite(v).all() and len(v)==n and r==sr
    peak=db(np.max(abs(signal.resample_poly(v,4,1,axis=0))))
    assert peak< -1.5,peak
    corr=float(np.corrcoef(v.T)[0,1])
    assert corr>.3
    entry=data['events'][2]
    impact,_=sf.read(root/'sfx'/(entry['key']+'.wav'))
    index=int(np.argmax(signal.correlate(v.mean(axis=1),impact.mean(axis=1),mode='valid')))
    error=index-entry['frame']*step
    assert abs(error)<=2
    data.update(truePeakDBTP=peak,contactSampleError=error,stereoCorrelation=round(corr,3))
    print(key,peak,'dBTP',error,'sample offset',len(data['hpFrames']),'HP ticks')
(root/'qa/sound.json').write_text(json.dumps(stats,indent=2)+'\n')
