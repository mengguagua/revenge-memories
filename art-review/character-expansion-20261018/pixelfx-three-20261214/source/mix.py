"""Synchronize the three attack stems with the existing lossless Godot frames.
Use the original HP sample with two voices as in original_audio.gd. Run from
the repository root after capture and pack.py. Keep the old AAC audio intact."""
import json,sys,subprocess
from pathlib import Path
from PIL import Image

root=Path(__file__).resolve().parents[1]
media=root/'media'
capture=Path(sys.argv[1]).resolve()
report=json.loads((capture/'run.json').read_text())
assert not report['errors']
verified=json.loads((root/'qa/verified.json').read_text())
tracks=json.loads((root/'tracks.js').read_text().split('=',1)[1])['game']
sfx=json.loads((root/'sfx/cues.json').read_text())

def health_frames(name,track):
    rows=[]
    for file in track['images']:
        with Image.open(media/file) as frame:
            for y in range(0,frame.height,240):
                x=203 if name=='wind' else 330
                rows.append(frame.crop((x+592,y+151,x+692,y+206)).tobytes())
    images=[rows[i] for i in track['frames']]
    return [i for i in range(1,len(images)) if images[i]!=images[i-1]]

stats={}
for record in report['records']:
    key=next(k for k,v in verified.items() if v['source']==record['source'])
    g=tracks[key]
    hp=health_frames(key,g)
    cues=sfx[key]
    assert not record['layout'] and record['contacts']==record['commits']==1
    assert [int(h) for _,h in record['hp_steps']]==verified[key]['targetHP'][1:]
    assert record['actual_hp']==g['hp'] and record['source_hp']==verified[key]['casterHP'][1]
    assert len(hp)==40-g['hp'] and g['drop']==hp[0]
    assert [cue for _,cue in record['cues']]==[s['key'] for s in cues]+['hp_tick']*len(hp)
    stats[key]={'frames':len(g['frames']),'events':[], 'hpFrames':hp, 'hpGainDB':-10,
        'engineCues':[c for _,c in record['cues']],'commits':1}
    for cue,(ts,event) in zip(cues,record['cues']):
        stats[key]['events'].append(dict(key=event,frame=g['hit']+round(cue['time']*60),
            engineMsFromContact=round((ts-record['cues'][2][0])*1000)))
assert set(stats)==set(tracks)
(capture/'frames.json').write_text(json.dumps(stats))
subprocess.run([sys.argv[2],str(root/'source'/'render_audio.py'),str(capture)],check=True)
