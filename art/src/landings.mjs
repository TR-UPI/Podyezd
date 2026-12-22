// node art/src/landings.mjs. Stairwell trim and one set of belongings per floor.
// Props: front +Z, back plane at Z=0, base at Y=0. Trim: floor-local coordinates.
import {add,mul,tone,part,save,face,bridge,box,beam,tube,shell,oval,fabric,metal,glass,paper,wood} from './mesh.mjs'
const {PI,sin,cos,hypot,ceil}=Math
const concrete='8d887b',board='5b3a2a',iron='4d4a42',edge='99948a',oxide='7d4327',dark='1b1b1a',bone='cfc4a4'
const red='8f2a1f',zinc='8b9290',plank='94693f',felt='4b4742'
function asset(name,draw){
  part(name,[0,0,0],null,draw)
  save('art/models/land_'+name+'.glb')
}
function lathe(x,z,rows,c,m,n=12){
  shell(rows.map(([y,r,col])=>[x,y,z,r,r,col]),c,m,n)
}
// Extrude a wall profile of [distance from wall, height] rows from a to b.
function extrude(a,b,out,rows,c,m){
  const at=p=>rows.map(([d,y])=>add(p,[out[0]*d,y,out[2]*d]))
  const s=at(a),e=at(b)
  bridge(s,e,c,m);face(s,c,m);face([...e].reverse(),c,m)
}
// Boards of uneven length and tone. The gap between them reads as a dark joint.
function skirting(a,b,out){
  const d=add(b,mul(a,-1)),length=hypot(...d),u=mul(d,1/length),n=ceil(length/1240)
  for(let i=0;i<n;i++){
    const from=length*i/n+(i?3:0),to=length*(i+1)/n-(i<n-1?3:0)
    const lean=(i*7+ceil(length))%3
    extrude(add(a,mul(u,from)),add(a,mul(u,to)),out,
      [[0,0],[24+lean*2,0],[24+lean*2,74],[17,88],[6,96],[0,96]],tone(board,.78+.13*lean),wood)
    for(const t of [90,to-from-90])if(to-from>300){
      const p=add(add(a,mul(u,from+t)),[out[0]*(25+lean*2),46,out[2]*(25+lean*2)])
      tube([p,add(p,mul(out,3))],5,oxide,metal,5)
    }
  }
}
// Cast ledger below a slab lip. Broken corners expose the reinforcement.
function ledger(z,top,chips){
  const cuts=[-1995,1995]
  for(const x of chips)cuts.push(x-95,x-30,x+45,x+110)
  cuts.sort((a,b)=>a-b)
  const ring=x=>{
    const k=chips.some(c=>x>c-90&&x<c+100)?1:0
    return [[0,0],[0,-150+48*k],[-22-34*k,-176+30*k],[-138,-176],[-160,-154],[-160,0]].map(([d,y])=>[x,top+y,z+d])
  }
  for(let i=1;i<cuts.length;i++){
    const broken=chips.some(c=>cuts[i]>c-90&&cuts[i-1]<c+100)
    bridge(ring(cuts[i-1]),ring(cuts[i]),tone(concrete,broken?.62:.93+.06*(i%2)),fabric)
  }
  for(const x of [-1995,1995])face(ring(x),concrete,fabric)
  for(const c of chips){
    tube([[c-100,top-139,z-17],[c-20,top-143,z-14],[c+112,top-138,z-17]],7,oxide,metal,5)
    tube([[c+8,top-100,z-6],[c+10,top-150,z-14],[c+12,top-168,z-46]],5,oxide,metal,5)
  }
}
function trim(name,{south,west,east,right},chips){
  asset(name,()=>{
    for(const [a,b] of south)skirting([a,0,3894],[b,0,3894],[0,0,-1])
    for(const [a,b] of west)skirting([-3994,0,a],[-3994,0,b],[1,0,0])
    for(const [a,b] of east)skirting([3994,0,a],[3994,0,b],[-1,0,0])
    skirting([-3994,0,6],[-2000,0,6],[0,0,1])
    skirting([2000,0,6],[right,0,6],[0,0,1])
    // Half-landing below this floor. Leave the riser corners open.
    for(const s of [-1,1])skirting([s*1996,-1500,-5060],[s*1996,-1500,-3060],[-s,0,0])
    ledger(0,-180,chips);ledger(-3000,-1680,[chips[0]*-.7])
  })
}
const doors=[[-3994,-3300],[-2000,2000],[3300,3994]]
trim('trim_entry',{south:[doors[0],[-2000,-850],[850,2000],doors[2]],west:[[6,650],[2450,3890]],east:[[6,700],[2320,3890]],right:3994},[-1130,870])
trim('trim_passage',{south:doors,west:[[6,900],[2200,3890]],east:[[6,700],[2320,3890]],right:2420},[640,-1490])
trim('trim',{south:doors,west:[[6,900],[2200,3890]],east:[[6,700],[2320,3890]],right:3994},[-620,1370])

asset('hydrant',()=>{
  box([0,310,70],[500,620,140],tone(red,.55),metal)
  box([0,310,146],[470,590,14],red,metal)
  for(const s of [-1,1]){
    box([s*222,310,156],[18,590,8],tone(red,1.25),metal);box([0,310+s*286,156],[470,18,8],tone(red,1.25),metal)
    tube([[-244,310+s*190,150],[-244,310+s*190+60,150]],9,iron,metal,6)
  }
  box([0,410,154],[250,170,3],bone,paper)
  // Cyrillic initials of the fire tap, cut from strips.
  for(const x of [-86,-26])box([x,410,157],[17,108,4],red,paper)
  box([-56,455,157],[60,18,4],red,paper)
  box([28,410,157],[17,108,4],red,paper)
  beam([34,412,157],[86,460,157],17,4,red,paper);beam([34,412,157],[86,360,157],17,4,red,paper)
  for(let i=0;i<5;i++)box([0,110+i*24,155],[190,9,4],dark,metal)
  tube([[196,300,152],[196,300,176]],15,edge,metal,8);box([196,278,178],[14,58,10],edge,metal)
  tube([[196,262,180],[178,226,172],[190,206,170]],2.5,bone,fabric,4)
  tube([[190,206,166],[190,206,176]],14,oxide,metal,8)
})
function crate(w,h,d,c){
  for(const z of [12,d-12])for(let i=0;i<3;i++)box([0,(i+.5)*h/3,z],[w,h/3-9,16],tone(c,.8+.12*((i+z)%3)),wood)
  for(const s of [-1,1]){
    for(let i=0;i<3;i++)box([s*(w/2-8),(i+.5)*h/3,d/2],[16,h/3-9,d-30],tone(c,.75+.1*i),wood)
    for(const z of [26,d-26])box([s*(w/2-26),h/2,z],[30,h,14],tone(c,.6),wood)
  }
  box([0,10,d/2],[w-20,14,d-20],tone(c,.45),wood)
}
asset('leaflets',()=>{
  crate(460,250,280,plank)
  const inks=['b7ae92','a39a80','a9604b','8a9aa0','c3ba9d']
  for(let i=0;i<13;i++){
    const x=-170+i*28,t=sin(i*2.7)*.24
    beam([x,70,100+30*sin(i*3)],[x+300*t*.3,258+34*sin(i*1.7),130+45*sin(i)],3,150,inks[i%5],paper)
  }
  // Dropped leaflets. Thin enough not to catch the eye as steps.
  for(const [i,[x,z,a]] of [[-390,210,.3],[-300,430,1.1],[90,470,-.4],[340,390,.8],[410,650,2.2],[-90,720,.1]].entries()){
    const u=[cos(a),0,sin(a)],v=[-sin(a),0,cos(a)],y=3+i*.7
    const q=(p,r,h=0)=>add([x,y+h,z],add(mul(u,p),mul(v,r)))
    face([q(-52,-74),q(52,-74),q(52,58),q(-52,74,8)],inks[i%5],paper)
    for(let k=0;k<4;k++)face([q(-36,-50+k*22,1.5),q(30-k*7,-50+k*22,1.5),q(30-k*7,-44+k*22,1.5),q(-36,-44+k*22,1.5)],'4a4740',paper)
  }
})
asset('sled',()=>{
  const paints=['a03a2b','b98d3b','3f6374','b98d3b','a03a2b']
  for(const s of [-1,1]){
    tube([[s*150,30,28],[s*150,90,20],[s*150,760,20],[s*150,880,46],[s*150,935,104],[s*150,925,150]],11,edge,metal,6)
    for(const y of [150,430,700]){
      tube([[s*150,y,20],[s*138,y+12,126]],9,iron,metal,6)
      tube([[s*138,y+12,120],[-s*4,y+12,126]],9,iron,metal,6)
    }
  }
  tube([[-150,925,150],[150,925,150]],11,edge,metal,6)
  for(let i=0;i<5;i++){
    const x=-124+i*62
    box([x,435,143],[46,790-(i%2)*18,17],tone(paints[i],.55),wood)
    for(const y of [162,442,712])tube([[x,y,150],[x,y,155]],6,edge,metal,6)
  }
  // Rope over a nail above the bent bow.
  tube([[-110,925,150],[-70,1010,90],[0,1090,26],[70,1010,90],[110,925,150]],7,'8b7c5d',fabric,5)
  tube([[0,1080,0],[0,1088,44]],6,iron,metal,6)
})
asset('valenki',()=>{
  for(const [x,z,lean] of [[-92,150,-14],[84,132,20]]){
    shell([[x,0,z+34,56,122],[x,18,z+36,62,130],[x,58,z+30,60,118],[x,96,z-6,55,78],[x+lean*.3,150,z-32,55,58],
      [x+lean*.7,270,z-34,62,62],[x+lean,350,z-34,66,64]],felt,fabric,12)
    shell([[x+lean,345,z-34,69,67],[x+lean,362,z-34,69,67]],tone(felt,1.35),fabric,12)
    shell([[x+lean,363,z-34,54,52],[x+lean,364,z-34,54,52]],'0b0a09',fabric,12)
    shell([[x,0,z+34,66,134],[x,38,z+35,67,134],[x,42,z+34,60,126]],'171717',glass,12)
  }
})
function jar(x,y,z,fill,cap){
  lathe(x,z,[[y,66],[y+8,74],[y+168,74],[y+200,52],[y+212,48]],fill,glass,12)
  lathe(x,z,[[y+206,53],[y+224,53],[y+229,46]],cap,metal,12)
  box([x,y+92,z+74],[62,44,2],bone,paper)
}
asset('cabinet',()=>{
  const w=880,h=760,d=270
  box([0,h/2+30,d/2],[w,h-60,d-24],tone(plank,.52),wood)
  box([0,h-8,d/2],[w+36,26,d+14],tone(plank,.85),wood)
  for(const s of [-1,1]){
    box([s*(w/2-34),30,d/2],[44,62,d-40],dark,wood)
    box([s*216,h/2+22,d-6],[410,h-124,18],tone(plank,s>0?.72:.66),wood)
    for(const y of [h/2+302,h/2-258])box([s*216,y,d+5],[410,26,8],tone(plank,.9),wood)
    for(const e of [-1,1])box([s*216+e*192,h/2+22,d+5],[26,h-124,8],tone(plank,.9),wood)
    tube([[s*42,h/2+50,d+8],[s*42,h/2+50,d+26],[s*42,h/2+50,d+34]],[9,17,12],'a98549',metal,8)
  }
  jar(-340,h+5,122,'4c5426','8d8a80');jar(-178,h+5,150,'6e2a17','a98549');jar(-20,h+5,112,'4c5426','a98549')
  // Newspapers tied for the scrap collection.
  for(let i=0;i<11;i++)box([262+4*sin(i*4),h+13+i*14,132+4*cos(i*5)],[290+6*sin(i*2),12,205],['b3a98c','9b927b','bdb397'][i%3],paper)
  const t=h+162
  box([262,t,132],[8,4,216],'6f5a3a',fabric);box([262,t,132],[302,4,8],'6f5a3a',fabric)
  for(const s of [-1,1]){box([262,h+82,132+s*108],[8,160,4],'6f5a3a',fabric);box([262+s*151,h+82,132],[4,160,8],'6f5a3a',fabric)}
})
asset('tub',()=>{
  const n=28,ring=(z,w,h,c=440)=>Array.from({length:n},(_,i)=>{
    const a=2*PI*i/n,q=v=>Math.sign(v)*Math.abs(v)**.72
    return [q(sin(a))*w,c+q(cos(a))*h,z]
  })
  const rows=[ring(12,248,398),ring(26,256,406),ring(30,240,390),ring(92,226,374),ring(98,231,379),ring(106,225,373),ring(186,204,350),ring(200,188,334)]
  for(let i=1;i<rows.length;i++)bridge(rows[i-1],rows[i],tone(zinc,i===1||i===4?1.2:.82),metal)
  face(rows.at(-1),tone(zinc,.72),metal)
  for(const h of [250,190,110])bridge(ring(201,h*.52,h),ring(204,h*.52-8,h-8),tone(zinc,1.05),metal)
  for(const s of [-1,1]){
    tube([[-74,440+s*386,40],[-66,440+s*434,46],[66,440+s*434,46],[74,440+s*386,40]],8,edge,metal,6)
    for(const x of [-74,74])box([x,440+s*376,42],[40,42,8],tone(zinc,.7),metal)
  }
  tube([[0,872,0],[0,878,70],[0,896,74]],8,iron,metal,6)
})
asset('chest',()=>{
  const w=820,d=290
  for(let i=0;i<4;i++){
    box([0,62+i*98,d-10],[w,92,20],tone('5d6a55',.72+.1*(i*3%4)),wood)
    for(const s of [-1,1])box([s*(w/2-10),62+i*98,d/2],[20,92,d-24],tone('5d6a55',.66+.08*i),wood)
  }
  for(const s of [-1,1])box([s*(w/2-62),208,d+5],[62,392,14],tone('5d6a55',.6),wood)
  // The lid slopes to the front, one loose board stands proud.
  for(let i=0;i<3;i++)beam([-w/2-14,452-i*13,46+i*98],[w/2+14,452-i*13+(i===2?7:0),46+i*98],20,92,tone('5d6a55',.8+.09*i),wood)
  for(const s of [-1,1])box([s*270,428,d+8],[36,60,10],oxide,metal)
  box([0,404,d+14],[38,104,8],iron,metal)
  tube([[-19,366,d+26],[-19,396,d+26],[0,412,d+26],[19,396,d+26],[19,366,d+26]],5,edge,metal,6)
  box([0,340,d+27],[62,56,24],'6b5d3e',metal);tube([[0,338,d+38],[0,338,d+41]],7,dark,metal,6)
  // A half-empty string sack of potatoes on the lid.
  shell([[190,446,140,118,92],[196,486,138,140,104],[204,540,136,118,88],[222,590,130,58,46],[232,618,128,27,24],[238,650,126,46,38]],'7a6a4b',fabric,12)
  tube([[205,616,154],[232,616,156],[259,616,128],[232,616,100],[205,616,128],[205,616,154]],5,bone,fabric,5)
  for(const [x,z] of [[20,150],[-40,196],[-22,112]])oval([x,470,z],[36,24,28],'7b5c38',fabric,8)
})
asset('leak',()=>{
  const n=14,ring=(y,r)=>Array.from({length:n},(_,i)=>[sin(2*PI*i/n)*r,y,cos(2*PI*i/n)*r])
  const rows=[ring(8,104),ring(14,110),ring(236,142),ring(248,150),ring(248,140),ring(196,128)]
  const tones=[.5,.78,1.1,1.1,.55]
  for(let i=1;i<rows.length;i++)bridge(rows[i-1],rows[i],tone('66778a',tones[i-1]),metal)
  face(rows[5],'101a1f',glass)
  tube([[-146,232,0],[-160,176,64],[-96,120,146],[40,110,152],[130,164,76],[146,232,0]],5,edge,metal,5)
  // Dark water around the base, with an uneven margin.
  const pool=Array.from({length:40},(_,i)=>{
    const a=2*PI*i/40,r=258+66*sin(a*3+1)+37*sin(a*5)
    return [sin(a)*r*1.2+40,3,cos(a)*r*.68+20]
  })
  face(pool,'34362f',glass)
  // Swollen plaster below the wet slab and mineral growth over the pail.
  const y=2818,patch=(r,h,k)=>Array.from({length:18},(_,i)=>{
    const a=2*PI*i/18,q=r*(1+.16*sin(a*4+k)+.1*sin(a*7))
    return [sin(a)*q,y-h,cos(a)*q*.55]
  })
  bridge(patch(420,0,0),patch(340,16,0),'857a63',fabric);bridge(patch(340,16,0),patch(190,9,1),'5a4c39',fabric)
  face(patch(190,9,1),'453d33',fabric)
  for(let i=0;i<9;i++){
    const a=i*2.4,r=250+42*sin(i*5),p=[sin(a)*r,y-10,cos(a)*r*.55]
    face([p,add(p,[62,0,12]),add(p,[50,-44-9*(i%4),30]),add(p,[7,-28,24])],i%2?'a49b86':'8b826e',paper)
  }
  for(const [x,z,h] of [[0,0,118],[-52,24,62],[43,-20,81],[86,18,38],[-91,-14,46]])
    tube([[x,y-6,z],[x,y-h*.5,z],[x,y-h,z]],[13,7,2],'b9ae91',glass,6)
})
asset('planks',()=>{
  for(const [i,[x,l,z,top]] of [[-190,1870,250,-120],[-40,1990,214,10],[120,1720,262,150]].entries()){
    beam([x,8,z],[top,l,18+i*4],28,118,tone(plank,.62+.13*i),wood)
    for(const k of [.09,.88]){
      const p=[x+(top-x)*k,8+(l-8)*k,z+(18+i*4-z)*k+17]
      tube([p,add(p,[0,2,7])],5,oxide,metal,5)
    }
  }
})
asset('lino',()=>{
  const a=[0,4,120],b=[-34,1490,92]
  tube([a,b],88,'6b4a37',fabric,14)
  tube([[-34,1490,92],[-34.2,1494,92]],74,'2b211b',fabric,14)
  for(const r of [62,45,27])tube(Array.from({length:19},(_,i)=>[-34+sin(i*PI/9)*r,1494,92+cos(i*PI/9)*r]),4,'a08a6c',paper,4)
  for(const k of [.24,.71]){
    const p=add(mul(a,1-k),mul(b,k));tube([p,add(p,[-.5,20,-.4])],92,'a69670',fabric,14)
  }
})
