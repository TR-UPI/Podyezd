// node art/src/details.mjs. Front +Z. One surface and one draw per assembly.
import {X,Y,Z,part,save,face,bridge,box,beam,tube,shell,oval,metal,glass,paper,led,wood} from './mesh.mjs'
const {PI,sin,cos}=Math
const brass='bd9351',gold='e3bb69',dark='191c1c',ink='252625',edge='a29b86',iron='554e41',bone='dacead',red='a23524'
function asset(name,draw){
  part(name,[0,0,0],null,draw)
  save('art/models/detail_'+name+'.glb')
}
function coin(x,y,z,r,d,c,m=metal,n=12){
  tube([[x,y,z],[x,y,z+d]],r,c,m,n)
}
function plate(x,y,z,w,h,d,r,c,m=metal){
  const ring=(off,depth)=>{
    const a=w/2-off,b=h/2-off
    return [[-a+r,-b],[a-r,-b],[a,-b+r],[a,b-r],[a-r,b],[-a+r,b],[-a,b-r],[-a,-b+r]].map(([u,v])=>[x+u,y+v,z+depth])
  }
  const bevel=Math.min(3,d*.4,r*.6)
  const a=ring(0,0),b=ring(0,d-bevel),f=ring(bevel,d)
  bridge(a,b,c,m);bridge(b,f,c,m);face(f,c,m);face(a.reverse(),c,m)
}
function screw(x,y,z,r=6){
  coin(x,y,z,r+2,2,dark)
  coin(x,y,z+1,r,3,edge)
  const a=sin(x+y)*1.6
  box([x,y,z+4],[1.4,1.6*r,1],dark,metal,[[cos(a),sin(a),0],[-sin(a),cos(a),0],Z])
}
function ring(x,y,z,w,d,r,c){
  const pts=Array.from({length:21},(_,i)=>[x+cos(i*PI/10)*w,y,z+sin(i*PI/10)*d])
  tube(pts,r,c,metal,8)
}
asset('key',()=>{
  ring(-69,10,0,39,33,9,brass)
  ring(-69,16,0,39,33,3,gold)
  tube([[-38,10,0],[-21,10,0],[-12,10,0],[2,10,0],[97,10,0],[113,10,0]],[11,14,9,8,8,6],brass,metal,10)
  for(const x of [-23,-13,5,52,93])tube([[x,10,0],[x+4,10,0]],10,gold,metal,10)
  for(const [x,h,w] of [[59,31,10],[70,18,12],[83,27,8],[93,35,9]]){
    box([x,10,h/2],[w,10,h],brass,metal)
    box([x,15.1,h-3],[w,1,4],gold,metal)
  }
  ring(-92,9,-30,22,22,2.7,'d6c298')
  // Faded red fibre tag, threaded through the keyring.
  const tag=y=>[[-101,-45],[-84,-45],[-72,-59],[-72,-98],[-111,-98],[-111,-59]].map(([x,z])=>[x,y,z])
  bridge(tag(1),tag(6),'6a241b',paper)
  face(tag(6),red,paper)
  tube([[-92,6,-53],[-92,8,-53]],5,gold,metal)
  tube([[-92,8,-53],[-92,9,-53]],2.7,dark,metal)
  face([[-88,7,-62],[-101,7,-79],[-89,7,-79]],bone,paper)
  face([[-94,7,-75],[-83,7,-75],[-96,7,-94]],bone,paper)
})
function lathe(x,z,rows,c,m,n=16){
  shell(rows.map(([y,r,col])=>[x,y,z,r,r,col]),c,m,n)
}
asset('battery',()=>{
  for(const x of [-36,36]){
    lathe(x,0,[[0,29],[3,33],[8,33,edge],[10,32],[128,32],[134,33],[137,30,edge]],iron,metal)
    lathe(x,0,[[9,33],[15,33,bone],[87,33],[93,33,bone],[99,33,red],[104,33,bone],[126,33,ink]],'226190',paper)
    lathe(x,0,[[136,28],[139,27],[140,16,dark],[146,14,edge],[149,12,brass]],dark,metal)
    for(const s of [-1,1]){
      box([x,115,s*33],[14,3,2],bone,paper)
      box([x,115,s*33],[3,14,2],bone,paper)
      for(let i=0;i<3;i++)beam([x-14,34+i*12,s*33],[x+14,48+i*12,s*33],6,1.5,i===1?red:bone,paper)
      box([x,23,s*33],[14,2,2],bone,paper)
    }
  }
})
asset('fuse',()=>{
  lathe(0,0,[[0,39],[4,49],[27,49],[30,43],[142,43],[145,49],[168,49],[173,41]],brass,metal)
  for(const y of [5,21,144,162])lathe(0,0,[[y,49],[y+2,51],[y+5,49]],gold,metal)
  const ribs=[]
  for(const y of [31,43,55,105,117,129])ribs.push([y,43],[y+4,48],[y+8,48],[y+11,43])
  lathe(0,0,ribs,bone,paper)
  lathe(0,0,[[66,44],[70,45,'7d2923'],[98,45,red],[103,44,'7d2923']],red,paper)
  lathe(0,0,[[173,29],[177,29],[181,23,edge]],iron,metal)
  lathe(0,0,[[181,13],[184,12]],red,paper)
  for(const s of [-1,1]){
    box([0,84,s*45],[36,17,1],bone,paper)
    box([0,84,s*46],[27,2,1],ink,paper)
    for(const x of [-8,8])box([x,84,s*46],[2,11,1],ink,paper)
  }
})
asset('bottle',()=>{
  lathe(0,0,[[1,49],[5,56],[12,58],[25,56],[174,56],[192,54],[205,48],[218,33],
    [233,25],[277,21],[282,24],[288,23],[293,24],[300,24],[302,19]],'245633',glass)
  lathe(0,0,[[300,17],[303,17]],'0d1914',glass)
  lathe(0,0,[[42,57],[47,57,red],[51,57,brass],[144,57],[148,57,brass],[155,57,red]],bone,paper)
  lathe(0,0,[[244,25],[249,25,brass],[269,23,red],[273,23,brass]],brass,paper)
  for(const s of [-1,1]){
    oval([0,105,s*55],[38,34,4],'863824',paper,12)
    oval([0,105,s*57],[32,29,4],'d5ac5d',paper,12)
    for(const [x,h] of [[-14,22],[0,35],[14,17]]){
      face([[x-9,93,s*62],[x+9,93,s*62],[x,93+h,s*62]],'20402f',paper)
    }
    box([0,89,s*62],[60,8,1],'833226',paper)
    for(const y of [64,71])box([0,y,s*58],[y-29,2,1],iron,paper)
  }
})

function digit(x,y,z,n,c,m=paper){
  const mask=[63,6,91,79,102,109,125,7,127,111][n]
  const bars=[[0,11,14,3],[7,5,3,11],[7,-5,3,11],[0,-11,14,3],[-7,-5,3,11],[-7,5,3,11],[0,0,14,3]]
  bars.forEach(([dx,dy,w,h],i)=>{if(mask&(1<<i))box([x+dx,y+dy,z],[w,h,1],c,m)})
}
asset('intercom',()=>{
  plate(0,0,-75,348,556,141,20,'373d3c')
  plate(0,0,64,336,542,12,15,'191e1d')
  plate(0,0,74,322,530,10,12,'838578')
  for(const x of [-138,138])for(const y of [-242,242])screw(x,y,84,8)
  plate(0,195,84,230,108,6,6,'494d43')
  for(let i=0;i<6;i++){
    const w=[122,162,190,190,162,122][i]
    plate(0,158+i*14,90,w,9,2,3,'a19d8d')
    box([0,159+i*14,92],[w-5,6,2],'101413')
  }
  plate(0,93,84,243,78,12,8,'39332a')
  plate(0,93,96,224,61,4,4,'111b19',glass)
  for(const x of [-52,0,52]){
    digit(x,93,101,8,'21312a',paper)
    box([x,93,102],[23,5,1],'71f593',led)
  }
  plate(0,-81,84,228,246,6,8,'494944')
  for(let i=0;i<12;i++){
    const x=(i%3-1)*70,y=6-Math.floor(i/3)*58
    plate(x,y,90,64,51,4,6,dark)
    plate(x,y,93,54,42,12,6,i===9?'84392b':i===11?'436a52':'bbb29a')
    if(i===9 || i===11){
      const shape=i===9?[[[-9,-9],[9,9]],[[9,-9],[-9,9]]]:[[[-11,0],[-3,-8]],[[-3,-8],[11,9]]]
      for(const [a,b] of shape)beam([x+a[0],y+a[1],106],[x+b[0],y+b[1],106],4,1,bone,paper)
    }else digit(x,y,106,(i+1)%11,dark)
  }
  for(let j=-3;j<=3;j++)coin(j*15,-231,84,4,2,dark,metal,6)
  for(const x of [-130,130])for(const y of [-170,5,94,190])screw(x,y,84,4)
})
asset('mail',()=>{
  for(const s of [-1,1]){
    box([s*162,0,98],[5,350,5],'363f39',metal)
    box([0,s*174,98],[325,5,5],'363f39',metal)
    box([s*158,0,101],[3,345,4],'889085',metal)
    box([0,s*170,101],[315,3,4],'889085',metal)
    tube([[-154,s*98-23,106],[-154,s*98+23,106]],8,iron,metal,8)
    box([-140,s*98,101],[20,41,5],'62685f',metal)
    screw(-138,s*98,104,3)
  }
  plate(-51,-38,97,157,76,8,4,'575342')
  plate(-51,-38,105,139,60,3,2,bone,paper)
  for(const x of [-123,21])screw(x,-38,106,3)
  coin(110,-70,96,27,7,ink)
  coin(110,-70,103,23,9,brass)
  coin(110,-70,112,17,3,iron)
  coin(110,-70,115,14,2,edge)
  box([110,-70,118],[5,19,2],dark,metal)
  for(let i=0;i<3;i++){
    box([66,-124+i*12,97],[106,5,3],dark,metal)
    box([66,-120+i*12,100],[109,4,7],'848678',metal)
  }
})
asset('handle',()=>{
  plate(0,0,-16,61,190,11,11,iron)
  plate(0,0,-5,55,183,6,10,brass)
  for(const y of [-76,76])screw(0,y,1,5)
  coin(0,-37,1,17,6,iron)
  coin(0,-37,7,13,4,gold)
  box([0,-37,12],[4,16,2],dark,metal)
  coin(0,29,1,22,8,iron)
  coin(0,29,9,18,8,gold)
  tube([[0,29,14],[0,29,43],[-9,29,55],[-34,29,56],[-116,25,53],[-141,30,49]],
    [13,13,14,12,15,10],brass,metal,9)
  tube([[-34,29,56],[-39,29,56]],14,iron,metal,9)
  tube([[-128,28,51],[-134,29,50]],14,gold,metal,9)
})
asset('wardrobe',()=>{
  // Keep the centre open so the hiding camera can see through the slit.
  for(const s of [-1,1]){
    const x=271*s
    plate(x,0,448,510,1954,12,6,'391f16',wood)
    plate(x,0,460,495,1938,11,5,'805337',wood)
    for(const [y,h] of [[351,1080],[-561,664]]){
      plate(x,y,471,375,h,9,10,'3c231a',wood)
      plate(x,y,480,359,h-17,6,9,'987050',wood)
      plate(x,y,486,338,h-38,6,6,'68402b',wood)
    }
    plate(64*s,-77,471,43,231,7,12,iron)
    for(const y of [-171,17]){
      coin(64*s,y,478,15,14,brass)
      screw(64*s,y,492,4)
    }
    tube([[64*s,-149,478],[64*s,-132,521],[64*s,-17,521],[64*s,-1,478]],[8,10,10,8],brass,metal,8)
    for(const y of [-738,738])tube([[520*s,y-51,470],[520*s,y+51,470]],12,iron,metal,8)
    box([s*540,0,455],[26,1981,34],'4b3022',wood)
  }
  for(const s of [-1,1]){
    plate(0,s*997,439,1118,42,53,7,'4c3021',wood)
    plate(0,s*1027,439,1144,27,68,7,'70462d',wood)
  }
})
asset('locker',()=>{
  for(const s of [-1,1]){
    const x=271*s
    plate(x,0,448,510,1970,12,5,'242827')
    plate(x,0,460,496,1954,11,6,'616961')
    for(const y of [-820,679])for(let j=0;j<5;j++){
      box([x,y+j*36,473],[290,18,5],dark,metal)
      box([x,y+j*36+9,481],[298,12,20],'828679',metal)
    }
    tube([[s*72,-148,474],[s*72,-148,527],[s*72,4,527],[s*72,4,474]],11,brass,metal,8)
    plate(x,474,472,178,91,8,4,iron)
    plate(x,474,480,157,76,5,4,'c0b594',paper)
    for(let i=0;i<3;i++)box([x,455+i*18,486],[109,4,2],'746755',paper)
  }
})
