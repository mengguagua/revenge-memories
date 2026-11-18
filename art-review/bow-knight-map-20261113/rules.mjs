import {TIMING} from './ballistics.mjs';
export const DURATION=TIMING.duration,RELEASE=TIMING.release,IMPACT=TIMING.impact,STATUS=TIMING.status;
export const ACTOR={id:'bow_knight_demo',name:'友方弓骑士',x:46,y:96,hp:40,strength:16,move:8};
export const CENTER={x:158,y:96};
export const OFFSETS=[[0,0],[0,-16],[16,0],[0,16],[-16,0]];
export function values(kind='foot',tier=0,turn=0,time=DURATION){
 const hit=time>=IMPACT||turn>0,status=hit&&(time>=STATUS||turn>0)&&turn<3;
 const specs=kind==='mounted'?{name:'中心骑兵',sprite:'rider',def:12,move:7,hp:40,mounted:true}:{name:'中心士兵',sprite:'soldier',def:8,move:4,hp:38,mounted:false};
 const ds=[specs,{name:'北侧士兵',sprite:'soldier',def:6,move:4,hp:38},{name:'东侧骑兵',sprite:'rider',def:16,move:7,hp:40,mounted:true},{name:'南侧士兵',sprite:'soldier',def:10,move:4,hp:38},{name:'西侧士兵',sprite:'soldier',def:18,move:4,hp:38}];
 const targets=ds.map((s,i)=>{const damage=Math.max(5,ACTOR.strength-s.def);const active=i===0&&status;return {...s,index:i,x:CENTER.x+OFFSETS[i][0],y:CENTER.y+OFFSETS[i][1],damage,hpAfter:s.hp-damage,hpNow:hit?s.hp-damage:s.hp,defNow:Math.max(0,s.def-(active&&!s.mounted?1:0)),moveNow:Math.max(1,s.move-(active&&s.mounted?1:0)),active,status:active?(s.mounted?'迟缓':'破甲'):'',remaining:active?3-turn:0};});
 const paid=time>=RELEASE||turn>0,cost=[0,4,5][tier],selfStatus=tier===2&&(time>=STATUS||turn>0)&&turn<2;
 return {kind,tier,turn,time,targets,cost,hpAfter:40-cost,hpNow:paid?40-cost:40,paid,hit,remaining:selfStatus?2-turn:0,hitPenalty:selfStatus?15:0,damageEvents:hit?5:0,statusTargets:targets.filter(t=>t.active).length,rangeCenter:7,rangeEdge:8};
}
export function pose(t){if(t<.04||t>=TIMING.recovered)return 0;if(t<.18)return 1;if(t<.33)return 2;if(t<RELEASE)return 3;if(t<.74)return 4;return 5;}
