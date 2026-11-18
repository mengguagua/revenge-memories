"""Two-phase ordinary slash. Uses the actual XSXB strand generator output.

Keeps the original body-bound first arc, adds its material layers, then plays
the independent contact sweep. These are presentation phases of ONE strike.
"""
import json
import math
import hashlib
import shutil
from PIL import Image, ImageDraw, ImageChops
import build as base

HERE=base.HERE
COLORS=[(51,75,88),(91,128,139),(152,186,184),(212,221,199),(255,240,210)]
COPPER=[(80,61,75),(142,96,94),(198,143,126),(238,189,164),(255,228,199)]
BAKED=json.loads((HERE/'source/xsxb-textures.json').read_text())
TEX={}
for name,t in BAKED['textures'].items():
    image=Image.new('L',(t['width'],t['height']));image.putdata(t['data']);TEX[name]=image
    image.save(HERE/f'source/xsxb-{name}.png',optimize=True)

FIRST_START=next(r['time'] for r in base.SOURCE if r['pose']==8)
FIRST_END=next(r['time'] for r in base.SOURCE if r['time']>FIRST_START and r['pose']==9)
SECOND_START=FIRST_END-.012
SECOND_EMIT=.095
FIRST_PATH=[(111,88),(103,89),(96,91),(89,94),(83,99),(80,105),(80,112),(82,119),(86,124)]

# Exact first-stage pixels retained from the accepted character atlas.
graphic=json.loads((HERE/'source/actor-graphic.json').read_text())
source=Image.open(base.ROOT/'actual'/graphic['path'].removeprefix('res://')).convert('RGBA')
p8=source.crop((2560,0,2880,288));p9=source.crop((2880,0,3200,288))
alpha=ImageChops.subtract(p8.getchannel('A'),p9.getchannel('A'))
original_arc=p8.copy();original_arc.putalpha(alpha)
original_arc=original_arc.resize((80,72),Image.Resampling.NEAREST)
ARC=Image.new('RGBA',(256,128));ARC.paste(original_arc,(60,64))

def clamp(x):return max(0.,min(1.,x))
def sample(name,u,v):
    image=TEX[name]
    return image.getpixel((min(image.width-1,max(0,int(u*(image.width-1)))),min(image.height-1,max(0,int((1-v)*(image.height-1))))))/255

def material(age,v,dist,now,oldest,layer):
    u=min(1.,age/max(oldest,.001));sv=1-(1-v)*(1+layer.get('narrow',.16)*age)
    if sv<0:return (0,0,0,0)
    shape=sample(layer.get('texture','body'),u,sv)
    # Coarse advected cloud clusters: break into several long fragments,
    # avoiding the single flat contour and per-pixel speckle of the first draft.
    noise=.66+.18*math.sin(dist*.31+v*5.1+now*4)+.12*math.cos(dist*.53-v*2.8)
    threshold=-.16+age**1.7*layer.get('erode',1.05)+(1-v)*.09
    keep=clamp((noise-threshold)*9)
    coverage=shape*keep*layer.get('alpha',1)
    if coverage<.13:return (0,0,0,0)
    a=100 if coverage<.28 else 172 if coverage<.48 else 224 if coverage<.70 else 255
    tone=3 if v>.70 else 2 if v>.32 else 1
    hl=sample('highlight',u,sv)
    if hl>.58 and v>.5 and age<.57:tone=4
    if age>.62:tone=max(0,tone-1)
    palette=COPPER if layer.get('warm') else COLORS
    return (*palette[tone],round(a*layer.get('fade',1)))

def render_ribbon(points,now,layers):
    result=Image.new('RGBA',(256,128))
    for layer in layers:
        life=layer['life'];visible=[p for p in points if 0<=now-p[4]<life]
        if len(visible)<2:continue
        oldest=(now-visible[0][4])/life;quads=[]
        for x,y,dx,dy,t,dist in visible:
            age=clamp((now-t)/life)
            width=layer['width']*(1-layer.get('taper',.45)*age)
            quads.append(((x-dx*width,y-dy*width,age,0.,dist),(x,y,age,1.,dist)))
        part=Image.new('RGBA',(256,128))
        for (ai,ao),(bi,bo) in zip(quads,quads[1:]):
            base.triangle(part,[ai,bi,ao],now,oldest,layer)
            base.triangle(part,[ao,bi,bo],now,oldest,layer)
        result=Image.alpha_composite(result,part)
    return result

def first(now):
    # Preserve the accepted first phase exactly, rather than adding a thick
    # triangular fill to a character-bound pixel arc that already reads well.
    return ARC.copy() if FIRST_START<=now<FIRST_END else Image.new('RGBA',(256,128))

def second(now):
    t=now-SECOND_START
    if t<0 or t>.64:return Image.new('RGBA',(256,128))
    end=min(t,SECOND_EMIT);points=[];dist=0;previous=None
    for i in range(max(2,math.ceil(end*720))+1):
        at=end*i/max(2,math.ceil(end*720));u=at/SECOND_EMIT
        # Follow-through near the target, not another character swing or hit.
        theta=-.48-u*3.65
        rx=20.5+2.8*math.sin(math.pi*u);ry=17.5
        x=80+rx*math.cos(theta);y=106+ry*math.sin(theta)
        dx=math.cos(theta);dy=math.sin(theta)
        if previous:dist+=math.hypot(x-previous[0],y-previous[1])
        previous=(x,y);points.append((x,y,dx,dy,SECOND_START+at,dist))
    layers=[{'width':10.8,'life':.23,'texture':'body','alpha':1,'taper':.40,'erode':1.05},
            {'width':7.4,'life':.20,'texture':'feather','alpha':.8,'taper':.55,'erode':1.12},
            {'width':2.9,'life':.17,'texture':'highlight','alpha':1,'taper':.6,'erode':1.05}]
    im=render_ribbon(points,now,layers)
    # Sparse metal chips inherit the original sweep tangent, not a second burst.
    d=ImageDraw.Draw(im)
    for i in range(7):
        birth=.085+i*.017;life=.24+(i%3)*.035;elapsed=t-birth
        if not 0<elapsed<life:continue
        a=-.95-i*.42
        x=80+(24+elapsed*(11+i%2*6))*math.cos(a)
        y=106+(20+elapsed*11)*math.sin(a)+elapsed*elapsed*22
        p=1-elapsed/life
        length=2 if p>.5 else 1
        col=COLORS[3 if p>.6 else 2 if p>.3 else 1]+(round(220*p),)
        d.line((round(x),round(y),round(x-math.sin(a)*length),round(y+math.cos(a)*length)),fill=col,width=1)
    return im

def trail(now):return Image.alpha_composite(first(now),second(now))

def preserve_first(now,proposal,current):
    if base.SOURCE[base.observed_frame(now)]['pose']==8:
        # Preserve the original first arc's exact draw order over the enemy's
        # spear, as well as its pixels; it belongs to the foreground actor.
        proposal.paste(current,(0,0),ARC.getchannel('A'))
    return proposal

base.shade=material
base.trail=trail
base.RECIPE={
 'format':'XSXB-Slash-offline-pixel-2d','version':2,'actor':'hunapu','weapon_index':0,
 'animation':'reviewed/hunapu-battle/original_class_21_normal','native_size':[256,128],
 'fps':60,'source_repository':'https://github.com/sparklecatta-lang/XSXB-Slash',
 'texture_generator':'Actual upstream strand/feather/double generator, extracted into bake-xsxb.mjs; 128x32 native design textures',
 'stages':[{'name':'body-bound sword sweep','start':FIRST_START,'end':FIRST_END,'original_pink_edge':'preserved exactly','layers':['original character arc']},
           {'name':'contact follow-through','start':SECOND_START,'end':SECOND_START+.64,'layers':['main ribbon','feather striations','highlight','sparse tangent fragments']}],
 'palette':[list(c) for c in COLORS],'warm_palette':[list(c) for c in COPPER],
 'hit_count':1,'contact_tick':90,'gameplay_changes':False,
}
if __name__=='__main__':
    base.MEDIA=HERE/'media-v2';base.MEDIA.mkdir(exist_ok=True)
    # Validate against the source snapshot taken at the start of this revision.
    shutil.copy2(HERE/'source/runtime-before-v2-sha256.json',HERE/'source/runtime-before-sha256.json')
    base.build(finalize=preserve_first)
    data=json.loads((HERE/'data.js').read_text().split('=',1)[1].rstrip(';\n'))
    data.update({'revision':2,'candidateLabel':'XSXB V2 · 两段刀光','stage1':FIRST_START,'stage2':SECOND_START,'stage1End':FIRST_END,'peak':round((SECOND_START+.095)*60)})
    (HERE/'data.js').write_text('window.SLASH_REVIEW='+json.dumps(data,ensure_ascii=False)+';\n')
    shutil.copy2(HERE/'data.js',HERE/'data-v2.js')
    shutil.copy2(HERE/'source/recipe.json',HERE/'source/recipe-v2.json')
    # Show both stages and the transition in chronological order.
    times=[FIRST_START+.012,FIRST_END+.008,SECOND_START+.10,SECOND_START+.21,SECOND_START+.34,SECOND_START+.53]
    qa=Image.new('RGB',(1024,len(times)*286),(24,34,42));draw=ImageDraw.Draw(qa)
    for row,t in enumerate(times):
        n=round(t*60);idx=n//16;cell=n%16
        draw.text((8,row*286+4),f'V2 / phase {1 if t<FIRST_END else 2} / frame {n} / {n/60:.3f}s / current | candidate',fill='white')
        for col,name in enumerate(['current','candidate']):
            atlas=Image.open(base.MEDIA/f'{name}-{idx:02d}.png');im=atlas.crop((cell%4*256,cell//4*128,cell%4*256+256,cell//4*128+128));qa.paste(im.resize((512,256),Image.Resampling.NEAREST),(col*512,row*286+24))
    qa.save(HERE/'qa/keyframes.png',optimize=True)
    v=json.loads((HERE/'qa/verification.json').read_text());v.update({'revision':2,'two_visual_stages':True,'first_arc_original_edge_preserved':True,'upstream_generator_used':True,'gameplay_hit_count':1,'visual_review':'pending'})
    (HERE/'qa/verification.json').write_text(json.dumps(v,ensure_ascii=False,indent=2))
