from pathlib import Path
import json,re,shutil,hashlib
from PIL import Image
ROOT=Path(__file__).resolve().parents[3]
OUT=Path(__file__).resolve().parents[1]
text=(ROOT/'docs2/完整故事剧情.md').read_text()
chapters={0:'序章 · 庆典上的重逢',1:'第一章 · 雪下的名字',2:'第二章 · 没有归来的船',3:'第三章 · 另一种胜利',4:'第四章 · 故人的另一面',5:'第五章 · 完整的天空'}
# Full story sections remain available in the preview, with editorial annotations removed.
# Narrative proposals in the source are proposals here too; this is not a player-save log.
sections=[];chapter=-1;category='background';heading=None;body=[];line=0
for n,s in enumerate(text.splitlines(),1):
 if s.startswith('## '):
  if heading:sections.append((chapter,category,heading,'\n'.join(body),line))
  heading=None;body=[]
  if '三、序章' in s:chapter=0;category='main';heading='胜利庆典上的俘虏';line=n
  elif '四、第一章' in s:chapter=1;category='main'
  elif '五、第二章' in s:chapter=2;category='main'
  elif '六、第三章' in s:chapter=3;category='main'
  elif '七、第四章' in s:chapter=4;category='main'
  elif '八、第五章' in s:chapter=5;category='main'
  else:chapter=-1;category='background'
 elif re.match(r'^#{3,4} ',s):
  if heading:sections.append((chapter,category,heading,'\n'.join(body),line))
  heading=s.lstrip('# ').strip();line=n;body=[]
  if heading.startswith('可选的') and heading!='可选的神宫旧书库':heading=None;category='side'
  elif chapter>=0 and not s.startswith('#### '):category='side' if '可选的神宫' in heading else 'main'
 elif heading:body.append(s)
if heading:sections.append((chapter,category,heading,'\n'.join(body),line))
map_titles={}
for f in (ROOT/'actual/data/stages').glob('*.json'):
 d=json.loads(f.read_text());map_titles[d.get('name_zh','')]=f.stem
map_titles.update({'海峡城的旧塔堡':'M15','断航古道与海峡城广场外':'F26','沉没祭所的底层':'F51','神座':'J54','可选的神宫旧书库':'S51','雪原村的凯尔墓前':'H01','南岗押送所旁的教堂':'H04','海峡城堡内的日返':'H09','风灯岛船坞':'H21','海峡城凯旋庆典':'D31','海峡城西门外的第一次分开':'H10','会合营站的第二次分开':'H30','在沉没祭所确认两岸的结果':'H50','日光仍在':'END','胜利庆典上的俘虏':'D00'})
assets=[]
def asset(src,name):
 src=ROOT/src
 dest=OUT/'media'/name
 if not dest.exists():
  im=Image.open(src).convert('RGBA' if 'A' in Image.open(src).mode else 'RGB')
  im.save(dest,format='WEBP',lossless=True,method=6)
 im=Image.open(dest)
 if not any(a['file']=='media/'+name for a in assets):assets.append({'file':'media/'+name,'source':str(src.relative_to(ROOT)),'pixels':list(im.size),'bytes':dest.stat().st_size,'policy':'Existing native pixel scene; lossless optimized copy; no stretching or art repaint.'})
 return 'media/'+name
world=asset(Path('actual/reports/chapter1-climate-20261022/world/screenshots/snow-village-world.png'),'world.webp')
asset(Path('actual/assets/journey-home/journal-panel.png'),'journal.webp')
images={}
for code in map_titles.values():
 if code in images:continue
 if re.match(r'^[MFSJ]\d\d$',code):
  p=Path(f'art-review/map-ambient-20261112/media/{code}-map.webp')
  # The catalog image is an exact offscreen map pair. Use the after half only.
  im=Image.open(ROOT/p);im=im.crop((im.width//2,0,im.width,im.height))
  target=OUT/'media'/f'{code}.webp';im.save(target,format='WEBP',lossless=True,method=6)
  images[code]='media/'+target.name
  assets.append({'file':images[code],'source':str(p),'pixels':list(im.size),'bytes':target.stat().st_size,'policy':'Exact right half of existing before/after pair, native Godot pixels; source retained.'})
# Illustration snapshots from production renders, not generated landscape paintings.
paths={
 'H01':'actual/reports/display-fixes/05-village-mac.png',
 'H04':'actual/reports/chapter1-climate-20261022/side/hubs/after/H04.png',
 'H09':'actual/reports/chapter1-climate-20261022/side/hubs/after/H09.png',
 'H21':'actual/reports/chapter2-environment-20261023/hubs/after/H21.png',
 'D00':'actual/reports/d00-prologue-20261026/D31-same-instant.png',
 'D31':'actual/reports/d00-prologue-20261026/D31-same-instant.png',
 'H10':'actual/reports/chapter3-environment-20261023/hubs/after/H10.png',
 'H30':'actual/reports/chapter3-environment-20261023/hubs/after/H30.png',
 'H50':'actual/reports/chapter4-environment-20261023/hubs/after/H50.png',
 'END':'actual/reports/chapter5-environment-20261023/world/screenshots/forecourt.png'
}
for code,p in paths.items():
 if (ROOT/p).exists():images[code]=asset(Path(p),code+'.webp')
images.setdefault('END',images['H01'])

def clean(s):
 s=re.sub(r'<a .*?</a>','',s)
 s=re.sub(r'\*\*拟补[^*]*\*\*','',s)
 s=re.sub(r'\*\*本节采用[^*]*\*\*','',s)
 s=s.replace('**','')
 s=re.sub(r'\[([^\]]+)\]\([^)]*\)',r'\1',s)
 s=s.replace('若玩家查看拟补的营地名单','若查看营地名单').replace('玩家不走这条支线','没有走这条支线').replace('玩家都会听到','一行人都会听到').replace('不能等玩家击毁后才揭露它有意识。','').replace('此结果不评价玩家善恶，也不在结局悄悄把它修好。','它的记忆随本体一同失去，往后无法重新恢复。')
 # Keep story facts, leave mechanical/directorial remarks in the design notes.
 drops=['开场先按已确认','文中“拟补”','支线里还可以听','拟在','经验以表','详细条件见','详细规则见','各件兵器的作用见','原始记录、固定在场','不能让同一批急伤者一直','不新增一项隐藏','不能等玩家','第三份泉液与两队余下','第四份救治材料仍','两种结果都要完成三处装置','像缇可这样的个体']
 out=[]
 for para in s.split('\n\n'):
  para=' '.join(x.strip() for x in para.splitlines() if x.strip() and not x.startswith('|'))
  if not para or any(para.startswith(x) for x in drops):continue
  # Drop explicit production directions without dropping the story around them.
  para=re.sub(r'[^。！？]*玩家[^。！？]*[。！？]','',para)
  para=re.sub(r'[^。！？]*(?:主线到这里|故事不替|不承担这次|主线亲眼|正式胜利后|不要求走私人|不能在结局|文中的|均待接入|详细.*见)[^。！？]*[。！？]','',para)
  para=para.replace('正式胜利后，','战后，').replace('主线到这里已明确','他们已经知道').replace('拟补','')
  if para.strip():out.append(para.strip())
 return out
stories=[]
def add(title,cat,ch,paras,code='',sub='',source_line=0):
 idx=len(stories)+1
 stories.append({'id':f'memory-{idx:03}','title':title.replace('可选的',''),'category':cat,'chapter':ch,'chapterTitle':chapters.get(ch,'背景故事'),'code':code,'image':images.get(code,images.get('H01')),'location':sub or title.replace('可选的',''),'paragraphs':paras,'source':{'file':'docs2/完整故事剧情.md','line':source_line},'order':idx})
for ch,cat,title,body,ln in sections:
 if ch<0:continue
 if not clean(body):continue
 code=map_titles.get(title,'')
 add(title,cat,ch,clean(body),code,source_line=ln)
# World background: full prose before character notes, plus timeline and four concise records.
for ch,cat,title,body,ln in sections:
 if ch<0 and title in ['西大陆与东群岛','神幕、日返与王都大典','盐原邦、研究院与机械生命']:
  add(title,'background',0,clean(body),'H21' if '群岛' in title else 'H50' if '研究院' in title else 'H09',source_line=ln)
add('十年前的大断裂','background',0,['十年前，大断裂撕开了陆地。原先从眠谷往东能走到沿海，灾后东部碎成群岛，海峡拓宽，许多道路沉没。','七岁的胡纳普和六岁的艾琳在眠谷失散。薇娅带着艾琳去了东群岛，胡纳普随哥哥凯尔留在西大陆。','乌库布·卡基从裂缝中救人，用神幕护住一部分土地。人们尊他为太阳神。此后，两岸逐渐有了不同的生活。'],'D00')
add('两条路，同一段时间','background',0,['一年前，凯尔放走被征去服役的村民，被科兰诱回处死。两年前，薇娅送伤者渡海求医，死于裴萨下令发动的袭击。','半年前，十七岁的胡纳普离开雪原村，十六岁的艾琳从风灯岛出航。第一章与第二章发生在同一段时间，两条旅程互相重叠。','胡纳普夺堡后，日返先在堡内举行。次日广场上的仪式与凯旋庆典，才是他和艾琳重逢的场景。序章和第三章开头，是同一刻。','第三至第五章约经过四个月。终战时，胡纳普十八岁，艾琳十七岁；长期重建写在数年之后。'],'H30')
# Separate character lives instead of mixing them into one massive appendix.
for ch,cat,title,body,ln in sections:
 if title not in ['胡纳普的队伍','艾琳的队伍','家人、对手与其他见证者']:continue
 for para in re.split(r'\n(?=- \*\*)',body.strip()):
  m=re.match(r'- \*\*([^*]+)\*\*。?(.*)',para.strip(),re.S)
  if not m:continue
  name,detail=m.groups();name=name.split('，')[0]
  add(name+'的故事','background',1 if title=='胡纳普的队伍' else 2 if title=='艾琳的队伍' else 3,clean(detail),'H01' if title=='胡纳普的队伍' else 'H21' if title=='艾琳的队伍' else 'H30',sub='人物旧事 · '+name,source_line=ln)
for title,paras,code,ch in [
 ('救治泉与濒死',['远征队能取得的救治泉与材料一共四份，分别来自第一章的教堂、第二章的灯屋、第三章的会合营站，以及第四章两岸确认修复后的交付。','正式队员重伤濒死后仍留在原队，由医者照护。每位同伴最多接受一次这种救治，再次濒死时继续疗养。已经遇难的人不能用泉液救回。'],'H04',1),
 ('五种机械傀儡',['水猴原来给船坞排水，独眼负责巡检与照护，伪泰坦搬重物、开路，飞枭远途巡查、送急件。后来，军队为它们装上武器，把它们放在封锁线和工房入口。','普罗米修斯曾在坍塌处救人，也记得没能救出的那一次。它和缇可都有自己的记忆与判断；不能据此认定每台傀儡都有同样的想法。','部件损坏会停用相应功能。更换部件与清除记忆是两件事，缇可换下坏掉的零件后，仍记得病人和自己的经历。'],'F44',2),
 ('守途兵装与两人的成长',['守约剑、引霆剑、定潮枪、引光剑、曜锋枪和镇关枪，合称守途兵装。它们以前用于守路、护航和撤离，后来由获救的人、工匠和记录官交回。','胡纳普在北境日塔安全停用后，成为破晓勇士。艾琳在沉没祭所验证修复后，成为引光剑使。两人继续保有原先的训练成果。'],'M43',4),
 ('七羽日冠与神话之名',['日冠教团用七羽日冠作徽记。粮站的救济牌、军港的禁航令与神宫早年的救灾像，都留下了同样的形状。','乌库布·卡基和胡纳普的名字取自玛雅叙事《波波尔·乌》。游戏中的乌库布·卡基确实救过灾民，也能引导原有的日光；他没有创造太阳。','终战以后，冠饰暗了下去，已经修好的地方仍迎来晨光。失修的土地还要有人继续抢修。'],'J54',5)]:add(title,'background',ch,paras,code)
# Preview-only mutually exclusive outcomes; keep common story and chosen result together.
prom=next(s for s in stories if s['title']=='沉没祭所')
prom['paragraphs']=[
 '艾琳抵达时，横梁从破损的廊柱上坠下。普罗米修斯托住横梁，等医者把担架拖出去，才放下手臂。',
 '它随后拦住出口，不让一位想找女儿的病人离开。它记得自己没能撑住的那次坍塌，担心外面再出事。维瑟趁机命令守军夺回三处装置。',
 '工匠先接上病房和水泵的备用供用。东队一边护住通道，一边修复三处调节装置，眼前的病人不再靠傀儡维持生命。']
prom['branches']={
 'repair':['东队先制服维瑟，打开检修通道。工匠解除追加的锁定命令，普罗米修斯仍未肯让路。钥匙不能抹掉它的记忆，也不能替它作决定。','三处装置试验完成，医者和接应船已经到场。缇可问过病人的意愿：有人想回乡，有人愿意留下。艾琳承认，她无法保证海上永远安全。','普罗米修斯终于退开一步，同意停机检修。记忆得以保留，修好以后，它仍能决定是否帮忙。医者接手病房，缇可决定留在医舍。'],
 'destroy':['东队拆毁核心、攻击本体，阻止普罗米修斯继续威胁队伍与通道。最终，本体被彻底击毁，它的个人记忆也无法恢复。','维瑟失去掩护后被扣押。工匠完成三处装置的试验，医者照常接手病房，缇可留下照顾伤者。','获救者记得它曾撑住屋顶。艾琳为它留下名字，医舍保留它救人的记述；往后不会把它修好来取消这次失去。']}
# Rewrite later references to use exactly the selected path, never both as one memory.
for s in stories:
 if s['title']=='神宫前庭':
  s['paragraphs']=['两队抵达整备处。胡纳普说赫兰已经开门救出伤兵，自己仍不能答应他所有村庄都安全。']+[p for p in s['paragraphs'] if '艾琳按祭所的实际结果' not in p];s['branchIndex']=1
  s['branches']={'repair':['艾琳告诉胡纳普，普罗米修斯最后同意检修、让病人离开，但它对下一次事故的担心仍在。胡纳普听完，先问医舍由谁接手。'],'destroy':['艾琳告诉胡纳普，普罗米修斯一直没有让路，东队把它打停。获救者仍记得它救人的事。胡纳普听完，先问医舍由谁接手。']}
 if s['title']=='日光仍在':
  s['paragraphs']=[p for p in s['paragraphs'] if '普罗米修斯若' not in p];s['branchIndex']=len(s['paragraphs'])-1
  s['branches']={'repair':['艾琳在母亲的航图旁画新路，注明不能走的海段。普罗米修斯检修后醒来，记得从前的事，仍会问病人要去哪里，然后给担架让路。'],'destroy':['艾琳在母亲的航图旁画新路，注明不能走的海段。医舍留下普罗米修斯的名字和救人记述，它没有再次醒来。缇可继续帮忙，也保留离开医舍的选择。']}
 if s['title']=='普罗米修斯的故事':
  s['paragraphs']=['普罗米修斯是有自主意识的机械生命。它曾撑住坍塌的建筑救人，也记得自己没能撑到所有人出来的那一次。','维瑟利用它对病人的担心，让它守住祭所。它会救人，也会拦住想离开的人。维瑟败北，并不能替它作出选择。']
  s['branches']={'repair':['艾琳和工匠接好装置，医者问明病人的意愿。普罗米修斯最后同意停机检修，保留记忆，之后醒来仍能自己选择。'],'destroy':['东队最终击毁了它。它的记忆无法恢复，获救者仍把它救过人的经过留下。']}
for scene in (OUT/'source').glob('scene-*.png'):
 code=scene.stem[6:];im=Image.open(scene);dest=OUT/'media'/f'{code}.webp';im.save(dest,format='WEBP',lossless=True,method=6)
 for item in assets:
  if item['file']=='media/'+dest.name:item.update(source=str(scene.relative_to(ROOT)),pixels=list(im.size),bytes=dest.stat().st_size,policy='Production native scene renderer in guarded offscreen viewport, HUD omitted by preview-only subclass; aspect retained.')
# Ensure only real code assets are used and no title silently loses its image.
for s in stories:
 if not s['image'] or not (OUT/s['image']).exists():raise RuntimeError(s['title'])
manifest={'version':1,'date':'2026-11-13','chapters':chapters,'stories':stories,'scope':'HTML proposal only, no runtime code or saves modified','sourceNotice':'完整故事稿1.16 + 现行关卡/剧情定义；原稿中的拟补段落在本预览中仅作回忆文案提案，尚非实机事件日志。','battleCoverage':sorted({s['code'] for s in stories if re.match(r'^[MFSJ]\d\d$',s['code'])})}
(OUT/'content.js').write_text('window.MEMORIES = '+json.dumps(manifest,ensure_ascii=False,separators=(',',':'))+';\n')
(OUT/'media'/'OFL.txt').write_text((ROOT/'actual/assets/fonts/OFL.txt').read_text())
(OUT/'source'/'asset-manifest.json').write_text(json.dumps(assets,ensure_ascii=False,indent=2))
print(json.dumps({'stories':len(stories),'categories':{c:sum(s['category']==c for s in stories) for c in ['main','side','background']},'battleCoverage':len(manifest['battleCoverage']),'assets':len(assets)},ensure_ascii=False))
