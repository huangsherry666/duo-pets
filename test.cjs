const vm=require('vm'),fs=require('fs')
const code=fs.readFileSync('index.html','utf8').split('<script>')[1].split('</script>')[0]
let count=0
const ctx=new Proxy({},{get:()=> (...args)=>{if(args.some(a=>typeof a==='number'&&!isFinite(a)))throw Error('invalid');count++}})
let el={style:{},setPointerCapture(){},getBoundingClientRect(){return {left:0,top:0,width:480,height:300}},append(){},getContext:()=>ctx}
vm.runInNewContext(code+ `
 for(let i of [0,1]){
 select(6);draw()
 const x=pair[i].x,evt=(dx)=>({clientX:x+dx,clientY:120,button:0,pointerId:2,preventDefault(){}})
 stage.onpointerdown(evt(0))
 if(drag.i!==i)throw Error('pick')
 for(let j=1;j<=16;j++){pull(evt(j*3));swing(1/60);draw()}
 let peak=pair[i].angle
 for(let j=1;j<=25;j++){swing(1/60);draw()}
 console.log(i,peak,pair[i].angle)
 if(peak<.05||pair[i].angle>=0)throw Error('swing')
 stage.onpointerup(evt(48))
 for(let j=0;j<120;j++){swing(1/60);draw()}
 if(pair[i].x!==x+48||pair[i].lift>.001||drag)throw Error('drop')
 }
 for(let i of [0,1]){
 select(6);draw()
 const evt=(x,y)=>({clientX:x,clientY:y,button:0,pointerId:4,preventDefault(){}})
 stage.onpointerdown(evt(pair[i].x,120))
 for(const x of [420,60,390,188]){
  pull(evt(x,75))
  for(let j=0;j<50;j++){swing(1/60);draw()}
 }
 stage.onpointerup(evt(188,75))
 for(let j=0;j<180;j++){swing(1/60);draw()}
 if(settled<1||Math.abs(Math.abs(pair[0].x-pair[1].x)-117)>1||pair[i].x!==188)throw Error('arrival')
 }
 select(7);t=1;draw()
 for(let x of [70,420]){
  stage.onpointerdown({clientX:x,clientY:152,button:0})
  if(activeWindow!==Number(x>200))throw Error('window')
  for(t=0;t<2;t+=1/60)draw()
 }
 console.log('follow and peek PASS')
 for(scene=0;scene<6;scene++){let n=0;for(t=0;t<7.2;t+=rate()/60){if(!(rate()>0.45&&rate()<=1))throw Error();n++;draw()}console.log(names[scene],n/60)}
`,{console,window:{addEventListener(){}},document:{querySelector:()=>el,createElement:()=>el,querySelectorAll:()=>[]},Image:class{decode(){}},Path2D:class{constructor(p){if(/NaN|Infinity/.test(p))throw Error(p)}},requestAnimationFrame(){}})
console.log(count,'draw calls OK')
