"""Native PC Phantom previews, pixel-identical stills and stream-preserved delivery."""
from pathlib import Path
import json,subprocess,hashlib,re
ROOT=Path(__file__).resolve().parents[1];REPO=ROOT.parent;SOURCE=ROOT/'source/phantom-20261113'
FF='/opt/homebrew/bin/ffmpeg';MAG='/opt/homebrew/bin/magick'
def run(args):subprocess.run(args,check=True,stdout=subprocess.DEVNULL)
def stream_hash(p):return subprocess.check_output([FF,'-v','error','-i',str(p),'-map','0','-c','copy','-f','streamhash','-hash','sha256','-'],text=True)
d=json.loads((SOURCE/'capture.json').read_text());assert d['passed'] and d['source_unchanged'] and d['background_guard'] and not d['errors'];assert 'SCRIPT ERROR' not in Path('/private/tmp/website-phantom-capture.log').read_text()
assert len(d['records'])==3 and len(d['professions'])==14
images=[];videos=[]
def still(source,key,purpose):
 dest=ROOT/'assets/images'/f'phantom-{key}-20261113.webp'
 run([MAG,str(source),'-strip','-define','webp:lossless=true','-define','webp:method=6',str(dest)])
 diff=subprocess.run([MAG,'compare','-metric','AE',str(source),str(dest),'null:'],capture_output=True,text=True);assert diff.returncode==0,diff.stderr
 size=subprocess.check_output([MAG,'identify','-format','%wx%h',str(dest)],text=True)
 images.append({'asset':str(dest.relative_to(ROOT)),'source':str(source.relative_to(REPO)),'pixels':size,'bytes':dest.stat().st_size,'pixel_identical':True,'purpose':purpose,'method':'Lossless WebP, no resizing'})
for shot in d['shots']:still(SOURCE/(shot['id']+'.png'),shot['id'],'Current PC spell capture; isolated rank-progress fixture')
for c in d['professions']:
 assert c['portrait'];still(REPO/'actual'/c['portrait'].removeprefix('res://'),'class-'+str(c['class_id']),'Current independent phantom profession portrait')
for r in d['records']:
 assert r['count']==r['rank']*2 and r['hp_before']-r['hp_after']==10 and r['newborn_wait']
 rank=r['rank'];duration=r['frames']/30;audio=r['audio'];master=SOURCE/f'rank-{rank}-pc.mp4';dest=ROOT/'assets/video'/f'phantom-rank-{rank}-20261113.mp4'
 args=[FF,'-y','-loglevel','error','-framerate','30','-i',f'/private/tmp/website-phantom-pc-frames/rank-{rank}/frame-%04d.png']
 for a in audio:args+=['-i',str(REPO/'actual'/a['path'].removeprefix('res://'))]
 filters=[f'[{i+1}:a]asetpts=PTS-STARTPTS,volume={a["gain"]},adelay={round(a["at"]*1000)}:all=1[a{i}]' for i,a in enumerate(audio)]
 filters+=[''.join(f'[a{i}]' for i in range(len(audio)))+f'amix=inputs={len(audio)}:normalize=0,apad,atrim=duration={duration},alimiter=limit=0.95:level=false[audio]']
 args+=['-filter_complex',';'.join(filters),'-map','0:v:0','-map','[audio]','-frames:v',str(r['frames']),'-c:v','libx264','-preset','slow','-crf','16','-pix_fmt','yuv420p','-c:a','aac','-b:a','160k','-movflags','+faststart',str(master)]
 run(args);run([FF,'-y','-loglevel','error','-i',str(master),'-map','0','-c','copy','-movflags','+faststart',str(dest)])
 assert stream_hash(master)==stream_hash(dest)
 info=json.loads(subprocess.check_output(['/opt/homebrew/bin/ffprobe','-v','error','-show_format','-of','json',str(dest)]));assert abs(float(info['format']['duration'])-duration)<.1
 videos.append({'rank':rank,'asset':str(dest.relative_to(ROOT)),'source':str(master.relative_to(REPO)),'seconds':duration,'duration':'00:'+str(round(duration)).zfill(2),'bytes':dest.stat().st_size,'delivery_streams_preserved':True,'native_audio_cues':len(audio),'sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'method':'Native 1278x720 PC frames, 30fps, H.264 CRF16 yuv420p. Current phantom charge/resolve cues mixed at native trigger times. Delivery remux preserves encoded streams.'})
p=ROOT/'content.js';s=p.read_text();marker='export const phantomDurations='
declaration=marker+json.dumps({v['rank']:v['duration'] for v in videos})+';'
s=re.sub(r'export const phantomDurations=[^;]*;',declaration,s) if marker in s else s+declaration+'\n'
p.write_text(s)
p=ROOT/'reports/image-assets.json';old=json.loads(p.read_text());names={x['asset'] for x in images};p.write_text(json.dumps([r for r in old if r['asset'] not in names]+images,ensure_ascii=False,indent=2)+'\n')
report={'date':'2026-11-13','background_guard':True,'capture_scope':d['scope'],'source_unchanged':True,'layout_errors':d['errors'],'images':images,'videos':videos,'ranks':[{'rank':r['rank'],'count':r['count'],'hp_cost':r['hp_before']-r['hp_after'],'newborn_wait':r['newborn_wait']} for r in d['records']],'professions':d['professions'],'gameplay_code_modified':False,'user_saves_touched':False,'reference_chat':'read_thread attempted twice; latest turn exceeds read size limit. Copy verified against current production code, game setting and delivery reports.'}
(ROOT/'reports/phantom-assets-20261113.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
print(json.dumps({'images':len(images),'image_bytes':sum(x['bytes'] for x in images),'largest_image':max(x['bytes'] for x in images),'videos':[(x['rank'],round(x['seconds'],2),x['bytes']) for x in videos]}))
