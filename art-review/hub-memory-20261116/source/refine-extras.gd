extends "/private/tmp/hub-memory-refine-20261116/capture.gd"
func run():
 for layout in ["mobile","pc","compact"]:
  profile=layout;await setup(false)
  if layout!="compact":await traits(false);await memories(false)
  else:
   reset(false);unlock();ui.game.mode="world";ui.view="memory_reader";await frame()
   var m=ui.story_memories
   for code in ["D00","H01","F22"]:
    m.entry=Rules.data().stories.filter(func(e):return e.category=="main" and e.code==code)[0];m.page=0;m.last_bounds=Rect2();m.reflow();await snap("after-book-"+code)
    if code=="D00":m.page=m.spreads.size()-1;await snap("after-redacted")
   m.category="main";m.chapter=2;m.catalog_initialized=true;m.open_catalog();await snap("after-directory")
  await dispose()
 var f=FileAccess.open(DEST+"extras-checks.json",FileAccess.WRITE);f.store_string(JSON.stringify({"errors":errors,"captures":revision_shots},"  "));f.close()
 print("REFINE_EXTRA ",revision_shots.size()," errors=",errors);quit(0 if errors.is_empty() else 1)
