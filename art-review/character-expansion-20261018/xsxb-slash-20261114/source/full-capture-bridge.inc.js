// Capture-only adapter. XSXB geometry, GLSL, particle simulation and post FX
// remain unchanged. The adapter loads the author's example and changes only
// projection, framing, a background plate and simulation time.
window.COMPLETE = {
  async setup() {
    if(!window.BTG_rec.ready)window.BTG_rec.start();
    const recipe=await fetch('example/recipe.json').then(r=>r.json());
    const loader=new THREE.TextureLoader();
    const tex=await Promise.all(['shape','mask','highlight'].map(k=>loader.loadAsync('example/textures/'+k+'.png')));
    for(let i=0;i<3;i++){
      tex[i].colorSpace=THREE.NoColorSpace;
      tex[i].wrapS=tex[i].wrapT=i===1?THREE.RepeatWrapping:THREE.ClampToEdgeWrapping;
      tex[i].magFilter=THREE.LinearFilter;
      tex[i].minFilter=i===1?THREE.LinearMipmapLinearFilter:THREE.LinearFilter;
      tex[i].needsUpdate=true;
    }
    TX.shape=tex[0];TX.mask=tex[1];TX.hl=tex[2];
    const mapping={windowNarrow:'narrow',maskAmount:'maskAmt',maskTilePerM:'maskTile',maskPanPerS:'maskPan',erodeSpeed:'erodeAmt',erodeSharp:'erodeSharp',edgeWidth:'edgeW',edgeGlow:'edgeGlow',highlight:'hl'};
    const arr=recipe.layers.map(p=>{
      const l={name:p.name,blend:p.blend==='additive'?'glow':'ink',color:p.colorHex,alpha:p.alpha,hdr:p.hdr,width:p.widthM*100,life:p.lifeS,taper:p.taper,shape:p.shapeTexture==='highlight'?'hl':p.shapeTexture,uvFill:1,
        edgeColor:new THREE.Color().setRGB(...p.edgeColor).getStyle(),hlColor:new THREE.Color().setRGB(...p.highlightColor).getStyle(),
        oldColor:p.ageColor?.colorHex||'#202126',ageAmt:p.ageColor?.amount||0,turbAmt:p.turbulence?.amount||0,turbTile:p.turbulence?.tilePerM||2.2};
      for(const[k,v]of Object.entries(mapping))l[v]=p[k];
      return l;
    });
    window.BTG_rec.setLayers(arr);
    const fx={seed:7};
    for(const k of ['sparks','drops','smoke']){
      const p=recipe.fx[k];fx[k]={...p};
      if(k==='smoke')fx[k].tint=new THREE.Color().setRGB(...p.tint).getStyle();
      else fx[k].color=p.colorHex||new THREE.Color().setRGB(...p.color).getStyle();
    }
    await window.BTG_rec.fx(fx);
    window.BTG_rec.opts({dur:recipe.preview.swingDurationS,hold:10,bloom:recipe.preview.bloomStrength,glow:0,arm:1});
    document.querySelector('#pause4').checked=true;
    this.recipe=recipe;this.frag=[];
    this.plateCanvas=document.createElement('canvas');this.plateCanvas.width=512;this.plateCanvas.height=256;
    this.plateTex=new THREE.CanvasTexture(this.plateCanvas);this.plateTex.colorSpace=THREE.SRGBColorSpace;this.plateTex.minFilter=this.plateTex.magFilter=THREE.NearestFilter;
    return {ready:true,renderer:renderer.getContext().getParameter(renderer.getContext().RENDERER),gl:renderer.getContext().getParameter(renderer.getContext().VERSION),layers:layers.length,fx:window.BTG_rec.fxState,emit:emitWin(),recipe};
  },
  size(w,h){
    host.style.width=w+'px';host.style.height=h+'px';
    renderer.setPixelRatio(1);renderer.setSize(w,h);composer.setSize(w,h);refrRT.setSize(w,h);camera.aspect=w/h;camera.updateProjectionMatrix();
  },
  place(x,y,ppm,roll=0){
    const w=renderer.domElement.width,h=renderer.domElement.height;
    const distance=h/(2*Math.tan(camera.fov*Math.PI/360)*ppm);
    const normal=AX.clone();
    const up=new THREE.Vector3(0,0,1).applyAxisAngle(normal,roll);
    const right=new THREE.Vector3().crossVectors(up,normal).normalize();
    const actualUp=new THREE.Vector3().crossVectors(normal,right).normalize();
    const center=right.multiplyScalar((w/2-x)/ppm).addScaledVector(actualUp,(y-h/2)/ppm);
    camera.up.copy(actualUp);camera.position.copy(center).addScaledVector(normal,distance);controls.target.copy(center);controls.update();
    camera.updateMatrixWorld();
  },
  seek(t){window.BTG_rec.seek(Math.max(0,t));},
  stats(){return {samples:layers.map(l=>l.samples.length),sparks:PB.sparks.n,drops:PB.drops.n,smoke:PB.smoke.n};},
  async render(plateData,phases){
    this.size(512,256);
    const image=await new Promise((resolve,reject)=>{const i=new Image();i.onload=()=>resolve(i);i.onerror=reject;i.src=plateData;});
    const ctx=this.plateCanvas.getContext('2d');ctx.imageSmoothingEnabled=false;ctx.clearRect(0,0,512,256);ctx.drawImage(image,0,0,512,256);
    const counts=[];blade.visible=false;
    for(const p of phases){
      this.place(p.x,p.y,p.ppm,p.roll||0);
      this.seek(p.time);
      // The original seek renders once; render the original composer again
      // with the game plate as its scene background for correct bloom/blends.
      this.plateTex.needsUpdate=true;scene.background=this.plateTex;scene.fog=null;
      renderRefrMask();composer.render();counts.push(this.stats());
      ctx.clearRect(0,0,512,256);ctx.drawImage(renderer.domElement,0,0);
    }
    return {image:this.plateCanvas.toDataURL('image/png'),counts};
  },
  reference(t){
    this.size(768,512);blade.visible=true;
    camera.up.set(0,1,0);camera.position.set(1.7882,5.21585,3.371);controls.target.set(.62,.35,.17);controls.update();
    window.BTG_rec.opts({bg:'#10141c'});this.seek(t);
    return {image:renderer.domElement.toDataURL('image/png'),counts:this.stats()};
  }
};
