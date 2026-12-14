// Orthographic renderer for the evaluated Blender surfaces. One shared body and seven clothing groups.
(() => {
  'use strict';
  const vs = `#version 300 es
  precision highp float;
  layout(location=0) in vec3 p;
  layout(location=1) in vec3 n;
  layout(location=2) in float stroke;
  layout(location=3) in vec4 tint;
  layout(location=4) in vec2 uv;
  uniform mat3 view;
  uniform vec3 center;
  uniform vec4 lens;
  uniform int ink;
  out vec3 world;
  out vec3 normal;
  out vec4 dye;
  out vec2 st;
  void main(){
    normal=normalize(n);
    world=p+vec3(0.,0.,.85);
    if(ink>0)world+=normal*stroke*.00001;
    vec3 point=view*(world-center);
    gl_Position=vec4(point.xy*lens.xy+lens.zw, -point.z*.65, 1.);
    dye=tint/vec4(64.,64.,64.,255.);
    st=uv;
  }`;
  const fs = `#version 300 es
  precision highp float;
  precision highp int;
  in vec3 world;
  in vec3 normal;
  in vec4 dye;
  in vec2 st;
  uniform vec3 eye;
  uniform int ink;
  uniform vec4 ramp[10];
  uniform int count;
  uniform int kind;
  uniform vec2 spec;
  uniform sampler2D sheet;
  out vec4 frag;
  vec3 sampleRamp(float v){
    vec4 c=ramp[0];
    for(int i=1;i<10;i++){
      if(i>=count)break;
      vec4 to=ramp[i];
      if(v<to.a)return mix(c.rgb,to.rgb,clamp((v-c.a)/(to.a-c.a),0.,1.));
      c=to;
    }
    return c.rgb;
  }
  float spot(vec3 p,vec3 center,vec3 radius){
    return 1.-smoothstep(.12,1.,length((p-center)/radius));
  }
  vec3 linearToSRGB(vec3 c){
    return mix(c*12.92,1.055*pow(max(c,vec3(0.)),vec3(1./2.4))-.055,step(.0031308,c));
  }
  void main(){
    if(ink>0){
      frag=vec4(ink==1?vec3(.43,.218,.225):ink==2?vec3(.25,.037,.115):vec3(.075,.07,.162),1.);
      return;
    }
    vec3 N=normalize(normal);
    if(!gl_FrontFacing)N=-N;
    vec3 L=normalize(vec3(-.51,-.68,.72));
    vec3 fill=normalize(vec3(.58,.75,.6));
    vec4 tex=vec4(1.);
    if(kind>0){
      tex=texture(sheet,st);
      if(kind!=11&&kind!=4&&tex.a<.38)discard;
    }
    float d=dot(N,L);
    float bounce=smoothstep(.05,.93,dot(N,fill));
    if(kind==11)d=mix(d,.56,.57*dye.a);
    vec3 color=sampleRamp(.5+.5*d);
    if(kind==4)color=tex.rgb*vec3(1.07,1.04,1.);
    if(kind==9)color=sampleRamp(dot(tex.rgb,vec3(.2126,.7152,.0722)));
    if(kind==11)color*=mix(tex.rgb,vec3(1.,.966,.948),dye.a*.94);
    color*=dye.rgb;
    if(kind==0 && count>1){
      color=mix(color, sampleRamp(.70)*dye.rgb,.32*bounce*(1.-smoothstep(-.3,.26,d)));
    }
    float f=max(0.,dot(eye,N));
    float rim=spec.y*(1.-smoothstep(0.,.44,f))*(1.-.72*smoothstep(0.,.25,f));
    float g=max(0.,dot(N,normalize(L+eye)));
    float shine=spec.x*(.24*smoothstep(.78,.96,g)+.45*smoothstep(.947,.989,g)+.31*smoothstep(.97,1.,g));
    float secondary=spec.x*smoothstep(.90,.993,dot(N,normalize(fill+eye)))*bounce;
    color+=vec3(.50,.61,.91)*rim+vec3(.63,.72,1.)*shine+vec3(.30,.39,.67)*secondary;
    if(kind==0 && spec.x>.0001 && spec.x<.04 && count>1){
      // Soft warmth along the shadow side of limbs.
      color*=1.-vec3(.035,.10,.11)*(1.-smoothstep(.12,.72,d));
    }
    if(kind==11){
      vec3 delta=1000.*(world-vec3(0.,-.04,1.477));
      vec3 q=vec3(dot(delta,vec3(.9948,.0870,-.0523)),dot(delta,vec3(-.0889,.9954,-.0349)),dot(delta,vec3(.0491,.0393,.998)));
      color=mix(color,vec3(.335,.105,.091),.50*spot(q,vec3(1.8,-101.,44.),vec3(6.1,11.,2.9)));
      color=mix(color,vec3(1.,.89,.755),.68*spot(q,vec3(-1.4,-103.3,51.),vec3(3.7,7.,1.85)));
      q.x=abs(q.x);
      color=mix(color,vec3(.304,.086,.065),.39*spot(q,vec3(4.2,-98.,44.),vec3(3.4,7.,1.2)));
    }
    frag=vec4(linearToSRGB(color),1.);
  }`;
  const plane = `#version 300 es
  out vec2 v;
  void main(){
    v=vec2((gl_VertexID<<1)&2,gl_VertexID&2);
    gl_Position=vec4(v*2.-1.,0.,1.);
  }`;
  // Bilateral contact shading responds immediately when a garment is hidden.
  const composite = `#version 300 es
  precision highp float;
  precision highp sampler2D;
  in vec2 v;
  uniform sampler2D hues;
  uniform sampler2D depths;
  uniform vec2 scale;
  out vec4 outColor;
  
  void main(){
    vec2 pixels=vec2(textureSize(hues,0));
    // The color target is oversampled. Integrate each display pixel in
    // premultiplied space, including the transparent edge of the skin.
    vec2 pixel=abs(dFdx(v))+abs(dFdy(v));
    vec4 c=vec4(0.);
    if(pixel.x*pixels.x>2.2){
      // Include the centre sample to retain hairline gold seams.
      for(int i=-1;i<=1;i++){
        for(int j=-1;j<=1;j++)c+=texture(hues,v+vec2(float(i),float(j))*pixel/3.);
      }
      c*=1./9.;
    }else{
      vec2 dx=.25*pixel;
      c=.25*(texture(hues,v+dx)+texture(hues,v-dx)+texture(hues,v+vec2(dx.x,-dx.y))+texture(hues,v+vec2(-dx.x,dx.y)));
    }
    if(c.a<=.002){outColor=vec4(0.);return;}
    vec2 mid=(floor(v*pixels)+.5)/pixels;
    float depth=texture(depths,mid).r;
    float shadow=0.;
    vec2 dir=vec2(.860,.510);
    for(int i=0;i<10;i++){
      float radius=.0035+.00195*float(i);
      vec2 q=round(dir*scale*radius*pixels)/pixels;
      float a=(depth-texture(depths,mid+q).r)/.325;
      float b=(depth-texture(depths,mid-q).r)/.325;
      float pair=smoothstep(.21,.78,(a+b)/radius);
      float range=1.-smoothstep(1.15,3.5,max(abs(a),abs(b))/radius);
      shadow+=pair*range;
      dir=mat2(-.73737,.67549,-.67549,-.73737)*dir;
    }
    c.rgb*=1.-vec3(.016,.020,.021)*shadow*smoothstep(.75,1.,c.a);
    outColor=c;
  }`;
  async function unpack(data){
    const bin=atob(data.stream);
    const z=new Uint8Array(bin.length);
    for(let i=0;i<bin.length;i++)z[i]=bin.charCodeAt(i);
    const stream=new Blob([z]).stream().pipeThrough(new DecompressionStream("gzip"));
    const bytes=new Uint8Array(await new Response(stream).arrayBuffer());
    if(bytes.length!==data.vertexCount*18+data.indexCount*4)throw Error("模型数据长度异常");
    let offset=0;
    function unpackArray(n,size){
      const dst=new Uint8Array(n*size);
      for(let k=0;k<size;k++){
        for(let j=k;j<dst.length;j+=size)dst[j]=bytes[offset++];
      }
      return dst;
    }
    const vertex=unpackArray(data.vertexCount,18);
    const index=new Uint32Array(unpackArray(data.indexCount,4).buffer);
    for(let i=1;i<index.length;i++)index[i]+=index[i-1];
    return {vertex,index};
  }
  window.loadLena=async (canvas,data)=>{
    const gl=canvas.getContext('webgl2',{alpha:true,premultipliedAlpha:true,antialias:false,depth:true,preserveDrawingBuffer:true});
    if(!gl || !window.DecompressionStream)throw Error("当前环境缺少 WebGL 2 或解压支持");
    const decode=unpack(data);
    function program(vertex,fragment){
      const p=gl.createProgram();
      for(const [type,code] of [[gl.VERTEX_SHADER,vertex],[gl.FRAGMENT_SHADER,fragment]]){
        const sh=gl.createShader(type);
        gl.shaderSource(sh,code);gl.compileShader(sh);
        if(!gl.getShaderParameter(sh,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(sh));
        gl.attachShader(p,sh);gl.deleteShader(sh);
      }
      gl.linkProgram(p);
      if(!gl.getProgramParameter(p,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(p));
      return p;
    }
    const scene=program(vs,fs),screen=program(plane,composite);
    const slots=(p,names)=>Object.fromEntries(names.split(' ').map(n=>[n,gl.getUniformLocation(p,n)]));
    const u=slots(scene,'view center lens eye ink ramp count kind spec sheet');
    const w=slots(screen,'hues depths scale');
    const vao=gl.createVertexArray();
    gl.bindVertexArray(vao);
    const buf=(target,bytes)=>{
      const b=gl.createBuffer();gl.bindBuffer(target,b);gl.bufferData(target,bytes,gl.STATIC_DRAW);
    };
    const {vertex,index}=await decode;
    buf(gl.ARRAY_BUFFER,vertex);buf(gl.ELEMENT_ARRAY_BUFFER,index);
    for(const [i,size,type,normalized,offset] of [
      [0,3,gl.SHORT,true,0],[1,3,gl.BYTE,true,6],[2,1,gl.UNSIGNED_BYTE,false,9],
      [3,4,gl.UNSIGNED_BYTE,false,10],[4,2,gl.UNSIGNED_SHORT,true,14]
    ]){
      gl.enableVertexAttribArray(i);
      gl.vertexAttribPointer(i,size,type,normalized,18,offset);
    }
    const images={};
    const texture=(filter)=>{
      const t=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,t);
      gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,filter);
      gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR===filter?filter:gl.NEAREST);
      for(const p of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T])gl.texParameteri(gl.TEXTURE_2D,p,gl.CLAMP_TO_EDGE);
      return t;
    };
    gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL,true);
    await Promise.all(Object.entries(data.maps).map(async ([k,src])=>{
      const img=new Image();img.src=src;await img.decode();
      images[k]=texture(gl.LINEAR);
      gl.texImage2D(gl.TEXTURE_2D,0,gl.SRGB8_ALPHA8,gl.RGBA,gl.UNSIGNED_BYTE,img);
      gl.generateMipmap(gl.TEXTURE_2D);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR);
    }));
    const target=gl.createFramebuffer();
    const rgb=texture(gl.LINEAR),depth=texture(gl.NEAREST);
    let drawWidth=0, drawHeight=0;
    function resize(){
      const bounds=canvas.getBoundingClientRect();
      const maxSide=Math.max(1,bounds.width,bounds.height);
      const ratio=Math.min(2.5,window.devicePixelRatio||1,2100/maxSide);
      const cx=Math.max(1,Math.round(bounds.width*ratio)),cy=Math.max(1,Math.round(bounds.height*ratio));
      const upscale=Math.max(1,Math.min(3,3.6/ratio,2400/Math.max(cx,cy),Math.sqrt(4350000/(cx*cy))));
      const width=Math.round(cx*upscale),height=Math.round(cy*upscale);
      if(width===drawWidth&&height===drawHeight&&canvas.width===cx&&canvas.height===cy)return;
      canvas.width=cx;canvas.height=cy;drawWidth=width;drawHeight=height;
      gl.bindFramebuffer(gl.FRAMEBUFFER,target);
      gl.activeTexture(gl.TEXTURE0);
      gl.bindTexture(gl.TEXTURE_2D,rgb);
      gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA8,width,height,0,gl.RGBA,gl.UNSIGNED_BYTE,null);
      gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0,gl.TEXTURE_2D,rgb,0);
      gl.bindTexture(gl.TEXTURE_2D,depth);
      gl.texImage2D(gl.TEXTURE_2D,0,gl.DEPTH_COMPONENT24,width,height,0,gl.DEPTH_COMPONENT,gl.UNSIGNED_INT,null);
      gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.DEPTH_ATTACHMENT,gl.TEXTURE_2D,depth,0);
      if(gl.checkFramebufferStatus(gl.FRAMEBUFFER)!==gl.FRAMEBUFFER_COMPLETE)throw Error('无法分配场景画布');
    }
    data.materials.forEach(m=>m.table=new Float32Array(m.pal.flat()));
    const draw=({yaw,pitch,span,center,pan,parts})=>{
      resize();
      gl.viewport(0,0,drawWidth,drawHeight);
      gl.bindFramebuffer(gl.FRAMEBUFFER,target);gl.bindVertexArray(vao);
      gl.enable(gl.DEPTH_TEST);gl.depthFunc(gl.LEQUAL);
      gl.clearColor(0,0,0,0);gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);
      gl.activeTexture(gl.TEXTURE1);gl.bindTexture(gl.TEXTURE_2D,null);gl.activeTexture(gl.TEXTURE0);
      gl.useProgram(scene);
      const a=yaw*Math.PI/180, e=pitch*Math.PI/180;
      const C=Math.cos(a), S=Math.sin(a), H=Math.cos(e), V=Math.sin(e);
      const aspect=canvas.width/canvas.height;
      gl.uniformMatrix3fv(u.view,false,[C,-S*V,S*H, S,C*V,-C*H, 0,H,V]);
      gl.uniform3f(u.eye,S*H,-C*H,V);gl.uniform3fv(u.center,center);
      gl.uniform4f(u.lens,2/(aspect*span),2/span,pan[0]*2,-pan[1]*2);
      gl.uniform1i(u.sheet,0);
      const band=span*(.55+Math.abs(pan[1]))+.62*Math.abs(V);
      const visible=data.groups.filter(([layer,mat,stroke,start,n,low,high])=>
          (!layer||parts.has(layer))&&low<=center[2]+band&&high>=center[2]-band);
      gl.enable(gl.CULL_FACE);gl.cullFace(gl.FRONT);
      gl.bindTexture(gl.TEXTURE_2D,images[11]);
      for(const [,m,ink,first,n] of visible){
        if(!ink)continue;
        gl.uniform1i(u.ink,ink);gl.drawElements(gl.TRIANGLES,n,gl.UNSIGNED_INT,first*4);
      }
      gl.disable(gl.CULL_FACE);gl.uniform1i(u.ink,0);
      for(const [,i,,first,n] of visible){
        const m=data.materials[i];
        gl.uniform1i(u.count,m.pal.length);gl.uniform4fv(u.ramp,m.table);
        gl.uniform1i(u.kind,m.tex);gl.uniform2f(u.spec,m.s,m.r);
        gl.bindTexture(gl.TEXTURE_2D,images[m.tex||11]);
        gl.drawElements(gl.TRIANGLES,n,gl.UNSIGNED_INT,first*4);
      }
      gl.disable(gl.DEPTH_TEST);gl.bindFramebuffer(gl.FRAMEBUFFER,null);gl.bindVertexArray(null);
      gl.viewport(0,0,canvas.width,canvas.height);
      gl.useProgram(screen);
      gl.activeTexture(gl.TEXTURE0);gl.bindTexture(gl.TEXTURE_2D,rgb);gl.uniform1i(w.hues,0);
      gl.activeTexture(gl.TEXTURE1);gl.bindTexture(gl.TEXTURE_2D,depth);gl.uniform1i(w.depths,1);
      gl.uniform2f(w.scale,1/(aspect*span),1/span);gl.drawArrays(gl.TRIANGLES,0,3);
    };
    return draw;
  };
})();
