import fs from 'node:fs';
import path from 'node:path';
const modules=['core/math.js','core/color.js','core/font.js','core/painter.js','core/actor.js','core/fx.js','core/scene.js','core/sim.js','core/index.js','fx/tide/starwhale.js','fx/water/_lib.js','fx/water/wave-crash.js','target.mjs','seascape.mjs','view.mjs','sound.mjs','compare.mjs'];
const get=f=>fs.readFileSync(f,'utf8');
const bundle=[];
for(const id of modules){
  const local=path.dirname(id), exp=[];
  if(id==='core/index.js'){bundle.push("mods['core/index.js']=Object.assign({},...Object.values(mods));");continue}
  let code=get('source/'+id).replace(/^import (.+?) from ['"]([^'"]+)['"];?$/gm,(_,what,m)=>'const '+what.replace('* as ','')+'=mods['+JSON.stringify(path.join(local,m))+'];');
  code=code.replace(/export (const|function|class) (\w+)/g,(_,k,n)=>{exp.push(n);return k+' '+n}).replace(/export \{([^}]+)\};/g,(_,list)=>{exp.push(...list.split(',').map(s=>s.trim()).filter(Boolean));return ''});
  bundle.push('mods['+JSON.stringify(id)+']=(()=>{\n'+code+'\nreturn {'+exp.join(',')+'};})();');
}
const txt=get('source/template.html').replace('/*BUNDLE*/',()=>bundle.join('\n')).replace('/*PLAYER*/',()=>get('source/player.js')).replace('/*LICENCE*/',()=>get('source/LICENSE')+'\n'+get('source/NOTICE.md')).replace('COAST_PNG',fs.readFileSync('media/coast.png').toString('base64')).replace('POSTER_PNG',fs.readFileSync('media/poster.png').toString('base64'));
fs.writeFileSync('index.html',txt);
const body=txt.split('<script>')[1].split('</script>')[0];new Function(body);
console.log('HTML ready,',Buffer.byteLength(txt),'bytes');
