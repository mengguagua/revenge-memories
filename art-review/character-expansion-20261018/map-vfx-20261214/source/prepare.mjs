import fs from 'node:fs';
const core='../../../actual/core/',get=f=>fs.readFileSync(f,'utf8'),read=f=>get(core+f+'.gd');
const old=read('map_skill_animation'),h=read('healing_map_animation'),p=read('profession_map_animation');
let s='extends "res://core/map_skill_animation.gd"\n## Preview-only plate generator. Inherits the current game\'s actor, health bars, numbers, icons and timing.\nvar bare=false\n';
const part=(text,a,b)=>text.slice(text.indexOf(a),b?text.indexOf(b,text.indexOf(a)+a.length):undefined);
s+=part(old,'func draw()->void:', '\tif elapsed>=.06 and elapsed<float(spec.release)').replace('if ui==null or not active:return','if ui==null or not active or bare:return').replace('Profession.draw(self)','clean_prof(self)').replace('Healing.draw(self)','clean_heal(self)');
s+=part(old,'\t# Approved map actor').replace(/\t\tif int\(hit.damage\)>0:[\s\S]*?(?=\t\tif dt>=0 and dt<.44:)/,'');
s+='\n'+part(h,'static func draw(player)','\tif t>=.04').replace('static func draw(player)','static func clean_heal(player)')+'\tvar dt=t-float(spec.impact)\n'+part(h,'\tif dt>=0 and dt<.44');
s+='\n'+part(p,'static func draw(p)','\tif wall and p.elapsed')+part(p,'\tfor h in p.receipt.targets:\n\t\tvar dt=', '\tif wall:\n\t\tif p.elapsed')+part(p,'\tif p.elapsed>=float(p.spec.status):','static func guard_contact');
s=s.replace('static func draw(p)','static func clean_prof(p)').replaceAll('_frame(ui,','Profession._frame(ui,').replaceAll('pose(p),','Profession.pose(p),').replaceAll('_floats(p)','Profession._floats(p)').replaceAll('ROOT+key','Profession.ROOT+key');
fs.writeFileSync('source/plate.gd',s);
const at='../../../art-review/';
const src=get('../../../actual/tools/capture_map_skills_20261029.gd'),heal=get(at+'healer-map-20261104/tools/integration_capture.gd'),prof=get(at+'profession-map-integration-20261118/tools/capture.gd');
const tmp='/private/tmp/revenge-mapfx-dec14/';
const header=`extends SceneTree
const Map=preload("res://core/map_skills.gd")
const TMP="${tmp}"
var vp
var ui
var phone
var errors=[]
var records=[]
var capture_directory
func _initialize():
 if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(1);return
 call_deferred("run")
`;
let capture=header+part(src,'func fixture(job:Dictionary)','func run():').replace('fixture(job:Dictionary)','hero_job(job:Dictionary)').replace('/private/tmp/revenge-map-skills-20261029/visual.json',tmp+'hero.json')+part(heal,'func setup(job:Dictionary','func run():').replace('/private/tmp/revenge-healer-map-integration-20261104/fixture.json',tmp+'heal.json')+part(prof,'func fixture(wall:bool','func run():').replace('/private/tmp/revenge-profession-map-capture/unused.json',tmp+'profession.json').replace('a.no_experience=true','a.no_experience=true').replace('units.append(friend)','if wall:units.append(friend)').replace('friend.acted=false;if wall:', 'friend.acted=false\n\tif wall:');
capture+=get('source/record.gdpart');fs.writeFileSync('source/capture.gd',capture.replaceAll('\t',' '));
