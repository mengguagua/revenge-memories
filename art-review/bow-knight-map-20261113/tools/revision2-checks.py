"""Offline asset/frame QA; no game or browser control."""
from pathlib import Path
from PIL import Image,ImageDraw
import json,hashlib,struct,wave,math
OUT=Path(__file__).resolve().parents[1];M=json.loads((OUT/'source/fx-meta.json').read_text());W,H=M['native_frame'];N=M['frames'];COL=M['columns']
report={'native_frame':[W,H],'frames':N,'fps':M['fps'],'layers':[]}
for layer in ['front','back']:
 im=Image.open(OUT/'assets'/('rain-'+layer+'.png')).convert('RGBA');edges=[]
 for n in range(N):
  a=im.crop((n%COL*W,n//COL*H,n%COL*W+W,n//COL*H+H));box=a.getbbox()
  if box and (box[0]==0 or box[1]==0 or box[2]==W or box[3]==H):edges.append([n,box])
 assert not edges,edges
 last=im.crop(((N-1)%COL*W,(N-1)//COL*H,(N-1)%COL*W+W,(N-1)//COL*H+H));assert not last.getbbox()
 report['layers'].append({'layer':layer,'edge_touches':edges,'last_frame_empty':True})
# Native physical continuity and bow-mouth alignment are checked analytically in verify.mjs.
assets=json.loads((OUT/'source/assets.json').read_text());by={a['path']:a for a in assets}
for p in sorted((OUT/'assets').glob('*.png')):
 rel=str(p.relative_to(OUT));a=by.setdefault(rel,{'path':rel,'use':'Native 60FPS ballistic arrow/impact layer','source':'source/pixelfx-work/src/fx/revenge/cross-arrow-rain.js'});a.update(size=list(Image.open(p).size),bytes=p.stat().st_size,sha256=hashlib.sha256(p.read_bytes()).hexdigest())
(OUT/'source/assets.json').write_text(json.dumps(list(by.values()),ensure_ascii=False,indent=2)+'\n')
audio=[]
for key,at,gain in [('draw',.04,.55),('release',.48,.55),('flight',.56,.38),('fall',1.38,.30),('impact',1.78,.72)]:
 p=OUT/'assets'/(key+'.wav')
 with wave.open(str(p)) as w:
  assert w.getsampwidth()==2;count=w.getnframes();ch=w.getnchannels();sr=w.getframerate();data=struct.unpack('<'+'h'*(count*ch),w.readframes(count));peak=max(abs(v) for v in data)/32768;rms=math.sqrt(sum(v*v for v in data)/len(data))/32768
  assert not any(abs(v)>=32767 for v in data)
  audio.append({'path':str(p.relative_to(OUT)),'time':at,'gain':gain,'duration':count/sr,'peak_dbfs':round(20*math.log10(max(1e-10,peak)),2),'rms_dbfs':round(20*math.log10(max(1e-10,rms)),2),'clipped_samples':0,'source':'art-review/critical-cinema-20261103/audio/v5/stems/'+{'draw':'bow_draw','release':'bow_release','flight':'arrow_flight','fall':'arrow_flight','impact':'arrow_hit'}[key]+'.wav'})
report['audio']=audio;(OUT/'source/pixel-audio-checks.json').write_text(json.dumps(report,indent=2)+'\n');(OUT/'source/audio.json').write_text(json.dumps({'scope':'Reused local Stable Audio3 stems; no new inference','cues':audio},indent=2)+'\n')
# Successive frames over actual terrain, plus a matching deep/light comparison.
front=Image.open(OUT/'assets/rain-front.png').convert('RGBA');back=Image.open(OUT/'assets/rain-back.png').convert('RGBA');terrain=Image.open(OUT/'assets/terrain.png').convert('RGBA');cast=Image.open(OUT/'assets/cast.png').convert('RGBA');soldier=Image.open(OUT/'assets/soldier.png').convert('RGBA');rider=Image.open(OUT/'assets/rider.png').convert('RGBA')
contact=Image.new('RGB',(1024,336),'#182933');draw=ImageDraw.Draw(contact);palettes=Image.new('RGBA',(1024,336));d2=ImageDraw.Draw(palettes)
for i,t in enumerate([.49,.75,1.00,1.12,1.45,1.70,1.82,2.10]):
 n=min(N-1,math.floor((t-.48+1e-9)*60));box=(n%8*256,n//8*144,n%8*256+256,n//8*144+144);f=front.crop(box);b=back.crop(box);c=terrain.copy();c.alpha_composite(b)
 for x,y,s in [(158,80,soldier),(142,96,soldier),(158,96,soldier),(174,96,rider),(158,112,soldier),(190,112,soldier)]:c.alpha_composite(s.crop((0,0,96,96)).resize((24,24),Image.Resampling.NEAREST),(x-4,y-4))
 pose=4 if t<.74 else 5;c.alpha_composite(cast.crop((pose*128,0,pose*128+128,128)).resize((32,32),Image.Resampling.NEAREST),(38,88));c.alpha_composite(f);contact.paste(c,(i%4*256,i//4*168+20));draw.text((i%4*256+8,i//4*168+4),f'{t:.2f}s',fill='#d5c4a0')
for j,bg in enumerate(['#192b35','#dad6c6']):
 for i,t in enumerate([.75,1.45,1.82,2.10]):
  n=math.floor((t-.48+1e-9)*60);box=(n%8*256,n//8*144,n%8*256+256,n//8*144+144);c=Image.new('RGBA',(256,144),bg);c.alpha_composite(back.crop(box));c.alpha_composite(front.crop(box));palettes.alpha_composite(c,(i*256,j*168+20));d2.text((i*256+8,j*168+4),f'{t:.2f}s',fill='#cbb786')
contact.resize((2048,672),Image.Resampling.NEAREST).save(OUT/'source/revision2-contact.png',optimize=True);palettes.resize((2048,672),Image.Resampling.NEAREST).save(OUT/'source/fx-contact.png',optimize=True)
print('121 frames/layer: bounds and empty ending PASS; 5 aligned WAVs: no clipping.');print([(a['path'],a['size'],a['bytes']) for a in by.values() if 'rain-' in a['path'] or 'cast.' in a['path']])
