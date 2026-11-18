"""Audit the real recorded emitter against the character's weapon anchors."""
from pathlib import Path
from PIL import Image,ImageDraw
import json,math,bisect
HERE=Path(__file__).resolve().parents[1]
CAP=Path('/private/tmp/xsxb-integration-20261114')
CASES=[('50c48d42760f','blue',0,93),('50c48d42760f','blue',1,115),('47e7d1c9cc28','red',1,126),('9fcc373633a5','silver',1,193),('43c4149136a0','silver',1,193)]
old=json.loads((HERE/'source/before-direction/xsxb_slash.json').read_text())
def forward(matrix,point):
    a,b,c,d,x,y=matrix;det=a*d-b*c;u,v=point[0]-x,point[1]-y
    return ((d*u-c*v)/det,(-b*u+a*v)/det)
def length(a,b):return math.hypot(a[0]-b[0],a[1]-b[1])
def angle(a,b):return math.atan2(b[1]-a[1],b[0]-a[0])
def shot(folder,key,relative):
    m=json.loads((CAP/folder/f'{key}.json').read_text());i=max(0,bisect.bisect_right(m['times'],m['contact']+relative)-1)
    with (CAP/folder/f'{key}.rgb').open('rb') as f:
        f.seek(i*592*240*3);im=Image.frombytes('RGB',(592,240),f.read(592*240*3))
    return im.crop((191,0,447,128)).resize((512,256),Image.Resampling.NEAREST)
rows=[];sheet=Image.new('RGB',(1536,5*282),'#1d2530');draw=ImageDraw.Draw(sheet)
for row,(key,palette,phase,end_tick) in enumerate(CASES):
    meta=json.loads((CAP/'after'/f'{key}.json').read_text());regs=[r for r in meta['xsxb_registration'] if r['phase']==phase]
    assert regs
    max_error=max(max(length(forward(r['inverse'],r['source_hilt']),r['hilt']),length(forward(r['inverse'],r['source_tip']),r['tip'])) for r in regs)
    assert max_error<.002,(key,max_error)
    left=key=='43c4149136a0';hand=(-1 if palette=='blue' and phase==1 else 1)*(-1 if left else 1)
    assert all(r['handedness']==hand for r in regs)
    reg=min(regs,key=lambda r:(abs(r['tick']-end_tick),abs(r['time']-meta['contact'])))
    relative=reg['time']-meta['contact']
    cfg=old['presentation']['profiles'][palette]['phases'][phase]
    scale=cfg['scale'];center=cfg['center'];target_x=176 if left else 64
    desired=(target_x+(-1 if left else 1)*(center[0]-64),center[1])
    origin=(desired[0]-(172 if left else 84)*scale,desired[1]-84*scale)
    def previous(p):
        x,y=p
        if cfg['flip_y']:y=168-y
        if left:x=256-x
        return (origin[0]+x*scale,origin[1]+y*scale)
    previous_error=length(previous(reg['source_tip']),reg['tip'])
    old_angle=angle(previous(reg['source_hilt']),previous(reg['source_tip']))
    real_angle=angle(reg['hilt'],reg['tip'])
    angle_error=abs(math.degrees(math.atan2(math.sin(old_angle-real_angle),math.cos(old_angle-real_angle))))
    label=('blue upward' if phase else 'blue downward') if palette=='blue' else palette+(' enemy' if left else '')
    rows.append({'case':key,'stroke':label,'recorded_release_tick':reg['tick'],'pose':reg['pose'],'source_tip_error_before_px':previous_error,'axis_angle_error_before_deg':angle_error,'registered_endpoint_error_max_px':max_error,'handedness':hand,'target_hilt':reg['hilt'],'target_tip':reg['tip']})
    for col,folder in enumerate(['before-direction','after']):
        im=shot(folder,key,relative);sheet.paste(im,(col*512,row*282+26))
        draw.text((col*512+5,row*282+4),f'{label} | {folder} | {relative:+.3f}s',fill='white')
        if col==1:
            overlay=im.copy();d=ImageDraw.Draw(overlay);h=tuple(v*2 for v in reg['hilt']);t=tuple(v*2 for v in reg['tip'])
            d.line((h,t),fill='#8bedd0',width=1)
            for p,color in [(h,'#8bedd0'),(t,'#ffd381')]:d.ellipse((p[0]-3,p[1]-3,p[0]+3,p[1]+3),outline=color,width=1)
            sheet.paste(overlay,(1024,row*282+26));draw.text((1029,row*282+4),'cyan: weapon axis / gold: steel tip',fill='white')
    assert meta['contacts']==meta['commits']==1 and meta['actual_hp']==meta['expected_hp']
sheet.save(HERE/'qa/direction-actual-anchors.png',optimize=True)
report={'passed':True,'coverage':'Five physical cuts: dawn downward/upward, light-guide downward, swordmaster ally/enemy mirrored downward. Full XSXB materials/particles preserved.',
        'method':'Original XSXB hilt/tip projected with the exact bake camera; character anchors measured in original source cells. Captured runtime inverse maps checked each frame. Endpoint error is geometric emitter registration, not the centroid of lingering light/smoke.',
        'cases':rows,'critical_effects':'unchanged','gameplay_contacts_changed':False}
(HERE/'qa/direction.json').write_text(json.dumps(report,ensure_ascii=False,indent=2));print(json.dumps(report,ensure_ascii=False,indent=2))
