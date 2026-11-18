from pathlib import Path
import json,subprocess,hashlib,shutil
root=Path(__file__).resolve().parents[3];base=root/'art-review/story-memories-20261113';reports=root/'actual/reports/story-memories-20261113';output=base/'runtime';output.mkdir(exist_ok=True)
for profile in ['pc','wide','compact']:
 for screen in ['settings','reader','catalog','ending-reader']+(['route-settings'] if profile in ['pc','compact'] else []):
  name=f'{profile}-{screen}'
  subprocess.run(['/opt/homebrew/bin/magick',str(reports/(name+'.png')),'-define','webp:lossless=true',str(output/(name+'.webp'))],check=True)
 sequence=[(reports/(profile+'-ending-reader.png'),.545)]+[(reports/(profile+f'-turn-{i:02}.png'),.065 if i==6 else .045) for i in range(7)]+[(reports/(profile+'-turn-final.png'),.75)]
 frames=reports/(profile+'-turn-frames.txt');frames.write_text(''.join("file '"+str(p)+"'\nduration "+str(d)+'\n' for p,d in sequence)+"file '"+str(sequence[-1][0])+"'\n")
 filt='scale=1278:720:flags=neighbor' if profile=='pc' else 'pad=ceil(iw/2)*2:ceil(ih/2)*2:0:0'
 subprocess.run(['/opt/homebrew/bin/ffmpeg','-hide_banner','-loglevel','error','-y','-f','concat','-safe','0','-i',str(frames),'-vf',filt,'-r','60','-c:v','libx264','-crf','12','-pix_fmt','yuv420p','-movflags','+faststart','-an',str(output/(profile+'-turn.mp4'))],check=True)
assets=[]
for folder in [root/'actual/assets/story-memories',output]:
 for p in sorted(folder.rglob('*')):
  if p.suffix not in ['.png','.webp']:continue
  dimensions=subprocess.check_output(['/opt/homebrew/bin/magick','identify','-format','%w %h',str(p)],text=True).split()
  assets.append({'file':str(p.relative_to(root)),'pixels':list(map(int,dimensions)),'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'purpose':'settings icon' if 'settings-icons' in str(p) else 'actual engine preview' if output in p.parents else 'approved book material' if p.stem in ['paper','page-turn-edge'] else 'actual game scene','quality_note':'保留原生像素与透明边缘；无损压缩。' if p.stat().st_size<200000 else '保留实际游戏地图细节，使用原尺寸无损副本，避免压缩损坏像素与文字。'})
(output/'assets.json').write_text(json.dumps(assets,ensure_ascii=False,indent=2)+'\n')
verification={'runtime_implemented':True,'rules':json.loads((reports/'rules-checks.json').read_text()),'capture':json.loads((reports/'capture-checks.json').read_text()),'layout':json.loads((reports/'layout-sweep.json').read_text()),'route_settings':json.loads((reports/'route-settings-checks.json').read_text()),'illustrations':json.loads((base/'checks/runtime-illustrations.json').read_text()),'scope':'Godot actual scenes in guarded background; phone shell/safe-area rendering, no iPhone install or device update','legacy_archive':'Verified event summaries; new completed dialogue records exact resolved text, current timeline and outcomes. No inferred private conversations.'}
if (reports/'style-alignment/checks.json').exists():verification['style_alignment']=json.loads((reports/'style-alignment/checks.json').read_text())
(output/'verification.json').write_text(json.dumps(verification,ensure_ascii=False,indent=2)+'\n')
shutil.copy2(output/'assets.json',reports/'assets.json')
print(json.dumps({'preview_images':len(list(output.glob('*.webp'))),'movies':len(list(output.glob('*.mp4'))),'runtime_images':len(list((root/'actual/assets/story-memories').rglob('*.webp')))+len(list((root/'actual/assets/story-memories').rglob('*.png'))),'rules_passed':verification['rules']['passed'],'capture_passed':verification['capture']['passed'],'layout_errors':len(verification['layout']['errors'])}))
