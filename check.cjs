const fs=require('node:fs'),vm=require('node:vm'), assert=require('node:assert/strict')
const code=fs.readFileSync('corner.html','utf8')
const source=code.slice(code.indexOf('const send='),code.indexOf('function peek()'))+code.slice(code.indexOf('let wait=0'),code.indexOf('// Sample the opaque'))
const report=vm.runInNewContext(`
let scene=0,t=0,paused=false,drag=null,auto=true
const messages=[],window={webkit:{messageHandlers:{corner:{postMessage:x=>messages.push(x)}}}}
function select(i){scene=i;t=0}
${source}
desktopOnly=true
let last=-1,prone=0,previousRest='',seen=new Set()
for(let i=0;i<10000;i++){
 rest()
 if(wait<45||wait>90||lastPose===previousRest||lastPose.includes('2')&&previousRest.includes('2'))throw Error('bad idle')
 previousRest=lastPose;prone+=Number(lastPose.includes('2'))
 untilPeek=0;nextScene()
 if(scene===last||scene<0||scene>5||nap<25||nap>45||messages.length)throw Error('bad action')
 seen.add(scene);last=scene
}
desktopOnly=false;rest();untilPeek=0;nextScene()
if(messages[0]!=='find')throw Error('no peek')
perch();if(scene!==7)throw Error('perch failed')
rest();if(messages[1]!=='home'||scene!==8)throw Error('return failed')
;[seen.size,prone]`)
assert.equal(report[0],6);console.log('10000 random transitions passed',report)
