(() => {
  let reference=1;
  function compare(frame) {
    reference=frame;
    const suffix=String(frame).padStart(2,'0');
    for(const [key,title] of [['old','第六版'],['new','本次修正']]){
      const image=byId('walk-'+key);
      image.src='motion-v7/media/walk-'+key+'-'+suffix+'.webp';
      image.alt=title+'走动第 '+frame+' 帧的膝盖和靴子';
    }
    pressed('[data-walk-proof]','walkProof',String(frame));
    if(selected==='walk'&&angle==='hero'&&!waiting)seek(frame-1);
    else showClip('walk','hero',false,false,frame-1);
  }
  for(const button of all('[data-walk-proof]'))button.onclick=()=>compare(Number(button.dataset.walkProof));
  byId('walk-proof').addEventListener('toggle',e=>{if(e.currentTarget.open)compare(reference);});
  byId('walk-loop').onclick=()=>{
    byId('rate').value='.5';currentRate=.5;player.playbackRate=.5;
    showClip('walk','hero',false,true,35);
    byId('actions').scrollIntoView({block:'start',behavior:'auto'});
  };
})();
