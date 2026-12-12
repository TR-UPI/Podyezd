// Run with Node.js. Each static assembly is a single vertex-painted glTF surface.
// Metres, Y up, front +Z. No DCC or npm packages required.
import {writeFileSync} from 'node:fs';
const {sin,cos,PI,hypot}=Math;
const X=[1,0,0],Y=[0,1,0],Z=[0,0,1];
const add=(a,b)=>a.map((v,i)=>v+b[i]);
const sub=(a,b)=>a.map((v,i)=>v-b[i]);
const mul=(a,k)=>a.map(v=>v*k);
const unit=a=>mul(a,1/hypot(...a));
const cross=([x,y,z],[a,b,c])=>[y*c-z*b,z*a-x*c,x*b-y*a];
const linear=hex=>[0,2,4].map(i=>Math.pow(parseInt(hex.slice(i,i+2),16)/255,2.2));
let points=[], normals=[], colors=[], indices=[];
function face(verts,col,gain=1){
  const n=unit(cross(sub(verts[1],verts[0]),sub(verts[2],verts[0])));
  const base=points.length/3;
  const rgb=mul(linear(col),gain);
  for(const p of verts){
    points.push(...p); normals.push(...n); colors.push(...rgb);
  }
  for(let i=2;i<verts.length;i++) indices.push(base,base+i-1,base+i);
}
function block(c,size,col,axes=[X,Y,Z]){
  const v=axes.map((a,i)=>mul(a,size[i]/2));
  for(let i=0;i<3;i++) for(const sign of [-1,1]){
    const p=add(c,mul(v[i],sign)), a=v[(i+1)%3], b=mul(v[(i+2)%3],sign);
    face([sub(sub(p,a),b),sub(add(p,a),b),add(add(p,a),b),add(sub(p,a),b)],col,
      0.86+0.14*axes[i][1]*sign);
  }
}
function beam(a,b,w,d,col){
  const u=unit(sub(b,a)), z=unit(cross(u,Math.abs(u[1])>.995?Z:Y));
  block(mul(add(a,b),.5),[hypot(...sub(a,b)),w,d],col,[u,cross(z,u),z]);
}
function rod(a,b,r,col,sides=7){
  const u=unit(sub(b,a)), v=unit(cross(u,Math.abs(u[1])>.95?Z:Y)), w=cross(u,v);
  const ring=Array.from({length:sides},(_,i)=>{
    const t=2*PI*i/sides;
    return add(mul(v,r*cos(t)),mul(w,r*sin(t)));
  });
  const start=ring.map(p=>add(p,a)), end=ring.map(p=>add(p,b));
  for(let i=0;i<sides;i++){
    const j=(i+1)%sides;
    face([start[i],start[j],end[j],end[i]],col);
  }
  face(start.reverse(),col); face(end,col);
}
function tube(path,r,col,n=6){
  for(let i=1;i<path.length;i++) rod(path[i-1],path[i],r,col,n);
}
function save(id){
  const name='well_'+id;
  const arrays=[points,normals,colors,indices].map((a,i)=>i===3?new Uint16Array(a):new Float32Array(a));
  if(points.length/3>=65536 || arrays.some(a=>!a.every(Number.isFinite))) throw Error(name);
  let length=0;
  const bufferViews=arrays.map(a=>{
    const byteOffset=length; length+=a.byteLength;
    return {buffer:0,byteOffset,byteLength:a.byteLength};
  });
  const accessors=arrays.map((a,i)=>({bufferView:i,componentType:i===3?5123:5126,
    count:i===3?a.length:a.length/3,type:i===3?'SCALAR':'VEC3'}));
  for(const key of ['min','max']) accessors[0][key]=[0,1,2].map(i=>Math[key](...points.filter((_,j)=>j%3===i)));
  const gltf={asset:{version:'2.0',generator:'stairwell.mjs'},scene:0,scenes:[{nodes:[0]}],
    nodes:[{name,mesh:0}],meshes:[{name,primitives:[{attributes:{POSITION:0,NORMAL:1,COLOR_0:2},indices:3,material:0}]}],
    materials:[{name:'AgedPaint',pbrMetallicRoughness:{metallicFactor:0,roughnessFactor:.77}}],
    buffers:[{byteLength:length}],bufferViews,accessors};
  const json=JSON.stringify(gltf), data=Buffer.from(json.padEnd(Math.ceil(json.length/4)*4));
  const bin=Buffer.concat(arrays.map(a=>Buffer.from(a.buffer)),Math.ceil(length/4)*4);
  const words=(...a)=>Buffer.from(new Uint32Array(a).buffer);
  writeFileSync(new URL('../models/'+name+'.glb',import.meta.url),Buffer.concat([
    words(0x46546c67,2,28+data.length+bin.length,data.length,0x4e4f534a),data,words(bin.length,0x004e4942),bin]));
  console.log(name,indices.length/3,'triangles');
  points=[]; normals=[]; colors=[]; indices=[];
}

const iron='3c5350', edge='73857a', black='252526', rust='884934', cream='c6bea0', brass='b29057';
const wood='88462a', worn='ba7850', shade='493027';
// Single static surface per apartment. Furniture colliders live in the scenes.
function sash(x){
  const z=-3.39
  for(const d of [-.93,-.29,.92])block([x+d,1.65,z],[.07,1.62,.09],cream)
  for(const y of [.87,2.42])block([x,y,z],[1.92,.08,.09],cream)
  block([x-.6,1.98,z],[.66,.06,.08],cream)
  block([x,.83,z+.075],[2.12,.08,.32],cream)
  for(let i=-6;i<=6;i++)block([x+.103*i,.43,-3.36],[.076,.54,.175],i%2?'867967':'958d7e')
  for(const y of [.23,.62])rod([x-.93,y,-3.34],[x+.96,y,-3.34],.036,'786952')
  rod([x-1.23,2.54,z],[x+1.2,2.54,z],.022,brass)
  for(let i=0;i<6;i++)block([x-.93+i*.076,1.55,z+.17+i%2*.055],[.084,1.98,.056],i%2?'847966':'645b4b')
}
function cupboard(x){
  for(const s of [-1,1]){
    block([x+s*.425,.412,-2.498],[.823,.682,.035],'6f432f')
    block([x+s*.425,.412,-2.474],[.72,.595,.023],'573527')
    rod([x+s*.132,.54,-2.47],[x+s*.132,.54,-2.419],.022,brass)
  }
  block([x,.777,-2.97],[1.82,.044,1.0],'956641')
  block([x-.5,.804,-2.95],[.48,.007,.56],cream)
  for(let i=0;i<13;i++)block([x-.51,.809,-3.18+i*.031],[i%4?.36:.18,.003,.006],'575143')
  block([x-.52,.81,-3.16],[.39,.003,.028],rust)
}
function bottle(x,y,z){
  rod([x,y,z],[x,y+.184,z],.046,'414628')
  rod([x,y+.184,z],[x,y+.283,z],.02,'43482a')
  rod([x,y+.04,z],[x,y+.135,z],.047,'ae9e61')
  rod([x,y+.28,z],[x,y+.296,z],.022,brass)
}
function kettle(x,z,y){
  rod([x,y,z],[x,y+.194,z],.144,cream,12)
  rod([x,y+.194,z],[x,y+.22,z],.136,iron,12)
  rod([x,y+.22,z],[x,y+.253,z],.046,black)
  tube([[x-.128,y+.146,z],[x-.11,y+.363,z],[x+.117,y+.363,z],[x+.127,y+.136,z]],.018,black)
  rod([x+.09,y+.06,z],[x+.228,y+.206,z],.041,cream)
}
function frame(x,y,z,w,h){
  block([x,y,z],[w,h,.046],shade)
  block([x,y,z+.027],[w-.054,h-.054,.011],cream)
  block([x,y+.025,z+.038],[w-.104,h-.135,.012],'687267')
  block([x,y-h*.21,z+.048],[w-.109,h*.19,.013],'41412f')
  for(const i of [-1,0,1]){
    let a=x+i*w*.18
    face([[a-w*.15,y-h*.17,z+.06],[a+w*.15,y-h*.17,z+.06],[a,y+h*(i?.18:.32),z+.06]],'30372f')
  }
}
function lamp(x,z){
  rod([x,2.8,z],[x,2.38,z],.011,shade)
  rod([x,2.32,z],[x,2.4,z],.065,brass)
  rod([x,2.26,z],[x,2.33,z],.17,'8c6543',12)
  rod([x,2.21,z],[x,2.27,z],.058,'e3c890')
}
sash(5.62);cupboard(8.16);kettle(5.34,-.57,.91);lamp(8.8,.68)
frame(8.33,1.75,-3.456,1.12,.78)
for(const x of [4.77,5.41,6.05]){
  block([x,1.98,-.411],[.627,.67,.43],'805039')
  block([x,1.98,-.64],[.57,.6,.024],'b2875c')
  rod([x+.212,1.77,-.66],[x+.212,1.77,-.706],.029,brass)
}
for(const z of [-.73,.08,.89]){
  block([10.55,.45,z],[.84,.16,.785],'746354')
  block([10.876,.733,z],[.185,.56,.78],'6a5849')
}
for(const z of [-1.23,1.39])block([10.64,.56,z],[1.02,.36,.16],'695749')
bottle(8.73,.802,-2.86);bottle(6.46,.9,-.5)
for(const z of [-.25,.48])block([10.14,.18,z],[.05,.02,.48],wood)
save('eight')
sash(8.04);cupboard(5.32);lamp(5.31,.1)
frame(5.38,1.73,-3.46,.85,.59)
block([9.99,1,-2.605],[1.065,.689,.05],black)
block([9.89,1,-2.568],[.798,.576,.044],'515351')
for(const y of [1.15,1.25])rod([10.426,y,-2.598],[10.426,y,-2.529],.042,'b1a083',10)
for(let j=0;j<9;j++)block([10.42,.77+j*.033,-2.572],[.12,.012,.02],'7b7362')
for(const s of [-1,1]){
  rod([10.02,1.38,-2.89],[10.02+s*.44,1.96,-2.95],.01,'868987')
  block([9.99+s*.407,.327,-2.58],[.77,.45,.041],'684431')
  rod([9.99+s*.088,.363,-2.58],[9.99+s*.088,.363,-2.54],.027,brass)
}
tube([[10.31,1.02,-3.21],[10.67,.622,-3.19],[10.8,.59,-3.21],[10.86,.04,-3.21],[11.12,.04,-3.02],[11.16,.388,-2.87]],.012,black)
block([11.16,.41,-2.87],[.05,.124,.124],cream)
for(const z of [-1.74,-1.61,-1.48])bottle(7.23,1.26,z)
for(let j=0;j<5;j++)block([7.17,1.28+.044*j,-.63],[.37,.044,.255],[rust,iron,cream,wood,shade][j])
for(let j=0;j<9;j++)block([10.58,.624,1.26+j*.044],[1.19,.035,.033],j%2?cream:rust)
save('sixteen')
sash(9.78);kettle(5.16,-2.96,.9);lamp(6,1.65)
bottle(6.15,.9,-2.84);bottle(6.29,.9,-2.99)
frame(6.94,1.73,-3.456,.56,.72)
block([10.39,.802,-3.13],[.61,.004,.301],cream)
for(let i=0;i<7;i++)block([10.38,.807,-3.24+i*.032],[.48,.004,.009],shade)
save('twelve')

