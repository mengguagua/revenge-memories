"""Install the three approved attacks in the campaign's normal PixelFX bank.
Run after the original battle bank exporter. Does not change any cinema plan."""
from pathlib import Path
import json, shutil, sys, subprocess
from PIL import Image
from trial_inputs import prepare_inputs

review=Path(__file__).resolve().parents[1]
prepare_inputs(review)
actual=review.parents[2]/'actual'
bank=actual/'data/battle_fx.json'
data=json.loads(bank.read_text())
art=actual/'assets/battle-fx'
audio=actual/'assets/sfx/battle-fx'
names={'wind':'eileen-wind','stone':'rockspit','sun':'suncrown'}
sources={'wind':'4e7caa4960c9','stone':'aac78e3c35ec','sun':'8dfde75f5769'}
origins={'wind':(176,64),'stone':(72,208),'sun':(72,208)}
# Release and hit in the pose data used to author the original three clips.
timing={'wind':(78,92,-1.53),'stone':(20,34,-.71565),'sun':(20,34,-.69262)}
sizes=['file\twidth\theight\tbytes']
copied=[]
layers={}
for source in (review/'effects', Path(sys.argv[1])/'effects'):
    pack=json.loads((source/'manifest.json').read_text())
    layers.update(pack['plans'])
    for name,graphic in pack['effects'].items():
        paths=[]
        for path in graphic['paths']:
            dest=art/path
            shutil.copyfile(source/path,dest)
            copied.append(dest)
            paths.append('res://assets/battle-fx/'+path)
        graphic['paths']=paths
        data['effects'][name]=graphic

# Lossless only. Keep the native pixel grid and compare all four channels.
subprocess.run(['oxipng','-q','-o','2',*map(str,copied)],check=True)
for dest in copied:
    src=review/'effects'/dest.name
    if not src.exists():src=Path(sys.argv[1])/'effects'/dest.name
    with Image.open(src) as a, Image.open(dest) as b:
        assert a.size==b.size and a.convert('RGBA').tobytes()==b.convert('RGBA').tobytes()
        sizes.append(f'{dest.name}\t{a.width}\t{a.height}\t{dest.stat().st_size}')
(review/'qa/runtime-atlas.tsv').write_text('\n'.join(sizes)+'\n')

sounds=json.loads((review/'sfx/cues.json').read_text())
for key,clips in sounds.items():
    for cue in clips:
        old=cue['key']
        name=old.replace('trial-'+key,names[key])
        dest=audio/(name+'.wav')
        shutil.copyfile(review/'sfx'/(old+'.wav'),dest)
        cue['key']=name
        data['audio'][name]='res://assets/sfx/battle-fx/'+dest.name

counts={k:0 for k in names}
for program,plan in data['battle'].items():
    if program.startswith(('reviewed/eileen-battle/class_11_ally_item_27',
                           'reviewed/eileen-promoted-battle/class_11_ally_item_27')) and program.endswith('|27'):
        key='wind'
    elif program.startswith('reviewed/professions-class-3-enemy-battle/stone-spit') and program.endswith('|1002'):
        key='stone'
    elif program.startswith('reviewed/professions-class-21-enemy-battle/sun-crown') and program.endswith('|1006'):
        key='sun'
    else:
        continue
    counts[key]+=1
    release,contact,first=timing[key]
    field=dict(actor=origins[key][0],target=origins[key][1],release=release,contact=contact)
    if key=='wind':
        field['flight']=[-22,8]  # original arc goes from 154 to 72
    if key=='sun' and '-far|' not in program:
        field['target']=176
        field['alternate']={'112':layers['sun-112']}
        visual=layers['sun-104']
    else:
        visual=layers[sources[key]]
    plan.update(field=field,first=first,replace=[first,plan['end']],layers=visual,
                audio=sounds[key],hp_tick_db=-10)
assert counts=={'wind':12,'stone':2,'sun':2},counts
bank.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':'))+'\n')
print('Updated programs',counts,'pages',len(copied),'bytes',sum(p.stat().st_size for p in copied))
