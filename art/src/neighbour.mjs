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
// node art/src/neighbour.mjs — rigid joints in mm. Front is -Z.
const nodes=[],meshes=[],accessors=[],bufferViews=[],chunks=[],joints={}
let length=0,triangles=0
function joint(name,origin,parent,draw){
  const i=nodes.length
  joints[name]={i,origin}
  const node={name,translation:mul(sub(origin,parent?joints[parent].origin:[0,0,0]),.001),mesh:i}
  nodes.push(node)
  if(parent)(nodes[joints[parent].i].children??=[]).push(i)
  draw()
  points=points.map((p,j)=>(p-origin[j%3])*.001)
  const base=accessors.length
  for(const [j,values] of [points,normals,colors,indices].entries()){
    if(!values.every(Number.isFinite))throw Error(name)
    const a=j===3?new Uint16Array(values):new Float32Array(values)
    bufferViews.push({buffer:0,byteOffset:length,byteLength:a.byteLength})
    const attr={bufferView:accessors.length,componentType:j===3?5123:5126,count:j===3?a.length:a.length/3,type:j===3?'SCALAR':'VEC3'}
    if(!j)for(const k of ['min','max'])attr[k]=[0,1,2].map(i=>Math[k](...a.filter((_,t)=>t%3===i)))
    accessors.push(attr)
    const padded=Buffer.alloc(Math.ceil(a.byteLength/4)*4)
    Buffer.from(a.buffer).copy(padded);chunks.push(padded);length+=padded.length
  }
  meshes.push({name,primitives:[{attributes:{POSITION:base,NORMAL:base+1,COLOR_0:base+2},indices:base+3,material:0}]})
  triangles+=indices.length/3
  points=[];normals=[];colors=[];indices=[]
}
function shell(rows,col,n=10){
  let last
  for(const [x,y,z,w,d,c=col] of rows){
    const ring=Array.from({length:n},(_,i)=>[x+sin(i*2*PI/n)*w,y,z+cos(i*2*PI/n)*d])
    if(!last)face(ring,c,.65)
    else for(let i=0;i<n;i++){
      const j=(i+1)%n
      face([last[i],last[j],ring[j],ring[i]],c,.9+.1*cos(i*15.6+y))
    }
    last=ring
  }
  face(last.reverse(),col)
}
const navy='323944',denim='464a57',stripe='a69d83',skin='ab7160',burn='924f41',hair='362f29',black='1a191b'
joint('Pelvis',[0,990,0],null,()=>shell([[0,888,0,175,121],[0,961,0,214,156],[0,1080,0,186,135]],navy))
joint('Spine',[0,1040,0],'Pelvis',()=>{
  shell([[0,972,-20,202,170],[0,1012,-24,213,172,navy],[0,1043,-29,231,190],
    [0,1150,-41,241,201],[0,1300,-28,213,175],[0,1432,0,227,155],
    [0,1541,9,271,134],[0,1586,0,174,116],[0,1632,-24,98,94]],denim,12)
  shell([[0,1550,-30,98,98],[0,1670,-69,85,100],[0,1760,-103,69,78]],'855345')
  shell([[0,1555,-14,153,132],[0,1630,-32,123,106],[0,1651,-48,117,108]],navy)
  tube([[0,1001,-199],[0,1150,-245],[0,1300,-206],[0,1432,-156],[0,1540,-128],[0,1631,-142]],6,'998d74',4)
  for(const s of [-1,1]){
    beam([s*4,1382,-196],[s*207,1508,-80],31,10,'704335')
    beam([s*4,1414,-188],[s*206,1529,-76],10,10,stripe)
    beam([s*170,1156,-181],[s*117,1041,-186],15,15,navy)
  }
})
for(const [s,k] of [[-1,'L'],[1,'R']]){
  let x=s*113
  joint('Thigh'+k,[x,955,0],'Pelvis',()=>{
    shell([[x,489,-13,82,88],[x,569,-19,87,98],[x,773,0,95,116],[x,950,0,105,132]],navy,8)
    beam([x+s*87,535,-13],[x+s*104,955,0],14,10,stripe)
  })
  joint('Shin'+k,[x,525,-14],'Thigh'+k,()=>{
    shell([[x,113,12,53,62],[x,196,8,59,69],[x,224,9,75,81,black],[x,261,14,83,87],
      [x,290,12,71,78],[x,355,14,80,87],[x,480,-12,79,85],[x,555,-14,81,88]],navy,8)
    beam([x+s*78,229,0],[x+s*82,524,-14],13,10,stripe)
    shell([[x,66,0,53,59],[x,168,7,59,69],[x,195,10,61,72]],'94856b',8)
  })
  joint('Foot'+k,[x,95,0],'Shin'+k,()=>{
    shell([[x,2,-64,80,161],[x,27,-64,82,164],[x,35,-64,79,160,'57534b']],black,10)
    shell([[x,28,-63,69,142],[x,65,-66,70,139],[x,109,-11,55,71]],'aa9d82',8)
    shell([[x,29,-98,87,64],[x,78,-98,80,65],[x,105,-96,62,62]],'2c3331',8)
    block([x,106,-92],[101,4,16],stripe)
  })
  x=257*s
  joint('Arm'+k,[x,1495,0],'Spine',()=>{
    shell([[x,1130,-9,69,71],[x,1213,12,82,95],[x,1415,6,87,107],[x,1507,6,90,96],[x,1551,4,55,58]],denim,8)
    beam([x+91*s,1508,2],[x+76*s,1190,0],17,12,stripe)
    beam([x+91*s,1508,2],[x-57*s,1581,0],17,12,stripe)
  })
  joint('Wrist'+k,[x,1153,-9],'Arm'+k,()=>{
    shell([[x,827,-48,47,55],[x,874,-44,52,60,navy],[x,900,-41,71,77],[x,1058,-21,79,85],[x,1197,1,66,79]],denim,8)
    beam([x+72*s,896,-42],[x+77*s,1160,0],17,12,stripe)
    shell([[x,720,-63,33,51],[x,783,-54,44,64],[x,840,-50,37,42]],skin,7)
    for(let j=0;j<4;j++) rod([x,738,-102+j*26],[x-s*16,616+Math.abs(j-1)*14,-113+j*30],12,skin,5)
    rod([x-s*25,795,-89],[x-s*38,704,-131],18,burn,5)
    if(s<0){
      const bx=x-25
      shell([[bx,389,-112,47,49],[bx,582,-112,48,48],[bx,631,-112,22,22],[bx,737,-112,18,18]],'39432b',8)
      shell([[bx,430,-112,49,50],[bx,531,-112,49,50]],'98854e',8)
      rod([bx,732,-112],[bx,747,-112],22,'907645',8)
    }
  })
}
const head='Skull'
joint(head,[0,1718,-122],'Spine',()=>{
  shell([[0,1672,-164,56,67],[0,1705,-168,88,88,'715041'],[0,1760,-148,107,105],
    [0,1812,-143,112,116],[0,1873,-132,116,119],[0,1930,-131,101,103],[0,1960,-128,67,75]],skin,14)
  for(const s of [-1,1]){
    shell([[s*110,1770,-133,10,17],[s*114,1815,-132,18,27],[s*111,1846,-135,12,18]],burn,6)
    shell([[s*57,1753,-224,29,25],[s*56,1786,-221,41,35],[s*54,1814,-223,37,27]],'a85f51',8)
    // The orbital rim wraps back around the temple. Asymmetric drooping lids.
    const eye=(u,v,depth=0)=>[s*(41+u),1820+v+s*2,-266+u*.32-depth]
    const patch=(points,c)=>face(points.map(p=>eye(...p)),c)
    patch([[-31,-3],[-14,-21],[15,-21],[40,-5],[36,20],[-22,21]],'4d302c')
    patch([[-27,-1],[-6,-10],[12,-9],[30,1],[9,12],[-14,11]].map(([u,v])=>[u,v,2]),'261d1d')
    // One thing is wrong with an ordinary face: the pupils fill the whole iris.
    patch([[-21,0,3],[-6,-5,3],[11,-4,3],[22,2,3],[8,6+s,3],[-9,6,3]],'443a35')
    patch([[-15,5,4],[-14,-3,4],[-4,-6,4],[9,-5,4],[14,0,4],[10,6,4]],'120f12')
    patch([[-6,4,5],[-6,2,5],[-3,2,5],[-3,4,5]],'5d5449')
    patch([[-29,9,6],[-10,8,6],[14,9,6],[42,5,6],[27,26,6],[-12,23,6]],'603e33')
    patch([[-31,14,7],[5,20,7],[39,16,7],[18,25,7],[-17,24,7]],hair)
    patch([[-28,-9,5],[-7,-16,5],[18,-15,5],[34,-8,5],[13,-21,5],[-8,-21,5]],'794339')
    face([[s*25,1771,-273],[s*31,1774,-271],[s*60,1731,-249]],'684034')
    beam([s*105,1814,-157],[s*96,1899,-170],18,41,hair)
  }
  shell([[0,1765,-262,25,23],[0,1784,-272,31,36],[0,1800,-270,24,33,'b56754'],[0,1851,-246,14,20]],burn,8)
  for(const s of [-1,1])block([s*18,1773,-290],[12,6,8],'41211e')
  shell([[0,1711,-213,54,29],[0,1741,-216,63,35],[0,1763,-226,43,34]],'785043',10)
  // The mouth cavity sits behind the moving chin. The lip hides the teeth at rest.
  const rim=[[-42,1742,-261],[-31,1749,-266],[-13,1751,-268],[10,1750,-268],[32,1748,-264],[42,1740,-259]]
  const base=rim.map(([x,y,z])=>[x*.74,1685+Math.pow(x/42,4)*37,z+6])
  for(let j=1;j<rim.length;j++)face([rim[j-1],base[j-1],base[j],rim[j]],'200f10')
  for(let i=-3;i<4;i++){
    if(i===-2) continue
    block([i*9,1740-Math.abs(i)*.87,-261+Math.abs(i)*1.62],[8,8+(i%2)*2,4],'6c5c49')
  }
  beam([-38,1755,-255],[39,1759,-255],11,14,'574039')
  shell([[0,1872,-126,121,132],[0,1922,-140,133,156],[0,1960,-150,131,158],[0,1984,-146,104,124],[0,1993,-142,52,64]],'323335',12)
  shell([[0,1866,-127,124,135],[0,1889,-127,126,137]],'403d3a',12)
  shell([[-4,1872,-262,96,64],[-4,1884,-258,93,60]],'2b2a2b',10)
})
joint('Jaw',[0,1744,-132],head,()=>{
  shell([[0,1668,-208,47,48],[0,1697,-201,77,67],[0,1739,-209,71,55]],'674b41',8)
  beam([-29,1736,-267],[28,1738,-267],9,10,'6e3b33')
  face([[-36,1742,-271],[-15,1731,-277],[16,1732,-277],[36,1740,-271],[13,1746,-278],[-15,1746,-278]],'472424')
})
const doc={asset:{version:'2.0',generator:'neighbour.mjs'},scene:0,scenes:[{nodes:[0]}],nodes,meshes,
  materials:[{name:'Patina',doubleSided:true}],buffers:[{byteLength:length}],bufferViews,accessors}
const json=JSON.stringify(doc),data=Buffer.from(json.padEnd(Math.ceil(json.length/4)*4))
const words=(...a)=>Buffer.from(new Uint32Array(a).buffer)
writeFileSync(new URL('../../monster/neighbour.glb',import.meta.url),Buffer.concat([
  words(0x46546c67,2,28+data.length+length,data.length,0x4e4f534a),data,words(length,0x004e4942),...chunks]))
console.log(triangles,'triangles')

