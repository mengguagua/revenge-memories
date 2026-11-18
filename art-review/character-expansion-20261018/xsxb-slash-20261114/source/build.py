"""Offline 2D pixel port of XSXB-Slash's ribbon/age/dissolve recipe.

Algorithm reference: source/upstream/{SPEC.md,xsxb_slash_trail.gdshaderinc}.
MIT Copyright (c) 2026 sparklecatta-lang. Original native pixel textures and
the game's measured blade keypoints are authored here, without a 3D render,
downscaling a high-resolution trail, bloom, extra particles or gameplay code.
"""
import bisect
import hashlib
import json
import math
import subprocess
from pathlib import Path
from PIL import Image, ImageDraw, ImageChops

HERE = Path(__file__).resolve().parents[1]
ROOT = HERE.parents[2]
MEDIA = HERE/'media'
META = json.loads((HERE/'source/capture.json').read_text())
SOURCE = META['frames']
FPS = 60
NATIVE_FPS = META['native_fps']
CONTACT = META['contact_time']
# Copper sword: restrained warm metal. Quantized pixel coverage, no smooth glow.
PALETTE = ['#66565b', '#9c7d70', '#c6ab91', '#f1dec0']
KEYS = [
    [84.80,104.0,94.0,-.70,15.0],
    [85.10,103.5,95.0,-1.48,16.0],
    [85.40,101.5,101.0,-2.25,16.0],
    [85.70,98.0,112.0,-3.02,15.5],
    [86.00,98.0,119.0,-3.68,12.1],
]
RECIPE = {
    'format':'XSXB-Slash-offline-pixel-2d','version':1,'seed':668801,
    'source_repository':'https://github.com/sparklecatta-lang/XSXB-Slash',
    'native_size':[256,128],'fps':60,'pixel_grid':1,'palette':PALETTE,
    'animation':'reviewed/hunapu-battle/original_class_21_normal',
    'actor':'hunapu','weapon_index':0,'weapon':'铜剑 / 普通近距剑击',
    'contact_tick':90,'hit_count':1,'emission_tick':[84.8,86.0],
    'blade_keys':KEYS,'units':'logical pixels, seconds; angles radians',
    'layers':[
        {'name':'body','widthPx':7.5,'lifeS':.15,'taper':.65,'alpha':.82,'erodeSpeed':.85,'erodeSharp':6.0,'windowNarrow':.45},
        {'name':'rim','widthPx':2.3,'lifeS':.105,'taper':.7,'alpha':1.0,'erodeSpeed':.95,'erodeSharp':7.0,'windowNarrow':.35},
    ],
    'notes':'Native pixel-space triangle rasterization, age UV, filled texture U, taper and dissolve from XSXB. Discrete palette and opacity. No in-game integration.',
}

def mix(a,b,t): return a+(b-a)*t
def clamp(x): return min(1.,max(0.,x))
def hermite(p0,p1,p2,p3,t):
    m0=(p2-p0)*.5; m1=(p3-p1)*.5
    return (2*t**3-3*t*t+1)*p1+(t**3-2*t*t+t)*m0+(-2*t**3+3*t*t)*p2+(t**3-t*t)*m1

def blade(tick):
    at = max(0,min(len(KEYS)-2,bisect.bisect_right([k[0] for k in KEYS],tick)-1))
    a,b=KEYS[at],KEYS[at+1]
    f=clamp((tick-a[0])/(b[0]-a[0]))
    values=[hermite(KEYS[max(0,at-1)][k],a[k],b[k],KEYS[min(len(KEYS)-1,at+2)][k],f) for k in range(1,5)]
    x,y,angle,length=values
    dx,dy=math.cos(angle),math.sin(angle)
    return x+dx*length,y+dy*length,dx,dy

def textures():
    """Design directly on a 64x16 / 32x16 grid, in broad clusters."""
    shape=Image.new('L',(64,16)); highlight=Image.new('L',(64,16)); mask=Image.new('L',(32,16))
    for y in range(16):
        v=1-y/15
        for x in range(64):
            u=x/63
            lower=.18+u*.34
            body=clamp((v-lower)*3.2)*clamp((1-u)*2.6)
            # Large grouped notches, never a per-pixel random speckle.
            notch=0.7 if (x//9+y//4)%7==4 else 1
            shape.putpixel((x,y),int(round(body*notch*3)/3*255))
            highlight.putpixel((x,y),255 if y in [1,2,3] and x<51 and (x//12)%4!=3 else 0)
    for y in range(16):
        for x in range(32):
            n=(math.sin(x/5.1+y/3.3)+math.cos(x/3.7-y/5.4))*.15+.64
            mask.putpixel((x,y),int(round(clamp(n)*4)/4*255))
    for name,im in [('shape',shape),('highlight',highlight),('mask',mask)]: im.save(HERE/f'source/{name}.png',optimize=True)
    return shape,highlight,mask

def color(value): return tuple(int(value[i:i+2],16) for i in (1,3,5))
COLORS=[color(c) for c in PALETTE]
SHAPE,HIGHLIGHT,MASK=textures()

def shade(age,v,dist,now,oldest,layer):
    filled=min(1.,age/max(.001,oldest))
    sv=1-(1-v)*(1+layer['windowNarrow']*age)
    if sv<0:return (0,0,0,0)
    ix=min(63,max(0,int(filled*63))); iy=min(15,max(0,int((1-sv)*15)))
    shp=SHAPE.getpixel((ix,iy))/255
    m=MASK.getpixel((int(dist*.5+now*5)%32,int((v*.8+age*.15)*16)%16))/255
    keep=clamp((m-(-.12+age**1.5*layer['erodeSpeed']+(1-v)*.1))*layer['erodeSharp'])
    coverage=shp*mix(1,m*1.6,.38)*keep*layer['alpha']
    # Solid broad tones, with three opacity levels at the dissolving tail.
    alpha=0 if coverage<.22 else 112 if coverage<.42 else 192 if coverage<.68 else 255
    if layer['name']=='rim':
        if v<.36:return (0,0,0,0)
        tone=3 if age<.33 else 2 if age<.65 else 1
    else: tone=2 if v>.63 and age<.6 else 1 if age<.72 else 0
    return (*COLORS[tone],alpha)

def triangle(im,vertices,now,oldest,layer):
    a,b,c=vertices
    denom=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
    if abs(denom)<1e-8:return
    box=(max(0,math.floor(min(p[0] for p in vertices))),max(0,math.floor(min(p[1] for p in vertices))),min(255,math.ceil(max(p[0] for p in vertices))),min(127,math.ceil(max(p[1] for p in vertices))))
    for y in range(box[1],box[3]+1):
        for x in range(box[0],box[2]+1):
            px,py=x+.5,y+.5
            u=((b[1]-c[1])*(px-c[0])+(c[0]-b[0])*(py-c[1]))/denom
            v=((c[1]-a[1])*(px-c[0])+(a[0]-c[0])*(py-c[1]))/denom
            w=1-u-v
            if min(u,v,w)<-1e-6:continue
            vals=[a[k]*u+b[k]*v+c[k]*w for k in range(2,5)]
            rgba=shade(*vals,now,oldest,layer)
            if rgba[3]>im.getpixel((x,y))[3]:im.putpixel((x,y),rgba)

def trail(clock):
    im=Image.new('RGBA',(256,128))
    # Match recorded source poses, including the brief native strike hold.
    tick=90+(clock-CONTACT)*NATIVE_FPS
    begin,end=KEYS[0][0],min(tick,KEYS[-1][0])
    if tick<begin:return im
    count=max(1,math.ceil((end-begin)*24))
    samples=[]; dist=0.; last=None
    for i in range(count+1):
        k=mix(begin,end,i/count)
        x,y,dx,dy=blade(k)
        if last:dist+=math.hypot(x-last[0],y-last[1])
        samples.append((x,y,dx,dy,(tick-k)/NATIVE_FPS,dist));last=(x,y)
    for layer in RECIPE['layers']:
        visible=[s for s in samples if 0<=s[4]<layer['lifeS']]
        if len(visible)<2:continue
        oldest=visible[0][4]/layer['lifeS']; quads=[]
        for x,y,dx,dy,age,dist in visible:
            age=clamp(age/layer['lifeS']); width=layer['widthPx']*(1-layer['taper']*age)
            quads.append(((x-dx*width,y-dy*width,age,0.,dist),(x,y,age,1.,dist)))
        part=Image.new('RGBA',(256,128))
        for (ai,ao),(bi,bo) in zip(quads,quads[1:]):
            triangle(part,[ai,bi,ao],clock,oldest,layer);triangle(part,[ao,bi,bo],clock,oldest,layer)
        im=Image.alpha_composite(im,part)
    return im

def observed_frame(at):
    return max(0,bisect.bisect_right([r['time'] for r in SOURCE],at)-1)

def encode(path,frames,size):
    cmd=['/opt/homebrew/bin/ffmpeg','-v','error','-y','-f','rawvideo','-pixel_format','rgb24','-video_size',f'{size[0]}x{size[1]}','-framerate','60','-i','pipe:0','-an','-c:v','libx264','-preset','fast','-crf','12','-pix_fmt','yuv420p','-movflags','+faststart',str(path)]
    p=subprocess.Popen(cmd,stdin=subprocess.PIPE)
    for frame in frames:p.stdin.write(frame.convert('RGB').tobytes())
    p.stdin.close();assert p.wait()==0

def build(finalize=None):
    duration=math.ceil((SOURCE[-1]['time']+.35)*FPS)/FPS
    count=round(duration*FPS); current=[]; candidate=[]; effects=[]; before_fields=[]; after_fields=[];changed=[]
    for n in range(count):
        at=n/FPS; idx=observed_frame(at)
        original=Image.open(HERE/f'source/capture/current/{idx:04d}.png').convert('RGBA')
        clean=Image.open(HERE/f'source/capture/clean/{idx:04d}.png').convert('RGBA')
        foreground=Image.open(HERE/f'source/capture/foreground/{idx:04d}.png').convert('RGBA')
        fx=trail(at); effects.append(fx)
        area=clean.crop((191,0,447,128));area=Image.alpha_composite(area,fx)
        # Put weapon, hand, face and the actual target in front of the trail,
        # only where the new trail exists. Preserve existing impact elsewhere.
        mask=fx.getchannel('A').point(lambda v:255 if v else 0)
        front=foreground.copy();front.putalpha(ImageChops.multiply(front.getchannel('A'),mask))
        area=Image.alpha_composite(area,front)
        if finalize is not None:area=finalize(at,area,original.crop((191,0,447,128)))
        clean.paste(area,(191,0))
        current.append(original);candidate.append(clean)
        before_fields.append(original.crop((191,0,447,128)));after_fields.append(area)
        diff=ImageChops.difference(original.convert('RGB'),clean.convert('RGB')).getbbox()
        if diff:changed.append({'frame':n,'time':at,'bounds':diff})
    # Lossless native strips give the page exact stepping without video artifacts.
    atlas=[]
    for start in range(0,count,16):
        names=[]
        for name,frames in [('current',before_fields),('candidate',after_fields)]:
            sheet=Image.new('RGB',(256*4,128*4))
            for i,im in enumerate(frames[start:start+16]):sheet.paste(im,(i%4*256,i//4*128))
            filename=f'{name}-{start//16:02d}.png';sheet.save(MEDIA/filename,optimize=True);names.append(MEDIA.name+'/'+filename)
        atlas.append(names)
    # Native effect-only atlas, tight bounds with intact transparent margins.
    box=None
    for im in effects:
        b=im.getbbox()
        if b:box=(min(box[0],b[0]),min(box[1],b[1]),max(box[2],b[2]),max(box[3],b[3])) if box else b
    assert box
    box=(box[0]-2,box[1]-2,min(256,box[2]+2),min(128,box[3]+2))
    live=[i for i,im in enumerate(effects) if im.getbbox()];a,b=live[0],live[-1]+2
    cells=[im.crop(box) for im in effects[a:b]]
    sheet=Image.new('RGBA',((box[2]-box[0])*8,(box[3]-box[1])*math.ceil(len(cells)/8)))
    for i,im in enumerate(cells):sheet.paste(im,(i%8*im.width,i//8*im.height))
    sheet.save(MEDIA/'sword-trail.png',optimize=True)
    recipe=RECIPE|{'sheet':{'path':MEDIA.name+'/sword-trail.png','frame_size':list(cells[0].size),'columns':8,'frames':len(cells),'fps':60,'loop':False,'start_time':a/FPS,'pivot':[-box[0],-box[1]],'battle_rect':list(box)}}
    (HERE/'source/recipe.json').write_text(json.dumps(recipe,ensure_ascii=False,indent=2))
    # Paired movie is convenient for opening outside the interactive player.
    paired=[]
    for a0,b0 in zip(current,candidate):
        im=Image.new('RGB',(1184,240));im.paste(a0,(0,0));im.paste(b0,(592,0));paired.append(im)
    encode(MEDIA/'comparison.mp4',paired,(1184,240))
    peak=max(live,key=lambda i:sum(1 for v in effects[i].getchannel('A').getdata() if v))
    poster=Image.new('RGB',(512,128));poster.paste(before_fields[peak],(0,0));poster.paste(after_fields[peak],(256,0));poster.save(MEDIA/'poster.png',optimize=True)
    # Deep/light background and native / enlarged verification of exact frames.
    qa=Image.new('RGB',(1024,5*300),(24,34,42));draw=ImageDraw.Draw(qa)
    for row,frame in enumerate([live[0],peak,min(live[-1],round(CONTACT*60)),live[-1],live[-1]+1]):
        draw.text((8,row*300+8),f'frame {frame} / {frame/60:.3f}s / current | candidate',fill='white')
        for col,im in enumerate([before_fields[frame],after_fields[frame]]):qa.paste(im.resize((512,256),Image.Resampling.NEAREST),(col*512,row*300+34))
    qa.save(HERE/'qa/keyframes.png',optimize=True)
    strip=Image.new('RGB',(768,168),(22,32,42));d=ImageDraw.Draw(strip)
    for col,bg in enumerate(['#15222c','#e3d7bf']):
        panel=Image.new('RGBA',(256,128),bg);panel=Image.alpha_composite(panel,effects[peak]);strip.paste(panel,(col*256,24))
    strip.paste(after_fields[peak],(512,24));d.text((4,4),'dark / light / native actual field',fill='white');strip.save(HERE/'qa/native-backgrounds.png',optimize=True)
    data={'fps':60,'frames':count,'duration':duration,'contact':CONTACT,'peak':peak,'release':live[0]/FPS,'lastTrail':live[-1]/FPS,'atlases':atlas,'atlasCells':16,'atlasColumns':4,'size':[256,128],'video':MEDIA.name+'/comparison.mp4','recipe':'source/recipe.json','currentLabel':'现有刀光 · 当前实机','candidateLabel':'XSXB 离线样板 · 铜剑短拖尾'}
    (HERE/'data.js').write_text('window.SLASH_REVIEW='+json.dumps(data,ensure_ascii=False)+';\n')
    manifest=[]
    for p in sorted((HERE/'media').iterdir()):
        item={'path':str(p.relative_to(HERE)),'bytes':p.stat().st_size}
        if p.suffix=='.png':
            im=Image.open(p);item['pixels']=list(im.size)
            item['purpose']='native effect atlas' if p.name=='sword-trail.png' else 'lossless comparison frames'
        manifest.append(item)
    (HERE/'qa/assets.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2))
    assert all(191<=r['bounds'][0] and r['bounds'][2]<=447 and r['bounds'][1]>=0 and r['bounds'][3]<=128 for r in changed)
    before=json.loads((HERE/'source/runtime-before-sha256.json').read_text())
    unchanged=all((ROOT/p).is_file() and hashlib.sha256((ROOT/p).read_bytes()).hexdigest()==sha for p,sha in before.items())
    # Confirm proposal equals current away from the deliberately changed strike.
    verification={'passed':unchanged and META['passed'],'runtime_unchanged':unchanged,'runtime_files_checked':len(before),'capture':{k:META[k] for k in ['guard','program','contact_tick','contacts','commits','actual_target_hp','battle_rect','errors']},'pair_clock':'one production capture, 60fps lossless frame index shared by both sides','changed_frame_count':len(changed),'changed_time_range':[changed[0]['time'],changed[-1]['time']],'trail_frames':len(cells),'trail_native_rect':box,'effect_ends_empty':not cells[-1].getbbox(),'no_changes_outside_battlefield':True,'peak_frame':peak,'visual_review':'pending','scope':'Offline proposal only; no source, runtime assets, save, phone install or export changes.'}
    (HERE/'qa/verification.json').write_text(json.dumps(verification,ensure_ascii=False,indent=2))
    print(json.dumps(verification,ensure_ascii=False,indent=2))

if __name__=='__main__': build()
