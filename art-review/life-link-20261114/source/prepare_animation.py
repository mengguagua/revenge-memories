from pathlib import Path
from PIL import Image
import json,zlib,shutil

B=Path(__file__).resolve().parents[1];R=B.parents[1]
index=json.loads((R/'actual/data/animation_runtime/reviewed.json').read_text())
blob=(R/'actual/data/animation_runtime/reviewed.bin').read_bytes()
campaign=json.loads((R/'actual/data/campaign.json').read_text())['characters']
records=json.loads((B/'assets.json').read_text())
def program(key):
    off,n,_=index['variants'][key]
    return json.loads(zlib.decompress(blob[off:off+n]))
data={'sprites':{},'attack':{},'effects':{}}
for actor in ['enemy','hunapu','daan','lance','roan','mireille','otto']:
    key='6_enemy' if actor=='enemy' else str(campaign[actor]['class_id'])+'_ally'
    meta=index['metadata']['battle'][key]
    idle=meta['sequences']['idle'][0]
    reaction=program(meta['reviewed_reactions']['hit'])
    frames={idle,*[x['frame'] for x in reaction['frames']]}
    if actor=='enemy':
        attack=program(meta['reviewed_variants']['original_class_6_enemy_normal'])
        frames.update(x['frame'] for x in attack['frames'])
        data['attack']={'fps':attack['native_fps'],'contact':attack['contact_tick'],'frames':[{k:x[k] for k in ['frame','offset','flip']} for x in attack['frames']],'source_program':meta['reviewed_variants']['original_class_6_enemy_normal']}
    source=R/'actual'/meta['path'].replace('res://','')
    original=Image.open(source).convert('RGBA')
    w,h=meta['frame_size'];density=meta['native_density'];nw,nh=w//density,h//density
    atlas=Image.new('RGBA',(nw*4,((len(frames)+3)//4)*72))
    mapping={}
    for n,frame in enumerate(sorted(frames)):
        sx=frame%meta['columns']*w;sy=frame//meta['columns']*h
        im=original.crop((sx,sy,sx+w,sy+h)).resize((nw,nh),Image.Resampling.NEAREST)
        x=n%4*nw;y=n//4*72;atlas.paste(im,(x,y))
        mapping[frame]=[x,y,nw,nh]
    name='body-'+actor+'.png';atlas.save(B/'assets'/name,optimize=True)
    data['sprites'][actor]={'path':name,'frames':mapping,'idle':idle,'anchor':meta['anchor'],'sourceCount':meta['source_oam_frame_count'],'flipOrigin':meta.get('oam_flip_origin_offset',[0,0]),'reaction':[{k:x[k] for k in ['frame','shake','tint'] if k in x} for x in reaction['frames']],'source':meta['path']}
    records.append({'file':'assets/'+name,'source':str(source.relative_to(R)),'pixels':list(atlas.size),'bytes':(B/'assets'/name).stat().st_size,'purpose':'游戏原有动作的预览专用帧集','quality':'按源素材native_density=4还原原生像素，保留完整帧和透明度，无重绘。'})
fx=json.loads((R/'actual/data/battle_fx.json').read_text())['effects']['hit']
src=R/'actual'/fx['paths'][0].replace('res://','');name='hit-fx.png';shutil.copy2(src,B/'assets'/name)
data['effects']['hit']={**fx,'path':name};data['effects']['hit'].pop('paths')
im=Image.open(src);records.append({'file':'assets/'+name,'source':str(src.relative_to(R)),'pixels':list(im.size),'bytes':src.stat().st_size,'purpose':'现有通用命中特效','quality':'原图复用，无损。'})
src=R/'actual/assets/portraits-0.5.0/west_infantry.png';name='enemy-portrait.png';shutil.copy2(src,B/'assets'/name);im=Image.open(src)
records.append({'file':'assets/'+name,'source':str(src.relative_to(R)),'pixels':list(im.size),'bytes':src.stat().st_size,'purpose':'现有敌方士兵头像','quality':'原图复用，无损。'})
(B/'animation-data.js').write_text('const ANIM = '+json.dumps(data,ensure_ascii=False,separators=(',',':'))+';\n')
(B/'assets.json').write_text(json.dumps(records,ensure_ascii=False,indent=2)+'\n')
print('Prepared animation sprites:',len(data['sprites']),'attack ticks:',len(data['attack']['frames']),'contact:',data['attack']['contact'])
