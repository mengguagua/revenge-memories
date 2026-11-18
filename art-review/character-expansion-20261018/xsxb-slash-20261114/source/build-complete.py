"""Package the original XSXB WebGL renders. No custom effect renderer here."""
from pathlib import Path
from PIL import Image,ImageDraw,ImageChops
import bisect,json,math,subprocess,hashlib

HERE=Path(__file__).resolve().parents[1]
ROOT=HERE.parents[2]
MEDIA=HERE/'media-v3'
CAP=json.loads((HERE/'source/capture.json').read_text())
SOURCE=CAP['frames'];TIMES=[r['time'] for r in SOURCE]
CONFIG=json.loads((HERE/'source/full-config.json').read_text())
REPORT=json.loads((HERE/'qa-v3/full-render.json').read_text())
assert REPORT['passed'] and not REPORT['exceptions']
RENDERED={r['frame']:r for r in REPORT['records']}
FPS=60;SIZE=(512,256);COUNT=236

def encode(path,images,size,fps=60):
    p=subprocess.Popen(['/opt/homebrew/bin/ffmpeg','-v','error','-y','-f','rawvideo','-pixel_format','rgb24','-video_size',f'{size[0]}x{size[1]}','-framerate',str(fps),'-i','pipe:0','-an','-c:v','libx264','-preset','fast','-crf','13','-pix_fmt','yuv420p','-movflags','+faststart',str(path)],stdin=subprocess.PIPE)
    for im in images:p.stdin.write(im.convert('RGB').tobytes())
    p.stdin.close();assert p.wait()==0

current=[];candidate=[];full_a=[];full_b=[];changes=[]
for n in range(COUNT):
    idx=max(0,bisect.bisect_right(TIMES,n/FPS)-1)
    original=Image.open(HERE/f'source/capture/current/{idx:04d}.png').convert('RGB').resize((1184,480),Image.Resampling.NEAREST)
    clean=Image.open(HERE/f'source/capture/clean/{idx:04d}.png').convert('RGB').resize((1184,480),Image.Resampling.NEAREST)
    field=original.crop((382,0,894,256))
    if n in RENDERED:
        proposed=Image.open(HERE/f'source/full-frames/{n:04d}.png').convert('RGB')
    else:proposed=field.copy()
    result=original.copy();result.paste(proposed,(382,0))
    diff=ImageChops.difference(original,result).getbbox()
    if diff:
        assert 382<=diff[0] and diff[2]<=894 and 0<=diff[1] and diff[3]<=256
        changes.append({'frame':n,'bounds':diff})
    current.append(field);candidate.append(proposed);full_a.append(original);full_b.append(result)

atlases=[]
for start in range(0,COUNT,16):
    paths=[]
    for name,frames in [('current',current),('candidate',candidate)]:
        im=Image.new('RGB',(2048,1024))
        for k,frame in enumerate(frames[start:start+16]):im.paste(frame,(k%4*512,k//4*256))
        path=MEDIA/f'{name}-{start//16:02d}.png';im.save(path,optimize=True);paths.append('media-v3/'+path.name)
    atlases.append(paths)

paired=[]
for a,b in zip(full_a,full_b):
    im=Image.new('RGB',(2368,480));im.paste(a,(0,0));im.paste(b,(1184,0));paired.append(im)
encode(MEDIA/'comparison.mp4',paired,(2368,480))
references=[Image.open(HERE/f'source/reference-full/{n:04d}.png').convert('RGB') for n in range(73)]
encode(MEDIA/'source-reference.mp4',references,(768,512),30)
references[6].save(MEDIA/'reference-poster.png',optimize=True)
poster=Image.new('RGB',(1024,256));poster.paste(current[92],(0,0));poster.paste(candidate[92],(512,0));poster.save(MEDIA/'poster.png',optimize=True)

alive=[r['frame'] for r in REPORT['records'] if any(any(c[k]>0 for k in ['sparks','drops','smoke']) or any(c['samples']) for c in r['counts'])]
data={'revision':3,'fps':60,'frames':COUNT,'duration':COUNT/FPS,'contact':CAP['contact_time'],'peak':92,'release':CONFIG['phases'][0]['onset'],'stage1':CONFIG['phases'][0]['onset'],'stage1End':1.483765,'stage2':CONFIG['phases'][1]['onset'],'stage2Peak':92/60,'lastTrail':max(alive)/60,'size':[512,256],'nativeSize':[256,128],'nativeScale':2,'atlasCells':16,'atlasColumns':4,'atlases':atlases,'video':'media-v3/comparison.mp4','reference':'media-v3/source-reference.mp4','candidateLabel':'XSXB 原工程完整示例 · 直接 WebGL 烘焙'}
(HERE/'data-v3.js').write_text('window.SLASH_REVIEW='+json.dumps(data,ensure_ascii=False)+';\n')

qa=Image.new('RGB',(1024,5*288),(24,34,42));draw=ImageDraw.Draw(qa)
for row,n in enumerate([87,89,92,99,115]):
    draw.text((8,row*288+4),f'Original XSXB complete WebGL / frame {n} / {n/60:.3f}s / current | complete',fill='white')
    qa.paste(current[n],(0,row*288+26));qa.paste(candidate[n],(512,row*288+26))
qa.save(HERE/'qa-v3/keyframes.png',optimize=True)

maxima={k:max(c[k] for r in REPORT['records'] for c in r['counts']) for k in ['sparks','drops','smoke']}
assert all(v>0 for v in maxima.values())
before=json.loads((HERE/'source/runtime-before-v3-sha256.json').read_text())
changed=[p for p,sha in before.items() if hashlib.sha256((ROOT/p).read_bytes()).hexdigest()!=sha]
assert not changed
verification={'passed':True,'revision':3,'source':'Unmodified original WebGL geometry, GLSL, particle simulator, UnrealBloomPass and OutputPass; author fable example recipe and PNGs','source_index_sha256':hashlib.sha256((HERE/'source/upstream-full/index.original.html').read_bytes()).hexdigest(),'custom_shader_or_pixel_arc_renderer_used':False,'post_render_effect_simplification':False,'render_resolution':[512,256],'game_native_size':[256,128],'composition':'Original renderer draws over captured clean Godot background plates; full output pasted only into battle field. No palette reduction or hand-drawn replacement.','layers':REPORT['setup']['layers'],'features_max_alive':maxima,'bloom_strength':REPORT['setup']['recipe']['preview']['bloomStrength'],'phase_mapping':CONFIG['phases'],'actual_game_contacts':CAP['contacts'],'actual_game_commits':CAP['commits'],'runtime_unchanged':True,'runtime_files_checked':len(before),'outside_battlefield_unchanged':True,'source_reference_video':True,'exceptions':REPORT['exceptions'],'visual_review':'pending','scope':'Offline comparison only; no runtime assets, game code, save or device installation changes.'}
(HERE/'qa-v3/verification.json').write_text(json.dumps(verification,ensure_ascii=False,indent=2))
print(json.dumps(verification,ensure_ascii=False,indent=2))
