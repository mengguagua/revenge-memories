extends SceneTree
const State=preload('res://core/game_state.gd')
const Rules=preload('res://core/story_memory_rules.gd')
class TestState extends 'res://core/game_state.gd':
 func save_game()->bool:return true
var checks=0
var errors=[]
var ui
func check(ok:bool,label:String):
 checks+=1
 if not ok:errors.append(label);push_error(label)
func entry(key:String)->Dictionary:
 return Rules.data().stories.filter(func(e):return e.id==key or e.category=='main' and e.code==key)[0]
func text(g,key:String)->String:return '\n'.join(Rules.paragraphs(g,entry(key)))
func fresh():
 var g=TestState.new();g.new_game();g.mode='world';return g
func witnessed(g,code:String,line:String):Rules.record(g,[{'speaker':'旁白','text':line}],{'stage':int(entry(code).get('stage',0)),'room':'','return':'battle'})
func _initialize():call_deferred('run')
func run():
 var g=fresh();var before=g.flags.duplicate(true)
 check(not Rules.unlocked(g,entry('memory-053')),'institute lore initially locked')
 check(g.flags==before,'read-only projection does not mutate old save')
 check(Rules.data().stories.all(func(e):return e.has('narrative')),'all 90 stories use narrated prose')
 g.flags.prologue_done=true
 check(text(g,'D00').contains('第一、二章都退回半年前') and not text(g,'D00').contains('是。西岸'),'prologue explicitly frames both flashbacks without later admission')
 check(text(g,'D00').contains('上前挡住') and text(g,'D00').contains('帮助胡纳普救人和查哥哥'),'prologue explains the spell, block and prior trust')
 g.flags.village_ready=true
 check(text(g,'H01').contains('回忆') and text(g,'H01').contains('并非王都将领'),'departure identifies time and authority')
 witnessed(g,'M15','旧塔堡开战');g.flags.korlan_defeated=true
 check(not text(g,'M15').contains('吊在营门外'),'queued death flag cannot reveal unfinished last words')
 witnessed(g,'M15','哥哥……')
 check(text(g,'M15').contains('吊在营门外'),'finished last words reveal exact brother case')
 g=fresh();g.cleared_stages=[202]
 check(text(g,'F22').contains(Rules.REDACTED) and not text(g,'F22').contains('箭伤不治'),'clearing ship does not reveal untold fate')
 g.flags.F22_confirmed=true
 check(text(g,'F22').contains('箭伤不治') and not text(g,'F22').contains('亲历对话'),'handover reveals narrated testimony')
 g.cleared_stages.append(303)
 check(not text(g,'M33').contains('赶出村子') and text(g,'M33').contains(Rules.REDACTED),'stone-fort win waits for ledger report')
 g.flags.M33_confirmed=true;g.flags.village_ready=true
 check(text(g,'M33').contains('赶出村子') and text(g,'memory-075').contains('凯尔亲自到村口念名字'),'ledger report reveals brother earlier actions')
 g.cleared_stages.append(306)
 check(Rules.unlocked(g,entry('memory-053')) and entry('memory-053').unlock_hint.contains('F33'),'lore before fracture unlocks at F33 and names condition')
 check(not text(g,'F33').contains('四十七号'),'institute win waits for names and number comparison')
 g.flags.F33_confirmed=true
 check(text(g,'F33').contains('四十七号') and text(g,'F33').contains('转送途中失踪'),'finished report matches the clasp without inventing the patient’s fate')
 g.cleared_stages.append(408);g.flags.prometheus_outcome='maintenance'
 check(not text(g,'F44').contains('最终击毁') and text(g,'F44').contains('同意停机'),'maintenance excludes destruction prose')
 check(not text(g,'F44').contains(Rules.REDACTED),'finished chosen outcome has no scribbled alternative ending')
 g.flags.prometheus_outcome='destroyed'
 check(text(g,'F44').contains('最终击毁') and not text(g,'F44').contains('终于让开'),'destruction excludes living outcome')
 g.cleared_stages.append(411);g.flags.S41_register_saved=true
 check(not text(g,'memory-041').contains(Rules.REDACTED) and not text(g,'memory-041').contains('遭到焚毁'),'saved register has no scribbled destroyed alternative')
 g.flags.S41_register_saved=false;g.flags.S41_register_burned=true
 check(text(g,'memory-041').contains('遭到焚毁') and not text(g,'memory-041').contains('保下的名册'),'destroyed register keeps only surviving evidence')
 g.flags.S41_witness_heard=true;g.flags.S41_register_burned=false
 check(text(g,'memory-041').contains('围裙') and not text(g,'memory-041').contains('遭到焚毁') and not text(g,'memory-041').contains('保下的名册'),'witness alone confirms the family entered the village')
 g=fresh();g.cleared_stages=[206]
 check(text(g,'F26').contains('鱼干') and not text(g,'F26').contains('打破封印'),'reaching the quay does not finish the ceremony')
 g.flags.chapter2_complete=true
 check(text(g,'F26').contains('打破封印') and not text(g,'F26').contains('伤者'),'the tide and the towboat force the decision')
 g.cleared_stages.append(501)
 check(not text(g,'M51').contains('大帆船'),'the order precedes the port reports')
 g.flags.M51_confirmed=true
 check(text(g,'M51').contains('盐船进了港') and text(g,'M51').contains('窄缝'),'lifting the military order does not lift the outer barrier')
 var viewport=SubViewport.new();viewport.size=Vector2i(426,240);root.add_child(viewport)
 ui=load('res://scenes/main.tscn').instantiate();ui.game.slot_directory='/private/tmp/memory-rewrite-20261116/slots';viewport.add_child(ui);await process_frame
 ui.set_process(false);ui.game=fresh();g=ui.game;g.chapter=2;g.flags.prologue_done=true;g.flags.chapter1_complete=true;g.flags.village_ready=true
 var m=ui.story_memories;m.entry=entry('memory-052');m.category='background';m.page=0;m.last_bounds=Rect2();ui.view='memory_reader';m.reflow()
 check(m.adjacent_story(1).id=='memory-054','background paging skips locked institute lore')
 m.page=m.spreads.size()-1;m.turn(1);m.clear_motion()
 check(m.entry.id=='memory-054' and m.page==0,'next at background final page opens next known story')
 m.turn(-1);m.clear_motion()
 check(m.entry.id=='memory-052' and m.page==m.spreads.size()-1,'background previous returns to prior last page')
 m.open_catalog();m.category='background';m.chapter=0;var saved_category=m.category;var saved_chapter=m.chapter
 m.mouse(m.catalog_geometry().settings.get_center())
 check(ui.view=='memory_settings' and Rules.reading(g).id==m.entry.id,'catalog settings button saves reading position and exits directly')
 m.open_reader();m.open_catalog()
 check(m.category==saved_category and m.chapter==saved_chapter,'settings roundtrip preserves directory filters')
 m.catalog_focus='settings';m.accept();check(ui.view=='memory_settings','keyboard can activate settings button')
 viewport.size=Vector2i(256,240);ui.view='memory_catalog';await process_frame
 var geo=m.catalog_geometry()
 check(not geo.settings.intersects(geo.close) and geo.panel.grow(-6).encloses(geo.settings),'compact catalog return controls have separate safe areas')
 ui.audio.stop_all();ui.queue_free();viewport.queue_free();await process_frame
 var report={'checks':checks,'errors':errors,'passed':errors.is_empty()}
 var f=FileAccess.open('/private/tmp/memory-rewrite-20261116/logic.json',FileAccess.WRITE);f.store_string(JSON.stringify(report,'  '));f.close()
 print('MEMORY_REVISION ',JSON.stringify(report));quit(0 if errors.is_empty() else 1)
