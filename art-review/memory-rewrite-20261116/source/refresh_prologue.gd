extends '/Users/gcc/gaocc/project/revenge-memories/art-review/memory-rewrite-20261116/source/capture.gd'
func run():
 manifest=JSON.parse_string(FileAccess.get_file_as_string(DEST+'reader.json'))
 var report=JSON.parse_string(FileAccess.get_file_as_string(DEST+'checks.json'))
 var e=Rules.data().stories.filter(func(row):return row.id=='memory-001')[0]
 for layout in ['mobile','pc']:
  profile=layout;await setup();var seen={}
  for progress in ['chapter1','chapter2','full']:
   state(progress);await frame();var m=ui.story_memories;m.entry=e;m.category='main';m.page=0;m.last_bounds=Rect2();m.reflow()
   var paras=Rules.paragraphs(ui.game,e)
   manifest.profiles[profile].paragraphs[progress][e.id]=paras
   var key=profile+'-'+e.id+'-'+(JSON.stringify(paras)+str(m.adjacent_story(1).get('id',''))).sha256_text().substr(0,10)
   if not seen.has(key):
    var pages=[]
    for p in range(m.spreads.size()):
     m.page=p;var name=key+'-%02d'%p;await snap(name)
     pages.append({'file':name+'.webp','number':p+1,'buttons':{'previous':rect_pixels(m.footer_button(false)),'next':rect_pixels(m.footer_button(true)),'directory':rect_pixels(m.header_button(true)),'settings':rect_pixels(m.header_button(false))},'previous':m.can_turn(-1),'next':m.can_turn(1)})
    seen[key]=pages
   manifest.profiles[profile].stories[e.id][progress]=seen[key]
  ui.audio.stop_all();screen.queue_free();await process_frame;await process_frame
 var f=FileAccess.open(DEST+'reader.json',FileAccess.WRITE);f.store_string(JSON.stringify(manifest,'  '));f.close()
 report.captures.append_array(checks);report.errors.append_array(errors)
 f=FileAccess.open(DEST+'checks.json',FileAccess.WRITE);f.store_string(JSON.stringify(report,'  '));f.close()
 print('PROLOGUE_REFRESH ',checks.size(),' frames; ',errors);quit(0 if errors.is_empty() else 1)
