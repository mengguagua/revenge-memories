from pathlib import Path
from PIL import Image
import json,subprocess
ROOT=Path(__file__).resolve().parents[3];OUT=ROOT/'art-review/profession-map-integration-20261118';media=OUT/'media';media.mkdir(exist_ok=True)
meta=json.loads((ROOT/'actual/data/profession_map_20261118.json').read_text())
for key in ['bastion','cross_rain']:
 spec=meta['cases'][key];duration=str(spec['duration'])
 cmd=['/opt/homebrew/bin/ffmpeg','-hide_banner','-loglevel','error','-y','-framerate','30','-i',str(OUT/'source'/f'{key}-%03d.png')]
 filters=[];soundlabels=[]
 for i,(at,path,gain) in enumerate(spec['sounds']):
  source=ROOT/'actual'/path.removeprefix('res://') if path.startswith('res://') else ROOT/'actual/assets/profession-map-20261118'/path
  cmd+=['-i',str(source)];label=f's{i}';soundlabels.append('['+label+']');filters.append(f'[{i+1}:a]volume={gain},adelay=delays={round(at*1000)}:all=1[{label}]')
 filters.append(''.join(soundlabels)+f'amix=inputs={len(soundlabels)}:normalize=0,alimiter=limit=0.92:level=0,apad,atrim=0:{duration}[a]')
 cmd+=['-filter_complex',';'.join(filters),'-map','0:v','-map','[a]','-t',duration,'-c:v','libx264','-preset','slow','-crf','16','-pix_fmt','yuv420p','-c:a','aac','-b:a','160k','-movflags','+faststart',str(media/(key+'.mp4'))]
 subprocess.run(cmd,check=True)
for name in ['bastion-menu','bastion-forecast','bastion-cost3','bastion-self-status','bastion-self-details','bastion-enemy-status','bastion-enemy-details','bastion-after-map','bastion-guard-contact','bastion-010','cross_rain-menu','cross_rain-forecast','cross_rain-cost3','cross_rain-self-status','cross_rain-self-details','cross_rain-enemy-status','cross_rain-enemy-details','cross_rain-after-map','cross_rain-054','cross-rain-mounted-impact','cross-rain-slow-status','cross-rain-slow-details','phone-cross-cost3','phone-centre-status','phone-centre-details']:
 Image.open(OUT/'source'/(name+'.png')).save(media/(name+'.webp'),lossless=True,method=6)
assets=[]
for p in sorted(media.iterdir()):
 row={'file':p.name,'bytes':p.stat().st_size}
 if p.suffix=='.webp':row['size']=list(Image.open(p).size)
 else:row['probe']=json.loads(subprocess.check_output(['/opt/homebrew/bin/ffprobe','-v','error','-show_entries','format=duration:stream=codec_name,width,height,sample_rate','-of','json',str(p)],text=True))
 assets.append(row)
(OUT/'source/delivery-assets.json').write_text(json.dumps(assets,ensure_ascii=False,indent=2)+'\n');print('Prepared',len(assets),'lossless screenshots / short runtime clips')
