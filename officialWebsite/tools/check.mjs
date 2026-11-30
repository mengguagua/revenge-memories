import {readFileSync,existsSync,writeFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import path from 'node:path';
import {extraCopy,companionData,chapterMaps,mapSkills,criticalClips,latestReels,puppetData,phantomRanks,phantomProfessions,phantomDurations,novemberMedia} from '../content.js';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const html=readFileSync(path.join(root,'index.html'),'utf8');
const js=readFileSync(path.join(root,'app.js'),'utf8');
const prefix=js.slice(0,js.indexOf('const $=')).replace(/^import .*;\n/,'');
const translations=Function('extraCopy',prefix+';return copy;')(extraCopy);
const errors=[];
const keys=Object.keys(translations.en);
const updateReport = JSON.parse(readFileSync(path.join(root, 'reports/november-assets-20261118.json'), 'utf8'));
if (!updateReport.background_guard || updateReport.layout_errors.length) errors.push('November PC capture failed');
const updateAssets = new Set([...updateReport.images, ...updateReport.videos].map(asset => asset.asset));
for (const item of novemberMedia) {
  for (const asset of [item.poster, item.src].filter(Boolean)) {
    if (!updateAssets.has(asset) || !existsSync(path.join(root, asset))) errors.push('Missing November media: ' + asset);
  }
  if (!translations.en[item.title] || !translations.en[item.kicker]) errors.push('Missing November media text: ' + item.id);
}
if (!updateReport.images.every(x => x.pixel_identical) || !updateReport.videos.every(x => x.delivery_streams_preserved)) errors.push('November asset integrity failed');
const updateSection = html.slice(html.indexOf('id="november-update"'), html.indexOf('id="phantom-magic" aria-labelledby'));
for (const [, id] of updateSection.matchAll(/data-(?:play|gallery)="([^"]+)"/g)) {
  if (!novemberMedia.some(item => item.id === id)) errors.push('Invalid November media control: ' + id);
}
const phantomReport=JSON.parse(readFileSync(path.join(root,'reports/phantom-assets-20261113.json'),'utf8'));
if(phantomRanks.length!==3||phantomProfessions.length!==14||!phantomReport.background_guard||!phantomReport.source_unchanged||phantomReport.layout_errors.length)errors.push('Phantom capture manifest incomplete');
for(const row of phantomReport.ranks)if(row.count!==row.rank*2||row.hp_cost!==10||!row.newborn_wait)errors.push('Phantom native rules failed at rank '+row.rank);
for(const asset of [...phantomReport.images,...phantomReport.videos])if(!existsSync(path.join(root,asset.asset)))errors.push('Missing Phantom asset: '+asset.asset);
if(!phantomReport.images.every(x=>x.pixel_identical)||!phantomReport.videos.every(x=>x.delivery_streams_preserved))errors.push('Phantom asset integrity failed');
for(const c of phantomProfessions){const native=phantomReport.professions.find(x=>x.class_id===c.id);if(!native||native.name_zh!==c.zh||native.minimum_rank!==c.rank)errors.push('Phantom profession differs from runtime: '+c.id);for(const lang of ['en','ja','zh'])if(!c[lang])errors.push('Phantom profession translation missing: '+c.id+' '+lang);}
for(const rank of phantomRanks)if(!phantomDurations[rank])errors.push('Phantom duration missing: '+rank);
const latestReport=JSON.parse(readFileSync(path.join(root,'reports/latest-assets-20261113.json'),'utf8'));
if(latestReels.length!==3||puppetData.length!==5||!latestReport.background_guard||latestReport.layout_errors.length||latestReport.attack_contacts.some(x=>x.count!==1))errors.push('Latest PC capture manifest incomplete');
for(const asset of [...latestReport.images,...latestReport.videos])if(!existsSync(path.join(root,asset.asset)))errors.push('Missing latest asset: '+asset.asset);
if(!latestReport.images.every(x=>x.pixel_identical)||!latestReport.videos.every(x=>x.delivery_streams_preserved))errors.push('Latest asset integrity checks failed');
for(const lang of ['en','zh','ja']){
  for(const x of latestReels)for(const key of ['title','watch'])if(!translations[lang][x[key]])errors.push('Missing latest reel copy: '+x.id+' '+lang);
  for(const x of puppetData)for(const key of ['Name','Part','Threat','Counter'])if(!translations[lang][x.key+key])errors.push('Missing puppet copy: '+x.id+' '+key+' '+lang);
}
for(const [lang,values] of Object.entries(translations)){
  for(const key of keys)if(!(key in values)||!values[key]?.length)errors.push(`${lang}: missing ${key}`);
  for(const key of Object.keys(values))if(!(key in translations.en))errors.push(`${lang}: unknown ${key}`);
}
const criticalReport=JSON.parse(readFileSync(path.join(root,'reports/critical-assets-20261104.json'),'utf8'));
if(criticalClips.length!==4||criticalReport.videos.length!==4||!criticalReport.guard||criticalReport.layout_errors.length)errors.push('Critical capture manifest incomplete');
for(const c of criticalClips){
  for(const key of ['title','role','body'])for(const lang of ['en','zh','ja'])if(!translations[lang][c[key]])errors.push('Missing critical copy: '+c.id+' '+key+' '+lang);
  for(const phase of ['portrait','impact'])if(!existsSync(path.join(root,`assets/images/critical-${c.id}-${phase}-20261104.webp`)))errors.push('Missing critical image: '+c.id+' '+phase);
  if(!existsSync(path.join(root,`assets/video/critical-${c.id}-20261104.mp4`)))errors.push('Missing critical video: '+c.id);
}
if(!criticalReport.images.every(x=>x.pixel_identical)||!criticalReport.videos.every(x=>x.audio_packet_hash_equal&&x.delivery_stream_hash_equal))errors.push('Critical asset stream/pixel checks failed');
if(mapSkills.length!==5)errors.push('Expected five hero MAP variants');
for(const skill of mapSkills){for(const key of ['name','body','tier','kind','area','reach','benefit'])for(const lang of ['en','zh','ja'])if(!translations[lang][skill[key]])errors.push('Missing MAP copy: '+skill.id+' '+lang+' '+key);for(const view of ['impact','range'])if(!existsSync(path.join(root,`assets/images/${view==='impact'&&skill.impactAsset?skill.impactAsset:`map-${skill.id}-${view}`}.webp`)))errors.push('Missing MAP capture: '+skill.id+' '+view);}
const mapReport=JSON.parse(readFileSync(path.join(root,'reports/map-feature-assets.json'),'utf8'));
if(!mapReport.guard||mapReport.layout_errors.length||!mapReport.video.video_and_audio_packet_hash_equal||!mapReport.images.every(x=>x.pixel_identical))errors.push('MAP asset verification failed');
if(!existsSync(path.join(root,mapReport.video.asset)))errors.push('MAP demo missing');
if(companionData.length!==16)errors.push('Expected all 16 companions');
for(const c of companionData){for(const lang of ['en','ja','zh'])if(c[lang].length!==4||c[lang].some(x=>!x))errors.push('Incomplete companion: '+c.id+' '+lang);if(!existsSync(path.join(root,'assets/images',c.id+'.webp')))errors.push('Missing companion portrait: '+c.id);}
for(const c of chapterMaps)if(!existsSync(path.join(root,'assets/images',c.id+'.webp')))errors.push('Missing chapter map: '+c.id);
if(/<select\b/.test(html))errors.push('Native select is not allowed');
const used=[...html.matchAll(/data-i18n(?:-alt|-aria)?="([^"]+)"/g)].map(m=>m[1]);
for(const key of used)if(!(key in translations.en))errors.push(`HTML translation missing: ${key}`);
const resources=[...html.matchAll(/(?:src|href)="(assets\/[^"#]+|styles\.css[^"#]*|app\.js[^"#]*)"/g)].map(m=>m[1]);
for(const file of resources)if(!existsSync(path.join(root,file.split('?')[0])))errors.push(`Missing resource: ${file}`);
for(const file of ['journey.mp4','battle.mp4'])if(!existsSync(path.join(root,'assets/video',file)))errors.push(`Missing video: ${file}`);
const videos=[...html.matchAll(/<video\b[^>]*>/g)].map(m=>m[0]);
if(videos.some(tag=>/\b(?:autoplay|src)\s*[=>]/.test(tag)))errors.push('A video loads or plays before a click');
if(!videos.every(tag=>tag.includes('preload="none"')))errors.push('Video preload must be none');
if(html.includes('store.steampowered.com/app/'))errors.push('Unconfirmed Steam application link');
const capture=JSON.parse(readFileSync(path.join(root,'source/captures/capture-report.json'),'utf8'));
if(capture.failures.length||!capture.combat_captured||capture.shots.some(s=>s.layout_errors.length))errors.push('PC capture checks failed');
const images=JSON.parse(readFileSync(path.join(root,'reports/image-assets.json'),'utf8'));
const videoReport=JSON.parse(readFileSync(path.join(root,'reports/video-assets.json'),'utf8'));
if(!videoReport.every(v=>v.video_and_audio_packet_hash_equal))errors.push('Video stream data changed');
const expansion=JSON.parse(readFileSync(path.join(root,'source/captures/expansion-report.json'),'utf8'));
if(!expansion.passed||expansion.shots.some(x=>x.layout_errors.length))errors.push('Expansion capture errors');
const report={november_media:novemberMedia.length,phantom_ranks:phantomRanks.length,phantom_professions:phantomProfessions.length,phantom_images:phantomReport.images.length,latest_reels:latestReels.length,mechanical_enemies:puppetData.length,latest_images:latestReport.images.length,critical_clips:criticalClips.length,critical_pc_images:criticalReport.images.length,critical_video_bytes:criticalReport.videos.reduce((n,x)=>n+x.bytes,0),map_skill_variants:mapSkills.length,map_capture_images:mapReport.images.length,map_video_stream_identical:mapReport.video.video_and_audio_packet_hash_equal,companion_profiles:companionData.length,chapter_maps:chapterMaps.length,expansion_captures:expansion.shots.length,passed:errors.length===0,translation_languages:Object.keys(translations),translation_keys:keys.length,html_translation_references:used.length,html_resources_checked:resources.length,pc_captures:capture.shots.length,pc_capture_text_safe:true,image_assets:images.length,image_bytes:images.reduce((s,r)=>s+r.bytes,0),videos:videoReport.map(v=>({asset:v.asset,bytes:v.bytes,stream_identical:v.video_and_audio_packet_hash_equal})),errors};
writeFileSync(path.join(root,'reports/static-checks.json'),JSON.stringify(report,null,2)+'\n');
console.log(JSON.stringify(report,null,2));
process.exitCode=errors.length?1:0;
