// Export the original effect into background-independent normal + emissive data.
window.RUNTIME={
 async setup(){return COMPLETE.setup();},
 anchors(){
  COMPLETE.size(512,256);COMPLETE.place(168,168,44,0);
  const win=emitWin();
  const point=a=>{const p=new THREE.Vector3(...a).project(camera);return [(p.x+1)*128,(1-p.y)*64];};
  return Array.from({length:100},(_,n)=>{
   const t=n/120*2.8,ts=Math.min(win.b,Math.max(win.a,Math.floor(t*240)/240));
   return {frame:n,time:t,sampleTime:ts,hilt:point(BTG_rec.hilt(ts)),tip:point(BTG_rec.bladeTip(ts))};
  });
 },
 async profile(name){
  const P={
   blue:{layers:['#7fb1f5','#d2ebff','#479aff'],edge:'#609fff',hl:'#e0f3ff',sparks:'#5aaaff',drops:'#a7d5ff',smoke:'#bfd3ec'},
   red:{layers:['#ed939e','#ffdadb','#ff4e68'],edge:'#ff667c',hl:'#ffe5e4',sparks:'#ff526b',drops:'#f3a8b6',smoke:'#e8c8d0'},
   silver:{layers:['#c2d4e0','#f7fbff','#e7f1ff'],edge:'#dcecff',hl:'#ffffff',sparks:'#e2eeff',drops:'#d5e3f0',smoke:'#d4dce4'}
  }[name];
  layers.forEach((L,i)=>{L.color=P.layers[i];L.edgeColor=P.edge;L.hlColor=P.hl;syncLayer(L);});
  await window.BTG_rec.fx({sparks:{color:P.sparks},drops:{color:P.drops},smoke:{tint:P.smoke}});
  return P;
 },
 frame(t,keepSources=false){
  const copy=document.createElement('canvas');copy.width=512;copy.height=256;
  const context=copy.getContext('2d',{willReadFrequently:true});
  const pixels=()=>{context.clearRect(0,0,512,256);context.drawImage(renderer.domElement,0,0);return context.getImageData(0,0,512,256).data;};
  COMPLETE.size(512,256);COMPLETE.place(168,168,44,0);blade.visible=false;
  bloom.enabled=true;COMPLETE.seek(t);scene.fog=null;
  for(const L of layers)L.mesh.visible=true;
  scene.background=new THREE.Color('#000000');composer.render();
  const fullPixels=pixels();const full=keepSources?renderer.domElement.toDataURL('image/png'):null;const counts=COMPLETE.stats();
  // Exact alpha matting of just the normal body/smoke/droplets, in linear RGB.
  layers.forEach(L=>L.mesh.visible=L.blend==='ink');PB.sparks.m.visible=false;bloom.enabled=false;
  scene.background=new THREE.Color('#000000');composer.render();const blackPixels=pixels();const black=keepSources?renderer.domElement.toDataURL('image/png'):null;
  scene.background=new THREE.Color('#ffffff');composer.render();const whitePixels=pixels();const white=keepSources?renderer.domElement.toDataURL('image/png'):null;
  for(const L of layers)L.mesh.visible=true;bloom.enabled=true;
  const toLinear=Array.from({length:256},(_,i)=>{const v=i/255;return v<=.04045?v/12.92:Math.pow((v+.055)/1.055,2.4);});
  const toSrgb=x=>Math.round(Math.min(1,Math.max(0,x<=.0031308?12.92*x:1.055*Math.pow(x,1/2.4)-.055))*255);
  const n=context.createImageData(512,256),a=context.createImageData(512,256);let maxError=0,error=0;
  for(let p=0;p<n.data.length;p+=4){
   let opacity=0;for(let c=0;c<3;c++)opacity+=1-(toLinear[whitePixels[p+c]]-toLinear[blackPixels[p+c]]);
   opacity=Math.min(1,Math.max(0,opacity/3));n.data[p+3]=Math.round(opacity*255);a.data[p+3]=255;
   for(let c=0;c<3;c++){
    const b=toLinear[blackPixels[p+c]],f=toLinear[fullPixels[p+c]];
    n.data[p+c]=opacity>.001?toSrgb(b/opacity):0;a.data[p+c]=toSrgb(Math.max(0,f-b));
    const reconstructed=toSrgb(toLinear[n.data[p+c]]*n.data[p+3]/255+toLinear[a.data[p+c]]);
    const e=Math.abs(reconstructed-fullPixels[p+c]);maxError=Math.max(maxError,e);error+=e;
   }
  }
  context.putImageData(n,0,0);const normal=copy.toDataURL('image/png');context.putImageData(a,0,0);const additive=copy.toDataURL('image/png');
  return {full,black,white,normal,additive,counts,matteError:{max:maxError,mean:error/(512*256*3)}};
 }
};
