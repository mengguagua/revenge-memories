(() => {
  'use strict';
  const $=id=>document.getElementById(id);
  const section=$('portrait-lab'), scene=$('portrait-room'), picture=$('status-background');
  const inside=$('status-face'), enlarged=$('status-enlarged'), angleControl=$('face-turn');
  const small=inside.getContext('2d'), large=enlarged.getContext('2d');
  const ranges={compact:{width:1334,height:750,x:424,y:135,side:144},pc:{width:426,height:240,x:109,y:40,side:48}};
  const profiles={
    native:{size:48,label:'原生像素',hint:'适合对照 48 像素手绘头像。放大时可以看清每一个色块。'},
    light:{size:96,label:'轻像素',hint:'每边的采样数是原生档的两倍，眉眼和发束能多保留一层转折。'},
    clear:{size:384,label:'清晰',hint:'适合近看眼线、发梢和脸部轮廓。头像在屏幕输出层单独合成。'}
  };
  const recordedAngles=[-60,-30,-8,0,30,60], recorded=new Map();
  let device='compact', mode='model', profile='clear', rotation=-8;
  let active=false,pending=null,renderer=null,fallback=false,revision=0,drag=null;

  function pressed(selector,key,val) {
    for(const b of section.querySelectorAll(selector))b.setAttribute('aria-pressed',String(b.dataset[key]===val));
  }
  function resize(canvas,size) {
    if(canvas.width!==size||canvas.height!==size){canvas.width=size;canvas.height=size;}
  }
  function share(frame,size) {
    for(const ctx of [small,large]){
      resize(ctx.canvas,size);
      ctx.fillStyle='#577ba3';ctx.fillRect(0,0,size,size);
      ctx.imageSmoothingEnabled=profile==='clear';
      ctx.drawImage(frame,0,0,size,size);
    }
    inside.hidden=false;
  }
  function original(){
    if(!picture.complete||!picture.naturalWidth)return;
    const r=ranges[device];
    resize(enlarged,48);
    large.imageSmoothingEnabled=false;
    large.drawImage(picture,r.x,r.y,r.side,r.side,0,0,48,48);
  }
  const closestAngle=v=>recordedAngles.reduce((a,b)=>Math.abs(b-v)<Math.abs(a-v)?b:a);
  async function showRecorded(stamp) {
    const a=closestAngle(rotation),size=profiles[profile].size,key=size+'-'+a;
    if(!recorded.has(key)){
      const img=new Image();img.src='showcase-v8/portrait/godot-'+key+'.webp';recorded.set(key,img);
    }
    const img=recorded.get(key);await img.decode();
    if(stamp!==revision)return;
    share(img,size);
    $('face-state').textContent='Godot 实录 · '+size+' × '+size;
  }
  function update(){
    const stamp=++revision,selected=profiles[profile];
    angleControl.value=rotation;
    $('face-angle').value=rotation===0?'主视 0°':(rotation>0?'+':'−')+Math.abs(rotation)+'°';
    section.dataset.treatment=mode==='art'?'art':profile;
    const pixelMode=mode==='art'||profile!=='clear';
    for(const c of [enlarged,inside])c.style.imageRendering=pixelMode?'pixelated':'auto';
    pressed('[data-face-mode]','faceMode',mode);
    pressed('[data-quality]','quality',mode==='art'?'':profile);
    for(const el of [angleControl,$('face-left'),$('face-right'),$('face-reset')])el.disabled=mode==='art';
    if(mode==='art'){
      inside.hidden=true;original();$('face-state').textContent='游戏原画 · 48 × 48';
      $('quality-note').textContent='原画中的眼睛和发束由画师按原生像素组织。';return;
    }
    $('quality-note').textContent=selected.hint;
    if(!active)return;
    if(renderer){
      share(renderer.draw(rotation,selected.size),selected.size);
      $('face-state').textContent='实时 3D · '+selected.size+' × '+selected.size;return;
    }
    if(fallback){
      showRecorded(stamp).catch(()=>{if(stamp===revision){inside.hidden=true;original();$('face-state').textContent='游戏原画';}});
      return;
    }
    $('face-state').textContent='正在载入头像';
    if(!pending)pending=createRenderer().then(r=>{renderer=r;update();}).catch(()=>{fallback=true;rotation=closestAngle(rotation);update();});
  }
  function chooseDevice(next){
    device=next;const r=ranges[device];pressed('[data-face-device]','faceDevice',device);
    for(const [key,val] of Object.entries({left:r.x/r.width,top:r.y/r.height,width:r.side/r.width,height:r.side/r.height})){
      inside.style[key]=100*val+'%';$('face-hit').style[key]=100*val+'%';
    }
    picture.width=r.width;picture.height=r.height;picture.alt=(device==='pc'?'桌面':'手机')+'详情页，头像区域可转动';
    picture.onload=update;picture.src='media/detail-'+device+'-old.webp';update();
  }
  function turn(value){mode='model';rotation=Math.max(-60,Math.min(60,fallback?closestAngle(value):Math.round(value)));update();}
  function step(direction){
    if(fallback){const i=recordedAngles.indexOf(closestAngle(rotation));turn(recordedAngles[Math.min(recordedAngles.length-1,Math.max(0,i+direction))]);}
    else turn(rotation+direction*10);
  }
  for(const b of section.querySelectorAll('[data-face-device]'))b.onclick=()=>chooseDevice(b.dataset.faceDevice);
  for(const b of section.querySelectorAll('[data-face-mode]'))b.onclick=()=>{mode=b.dataset.faceMode;update();};
  for(const b of section.querySelectorAll('[data-quality]'))b.onclick=()=>{profile=b.dataset.quality;mode='model';update();};
  angleControl.oninput=e=>turn(Number(e.target.value));
  $('face-left').onclick=()=>step(-1);$('face-right').onclick=()=>step(1);$('face-reset').onclick=()=>turn(0);
  for(const surface of [$('face-hit'),enlarged]){
    surface.onpointerdown=e=>{
      if(e.button!==0||drag)return;surface.setPointerCapture(e.pointerId);drag={id:e.pointerId,x:e.clientX,angle:rotation,width:surface.clientWidth};
    };
    surface.onpointermove=e=>{
      if(!drag||e.pointerId!==drag.id||Math.abs(e.clientX-drag.x)<2)return;
      turn(drag.angle+(e.clientX-drag.x)*120/Math.max(48,drag.width));
    };
    surface.onlostpointercapture=surface.onpointercancel=()=>{drag=null;};
    surface.onkeydown=e=>{
      if(e.key==='ArrowLeft'||e.key==='ArrowRight'){e.preventDefault();const n=e.key==='ArrowLeft'?-1:1;if(fallback)step(n);else turn(rotation+n*5);}
      if(e.key==='Home'){e.preventDefault();turn(0);}
    };
  }
  function activate(){active=true;update();}
  chooseDevice('compact');
  if('IntersectionObserver' in window){
    const observer=new IntersectionObserver(entries=>{if(entries.some(e=>e.isIntersecting)){observer.disconnect();activate();}},{rootMargin:'120px'});
    observer.observe(scene);
  }else activate();
  async function createRenderer() {
    const output=document.createElement('canvas');output.width=output.height=384;
    const gl=output.getContext('webgl',{alpha:true,antialias:false,premultipliedAlpha:false,preserveDrawingBuffer:true,powerPreference:'low-power'});
    if(!gl||typeof DecompressionStream==='undefined')throw new Error('Use captured engine views');
    await new Promise((resolve,reject)=>{
      const script=document.createElement('script');script.onload=resolve;script.onerror=reject;
      script.src='showcase-v8/portrait/model-data.js';document.head.append(script);
    });
    const binary=Uint8Array.from(atob(window.HunapuPortraitPayload), c=>c.charCodeAt(0));
    const buf=await new Response(new Blob([binary]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
    const dv=new DataView(buf);
    const len=dv.getUint32(12,true),g=JSON.parse(new TextDecoder().decode(new Uint8Array(buf,20,len)));
    const offset=20+len+8;
    const bytes=i=>{const v=g.bufferViews[i];return new Uint8Array(buf,offset+(v.byteOffset||0),v.byteLength);};
    const shader=(type,source)=>{
      const s=gl.createShader(type);gl.shaderSource(s,source);gl.compileShader(s);
      if(!gl.getShaderParameter(s,gl.COMPILE_STATUS))throw new Error(gl.getShaderInfoLog(s));
      return s;
    };
    const vs=shader(gl.VERTEX_SHADER,'attribute vec3 position;attribute vec2 uv;uniform vec3 cameraRight,cameraUp,cameraForward;uniform float extent,centerRight;varying vec2 st;void main(){st=uv;gl_Position=vec4((dot(position,cameraRight)-centerRight)/extent,dot(position,cameraUp)/extent,-dot(position,cameraForward)/3.0,1.0);}');
    const fs=shader(gl.FRAGMENT_SHADER,'#ifdef GL_FRAGMENT_PRECISION_HIGH\nprecision highp float;\n#else\nprecision mediump float;\n#endif\nvarying vec2 st;uniform sampler2D painted;void main(){gl_FragColor=vec4(texture2D(painted,st).rgb,1.0);}');
    const program=gl.createProgram();gl.attachShader(program,vs);gl.attachShader(program,fs);gl.linkProgram(program);
    if(!gl.getProgramParameter(program,gl.LINK_STATUS))throw new Error(gl.getProgramInfoLog(program));
    gl.useProgram(program);
    const primitive=g.meshes[0].primitives[0];const attrs=primitive.attributes;
    for(const [name,access,components] of [['position',attrs.POSITION,3],['uv',attrs.TEXCOORD_0,2]]) {
      const a=g.accessors[access],slot=gl.getAttribLocation(program,name);
      gl.bindBuffer(gl.ARRAY_BUFFER,gl.createBuffer());gl.bufferData(gl.ARRAY_BUFFER,bytes(a.bufferView),gl.STATIC_DRAW);
      gl.enableVertexAttribArray(slot);gl.vertexAttribPointer(slot,components,a.componentType,Boolean(a.normalized),0,0);
    }
    const index=g.accessors[primitive.indices];gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,gl.createBuffer());
    gl.bufferData(gl.ELEMENT_ARRAY_BUFFER,bytes(index.bufferView),gl.STATIC_DRAW);
    const objUrl=URL.createObjectURL(new Blob([bytes(g.images[0].bufferView)],{type:'image/png'}));
    const texture=new Image();texture.src=objUrl;
    try{await texture.decode();
      gl.bindTexture(gl.TEXTURE_2D,gl.createTexture());
      gl.pixelStorei(gl.UNPACK_COLORSPACE_CONVERSION_WEBGL,gl.NONE);
      gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,texture);
    }finally{URL.revokeObjectURL(objUrl);}
    for(const key of [gl.TEXTURE_MAG_FILTER,gl.TEXTURE_MIN_FILTER])gl.texParameteri(gl.TEXTURE_2D,key,gl.LINEAR);
    for(const key of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T])gl.texParameteri(gl.TEXTURE_2D,key,gl.CLAMP_TO_EDGE);
    gl.enable(gl.DEPTH_TEST);gl.disable(gl.CULL_FACE);gl.clearColor(0,0,0,0);gl.viewport(0,0,output.width,output.height);
    const loc=n=>gl.getUniformLocation(program,n),right=loc('cameraRight'),up=loc('cameraUp'),forward=loc('cameraForward');
    const cam=g.extras.portraitCamera;gl.uniform1f(loc('extent'),cam.size/2);gl.uniform1f(loc('centerRight'),cam.centerRight||0);
    output.addEventListener('webglcontextlost',e=>{e.preventDefault();renderer=null;fallback=true;turn(rotation);});
    return {draw:(deg,size)=>{
      if(output.width!==size){output.width=size;output.height=size;gl.viewport(0,0,size,size);}
      const a=(cam.yaw+deg)*Math.PI/180,e=cam.pitch*Math.PI/180;
      gl.uniform3f(right,Math.cos(a),0,-Math.sin(a));
      gl.uniform3f(up,-Math.sin(a)*Math.sin(e),Math.cos(e),-Math.cos(a)*Math.sin(e));
      gl.uniform3f(forward,Math.sin(a)*Math.cos(e),Math.sin(e),Math.cos(a)*Math.cos(e));
      gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);gl.drawElements(gl.TRIANGLES,index.count,index.componentType,0);
      return output;
    }};
  }
})();
