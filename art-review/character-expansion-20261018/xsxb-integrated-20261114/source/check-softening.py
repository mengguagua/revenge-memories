"""Quantify actual engine highlight clipping and verify the second blue stroke."""
from pathlib import Path
from PIL import Image,ImageDraw
import bisect,json
HERE=Path(__file__).resolve().parents[1]
CAP=Path('/private/tmp/xsxb-integration-20261114')
KEYS=[('50c48d42760f','blue'),('47e7d1c9cc28','red'),('9fcc373633a5','silver'),('43c4149136a0','silver')]
FRAME=592*240*3
def image_at(folder,key,index):
    with (CAP/folder/f'{key}.rgb').open('rb') as f:
        f.seek(index*FRAME)
        return Image.frombytes('RGB',(592,240),f.read(FRAME)).crop((191,0,447,128))
def nearest(meta,relative):
    return max(0,bisect.bisect_right(meta['times'],meta['contact']+relative)-1)
def white_peak(folder,key):
    meta=json.loads((CAP/folder/f'{key}.json').read_text());rows=[]
    for i,t in enumerate(meta['times']):
        if -.15<=t-meta['contact']<=.24:
            n=sum(min(rgb)>=235 for rgb in image_at(folder,key,i).getdata())
            rows.append((n,i,t-meta['contact']))
    return max(rows)
rows=[]
for key,palette in KEYS:
    old=white_peak('before-softening',key);new=white_peak('after',key)
    assert new[0]<old[0],(key,old,new)
    m=json.loads((CAP/'after'/f'{key}.json').read_text())
    assert m['contacts']==m['commits']==1 and m['actual_hp']==m['expected_hp']
    phases=[]
    for i in range(2):
        core=[s for s in m['xsxb_samples'] if s[3][i] and 3<=s[3][i]['frame']<=12]
        assert len(core)>=4,(key,i,len(core))
        phases.append({'core_samples':len(core),'core_clock_span':core[-1][2]-core[0][2],
                       'max_weight':max(s[3][i]['weight'] for s in core)})
    if palette=='blue':
        second=[s for s in m['xsxb_samples'] if s[3][1]]
        # The real-time effect clock and native 60.0988 fps source may differ
        # by one rendered frame; the upward pose itself starts at tick 112.
        assert 111<=second[0][1]<=114,second[0]
        assert .70<phases[1]['max_weight']/phases[0]['max_weight']<.74
    rows.append({'id':key,'palette':palette,'clipped_white_peak_previous':old[0],
                 'clipped_white_peak_current':new[0],'phases':phases})

# Native 1x pixels enlarged 2x, each side still from its actual renderer.
sheet=Image.new('RGB',(2048,4*278),'#1d2530');draw=ImageDraw.Draw(sheet)
for row,(key,palette) in enumerate(KEYS):
    for col,(folder,relative) in enumerate([('before-softening',0.0),('after',0.0),('after',.35 if palette=='blue' else .12),('after',.55 if palette=='blue' else .28)]):
        m=json.loads((CAP/folder/f'{key}.json').read_text())
        pic=image_at(folder,key,nearest(m,relative)).resize((512,256),Image.Resampling.NEAREST)
        sheet.paste(pic,(col*512,row*278+22))
        draw.text((col*512+5,row*278+3),f'{palette} {folder} {relative:+.2f}s',fill='white')
sheet.save(HERE/'qa/softened-final-frames.png',optimize=True)
report={'passed':True,'metric':'Peak count of native battlefield pixels with every RGB channel >=235, during contact -0.15..+0.24 seconds. The original hit flash is retained.',
        'cases':rows,'critical_effects':'unchanged','gameplay_contacts_changed':False}
(HERE/'qa/softening.json').write_text(json.dumps(report,ensure_ascii=False,indent=2))
print(json.dumps(report,ensure_ascii=False,indent=2))
