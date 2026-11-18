/* Direct port of actual/core/phone_shell.gd: _layout + general _build_buttons. */
(function(root){
 const profiles={
  wide:{name:'宽屏手机 · 含安全区',pixels:[2556,1179],css:[852,393],safe:[177,0,2202,1116]},
  compact:{name:'小屏手机',pixels:[1334,750],css:[667,375],safe:[0,0,1334,750]}
 };
 const round=n=>Math.sign(n)*Math.floor(Math.abs(n)+.5);
 function layout(profileKey){
  const p=profiles[profileKey]||profiles.wide,[sx,sy,sw,sh]=p.safe;
  let scale=Math.max(1,Math.floor(sh/240));
  while(scale>1&&sw/scale<442)scale--;
  const width=Math.min(512,Math.max(256,Math.floor(sw/scale)-116-70));
  const spare=sw-(width+116+70)*scale;
  const game=[Math.floor(sx+116*scale+spare/2),Math.floor(sy+sh/2-240*scale/2),width*scale,240*scale];
  const size=[sw/scale,sh/scale],leftEnd=(game[0]-sx)/scale,rightBegin=(game[0]+game[2]-sx)/scale;
  const left=leftEnd/2,right=(rightBegin+size[0])/2,center=[left+round(-10/scale),size[1]/2+12];
  const faceSize=Math.min(33,Math.floor((center[0]-5)/1.5)),spread=faceSize+2,buttons=[];
  const physical=r=>[sx+r[0]*scale,sy+r[1]*scale,r[2]*scale,r[3]*scale];
  for(const [key,dx,dy] of [['up',0,-spread],['down',0,spread],['left',-spread,0],['right',spread,0]]){
   const face=[round(center[0]+dx-faceSize/2),round(center[1]+dy-faceSize/2),faceSize,faceSize];
   const rect=[face[0]-6,face[1]-6,faceSize+10,faceSize+12];
   const hit=[face[0]-1,face[1]-1,faceSize+2,faceSize+2];
   buttons.push({key,label:{up:'向上',down:'向下',left:'向左',right:'向右'}[key],arrow:key,rect,face,hit,physicalHit:physical(hit)});
  }
  const actions=[['menu','菜单',34],['confirm','确认',42],['back','返回',42],['status','状态',34]],total=176;
  let top=(size[1]-total)/2;
  for(const [key,label,height] of actions){
   const rect=[round(right-32),round(top),64,height],hit=[rect[0]-2,rect[1]-2,68,height+4];
   buttons.push({key,label,rect,hit,physicalHit:physical(hit)});top+=height+8;
  }
  return {profile:profileKey,...p,pixelScale:scale,logicalGame:[width,240],game,buttons,cssFactor:p.css[0]/p.pixels[0]};
 }
 function reading(profileKey){
  const base=layout(profileKey),[sx,sy,sw,sh]=base.safe,scale=base.pixelScale;
  const width=Math.floor(sw/scale),height=Math.floor(sh/scale);
  return {...base,logicalGame:[width,height],game:[Math.floor(sx+(sw-width*scale)/2),Math.floor(sy+(sh-height*scale)/2),width*scale,height*scale],controlsHidden:true};
 }
 root.PhoneLayout={profiles,layout,reading};
})(typeof window==='object'?window:globalThis);
