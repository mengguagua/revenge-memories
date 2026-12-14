"""Lossless comparison playback. Deduplicate consecutive source frames and
keep gameplay and references on separate tracks. No synthetic tween frames."""
import bisect, hashlib, json, subprocess, sys
from pathlib import Path
from PIL import Image, ImageChops

tmp = Path(sys.argv[1])
out = Path(__file__).resolve().parents[1]
live='--game' in sys.argv
media = out/('game' if live else 'media')
media.mkdir(exist_ok=True)
jobs = json.loads((tmp/('all.json' if live else 'jobs.json')).read_text())
refs = {} if live else json.loads((tmp/'refs.json').read_text())
w,h = 592,240
fps = 60
sizes = []
report = {}
bundle = {'game':{}, 'ref':{}}

def write(name, data):
    path = media/(name+'.webp')
    data.save(path, lossless=True, method=4)
    assert ImageChops.difference(Image.open(path).convert('RGB'),data).getbbox() is None
    sizes.append([path.name,*data.size,path.stat().st_size])
    return path.name

def sheets(name, images, nx, ny):
    result=[]
    for i in range(0,len(images),nx*ny):
        block=images[i:i+nx*ny]
        a,b=block[0].size
        data=Image.new('RGB',(a*nx,b*((len(block)+nx-1)//nx)))
        for j,frame in enumerate(block):
            data.paste(frame,(j%nx*a,j//nx*b))
        result.append(write(f'{name}-{i//(nx*ny)}',data))
    return dict(images=result,nx=nx,ny=ny)

def closest(times,t):
    i=bisect.bisect_left(times,t)
    return max(0,i-1) if i==len(times) or (i and t-times[i-1] < times[i]-t) else i

def take(folder, job):
    path=tmp/folder/job['id']
    meta=json.loads(path.with_suffix('.json').read_text())
    assert not meta['layout']
    assert meta['contacts']==meta['commits']==1
    assert meta['expected_hp']==meta['actual_hp']==int(job['event']['hp_after'])
    assert [int(hp) for t,hp in meta['hp_steps']]==list(range(int(job['target']['hp'])-1,meta['actual_hp']-1,-1))
    assert meta['view']==[w,h]
    return meta,path.with_suffix('.rgb').open('rb')

def capture(f,i):
    f.seek(i*w*h*3)
    return Image.frombytes('RGB',(w,h),f.read(w*h*3))

names=['wind','stone','sun','stone-near','sun-near','wind-promoted','wind-far','wind-counter','sun-heavy']
for key,job in zip(names,jobs):
    old,f0=take('before',job)
    new,f1=take('final',job)
    assert old['event']==new['event'] and old['source']==new['source']
    assert old['source_hp']==new['source_hp']
    cues=[cue for _,cue in new['cues']]
    if live:
        assert not new['native_visibility']
        assert new['origins']==old['origins']
        prefix={'wind':'eileen-wind','stone':'rockspit','sun':'suncrown'}[key.split('-')[0]]
        assert cues==[prefix+'-'+s for s in ('charge','release','resolve')]+['hp_tick']*len(new['hp_steps'])
        assert len(new['levels'])==len(new['hp_steps']) and all(abs(db+13.74173)<.001 for db in new['levels'])
    else:
        assert cues==[cue for _,cue in old['cues']]
    anchor=round(new['contact']*fps)
    # Show equivalent HUD steps, even when a GPU readback landed one frame late.
    # The after recording is the master. Retain the before frame intact.
    hp_indices=[[bisect.bisect_left(m['times'],t) for t,hp in m['hp_steps']] for m in (old,new)]
    def displayed(index,indices):
        return bisect.bisect_right(indices,index)
    frames=[]; timeline=[]; hashes={}; pairs=[]
    n=round(new['times'][-1]*fps)+1
    for i in range(n):
        age=(i-anchor)/fps
        a,b=(closest(m['times'],m['contact']+age) for m in (old,new))
        j=displayed(b,hp_indices[1])
        lo=hp_indices[0][j-1] if j else 0
        hi=hp_indices[0][j]-1 if j<len(hp_indices[0]) else len(old['times'])-1
        a=max(lo,min(hi,a))
        assert displayed(a,hp_indices[0])==j
        if i==anchor:
            assert old['times'][a]==old['contact'] and new['times'][b]==new['contact']
        if pairs:
            assert a>=pairs[-1][0] and b>=pairs[-1][1]
        pairs.append([a,b])
        im=Image.new('RGB',(2*w,h))
        im.paste(capture(f0,a))
        im.paste(capture(f1,b),(w,0))
        for x in (203,330):
            left=im.crop((x,151,x+100,206))
            right=im.crop((x+w,151,x+w+100,206))
            assert not ImageChops.difference(left,right).getbbox(), (key,i,'HP')
        digest=hashlib.sha256(im.tobytes()).digest()
        if digest not in hashes:
            hashes[digest]=len(frames)
            frames.append(im)
        timeline.append(hashes[digest])
    f0.close();f1.close()
    if not live:
        wav=tmp/'final'/(job['id']+'.wav')
        subprocess.run(['ffmpeg','-hide_banner','-v','error','-y','-i',str(wav),'-c:a','aac','-b:a','160k',
                        '-movflags','+faststart',str(media/(key+'.m4a'))],check=True)
    bundle['game'][key]=dict(**sheets(key,frames,1,10 if live else 14),frames=timeline,hit=anchor,
        hp=new['actual_hp'],audio=key+'.m4a',drop=round(new['hp_steps'][0][0]*fps))
    report[key]=dict(name=job['title'],actor=job['actor']['id'],target=job['target']['id'],
        weapon=int(job['event']['weapon_index']),source=new['source'],hitTick=new['ticks'][pairs[anchor][1]][0],
        damage=new['event']['damage'],contactFrame=anchor,contacts=new['contacts'],commits=new['commits'],
        targetHP=[job['target']['hp']]+[hp for _,hp in new['hp_steps']],casterHP=[job['actor']['hp'],new['source_hp']],
        audio=cues,layoutErrors=new['layout'],frames=n,hpPixelMismatches=0)
    if live:
        report[key].update(positions=new['origins'],hpTrimDb=-10,recording=job['id'])
    print(key,anchor,len(frames),n,flush=True)

for key,r in refs.items():
    a,b=r['w'],r['h']
    with (tmp/(key+'.rgba')).open('rb') as f:
        ims=[Image.frombytes('RGBA',(a,b),f.read(a*b*4)).convert('RGB') for _ in range(r['n'])]
    bundle['ref'][key]={**r,**sheets('fx-'+key,ims,5,3 if key=='sun' else 6)}
if live:
    (out/'game.js').write_text('window.gameTakes='+json.dumps(bundle['game'],ensure_ascii=False,separators=(',',':'))+'\n')
else:
    (out/'tracks.js').write_text('window.tracks='+json.dumps(bundle,ensure_ascii=False,separators=(',',':'))+'\n')
(out/'qa'/('game.json' if live else 'verified.json')).write_text(json.dumps(report,indent=2,ensure_ascii=False)+'\n')
(out/'qa'/('game.tsv' if live else 'media.tsv')).write_text('sheet\twidth\theight\tbytes\n'+''.join('\t'.join(map(str,s))+'\n' for s in sizes))
print('WebP sizes',max(s[-1] for s in sizes),sum(s[-1] for s in sizes))
