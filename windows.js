// Host drives animation ticks, including when the editor is hidden.
const isEditor=location.pathname.endsWith('/editor.html');
const post=value=>window.chrome.webview.postMessage(value);
let pendingFrame;
if(!isEditor)window.requestAnimationFrame=f=>{pendingFrame=f};
window.duoBridge={messageHandlers:{
 edit:{postMessage(value){
  if(typeof value==='number'){
   const input=document.createElement('input');
   input.type='file';input.accept='image/png,image/jpeg,image/webp';
   input.onchange=()=>{const f=input.files[0];if(!f)return;
    if(f.size>32*1024*1024){hint.textContent='图片要小于 32 MB 哦';return}
    const u=URL.createObjectURL(f);set(value,u,true).finally(()=>URL.revokeObjectURL(u))
   };input.click()
  }else if(value==='ready')post('edit')
  else post('save'+JSON.stringify(value))
 }},
 corner:{postMessage(value){
  if(typeof value==='string')post(value)
 }}
}};
function tick(width){
 if(!pendingFrame)return null;
 const now=performance.now();
 if(paused&&reported){last=now;return null}
 if(scene===8&&now-last<50)return null;
 pendingFrame(now);
 const canvas=document.getElementById('stage');
 const out=tick.output||(tick.output=document.createElement('canvas'));
 if(out.width!==width||out.height!==Math.round(width*.7)){out.width=width;out.height=Math.round(width*.7)}
 const ctx=out.getContext('2d');ctx.clearRect(0,0,out.width,out.height);
 ctx.drawImage(canvas,0,0,width,out.height);
 return out.toDataURL('image/png').split(',')[1]
}
function liftAt(u,v){
 const b=stage.getBoundingClientRect();
 stage.onpointerdown({button:0,pointerId:1,clientX:b.left+b.width*u,clientY:b.top+b.height*v,preventDefault(){}})
}
function moveToPet(x,y,dx,dy,done){
 if(!drag)return;carry(clamp(x+drag.dx,54,426),clamp(y+drag.dy,54,160),dx,dy);if(done)release()
}
function updateMode(d){desktopOnly=d;if(perched&&d)rest();reported=false}
