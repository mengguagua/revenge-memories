import vm from 'node:vm';
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
const dir=path.resolve(import.meta.dirname,'..'),sandbox={window:{}};
vm.createContext(sandbox);
vm.runInContext(fs.readFileSync(path.join(dir,'data.js'),'utf8'),sandbox);
vm.runInContext(fs.readFileSync(path.join(dir,'render.js'),'utf8'),sandbox);
const D=sandbox.window.BASTION_DATA,R=sandbox.window.BASTION_RENDER,checks=[];
function check(label,fn){fn();checks.push(label);}
const base=JSON.stringify(D);
check('exact three cost tiers',()=>{assert.deepEqual(Array.from(D.hp_costs),[0,5,5]);assert.deepEqual(Array.from(D.defence_costs),[0,0,4]);});
for(const tier of [0,1,2]){
 const v=R.values(tier);
 check('tier '+tier+' HP cost and effective DEF',()=>{assert.equal(v.hpAfter,[40,35,35][tier]);assert.equal(v.defence,[16,16,12][tier]);});
 check('tier '+tier+' same low physical damage',()=>assert.deepEqual(Array.from(v.targets,t=>t.damage),[7,4,5,2,0]));
 check('tier '+tier+' nine-square includes diagonal and excludes outside',()=>{assert.equal(v.targets.filter(t=>t.inside).length,4);assert.equal(v.targets[1].inside,true);assert.equal(v.targets[4].inside,false);assert.equal(v.targets[4].taunted,false);assert.equal(v.targets[4].roll,null);});
 check('tier '+tier+' halves after defence loss',()=>{assert.equal(v.incoming,tier===2?16:12);assert.equal(v.halved,tier===2?8:6);});
}
check('independent 50 percent inclusive threshold',()=>{const v=R.values(0,[50,51,1,100]);assert.deepEqual(Array.from(v.targets,t=>t.taunted),[true,false,true,false,false]);});
check('all resisted has no eligible guard target',()=>assert.equal(R.values(2,[51,75,99,100]).successes,0));
check('cast endpoints return weapon to accepted idle',()=>{assert.equal(R.pose(0).angle,0);assert.equal(R.pose(1.3).angle,0);assert.equal(R.pose(.32).angle,90);assert.equal(R.pose(1.3).shield,0);});
check('guard never swings weapon for a counterattack',()=>{for(let i=0;i<=30;i++)assert.equal(R.pose(i/30*1.15,'guard').angle,0);});
check('scrubbing calculations leave source HP and results unchanged',()=>assert.equal(JSON.stringify(D),base));
check('enemy detail identifies bound target and one enemy phase',()=>{const h=R.enemyInfo(R.values(0),3,{time:.68});assert.equal(h.state,'taunted');assert.equal(h.forcedTarget,'otto');assert.equal(h.remainingEnemyPhases,1);assert.equal(h.damageMultiplier,.5);assert.equal(h.counterAllowed,false);});
check('enemy detail distinguishes resistance and outside range',()=>{const v=R.values(0);assert.equal(R.enemyInfo(v,1,{time:.68}).state,'resisted');assert.equal(R.enemyInfo(v,4,{time:.68}).state,'outside');assert.equal(R.enemyInfo(v,1,{time:.68}).forcedTarget,null);});
check('pending judgement does not display a taunt state',()=>{const h=R.enemyInfo(R.values(0),3,{time:0});assert.equal(h.state,'pending');assert.equal(h.active,false);assert.equal(h.remainingEnemyPhases,0);});
check('expired enemy detail removes icon, duration and target lock',()=>{const h=R.enemyInfo(R.values(2),3,{time:1.3,turn:1});assert.equal(h.state,'expired');assert.equal(h.active,false);assert.equal(h.forcedTarget,null);assert.equal(h.remainingEnemyPhases,0);assert.equal(h.damageMultiplier,1);assert.equal(h.counterAllowed,true);});
check('all six atlas tiles have correctly scoped pause points',()=>{assert.equal(R.catalog.length,6);R.catalog.forEach((f,i)=>{assert.equal(f.id,i);assert.equal(f.mode,i<4?'cast':'guard');assert.ok(f.time>0&&f.time<(f.mode==='cast'?1.3:1.15));assert.ok(f.name&&f.period&&f.role);});});
const html=fs.readFileSync(path.join(dir,'index.html'),'utf8');
check('all static linked resources exist',()=>{for(const m of html.matchAll(/(?:href|src)="([^"]+)"/g)){const p=m[1];if(p.startsWith('http')||p.startsWith('#'))continue;if(p==='verification.json')continue;assert.ok(fs.existsSync(path.join(dir,p)),p);}});
fs.writeFileSync(path.join(dir,'source','arithmetic-checks.json'),JSON.stringify({scope:'Art preview arithmetic and presentation model only; not gameplay/AI integration',passed:true,count:checks.length,checks},null,2)+'\n');
console.log('BASTION_PREVIEW_CHECKS',checks.length,'PASS');
