(() => {
  'use strict';
  const $ = id => document.getElementById(id);
  const section = $('portrait-lab');
  const scene = $('portrait-room');
  const picture = $('status-background');
  const inside = $('status-face');
  const enlarged = $('status-enlarged');
  const small = inside.getContext('2d');
  const large = enlarged.getContext('2d');
  const ranges = {
    compact: {width:1334,height:750,x:424,y:135,side:144},
    pc: {width:426,height:240,x:109,y:40,side:48}
  };
  const angleControl = $('face-turn');
  let device = 'compact', mode = 'model', rotation = 0;
  let active = false, pending = null, renderer = null, fallback = false;
  let revision = 0, drag = null;
  function setPressed(selector, key, value) {
    section.querySelectorAll(selector).forEach(b => b.setAttribute('aria-pressed',String(b.dataset[key] === value)));
  }
  function share(frame) {
    for (const ctx of [small,large]) {
      ctx.clearRect(0,0,48,48);
      ctx.fillStyle = '#577ba3';ctx.fillRect(0,0,48,48);
      ctx.imageSmoothingEnabled = false;
      ctx.drawImage(frame,0,0,48,48);
    }
  }
  function original() {
    if (!picture.complete || !picture.naturalWidth) return;
    const r = ranges[device];
    large.clearRect(0,0,48,48);
    large.imageSmoothingEnabled = false;
    large.drawImage(picture,r.x,r.y,r.side,r.side,0,0,48,48);
  }
  const recorded = new Map();
  async function showRecorded(stamp) {
    const angle = Math.round(rotation/30)*30;
    if (!recorded.has(angle)) {
      const image = new Image();
      image.src = 'motion-v7/portrait/godot-'+angle+'.png';
      recorded.set(angle,image);
    }
    const image = recorded.get(angle);
    await image.decode();
    if (stamp !== revision) return;
    share(image);inside.hidden = false;
    $('face-state').textContent = 'Godot 实录 · '+angle+'°';
    $('face-note').textContent = '当前浏览器使用 Godot 的实录视角，每 30° 一档。';
  }
  function update() {
    const stamp = ++revision;
    const display = rotation === 0 ? '主视 0°' : (rotation > 0 ? '+' : '−')+Math.abs(rotation)+'°';
    angleControl.value = rotation;
    $('face-angle').value = display;
    for (const el of [angleControl,$('face-left'),$('face-right'),$('face-reset')]) el.disabled = mode === 'art';
    if (mode === 'art') {
      inside.hidden = true;original();$('face-state').textContent = '游戏原画';return;
    }
    if (!active) return;
    if (renderer) {
      share(renderer.draw(rotation));inside.hidden = false;
      $('face-state').textContent = '实时 3D · '+display;return;
    }
    if (fallback) {showRecorded(stamp).catch(() => {if(stamp===revision){inside.hidden=true;original();$('face-state').textContent='游戏原画';}});return;}
    $('face-state').textContent = '正在载入头像';
    if (!pending) pending = createRenderer().then(r => {renderer = r;update();}).catch(() => {
      fallback = true;angleControl.step = 30;rotation = Math.round(rotation/30)*30;update();
    });
  }
  function chooseMode(next) {
    mode = next;setPressed('[data-face-mode]','faceMode',mode);update();
  }
  function chooseDevice(next) {
    device=next;const r=ranges[device];setPressed('[data-face-device]','faceDevice',device);
    for(const [key,val] of Object.entries({left:r.x/r.width,top:r.y/r.height,width:r.side/r.width,height:r.side/r.height})) {
      inside.style[key]=(100*val)+'%';
      $('face-hit').style[key]=(100*val)+'%';
    }
    picture.width=r.width;picture.height=r.height;
    picture.alt=(device === 'pc' ? '桌面' : '手机')+'战斗地图角色详情，头像所在区域可交互';
    picture.onload=update;
    picture.src='media/detail-'+device+'-old.webp';
    update();
  }
  function turn(value) {
    if (mode !== 'model') chooseMode('model');
    rotation=Math.max(-60,Math.min(60,fallback?Math.round(value/30)*30:Math.round(value)));
    update();
  }
  section.querySelectorAll('[data-face-device]').forEach(b => b.onclick=()=>chooseDevice(b.dataset.faceDevice));
  section.querySelectorAll('[data-face-mode]').forEach(b => b.onclick=()=>chooseMode(b.dataset.faceMode));
  angleControl.oninput=e=>turn(Number(e.target.value));
  $('face-left').onclick=()=>turn(rotation-(fallback?30:10));
  $('face-right').onclick=()=>turn(rotation+(fallback?30:10));
  $('face-reset').onclick=()=>turn(0);
  for(const surface of [$('face-hit'),enlarged]) {
    surface.onpointerdown=e=>{
      if (e.button!==0||drag) return;
      surface.setPointerCapture(e.pointerId);
      drag={id:e.pointerId,x:e.clientX,angle:rotation,width:surface.clientWidth};
    };
    surface.onpointermove=e=>{
      if(!drag||e.pointerId!==drag.id)return;
      if(Math.abs(e.clientX-drag.x)<2)return;
      turn(drag.angle+(e.clientX-drag.x)*120/Math.max(48,drag.width));
    };
    surface.onlostpointercapture=surface.onpointercancel=()=>{drag=null;};
    surface.onkeydown=e=>{
      if(e.key==='ArrowLeft'||e.key==='ArrowRight'){e.preventDefault();turn(rotation+(e.key==='ArrowLeft'?-1:1)*(fallback?30:5));}
      if(e.key==='Home'){e.preventDefault();turn(0);}
    };
  }
  function activate(){active=true;update();}
  chooseDevice('compact');
  if ('IntersectionObserver' in window) {
    const observer=new IntersectionObserver(entries=>{if(entries.some(e=>e.isIntersecting)){observer.disconnect();activate();}},{rootMargin:'120px'});
    observer.observe(scene);
  } else activate();

  async function createRenderer() {
    const output=document.createElement('canvas');output.width=output.height=48;
    const gl=output.getContext('webgl',{alpha:true,antialias:false,premultipliedAlpha:false,preserveDrawingBuffer:true,powerPreference:'low-power'});
    if(!gl||typeof DecompressionStream==='undefined')throw new Error('Use captured engine views');
    await new Promise((resolve,reject)=>{
      const script=document.createElement('script');script.onload=resolve;script.onerror=reject;
      script.src='motion-v7/portrait/model-data.js';document.head.append(script);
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
    const vs=shader(gl.VERTEX_SHADER,'attribute vec3 position;attribute vec2 uv;uniform vec3 cameraRight,cameraUp,cameraForward;uniform float extent;varying vec2 st;void main(){st=uv;gl_Position=vec4(dot(position,cameraRight)/extent,dot(position,cameraUp)/extent,-dot(position,cameraForward)/3.0,1.0);}');
    const fs=shader(gl.FRAGMENT_SHADER,'precision mediump float;varying vec2 st;uniform sampler2D painted;void main(){gl_FragColor=vec4(texture2D(painted,st).rgb,1.0);}');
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
    gl.enable(gl.DEPTH_TEST);gl.disable(gl.CULL_FACE);gl.clearColor(0,0,0,0);gl.viewport(0,0,48,48);
    const loc=n=>gl.getUniformLocation(program,n),right=loc('cameraRight'),up=loc('cameraUp'),forward=loc('cameraForward');
    const cam=g.extras.portraitCamera;gl.uniform1f(loc('extent'),cam.size/2);
    output.addEventListener('webglcontextlost',e=>{e.preventDefault();renderer=null;fallback=true;angleControl.step=30;turn(rotation);});
    return {draw:deg=>{
      const a=(cam.yaw+deg)*Math.PI/180,e=cam.pitch*Math.PI/180;
      gl.uniform3f(right,Math.cos(a),0,-Math.sin(a));
      gl.uniform3f(up,-Math.sin(a)*Math.sin(e),Math.cos(e),-Math.cos(a)*Math.sin(e));
      gl.uniform3f(forward,Math.sin(a)*Math.cos(e),Math.sin(e),Math.cos(a)*Math.cos(e));
      gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);gl.drawElements(gl.TRIANGLES,index.count,index.componentType,0);
      return output;
    }};
  }
})();
