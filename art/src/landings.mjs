// node art/src/landings.mjs. Stairwell trim and one set of belongings per floor.
// Props: front +Z, back plane at Z=0, base at Y=0. Trim: floor-local coordinates.
import {Y,Z,add,mul,tone,part,save,face,bridge,box,beam,tube,shell,oval,fabric,metal,glass,paper,wood} from './mesh.mjs'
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
