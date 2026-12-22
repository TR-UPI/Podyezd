// node art/src/landings.mjs. Stairwell trim and one set of belongings per floor.
// Props: front +Z, back plane at Z=0, base at Y=0. Trim: floor-local coordinates.
import {Y,Z,add,mul,tone,part,save,face,bridge,box,beam,mark,tube,shell,oval,lathe,extrude,skirting,fabric,metal,glass,paper,wood} from './mesh.mjs'
const {PI,sin,cos,hypot,ceil}=Math
const concrete='8d887b',board='5b3a2a',iron='4d4a42',edge='99948a',oxide='7d4327',dark='1b1b1a',bone='cfc4a4'
const red='8f2a1f',zinc='8b9290',plank='94693f',felt='4b4742'
function asset(name,draw){
  part(name,[0,0,0],null,draw)
  save('art/models/land_'+name+'.glb')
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
  const paints=['5c3029','685a3c','3a474b','685a3c','5c3029']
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
  jar(-340,h+5,122,'2c3018','8d8a80');jar(-178,h+5,150,'3a1a12','a98549');jar(-20,h+5,112,'2c3018','a98549')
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

// --- Doors. Panel-local, face of the leaf at Z=45. Keep the plate at (0,610) uncovered.
const FACE=45
// Stuffed lozenges between the existing tack rows. The wires stay in the valleys.
// Cut a face to the leaf, interpolating depth along the edge.
function trimmed(verts,limits){
  for(const [axis,sign,limit] of limits){
    const out=[]
    for(const [i,p] of verts.entries()){
      const q=verts[(i+1)%verts.length],d=limit-sign*p[axis],e=limit-sign*q[axis]
      if(d>=0)out.push(p)
      if(d*e<0)out.push(p.map((v,k)=>v+(q[k]-v)*d/(d-e)))
    }
    verts=out
    if(verts.length<3)return []
  }
  return verts
}
function cell(verts,c){
  const v=trimmed(verts,[[0,1,512],[0,-1,512],[1,1,1000],[1,-1,1000]])
  const area=v.reduce((a,p,i)=>{const q=v[(i+1)%v.length];return a+p[0]*q[1]-q[0]*p[1]},0)
  if(v.length>2&&Math.abs(area)>60)face(v,c,fabric)
}
function quilt(name,c){
  asset(name,()=>{
    const cx=i=>-420+i*210,cy=j=>-900+j*150
    for(let i=-1;i<=5;i++)for(let j=-1;j<=13;j++){
      if((i+j)%2===0)continue
      const mid=[cx(i),cy(j)]
      const rim=[[1,0],[0,1],[-1,0],[0,-1]].map(([u,v])=>[mid[0]+u*210,mid[1]+v*150])
      const ring=(k,z)=>rim.map(([x,y])=>[mid[0]+(x-mid[0])*k,mid[1]+(y-mid[1])*k,FACE+z])
      // Pressed flat below the lever and its back plate.
      const lock=Math.abs(mid[0]+440)<130&&Math.abs(mid[1]+20)<230
      const sag=(lock?.25:.86)+.09*((i*5+j*3+40)%4)*(lock?0:1)
      const steps=[ring(.97,1),ring(.66,9*sag),ring(.3,13*sag)]
      for(const [k,gain] of [.62,.86].entries())for(let e=0;e<4;e++)
        cell([steps[k][e],steps[k][(e+1)%4],steps[k+1][(e+1)%4],steps[k+1][e]],tone(c,gain))
      cell(steps[2],tone(c,1))
    }
  })
}
quilt('quilt_red','471a16');quilt('quilt_dark','2b2725')
asset('door_steel',()=>{
  const c='4d5552'
  box([0,0,FACE+4],[1080,2050,8],tone(c,.8),metal)
  for(const s of [-1,1]){box([s*522,0,FACE+11],[36,2050,22],c,metal);box([0,s*1007,FACE+11],[1080,36,22],c,metal)}
  for(const [y,h] of [[-560,700],[290,560]])for(const s of [-1,1]){
    box([s*330,y,FACE+12],[14,h,10],tone(c,1.15),metal);box([0,y+s*h/2,FACE+12],[674,14,10],tone(c,1.15),metal)
  }
  // Welded hinges, lock plates and a pull bent from bar.
  for(const y of [-740,0,740]){tube([[-545,y-62,FACE+14],[-545,y+62,FACE+14]],15,iron,metal,8);tube([[-545,y-3,FACE+14],[-545,y+3,FACE+14]],17,dark,metal,8)}
  for(const y of [-40,190]){
    box([442,y,FACE+15],[96,150,12],edge,metal)
    tube([[442,y-24,FACE+20],[442,y-24,FACE+26]],20,'a98549',metal,10);box([442,y-24,FACE+27],[5,20,3],dark,metal)
    for(const [u,v] of [[-36,62],[36,62],[-36,-62],[36,-62]])tube([[442+u,y+v,FACE+20],[442+u,y+v,FACE+24]],6,iron,metal,6)
  }
  tube([[372,-150,FACE+10],[372,-140,FACE+62],[372,110,FACE+62],[372,120,FACE+10]],11,edge,metal,6)
  for(let i=0;i<22;i++)tube([[-500+i*47.6,-1007,FACE+22],[-500+i*47.6,-1007,FACE+25]],6,i%5?iron:oxide,metal,5)
})
asset('door_sealed',()=>{
  for(const [i,[a,b]] of [[[-590,330],[585,250]],[[-585,-330],[590,-190]],[[-570,-760],[575,-820]]].entries()){
    beam([a[0],a[1],FACE+26+i*2],[b[0],b[1],FACE+26+i*2],126,24,tone(plank,.55+.12*i),wood)
    for(const p of [a,b])for(const s of [-1,1]){
      const x=p[0]*.95,y=p[1]+s*28;tube([[x,y,FACE+36],[x+3*s,y+2,FACE+46]],7,oxide,metal,6)
    }
  }
  // Paper seal across the leaf and frame, stamped twice.
  box([-500,60,FACE+4],[230,74,2],bone,paper)
  for(const x of [-440,-560])tube([[x,60,FACE+5],[x,60,FACE+6.5]],25,'5b4a86',paper,12)
  for(const y of [42,60,78])box([-500,y,FACE+7],[70,4,1],'4a4740',paper)
})
asset('door_patched',()=>{
  box([0,-690,FACE+5],[1040,560,8],tone('8b8d86',.8),metal)
  for(let i=0;i<9;i++)for(const y of [-955,-425])tube([[-480+i*120,y,FACE+9],[-480+i*120,y,FACE+12]],8,oxide,metal,6)
  for(const [x,y,r] of [[-120,-760,46],[190,-640,34],[40,-860,28]])shell([[x,y,FACE+9,1,1],[x,y+.1,FACE+9.5,1,1]],oxide,metal,4)
  box([-436,200,FACE+9],[104,128,16],tone('8b8d86',.95),metal)
  tube([[-436,200,FACE+16],[-436,200,FACE+26]],23,'a98549',metal,10);box([-436,200,FACE+27],[5,22,3],dark,metal)
  box([-30,130,FACE+3],[210,297,2],bone,paper)
  for(let i=0;i<8;i++)box([-34-(i%3)*8,228-i*27,FACE+5],[150-(i%3)*18,i?5:13,1],'4a4740',paper)
  for(const s of [-1,1])tube([[-30+s*92,266,FACE+3],[-30+s*92,266,FACE+7]],7,red,glass,6)
})
asset('peephole',()=>{
  tube([[0,0,0],[0,0,8],[0,0,13]],[29,28,24],'a98549',metal,12)
  tube([[0,0,12],[0,0,14]],12,'0c1012',glass,10)
})
asset('mat',()=>{
  box([0,4,0],[640,8,430],'2a2623',fabric)
  for(let i=0;i<23;i++){
    const z=-195+i*17.7,band=i<3||i>19
    extrude([-306,8,z],[306,8,z],[0,0,1],[[-7,0],[-4,7+(i*5%3)],[4,7+(i*3%3)],[7,0]],tone(band?'6b2b22':'6a5a42',.62+.1*(i%3)),fabric)
  }
  for(const s of [-1,1])for(let i=0;i<20;i++)box([s*329,4,-200+i*21],[24,4,7],tone('6a5a42',.6),fabric)
})

// --- Half-landings. Same convention as the floor props.
asset('stool',()=>{
  for(const [x,z] of [[-125,42],[125,42],[-125,258],[125,258]])beam([x*1.12,0,150+(z-150)*1.12],[x*.86,440,150+(z-150)*.86],34,34,tone(plank,.6),wood)
  for(const z of [48,252])box([0,170,z],[250,30,18],tone(plank,.52),wood)
  for(const s of [-1,1])box([s*128,210,150],[18,30,200],tone(plank,.55),wood)
  box([0,452,150],[320,26,290],tone('8d8676',.8),wood)
  // Coffee tin used as an ashtray, and a folded newspaper.
  lathe(-60,170,[[465,40],[469,42],[556,42,edge],[560,44,edge],[560,38,dark],[520,36,dark]],'7d2f22',metal,12)
  for(const [a,l] of [[.4,60],[2.1,52],[4,66]])tube([[-60+sin(a)*10,536,170+cos(a)*10],[-60+sin(a)*44,536+l*.55,170+cos(a)*44]],4.5,bone,paper,6)
  box([72,472,140],[120,12,180],'b3a98c',paper)
  for(let i=0;i<5;i++)box([72,479,80+i*26],[92,1,i?7:16],'5a564c',paper)
})
asset('broom',()=>{
  tube([[-60,120,190],[-22,1360,30]],13,tone(plank,.85),wood,8)
  tube([[-66,70,206],[-62,150,190],[-58,220,182]],[62,48,20],'6f5a34',fabric,10)
  for(let i=0;i<17;i++){const a=2*PI*i/17;tube([[-64+sin(a)*40,120,196+cos(a)*28],[-68+sin(a)*88,4,212+cos(a)*56]],6,i%3?'8a7040':'5f4c2b',fabric,4)}
  for(const y of [138,166])tube([[-62,y,190],[-61,y+9,189]],50,'41382a',fabric,10)
  // Tin dustpan leaning beside the broom.
  face([[60,10,214],[300,10,214],[280,262,96],[80,262,96]],zinc,metal)
  for(const s of [-1,1])face([[180+s*120,10,214],[180+s*100,262,96],[180+s*100,262,136],[180+s*120,20,226]],tone(zinc,.7),metal)
  face([[80,262,96],[280,262,96],[280,262,136],[80,262,136]],tone(zinc,.8),metal)
  tube([[180,262,116],[176,560,34]],12,edge,metal,6)
})
asset('cartons',()=>{
  const c='846644'
  for(const [i,[x,y,z,w,h,d]] of [[-60,130,150,420,260,280],[-90,355,140,330,190,240]].entries()){
    box([x,y,z],[w,h,d],tone(c,.72+.16*i),paper);box([x,y,z+d/2+1],[52,h,2],tone('b09a6a',.85),paper)
    box([x,y+h/2+1,z],[52,2,d],tone('b09a6a',.85),paper)
  }
  face([[-255,452,20],[75,452,20],[92,520,-4],[-262,528,4]],tone(c,.85),paper)
  face([[-255,450,260],[75,450,260],[70,410,330],[-240,402,336]],tone(c,.95),paper)
  for(let i=0;i<4;i++)lathe(190+(i%2)*82,90+Math.floor(i/2)*86,[[0,33],[6,36],[150,36],[196,15],[238,14],[242,17],[250,17]],i%2?'1f4a2c':'3d2a16',glass,10)
})
asset('smoking',()=>{
  box([0,0,5],[330,230,8],'c9c1a6',metal)
  for(const s of [-1,1]){box([s*160,0,10],[8,226,3],red,metal);box([0,s*110,10],[326,8,3],red,metal)}
  const ring=(r,z)=>Array.from({length:20},(_,i)=>[-72+sin(i*PI/10)*r,8+cos(i*PI/10)*r,z])
  bridge(ring(74,11),ring(57,11),red,metal)
  box([-80,8,11],[86,14,3],dark,metal);box([-30,8,12],[14,14,3],'b06a2a',metal)
  beam([-120,-40,14],[-24,56,14],3,15,red,metal);beam([-120,-40,14],[-24,56,14],15,3,red,metal)
  for(const [y,w] of [[56,120],[28,96],[0,112],[-30,74]])box([84,y,11],[w,12,3],dark,metal)
  for(const x of [-150,150])for(const y of [-100,100])tube([[x,y,9],[x,y,14]],6,oxide,metal,6)
})
asset('shovel',()=>{
  tube([[40,300,170],[-30,1420,26]],15,tone(plank,.8),wood,8)
  const blade=[[-190,6,226],[270,6,226],[250,400,150],[-170,400,150]]
  face(blade,tone('7a6a50',.9),wood);face(blade.map(([x,y,z])=>[x,y,z+9]),tone('7a6a50',.75),wood)
  beam([-192,14,236],[272,14,236],34,5,zinc,metal)
  for(const x of [-60,130])beam([x+6,40,242],[x,380,170],24,8,edge,metal)
  // Sand pail for icy steps.
  lathe(-300,140,[[0,98],[5,104],[250,134],[262,140],[262,130],[214,122]],'6a2c22',metal,14)
  shell([[-300,214,140,122,122],[-296,238,142,80,84],[-292,250,140,26,28]],'8a7752',fabric,12)
})

const vestibule=()=>{
  for(const [a,b] of [[6,900],[2200,3890]])skirting([-7994,0,a],[-7994,0,b],[1,0,0])
  for(const [a,b] of [[6,650],[2450,3890]])skirting([-4206,0,a],[-4206,0,b],[-1,0,0])
  skirting([-7994,0,3894],[-4206,0,3894],[0,0,-1])
  skirting([-7994,0,6],[-6960,0,6],[0,0,1]);skirting([-5240,0,6],[-4206,0,6],[0,0,1])
}
asset('trim_vestibule',vestibule)

// --- Cellar. Basement-local where noted.
// Replaces the plain block inside the same 1700 x 2000 x 1600 footprint.
asset('boiler',()=>{
  const c='4a5250',arc=(w,y,h,z)=>[[-w,150,z],...Array.from({length:13},(_,i)=>[-cos(i*PI/12)*w,y+sin(i*PI/12)*h,z]),[w,150,z]]
  box([0,70,0],[1690,140,1590],'6a665c',fabric)
  const rings=[[790,-770,0],[830,-762,.7],[830,-420,.86],[842,-416,1.2],[842,-366,1.2],[830,-362,.86],[830,170,.86],[842,174,1.2],[842,224,1.2],[830,228,.86],[830,690,.86],[800,712,.7]]
  let last
  for(const [w,z,k] of rings){const r=arc(w,1190,w-60,z);if(last)bridge(last,r,tone(c,k),metal,false);last=r}
  face(last,tone(c,.6),metal)
  for(let i=0;i<13;i++){const a=i*PI/12;for(const z of [-391,199])tube([[-cos(a)*840,1190+sin(a)*780,z],[-cos(a)*852,1190+sin(a)*792,z]],13,iron,metal,6)}
  const f=712
  box([0,760,f+16],[620,470,32],tone(c,.95),metal);box([0,760,f+40],[520,370,26],tone(c,1.15),metal)
  box([0,340,f+16],[620,250,32],tone(c,.85),metal);box([0,340,f+38],[520,170,20],tone(c,1.05),metal)
  for(let i=0;i<5;i++)box([0,284+i*28,f+50],[420,11,6],dark,metal)
  for(const y of [650,870,340]){box([-268,y,f+50],[120,44,18],iron,metal);tube([[-320,y-36,f+44],[-320,y+36,f+44]],17,edge,metal,8)}
  tube([[238,690,f+50],[238,690,f+74],[238,840,f+74]],14,edge,metal,7);tube([[238,836,f+74],[238,846,f+74]],24,iron,metal,8)
  // Spy hole, gauges and a cast maker plate.
  tube([[0,780,f+52],[0,780,f+62]],46,iron,metal,12);tube([[0,780,f+61],[0,780,f+64]],31,'3a1c10',glass,12)
  for(const x of [-250]){
    tube([[x,1390,f-8],[x,1390,f+44]],78,iron,metal,14);tube([[x,1390,f+42],[x,1390,f+47]],66,'c6bd9f',paper,14)
    for(let i=0;i<9;i++){const a=-2.2+i*.55;box([x+sin(a)*52,1390+cos(a)*52,f+48],[5,12,2],dark,paper,[[cos(a),-sin(a),0],[sin(a),cos(a),0],Z])}
    beam([x,1390,f+49],[x-38,1360+x*.05,f+49],4,4,red,metal)
  }
  box([120,1450,f+6],[380,120,14],iron,metal);for(const y of [1474,1450,1426])box([120,y,f+14],[y===1450?300:230,9,4],edge,metal)
  // Water glass between two cocks.
  tube([[330,1080,f+34],[330,1330,f+34]],13,'9aa39a',glass,8)
  for(const y of [1080,1330]){tube([[330,y,f-6],[330,y,f+46]],24,'a98549',metal,8);tube([[330,y,f+34],[396,y,f+34]],9,edge,metal,6)}
  // Flue, safety valve and feed connections out to both wall mains.
  tube([[0,1820,-430],[0,2560,-430],[0,2790,-430]],190,'3b3e3c',metal,16)
  for(const y of [2060,2480])tube([[0,y,-430],[0,y+46,-430]],206,iron,metal,16)
  tube([[0,2766,-430],[0,2798,-430]],270,'5c574b',metal,16)
  tube([[0,1900,300],[0,2120,300]],44,'7a5a38',metal,10);tube([[0,2120,300],[150,2120,300]],34,'7a5a38',metal,8)
  for(const s of [-1,1]){
    tube([[s*420,1780,-120],[s*420,2370,-120],[s*450,2400,-120],[s*3650,2400,-120]],58,s>0?'6d3a2b':'4d5a66',metal,10)
    for(const x of [900,1900,2900])tube([[s*x,2400,-120],[s*(x+44),2400,-120]],82,iron,metal,10)
    tube([[s*420,2060,-120],[s*420,2170,-120]],84,iron,metal,10);tube([[s*420,2110,-120],[s*420,2110,90]],19,edge,metal,7)
    tube(Array.from({length:13},(_,i)=>[s*420+sin(i*PI/6)*92,2110+cos(i*PI/6)*92,84]),12,red,metal,6)
    for(const a of [0,PI/2])beam([s*420-cos(a)*88,2110-sin(a)*88,84],[s*420+cos(a)*88,2110+sin(a)*88,84],14,10,red,metal)
  }
  // Coal spilled at the ash door.
  for(let i=0;i<34;i++){const x=-430+((i*197)%860),z=f+90+((i*83)%190),r=16+((i*7)%22);oval([x,r*.5,z],[r,r*.7,r*.85],i%4?'141416':'242528',fabric,5)}
})
// Basement-local. Lagged mains with torn cloth, hangers and a slim return.
asset('mains',()=>{
  for(const s of [-1,1]){
    const x=s*3730,y=2400,bare=s>0?[[-1900,-1300],[5600,6100]]:[[-3300,-2800],[2300,2800]]
    tube([[x,y,-5190],[x,y,8190]],70,'5e2f22',metal,10)
    let from=-5190
    for(const [a,b] of [...bare,[8190,8190]]){
      const n=ceil((a-from)/330),path=[],r=[]
      for(let i=0;i<=n;i++){path.push([x+4*sin(i*2),y+5*cos(i*3),from+(a-from)*i/n]);r.push(i===0||i===n?86:101+7*sin(i*1.7+s))}
      tube(path,r,tone('837a66',.85),fabric,10)
      for(let i=1;i<n;i++)tube([[path[i][0],path[i][1],path[i][2]-9],[path[i][0],path[i][1],path[i][2]+9]],r[i]+3,'4c4638',fabric,10)
      if(a<8000){
        for(let k=0;k<3;k++)face([[x-70+k*48,y-80,a-20],[x-30+k*48,y-84,a+10],[x-36+k*46,y-190-40*k%70,a+34],[x-62+k*46,y-160,a+22]],tone('837a66',.7),fabric)
        tube([[x,y,(a+b)/2-34],[x,y,(a+b)/2-6]],112,iron,metal,12);tube([[x,y,(a+b)/2+6],[x,y,(a+b)/2+34]],112,iron,metal,12)
        for(let i=0;i<6;i++)tube([[x+sin(i*PI/3)*92,y+cos(i*PI/3)*92,(a+b)/2-46],[x+sin(i*PI/3)*92,y+cos(i*PI/3)*92,(a+b)/2+46]],10,oxide,metal,6)
      }
      from=b
    }
    for(let z=-4600;z<8000;z+=1700){
      const hoop=[[0,-116],[82,-82],[116,0],[82,82],[0,116],[-82,82],[-116,0],[-82,-82]].map(([u,v])=>[x+u,y+v,z])
      for(const [i,p] of hoop.entries())beam(p,hoop[(i+1)%8],26,7,iron,metal)
      tube([[x,y+108,z],[x,2800,z]],9,iron,metal,5)
    }
    tube([[s*3920,2640,-5190],[s*3920,2640,8190]],24,'6b6a5d',metal,7)
  }
  // Lintel across the partitions and the joint between the two slabs.
  box([0,2712,4700],[7990,184,330],tone(concrete,.82),fabric)
  box([0,2742,3900],[7990,160,150],tone(concrete,.76),fabric)
  // Caged bulkhead fitting beneath the bulb that bursts.
  const l=[1000,2820,880]
  tube([l,add(l,[0,-46,0])],82,iron,metal,12)
  for(let i=0;i<6;i++){const a=i*PI/3;tube([add(l,[sin(a)*72,-40,cos(a)*72]),add(l,[sin(a)*70,-150,cos(a)*70]),add(l,[0,-196,0])],5,edge,metal,4)}
  tube([add(l,[0,0,-80]),add(l,[0,-14,-900])],12,dark,metal,5)
})
asset('stall',()=>{
  box([0,1000,12],[960,2000,24],'100e0c',wood)
  for(const s of [-1,1])box([s*462,1010,42],[72,2020,84],tone('6d5842',.62),wood)
  box([0,2016,42],[996,72,84],tone('6d5842',.62),wood)
  for(let i=0;i<7;i++)box([-363+i*121,975+(i*13%5)*4,46],[i===4?96:112,1910-(i*29%4)*16,22],tone(i%3?'7b6247':'6a5238',.6+.09*(i*5%4)),wood)
  for(const y of [360,1560])box([0,y,66],[840,96,22],tone('6d5842',.75),wood)
  beam([-370,400,66],[370,1520,66],92,20,tone('6d5842',.68),wood)
  for(const y of [360,1560]){box([-300,y,80],[300,38,8],iron,metal);tube([[-440,y-40,84],[-440,y+40,84]],13,iron,metal,7)}
  box([384,980,72],[170,40,10],iron,metal)
  tube([[414,950,84],[414,992,84],[430,1008,84],[446,992,84],[446,950,84]],6,edge,metal,6)
  box([430,914,84],[74,72,30],'5d5136',metal);tube([[430,910,98],[430,910,101]],8,dark,metal,6)
  box([0,1330,60],[150,120,5],bone,paper)
})
asset('shelves',()=>{
  for(const s of [-1,1])for(const z of [24,256])box([s*480,850,z],[42,1700,42],tone('6d5842',.6),wood)
  for(const [i,y] of [[0,180],[1,700],[2,1220],[3,1690]])for(let k=0;k<3;k++)box([0,y+(i*k%2)*3,46+k*94],[1000,24,88],tone('6d5842',.62+.09*((i+k)%3)),wood)
  const fills=['4c5426','6e2a17','8a7a3a','4c5426','3a2b1c']
  for(const [n,x] of [-390,-215,-40,150,330].entries())if(n!==3)jar(x,712,140+(n%2)*22,fills[n],n%2?'a98549':'8d8a80')
  for(const [n,x] of [-370,-190,250].entries())jar(x,1232,132+n*12,fills[(n+2)%5],'8d8a80')
  // Paint tins, a coil of hose and a rag on the lower boards.
  for(const [x,h,c] of [[-380,190,'76777a'],[-190,150,'39614e'],[40,190,'7b3a26']]){
    lathe(x,146,[[192,80],[196,84],[192+h,84],[196+h,88,edge],[200+h,80,edge]],c,metal,14)
    box([x+24,192+h*.6,230],[26,h*.7,3],bone,paper)
  }
  for(let k=0;k<4;k++)tube(Array.from({length:17},(_,i)=>[320+sin(i*PI/8)*(112-k*4),208+k*27,145+cos(i*PI/8)*(96-k*3)]),13,'1e211f',glass,6)
  box([90,1246,140],[190,28,170],'5b5148',fabric)
})
asset('bedframe',()=>{
  const at=(x,t,z=0)=>[x,30+t*1800,210-t*170+z]
  for(const s of [-1,1])tube([at(s*430,0),at(s*430,1)],19,'5c6260',metal,7)
  for(const t of [0,1])tube([at(-430,t),at(430,t)],19,'5c6260',metal,7)
  for(let i=1;i<9;i++)tube([at(-430+i*95.5,0,-4),at(-430+i*95.5,.5,-26),at(-430+i*95.5,1,-4)],4,i%3?edge:oxide,metal,4)
  for(let i=1;i<16;i++)tube([at(-430,i/16,-4),at(0,i/16,-24),at(430,i/16,-4)],4,i%4?edge:oxide,metal,4)
  for(const s of [-1,1])for(const t of [.04,.96])tube([at(s*430,t,-18),at(s*430,t,40)],25,iron,metal,8)
})
asset('rubble',()=>{
  for(let i=0;i<15;i++){
    const layer=i<9?0:i<13?1:2,x=[-330,-190,-40,110,250,-260,-110,40,190,-200,-60,80,150,-90,40][i],a=sin(i*3.1)*.7
    box([x,34+layer*62,110+((i*61)%130)-layer*12],[230,60,112],tone(i%4===1?'8b8375':'7a4231',.62+.09*(i%4)),fabric,[[cos(a),0,sin(a)],Y,[-sin(a),0,cos(a)]])
  }
  for(let i=0;i<26;i++){const r=12+(i*11%20);oval([-420+((i*173)%800),r*.4,60+((i*97)%250)],[r,r*.6,r*.9],i%3?'7d776a':'6b3b2c',fabric,5)}
})

// Meter cabinet of the landing: closed, or stripped of its door with the wiring exposed.
function meters(name,open){
  asset(name,()=>{
    const skin='5f706a',F=160
    for(const s of [-1,1])box([s*294,1475,F/2],[12,950,F],tone(skin,.85),metal)
    for(const y of [1006,1944])box([0,y,F/2],[600,12,F],tone(skin,.85),metal)
    box([0,1475,5],[590,940,10],tone(skin,.35),metal)
    for(const x of [-120,0,120]){
      tube([[x,1950,60],[x,2400,60],[x,2820,60]],13,tone(iron,.8),metal,7);tube([[x,1946,60],[x,1972,60]],22,edge,metal,8)
    }
    for(const y of [2140,2560])box([0,y,60],[320,24,34],tone(edge,.7),metal)
    if(!open){
      box([0,1475,F+4],[592,942,8],skin,metal)
      for(const s of [-1,1])box([s*278,1475,F+10],[10,900,6],tone(skin,1.25),metal)
      for(const y of [1034,1916])box([0,y,F+10],[566,10,6],tone(skin,1.25),metal)
      // Four little windows to read the meters through.
      for(const [i,x] of [-190,-64,64,190].entries()){
        box([x,1640,F+10],[92,76,6],tone(skin,.6),metal);box([x,1640,F+13],[74,58,4],i===2?'121413':'46524f',glass)
      }
      for(let i=0;i<5;i++)box([0,1180+i*30,F+9],[300,9,5],dark,metal)
      for(const y of [1220,1730])tube([[-296,y-38,F+6],[-296,y+38,F+6]],10,edge,metal,7)
      tube([[240,1480,F+8],[240,1480,F+16]],22,edge,metal,10);box([240,1480,F+17],[6,20,3],dark,metal)
      box([-10,1470,F+9],[210,130,2],tone(bone,.75),paper)
      for(let i=0;i<5;i++)box([-10-(i%3)*12,1510-i*20,F+11],[160-(i%3)*24,6,2],felt,paper)
      return
    }
    box([0,1700,30],[560,440,16],'3a2f22',wood)
    for(const [i,x] of [-204,-68,68,204].entries()){
      const y=1740
      box([x,y,70],[118,190,66],dark,fabric);box([x,y+22,106],[100,120,10],'26282a',fabric)
      box([x,y+42,112],[78,40,4],bone,paper);for(let k=0;k<5;k++)box([x-28+k*14,y+42,115],[10,22,2],k===4?red:dark,fabric)
      box([x,y,112],[78,10,4],zinc,metal);box([x-20+i*13,y,115],[8,10,2],red,metal)
      box([x,y-74,100],[104,40,14],'4a3324',fabric)
      // Porcelain fuses.
      for(const s of [-1,1]){
        tube([[x+s*30,1530,36],[x+s*30,1530,60],[x+s*30,1530,78]],[28,28,20],bone,glass,12)
        if(i!==1||s>0)tube([[x+s*30,1530,78],[x+s*30,1530,104]],[17,15],i===3?'2b1d12':dark,fabric,10)
        tube([[x+s*22,1650,98],[x+s*30,1610,120],[x+s*30,1570,92],[x+s*30,1556,60]],4,s>0?'8f2a1f':'35506b',fabric,5)
      }
    }
    for(const [i,x] of [-230,-150,-40,70,160,235].entries()){
      const c=['1d1d1c','8f2a1f','7b7a6c','35506b','1d1d1c','6f6233'][i]
      tube([[x,1502,60],[x+18*sin(i*2),1400,96],[x*.7+30*cos(i*3),1260,130+10*(i%3)],[x*.5+44*sin(i*1.7),1130,84],[x*.6,1012,40]],i%2?6:9,c,fabric,6)
    }
    // Two bare ends twisted by hand and taped over.
    tube([[-60,1330,120],[20,1290,170],[96,1322,150]],7,dark,fabric,6);tube([[14,1294,170],[18,1262,196]],10,'35506b',fabric,7)
    box([0,1022,70],[540,20,110],tone(felt,.6),fabric)
    for(const [x,z] of [[-180,90],[-120,60],[130,100]])box([x,1036,z],[40,8,26],bone,paper,[[.8,0,.6],Y,[-.6,0,.8]])
    // The door itself, left leaning below.
    const u=[1,0,0],q=[0,.978,-.208],n=[0,.208,.978],o=[20,455,150]
    box(o,[592,900,8],skin,metal,[u,q,n])
    for(const s of [-1,1])box(add(o,add([s*278,0,0],mul(n,6))),[10,860,6],tone(skin,1.25),metal,[u,q,n])
    for(let i=0;i<5;i++)box(add(o,add(mul(q,-260+i*30),mul(n,5))),[300,9,5],dark,metal,[u,q,n])
    for(const x of [-190,-64,64,190])box(add(o,add([x,0,0],add(mul(q,165),mul(n,5)))),[92,76,6],'0f100f',metal,[u,q,n])
  })
}
meters('meters',false);meters('meters_open',true)

// Inner skin of the street door. Origin: centre of the 1300 x 2100 leaf, front +Z at 30.
asset('street_door',()=>{
  const c='4b5b57',z=34
  box([0,0,z],[1296,2096,8],c,metal)
  for(const s of [-1,1]){box([s*626,0,z+10],[40,2090,14],tone(c,1.2),metal);box([0,s*1026,z+10],[1292,40,14],tone(c,1.2),metal)}
  for(const y of [330,-420])box([0,y,z+9],[1212,34,12],tone(c,1.1),metal)
  // Weld beads at the ribs.
  for(const y of [330,-420])for(const s of [-1,1])for(let i=0;i<4;i++)oval([s*602,y-12+i*8,z+14],[9,6,6],edge,metal,6)
  box([0,-800,z+7],[1200,400,6],tone(zinc,.75),metal)
  for(const [x,y] of [[-580,-625],[-200,-625],[200,-625],[580,-625],[-580,-975],[-200,-975],[200,-975],[580,-975]])tube([[x,y,z+8],[x,y,z+14]],[9,6],edge,metal,7)
  // Boot scuffs.
  for(let i=0;i<9;i++)beam([-420+i*103,-740-(i*53)%150,z+11],[-340+i*97,-770-(i*37)%140,z+11],7,2,'3f4746',fabric)
  // Welded pull handle and the magnet plate of the intercom lock.
  tube([[330,-170,z+4],[330,-170,z+58],[330,150,z+58],[330,150,z+4]],13,zinc,metal,8)
  box([500,930,z+24],[220,64,40],tone(zinc,.8),metal);for(const x of [420,580])tube([[x,930,z+44],[x,930,z+50]],10,dark,metal,8)
  // Coil spring that slams it.
  const coil=[];for(let i=0;i<=54;i++)coil.push([-560+i*9,840+13*sin(i*1.9),z+34+13*cos(i*1.9)])
  tube(coil,3.5,edge,metal,4)
  for(const x of [-574,-62])box([x,840,z+20],[30,46,36],iron,metal)
  // House rules under tape.
  box([-190,90,z+6],[300,400,3],tone(bone,.82),paper,[[.999,.035,0],[-.035,.999,0],Z])
  box([-196,244,z+9],[220,26,2],red,paper,[[.999,.035,0],[-.035,.999,0],Z])
  for(let i=0;i<11;i++)box([-192+(i%4===3?-46:0),196-i*24,z+9],[i%4===3?130:226,7,2],felt,paper,[[.999,.035,0],[-.035,.999,0],Z])
  for(const [x,y] of [[-330,280],[-46,290],[-336,-104],[-44,-96]])box([x,y,z+10],[66,24,2],'8d815c',paper,[[.75,.66,0],[-.66,.75,0],Z])
})

// Refuse room door: angle-iron frame, crossed ribs, a torn hasp. Same origin as the street door.
asset('service_door',()=>{
  const c='4c5650',z=34
  box([0,0,z],[1476,2096,8],c,metal)
  for(const s of [-1,1]){box([s*714,0,z+9],[44,2090,12],tone(c,1.2),metal);box([0,s*1024,z+9],[1472,44,12],tone(c,1.2),metal)}
  box([0,140,z+7],[1384,40,8],tone(c,1.12),metal)
  for(const s of [-1,1])beam([s*-670,176,z+7],[s*670,990,z+7],40,8,tone(c,1.1),metal)
  for(const x of [-690,-345,0,345,690])for(const y of [140,1024,-1024])tube([[x,y,z+10],[x,y,z+18]],[11,7],edge,metal,7)
  // Four bright gouges, higher than a hand would reach.
  for(let i=0;i<4;i++)for(let k=0;k<5;k++)
    mark([-250+i*46+k*34+6*sin(k*2+i),860-k*96,z+13],[-250+i*46+(k+1)*34+6*sin(k*2+2+i),860-(k+1)*96,z+13],9-k*1.2,'8e948f',metal)
  box([560,240,z+12],[170,46,8],zinc,metal);tube([[500,240,z+16],[500,240,z+40],[470,214,z+44]],7,edge,metal,6)
  box([420,206,z+16],[52,44,20],iron,metal,[[.8,-.6,0],[.6,.8,0],Z])
})
asset('service_sign',()=>{
  box([0,0,5],[760,170,10],'6f6a58',metal);box([0,0,11],[736,146,3],'25332f',metal)
  for(const x of [-350,350])tube([[x,0,12],[x,0,19]],[9,6],edge,metal,7)
  face([[-380,-85,13],[-250,-85,13],[-300,-52,13],[-368,-20,13],[-380,10,13]],'4a2a1b',metal)
  face([[380,85,13],[286,85,13],[320,60,13],[380,34,13]],'4a2a1b',metal)
})

// Concrete fallen from the underside of a flight. Surface at Y=0, hangs down, runs along Z.
asset('spall',()=>{
  const n=26,ring=(k,y,q=0)=>Array.from({length:n},(_,i)=>{
    const a=2*PI*i/n,r=k*(.86+.09*sin(i*1.3)+.05*sin(i*2.9))
    return [r*430*cos(a)+q,y,r*640*sin(a)]
  })
  bridge(ring(1.1,-1),ring(1.02,-13),tone(concrete,.72),fabric);bridge(ring(1.02,-13),ring(.93,-3),tone(concrete,.5),fabric)
  face(ring(.94,-3),'3d3831',fabric)
  for(let i=0;i<16;i++){const a=i*2.4,r=.2+.045*i;oval([r*390*cos(a),-4,r*580*sin(a)],[24+i%3*12,9,20+i%4*9],tone(concrete,.34+.07*(i%3)),fabric,6)}
  for(const [i,x] of [-230,-40,170].entries())tube([[x,-6,-520+i*40],[x+8,-19,-200],[x-6,-30-i*9,60],[x+4,-15,330],[x,-6,500-i*50]],8,'4a2a1b',metal,6)
  for(const z of [-310,-60,210])tube([[-330,-8,z],[0,-26,z+8],[310,-8,z-6]],6,'3d2418',metal,5)
  tube([[60,-14,300],[90,-90,340],[70,-150,390]],7,'4a2a1b',metal,5)
})
// Ceiling paint letting go. Same axes as the spall.
asset('flakes',()=>{
  for(let i=0;i<34;i++){
    const a=i*2.4,r=60+i*15,x=r*cos(a),z=r*.8*sin(a),s=34+(i*17)%56,t=i*1.9,drop=18+(i*23)%64
    const u=[cos(t)*s,0,sin(t)*s],w=[-sin(t)*s*.7,0,cos(t)*s*.7]
    const o=[x,-1,z],m=add(add(o,w),[0,-drop*.35,0]),e=add(add(o,mul(w,1.5)),[0,-drop,0])
    face([add(o,mul(u,-.6)),add(o,mul(u,.6)),add(m,mul(u,.5)),add(m,mul(u,-.45))],'a9a493',paper)
    face([add(m,mul(u,-.45)),add(m,mul(u,.5)),add(e,mul(u,.2)),add(e,mul(u,-.3))],'8d8877',paper)
    if(i%2)face([add(o,mul(u,-.9)),add(o,mul(u,.7)),add(o,mul(w,1.5)),add(o,mul(w,1.1))].map(p=>[p[0],-.8,p[2]]),'4f4a40',fabric)
  }
})
asset('chips',()=>{
  for(let i=0;i<30;i++){
    const a=i*2.4,r=40+i*13,s=12+(i*13)%30,t=i*1.7
    box([r*cos(a),3+(i%3),r*.8*sin(a)],[s*1.4,4,s],tone('a9a493',.7+.12*(i%3)),paper,[[cos(t),.1,sin(t)],Y,[-sin(t),0,cos(t)]])
  }
})

// Old pram. Length along X, wheels at Y=0.
asset('pram',()=>{
  const c='2e3440'
  const loop=(y,w,d,x=0)=>Array.from({length:18},(_,i)=>{
    const a=2*PI*i/18,q=t=>Math.sign(t)*Math.abs(t)**.6
    return [x+w*q(cos(a)),y,d*q(sin(a))]
  })
  const rows=[[330,250,120],[350,330,165],[430,385,190],[590,410,200],[604,416,206]]
  for(let i=1;i<rows.length;i++)bridge(loop(...rows[i-1]),loop(...rows[i]),tone(c,i===4?1.7:.85+.1*i),fabric)
  face(loop(...rows[0]),c,fabric);bridge(loop(600,404,194),loop(470,370,176),tone(c,.4),fabric);face(loop(470,370,176),'5a5344',fabric)
  // Folding hood, one rib bent, cloth split between the last two.
  const rib=(a,r)=>Array.from({length:11},(_,i)=>{const t=PI*i/10,k=r*Math.max(0,sin(t))**.45;return [170+k*cos(a),600+k*sin(a),-198*cos(t)]})
  const ribs=[.05,.5,.95,1.38,1.8].map((a,i)=>rib(a,i===3?300:318))
  for(let i=1;i<ribs.length;i++)if(i<4)bridge(ribs[i-1],ribs[i],tone(c,i%2?1:.8),fabric,false)
  else for(const k of [0,1,2,8,9])face([ribs[3][k],ribs[3][k+1],ribs[4][k+1],ribs[4][k]],tone(c,.9),fabric)
  for(const r of ribs)tube(r,4,edge,metal,4)
  for(const s of [-1,1]){
    tube([[-330,96,s*200],[-120,330,s*188],[150,330,s*188],[330,96,s*200]],9,zinc,metal,6)
    tube([[330,330,s*190],[430,560,s*196],[520,850,s*196]],8,zinc,metal,6)
    for(const x of [-330,330]){
      const w=[];for(let i=0;i<=16;i++)w.push([x+94*cos(PI*i/8),96+94*sin(PI*i/8),s*222])
      tube(w,10,dark,fabric,5)
      for(let i=0;i<5;i++)tube([[x-88*cos(PI*i/5),96-88*sin(PI*i/5),s*222],[x+88*cos(PI*i/5),96+88*sin(PI*i/5),s*222]],3,zinc,metal,4)
      tube([[x,96,s*206],[x,96,s*238]],16,edge,metal,7)
    }
  }
  for(const x of [-330,330])tube([[x,96,-206],[x,96,206]],8,iron,metal,6)
  tube([[520,850,-196],[528,862,0],[520,850,196]],13,dark,fabric,7)
  // Something is tucked in under the blanket.
  oval([-60,500,0],[250,64,130],'6a604c',fabric,12);oval([190,520,0],[70,58,62],'8b826a',fabric,10)
})

// Where he sleeps: under the cellar half-landing. Back wall at Z=0, X along it.
asset('lair',()=>{
  const bed=[-1520,0,960]
  // Striped mattress, sagging, with a dark stain.
  for(let i=0;i<9;i++){
    const x=bed[0]-380+i*95,h=k=>118+12*sin(i*1.7)-(k>0&&k<4&&i>2&&i<6?26:0)
    for(let k=0;k<5;k++)face([[x-47,h(k),110+k*350],[x+47,h(k),110+k*350],[x+47,h(k+1),110+(k+1)*350],[x-47,h(k+1),110+(k+1)*350]],i%2?'5a5648':'403f45',fabric)
  }
  for(const s of [-1,1])box([bed[0]+s*424,58,985],[14,116,1756],'4b483e',fabric)
  for(const z of [112,1858])box([bed[0],58,z],[850,116,14],'4b483e',fabric)
  // Flattened pillow and a blanket thrown back.
  oval([bed[0]-20,146,330],[270,44,170],'6f6a58',fabric,14)
  let last
  for(let i=0;i<=12;i++){
    const z=880+i*92,row=[]
    for(let k=0;k<=9;k++)row.push([bed[0]-440+k*102+30*sin(i*.9+k),134+34*Math.abs(sin(i*1.3+k*.9))+26*sin(k*1.9+i*.4)**2-(k===9?96:0),z+24*sin(k*1.4)])
    if(last)for(let k=0;k<9;k++)face([last[k],last[k+1],row[k+1],row[k]],(i%4===0||k%4===0)?'3a2a25':(i+k)%2?'34322f':'2c2b2b',fabric)
    last=row
  }
  // Tins, a burnt-down candle in a saucer, a spoon.
  for(const [x,z,r,h,c] of [[-900,220,42,96,'7b7f7a'],[-800,330,50,60,'6b4a34'],[-880,420,42,96,'74786f'],[-690,210,36,120,'5d625c']]){
    lathe(x,z,[[0,r],[h,r],[h+2,r-3],[h-14,r-5]],c,metal,12);lathe(x,z,[[h*.25,r+1],[h*.7,r+1]],tone(bone,.55),paper,12)
  }
  tube([[-810,20,520],[-800,20,520],[-690,20,600]],[42,30,34],'74786f',metal,10)
  lathe(-640,480,[[0,40],[6,74],[16,86],[12,60]],bone,glass,14);lathe(-640,480,[[8,34],[22,30],[48,20],[54,14]],'a59a78',fabric,9);tube([[-640,52,480],[-636,70,482]],2.5,dark,fabric,4)
  for(const [x,z,t] of [[-380,520,.3],[-250,760,-.5],[-560,900,1.1]])box([x,3,z],[390,3,280],tone('a59a78',.75),paper,[[cos(t),0,sin(t)],Y,[-sin(t),0,cos(t)]])
  // Keys from every flat in the house.
  for(let i=0;i<17;i++){
    const x=-640+(i%9)*106+((i/9|0)*48),y=1010-(i/9|0)*230-(i*31)%24,c=i%3?'8b7340':zinc,l=62+(i*17)%30,t=.12*sin(i*2.1)
    if(i===12)continue
    tube([[x,y+8,0],[x,y+8,26]],4,iron,metal,5)
    const o=[];for(let k=0;k<=10;k++)o.push([x+18*sin(PI*k/5),y-12+18*cos(PI*k/5),20]);tube(o,3.5,c,metal,4)
    tube([[x,y-30,18],[x+t*l,y-30-l,18]],5.5,c,metal,5);box([x+t*l+11,y-30-l+12,18],[20,18,5],c,metal);tube([[x,y-22,18],[x,y-40,18]],[17,15],c,metal,8)
    if(i%4===0)box([x+26,y-52,12],[42,30,2],bone,paper,[[.96,.28,0],[-.28,.96,0],Z])
  }
  // Snapshots with the heads cut out.
  for(const [i,[x,y]] of [[420,1040],[590,980],[770,1050],[500,800],[700,790],[930,900]].entries()){
    const t=.14*sin(i*2.6),u=[cos(t),sin(t),0],v=[-sin(t),cos(t),0],at=(a,b,z)=>add([x,y,z],add(mul(u,a),mul(v,b)))
    box(at(0,0,3),[132,168,2],tone(bone,.85),paper,[u,v,Z]);box(at(0,6,5),[112,136,2],'6a604c',paper,[u,v,Z])
    face([[-34,-62],[34,-62],[30,-14],[-30,-14]].map(([a,b])=>at(a,b,7)),i%2?'2f3236':'5a4038',paper)
    box(at(0,18,7),[34,40,2],dark,fabric,[u,v,Z]);tube([at(0,76,4),at(0,76,14)],4,red,metal,5)
  }
  // Days, or doors, or people.
  for(let g=0;g<7;g++){
    const x=1140+(g%4)*150,y=1060-(g/4|0)*190
    for(let i=0;i<4;i++)mark([x+i*24,y-60+(i*7)%9,2],[x+i*24+5,y+56,2],6,'aaa595',fabric)
    if(g<6)mark([x-14,y-34,3],[x+90,y+36,3],6,'aaa595',fabric)
  }
})

// Hand-drawn wall writing. Strokes on a 4 x 6 grid, each letter wobbles on its own.
const arc=(a,b,n=9)=>Array.from({length:n},(_,i)=>{const t=a+(b-a)*i/(n-1);return [2+2*cos(t),3+3*sin(t)]})
const glyphs={
  A:[[[0,0],[2,6],[4,0]],[[.8,2.1],[3.3,2.3]]],C:[arc(.8,5.5)],D:[[[0,0],[0,6],[2.4,5.4],[3.7,3],[2.4,.5],[0,0]]],'/':[[[0,-.6],[3,6.6]]],
  'Ц':[[[0,6],[0,0],[3.4,0],[3.4,6]],[[3.4,0],[4.3,0],[4.2,-1.4]]],'О':[arc(1.7,8.1,12)],
  'И':[[[0,6],[0,0],[3.8,6],[3.8,0]]],'Й':[[[0,6],[0,0],[3.8,6],[3.8,0]],[[1,7.4],[1.9,6.8],[2.9,7.5]]],
  'Ж':[[[2,6.2],[2,-.2]],[[0,6],[2,3],[4.2,6]],[[-.2,0],[2,3],[4,0]]],'В':[[[0,0],[0,6],[2.7,5.7],[3,4.4],[0,3.1]],[[0,3.1],[3.5,2.2],[3.1,.3],[0,0]]],
  'Н':[[[0,6],[0,0]],[[3.6,6.2],[3.6,-.2]],[[0,3],[3.6,3.2]]],'Е':[[[3.3,6.1],[0,6],[0,0],[3.6,.1]],[[0,3.1],[2.7,3.2]]],
  'С':[arc(.8,5.5)],'Т':[[[-.2,6],[4.1,6.1]],[[2,6],[1.9,-.2]]],'Л':[[[-.2,0],[.8,.9],[1.8,6],[3.8,6],[3.8,0]]],
  'Ы':[[[0,6],[0,0],[2,.2],[2.4,1.6],[0,3.1]],[[3.8,6.1],[3.8,-.1]]],'Ш':[[[0,6],[0,0],[4.4,0],[4.4,6]],[[2.2,6],[2.2,0]]]}
function scrawl(name,text,size,c,w){
  asset('scrawl_'+name,()=>{
    let x=-text.length*size*.44,k=0
    for(const ch of text){
      const j=q=>sin(++k*q+text.length)*size*.035,drop=j(3.1)*1.6,g=size/6*(1+.09*sin(k*2.3))
      for(const line of glyphs[ch]??[]){
        const pts=line.map(([a,b])=>[x+a*g*.86+j(1.7),(b-3)*g+drop+j(2.9),1])
        for(let i=1;i<pts.length;i++)for(const [o,q] of [[0,1],[w*.55,.5]])
          mark(add(pts[i-1],[o,-o*.6,0]),add(pts[i],[o,-o*.6,0]),w*q*(.8+.35*Math.abs(sin(++k))),c,fabric)
      }
      x+=size*(ch===' '?.5:ch==='Ш'||ch==='Ж'?1.02:.86)
    }
  })
}
scrawl('stairs','AC/DC',150,'232221',9);scrawl('second','ЦОЙ ЖИВ',190,'1f1f1e',13)
scrawl('third','НЕ СВЕТИ',170,'2a1512',14);scrawl('fourth','ОН СЛЫШИТ',120,'1f1f1e',7)
