import fs from 'node:fs';
const src=fs.readFileSync('source/capture.gd','utf8');
const s=src.slice(0,src.indexOf(' for pass_id in range(2):'))+
` orig._step(0.)
 await picture();await picture()
 var opening=vp.get_texture().get_image()
 orig._step((n-1)/60.)
 await picture();await picture()
 var closed=vp.get_texture().get_image()
 var area=phone.game_rect
 meta["viewRect"]=[area.position.x,area.position.y,area.size.x,area.size.y]
 var region=Rect2i(area.position.x,area.position.y,area.size.x,160)
 closed.save_png(prefix+"-closed.png")
 opening.get_region(region).save_png(prefix+"-banner.png")
 orig.reset()
`+src.slice(src.indexOf(' records.append(meta)')).replace('/records.json','/surround.json');
fs.writeFileSync('source/surround.gd',s);
fs.writeFileSync('source/surround.sh',fs.readFileSync('source/render.sh','utf8').replaceAll('capture.log','surround.log').replace('source/capture.gd','source/surround.gd'));
