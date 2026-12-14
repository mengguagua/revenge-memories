// The archived CSV stores names and links as reviewed on the first pass.
const path=require('node:path'),fs=require('node:fs'),assert=require('node:assert/strict');
const out=path.join(__dirname,'../poses-20261213');
const {summary,log}=require(path.join(out,'checks/rollback.json'));
const old=fs.readFileSync(path.join(out,'audit/initial/changes.csv'),'utf8').trim().split(/\r?\n/).slice(1);
const notes={};global.window={};require(path.join(out,'decisions.js'));
function reason(status,key,id){
 const k=parseInt(key);
 if(status==='kept')return window.poseDecisions.notes[id];
 if(id.includes('-maps-')){
  switch(k){
   case 12:return '弓下的深色轮廓是原收步姿势。拆开后鞋底悬空，已恢复。';
   case 21:return '恢复原来的持剑角度和脚步，撤下补画的后靴。';
   case 23:return '撤下侧面补画的手臂和盾牌，恢复原握姿。';
   case 3:case 5:return '翅膀和骑手保持原样，只统一脚下投影。';
   case 13:return status==='restored'?'恢复正面原比例，避免衣摆和靴子跟着放大。':'只补收步时缺失的弓梢，保留原来的身体和双脚。';
   case 9:return id.endsWith('--walk-up')?'恢复向上行走时盾牌随脚步轻微起伏的原姿势。':'撤下挡住握持手的侧面补画，恢复原步态。';
   case 10:return '侧面补画改变了头肩比例，恢复原披风与护膝。';
   case 15:case 17:return '恢复原衣摆和靴子，撤下为分开脚步而补画的轮廓。';
   case 18:return '恢复背面尾部的摆动，保留原来的朝向。';
   case 22:return '撤下盾牌下方多出的靴子，恢复原来的遮挡。';
  }
 }
 if(key==='21_ally')return '撤掉第 137–140、195–198 帧插入的背影，恢复连续回跑。';
 if(key==='23_ally')return '撤掉转身和回程的替代姿势，恢复原来的持盾步态。';
 if(key.startsWith('eileen')||k===11)return '撤掉起跳与落地补帧，保持原辫发、披风和撑地姿势。';
 switch(k){
  case 1:case 3:return '撤掉掉头时短暂插入的正面姿势，保留原坐骑和骑手比例。';
  case 4:return '只保留命中前一帧和命中当帧的朝向调整，回程恢复原姿势。';
  case 5:return '撤掉转向补帧，只清理俯冲和振翅时的游离色块。';
  case 7:return '回程改回原步态，撤掉重画的鞍具与手臂。修正位移，避免回位瞬间反向。';
  case 8:return '撤掉后跳和落脚时新增的腿部姿势，恢复原有节奏。';
  case 9:return '恢复原盾形和手臂遮挡，撤下覆盖手部的盾面。';
  case 12:case 20:return window.poseDecisions.notes[id];
  case 13:return '恢复原有持弓、抬弓姿势及弓弦轮廓。';
  case 15:return status==='restored'?'恢复原抬手与收势时间，避免手提前离开法术光效。':'只在释放雷电时保留法杖，恢复原抬臂与收势时间。';
  case 16:return '恢复原来的施法动作，长发随推掌向前摆动。';
  case 17:return '恢复普通攻击时向后蓄力的原姿势和抬手时机。';
  case 18:return '补帧改变了手形和袖口内衬，恢复原抬杖与落杖。';
  case 22:return '撤掉转身时插入的站姿和回程补画，恢复原来迈步及持盾的节奏。';
  case 2:case 6:case 14:return '撤掉短暂插入的转身站姿，沿用原跑动和回程。';
  default:throw Error(id);
 }
}
const records=log.map(({key,id,status,current},i)=>{
 const [,role,type,name,,frames,,link]=old[i].slice(1,-1).split('","');
 assert.equal(id,link);
 const note=reason(status,key,id);assert(note,id);
 return {role,type,name,frames:current||frames,id,status,note};
});
fs.writeFileSync(path.join(out,'audit/records.js'),'window.poseAudit='+JSON.stringify({summary,records})+';\n');
