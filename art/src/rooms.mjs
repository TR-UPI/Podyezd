// node art/src/rooms.mjs. Trim and furniture for the three open flats.
// Furniture: front +Z, back plane at Z=0 (free-standing: centred), base at Y=0. Trim: flat-local coordinates.
import {X,Y,Z,add,mul,tone,part,save,face,bridge,box,beam,mark,tube,shell,oval,lathe,extrude,skirting,fabric,metal,glass,paper,wood} from './mesh.mjs'
const {PI,sin,cos,abs,sign}=Math
const bone='cfc4a4',white='c9c6b4',dark='1b1b1a',steel='8b9290',brass='a98549',oxide='7d4327',plank='94693f',deal='6b4128'
function asset(name,draw){
  part(name,[0,0,0],null,draw)
  save('art/models/room_'+name+'.glb')
}
// Cushion with rounded plan corners and soft edges.
function cushion(p,[w,h,d],c,m=fabric,axes=[X,Y,Z]){
  let last
  for(const [t,k] of [[-1,.88],[-.72,.97],[0,1],[.72,.97],[1,.86]]){
    const ring=Array.from({length:20},(_,i)=>{
      const a=2*PI*i/20,x=sign(cos(a))*abs(cos(a))**.45*w/2*k,z=sign(sin(a))*abs(sin(a))**.45*d/2*k
      return add(p,add(add(mul(axes[0],x),mul(axes[1],t*h/2)),mul(axes[2],z)))
    })
    if(last)bridge(last,ring,c,m)
    else face([...ring].reverse(),c,m)
    last=ring
  }
  face(last,c,m)
}

// Runs of [x or z, x or z] along each wall. Doors, partitions and wide openings are left out.
function trim(name,runs){
  asset('trim_'+name,()=>{
    for(const [a,b,out,low=true] of runs){
      if(low)skirting([a[0],0,a[1]],[b[0],0,b[1]],out)
      extrude([a[0],2820,a[1]],[b[0],2820,b[1]],out,[[0,0],[0,-62],[9,-68],[16,-52],[42,-22],[50,-12],[52,0]],tone(bone,.72),fabric)
    }
  })
}
const E=[-1,0,0],W=[1,0,0],S=[0,0,-1],N=[0,0,1]
const shellRuns=[[[4206,3894],[11194,3894],S],[[11194,3894],[11194,-3494],E]]
const doorSide=[[[4216,6],[4216,706],W],[[4216,2314],[4216,3894],W],[[4216,706],[4216,2314],W,false]]
trim('8',[...shellRuns,...doorSide,[[2246,-3494],[11194,-3494],N],[[2246,-3494],[2246,-240],W],
  [[4206,6],[6880,6],N],[[6886,-206],[6886,6],W],[[4110,-206],[6880,-206],S,false]])
trim('12',[...shellRuns,...doorSide,[[4306,-3494],[8044,-3494],N],[[8256,-3494],[11194,-3494],N],
  [[4306,-3494],[4306,-206],W],[[4206,6],[6516,6],N],[[6516,-206],[6516,6],W],[[4306,-206],[6516,-206],S],
  [[8044,-3494],[8044,1006],E],[[8256,-3494],[8256,1006],W],[[8044,1006],[8256,1006],N]])
trim('16',[...shellRuns,...doorSide,[[4306,-3494],[6630,-3494],N],[[6810,-3494],[11194,-3494],N],
  [[4306,-3494],[4306,0],W],[[6630,-3494],[6630,1580],E],[[6810,-3494],[6810,1580],W],[[6630,1586],[6810,1586],N]])

// Kitchen run. Units are [kind, from, to]; the solid block it replaces keeps its collider.
function kitchen(name,width,depth,units,front,top){
  asset('kitchen_'+name,()=>{
    const F=depth-24
    const handle=(x,y,w)=>{
      tube([[x-w/2,y,F+16],[x-w/2,y,F+42],[x+w/2,y,F+42],[x+w/2,y,F+16]],5,steel,metal,6)
    }
    const panel=(x,y,w,h,k)=>{
      box([x,y,F+9],[w-6,h-6,18],tone(front,k),fabric)
      box([x,y,F+19],[w-60,h-56,4],tone(front,k*.8),fabric)
      // Greasy chips where the hand goes.
      box([x+w*.32,y-h/2+14,F+19],[w*.16,13,3],tone(plank,.55),wood)
    }
    const worktop=(a,b)=>{
      box([(a+b)/2,880,depth/2+4],[b-a,36,depth+8],top,fabric)
      box([(a+b)/2,880,depth+9],[b-a,30,3],steel,metal)
    }
    for(const [kind,a,b] of units){
      const x=(a+b)/2,w=b-a
      if(kind==='stove'){
        box([x,455,F/2+10],[w-8,850,F-20],white,metal)
        for(const s of [-1,1])for(const z of [60,F-60])box([x+s*(w/2-40),18,z],[34,36,34],dark,metal)
        box([x,470,F+10],[w-30,430,22],white,metal)
        box([x,500,F+22],[w-150,190,4],'11100e',glass)
        for(const y of [402,598])box([x,y,F+22],[w-140,8,6],steel,metal)
        tube([[x-w/2+60,650,F+20],[x-w/2+60,650,F+52],[x+w/2-60,650,F+52],[x+w/2-60,650,F+20]],8,steel,metal,8)
        box([x,140,F+10],[w-30,150,22],tone(white,.86),metal)
        box([x,775,F+12],[w-16,104,28],tone(white,.8),metal)
        for(let i=0;i<5;i++){
          const k=x+(i-2)*(w*.17)
          tube([[k,778,F+26],[k,778,F+50]],[21,17],dark,fabric,10)
          box([k,785,F+51],[5,20,3],bone,fabric)
        }
        box([x,888,F/2+14],[w-6,12,F-8],'2b2c2a',metal)
        // Folded lid with a rust line along the hinge.
        box([x,1108,16],[w-14,424,14],tone(white,.93),metal)
        box([x,903,24],[w-20,10,10],oxide,metal)
        for(const dx of [-120,120])for(const z of [depth-330-125,depth-330+125]){
          const at=[x+dx,0,z]
          lathe(at[0],z,[[892,52],[899,50],[899,34],[905,32]],'171716',metal,12)
          for(const s of [-1,1]){
            beam([at[0]-104,908,z+s*36],[at[0]+104,908,z+s*36],8,7,dark,metal)
            beam([at[0]+s*36,908,z-104],[at[0]+s*36,908,z+104],8,7,dark,metal)
          }
          for(const s of [-1,1])for(const t of [-1,1])box([at[0]+s*98,900,z+t*36],[9,14,9],dark,metal)
        }
        // Burnt-on spill.
        lathe(x+20,depth-300,[[894,64,'20150d'],[896,58,'20150d']],'20150d',fabric,9)
        tube([[x+w/2-24,640,14],[x+w/2-24,1240,14],[x+w/2-24,1470,14]],11,'8d7a3c',metal,6)
        tube([[x+w/2-24,1240,14],[x+w/2-24,1240,52]],13,brass,metal,6)
        box([x+w/2-24,1240,58],[70,13,9],'8f2a1f',metal)
        continue
      }
      box([x,42,(F-60)/2],[w,84,F-60],dark,fabric)
      if(kind==='sink'){
        box([x,390,F/2],[w-4,620,F],tone(front,.45),fabric)
        for(const s of [-1,1])box([x+s*(w/2-8),780,F/2],[16,170,F],tone(front,.7),fabric)
        box([x,780,F-8],[w-6,166,16],tone(front,.7),fabric)
        // Pressed steel top with an open bowl.
        const rim=(l,y,r)=>Array.from({length:16},(_,i)=>{
          const t=2*PI*i/16+PI/16
          return [x+sign(cos(t))*abs(cos(t))**r*l[0],y,depth*.52+sign(sin(t))*abs(sin(t))**r*l[1]]
        })
        const W2=w/2,D2=depth*.32
        bridge(rim([W2-52,D2],902,.5),rim([W2-66,D2-12],893,.5),tone(steel,1.1),metal)
        bridge(rim([W2-66,D2-12],893,.5),rim([W2-84,D2-34],752,.55),steel,metal)
        bridge(rim([W2-84,D2-34],752,.55),rim([30,30],742,1),tone(steel,.8),metal)
        face(rim([30,30],742,1),dark,metal)
        for(const [cx,cz,sx,sz] of [[x-W2+26,depth/2,52,depth+8],[x+W2-26,depth/2,52,depth+8],
          [x,(depth*.52-D2)/2,w-100,depth*.52-D2],[x,(depth*.52+D2+depth+6)/2,w-100,depth*.48+6-D2]])
          box([cx,894,cz],[sx,12,sz],steel,metal)
        bridge(rim([W2-50,D2+2],900,.32),rim([W2-50,D2+2],900,.5),steel,metal)
        // Unwashed plates and a spoon.
        for(const [y,r] of [[760,86],[771,83],[783,85]])lathe(x-30,depth*.52+8,[[y,r*.55],[y+3,r*.6],[y+13,r],[y+15,r]],tone(bone,.85),glass,14)
        tube([[x-60,798,depth*.52+30],[x+20,800,depth*.52-20],[x+76,842,depth*.52-46]],5,steel,metal,5)
        // Wall mixer, cross handles, a drip stain below it.
        tube([[x-76,1090,8],[x-76,1090,56],[x+76,1090,56],[x+76,1090,8]],13,steel,metal,8)
        tube([[x,1090,56],[x,1128,66],[x,1140,120],[x,1128,depth*.44],[x,1086,depth*.47]],10,steel,metal,8)
        for(const s of [-1,1]){
          tube([[x+s*76,1090,56],[x+s*76,1090,96]],[15,11],steel,metal,8)
          for(const q of [[24,0,0],[0,24,0]])beam(add([x+s*76,1090,98],mul(q,-1)),add([x+s*76,1090,98],q),11,11,s>0?'35506b':'8f2a1f',fabric)
        }
        panel(x-w/4,430,w/2,680,.95);panel(x+w/4,430,w/2,680,1)
        handle(x-46,700,54);handle(x+46,700,54)
        continue
      }
      box([x,473,F/2],[w-4,778,F],tone(front,.45),fabric)
      worktop(a,b)
      if(kind==='drawers'){
        for(let i=0;i<4;i++){
          panel(x,778-i*194,w,190,.92+.05*((i*3)%4));handle(x,796-i*194,120)
        }
      }else{
        const n=w>560?2:1
        for(let i=0;i<n;i++){
          const cx=a+w*(i+.5)/n
          panel(cx,473,w/n,770,.93+.07*i);handle(cx+(n>1?(i?-1:1)*(w/n/2-56):w/2-70),800,54)
        }
      }
    }
    // Glazed tiles to 1500, some lost to the bare adhesive.
    const n=Math.floor(width/151),x0=-(n-1)*75.5
    box([0,1204,2],[n*151,604,4],'57534a',fabric)
    for(let i=0;i<n;i++)for(let j=0;j<4;j++){
      const r=(i*37+j*61+width)%29
      if(r===4||r===17)continue
      const c=(i+j)%2?'a9aa98':'52736f'
      box([x0+i*151,978+j*151,7],[147,147,7],tone(c,.82+.012*r),glass)
    }
  })
}
kitchen('8',2420,680,[['base',-1210,-640],['sink',-636,-40],['stove',-30,480],['drawers',486,840],['base',840,1210]],'9c9468','4a3526')
kitchen('12',2380,924,[['base',-1190,-640],['stove',-630,-120],['sink',-110,490],['drawers',494,1190]],'6d8b86','59452f')

asset('wallshelf',()=>{
  box([0,0,105],[1500,22,210],plank,wood);box([0,300,105],[1500,20,210],plank,wood)
  for(const x of [-742,0,742])box([x,150,104],[18,322,206],tone(plank,.8),wood)
  // Enamel tins with lids, a jar of matches, a salt box.
  const tins=[[-640,72,150,'4f2621'],[-478,64,128,'5a3a2a'],[-336,56,108,'665433'],[-214,48,92,'36463a']]
  for(const [x,r,h,c] of tins){
    lathe(x,112,[[11,r],[11+h,r],[13+h,r+4],[21+h,r+3],[25+h,r*.6]],c,metal,14)
    lathe(x,112,[[30+h*.35,r+1],[30+h*.62,r+1]],bone,paper,14)
    lathe(x,112,[[23+h,9],[36+h,11],[40+h,7]],dark,fabric,8)
  }
  for(const [i,x] of [110,238,362].entries()){
    lathe(x,108,[[11,46],[120,46],[138,36],[146,36]],['7f7a4a','6b2f1d','9b9a80'][i],glass,12)
    lathe(x,108,[[146,39],[160,39]],steel,metal,12)
  }
  box([560,72,104],[190,122,120],tone(plank,.62),wood);box([560,137,110],[198,12,132],tone(plank,.75),wood)
  for(let i=0;i<6;i++)lathe(-600+i*92,118,[[310,30],[316,34],[388,42],[391,42]],i%3?'b9b7a4':'5e7f8a',glass,12)
  for(let i=0;i<5;i++)lathe(320,118,[[312+i*13,70],[316+i*13,78],[326+i*13,122]],tone(bone,.78+.05*(i%3)),glass,14)
  // Rag on a nail.
  bridge([[600,300,214],[660,296,219],[720,300,214]],[[590,110,222],[655,92,231],[735,124,221]],'7b5a4a',fabric,false)
})

asset('bed',()=>{
  const iron='5d655f'
  for(const [z,h] of [[1248,1010],[-1248,760]]){
    tube([[-556,0,z],[-556,h-70,z],[-530,h-18,z],[-470,h,z],[470,h,z],[530,h-18,z],[556,h-70,z],[556,0,z]],17,iron,metal,8)
    tube([[-556,390,z],[556,390,z]],11,iron,metal,6)
    for(let i=-4;i<=4;i++)tube([[i*110,390,z],[i*110,h-8,z]],6,iron,metal,5)
    for(const x of [-556,556])lathe(x,z,[[0,24],[20,24],[30,18]],dark,fabric,8)
    for(const x of [-300,300])lathe(x,z,[[h+6,12],[h+20,21],[h+38,21],[h+52,8]],brass,metal,9)
  }
  for(const x of [-540,540])box([x,330,0],[36,44,2480],iron,metal)
  for(let i=0;i<16;i++)tube([[-530,338,-1160+i*155],[530,338,-1160+i*155]],4,'777d75',metal,4)
  cushion([0,455,0],[1090,190,2440],'8c8570')
  // Ticking stripes show on the edge below the blanket.
  for(let i=0;i<24;i++)box([550,455,-1130+i*98],[4,104,16],'5a3d3a',fabric)
  for(let i=0;i<24;i++)box([-550,455,-1130+i*98],[4,104,16],'5a3d3a',fabric)
  let last
  for(let i=0;i<=22;i++){
    const z=-1215+i*82,sag=14*sin(i*1.9),low=330+26*sin(i*1.3)+18*sin(i*2.9)
    const row=[[-574,low],[-572-sag*.5,480],[-560,566],[-505,598],[-250,588+sag*.3],[0,582],[250,588-sag*.3],[505,598],[560,566],[572+sag*.5,480],[574,low+12]].map(([x,y])=>[x,y,z])
    if(last)for(let k=0;k<row.length-1;k++)
      face([last[k],last[k+1],row[k+1],row[k]],tone(k%2?'4c2a27':'5f3a2e',i%4===3?1.5:i%2?.86:1),fabric)
    last=row
  }
  // Turned-back sheet.
  extrude([-560,0,600],[560,0,600],[0,0,1],[[0,590],[0,604],[130,606],[130,588]],'b3ae9c',fabric)
  cushion([-14,640,930],[800,135,470],'a9a391',fabric,[[.997,0,.07],[-.02,.97,-.24],[-.07,.24,.97]])
})

asset('table',()=>{
  const c=tone(deal,1.05)
  for(let i=0;i<5;i++)box([-492+i*246,783,0],[244,34,1098],tone(deal,.92+.06*((i*3)%4)),wood)
  for(const s of [-1,1]){
    box([s*560,714,0],[24,104,960],c,wood);box([0,714,s*490],[1100,104,24],c,wood)
    for(const t of [-1,1]){
      const x=s*560,z=t*490
      box([x,700,z],[72,134,72],c,wood)
      lathe(x,z,[[0,20],[26,27],[60,22],[330,30],[560,36],[590,26],[606,36],[634,36]],c,wood,10)
    }
  }
  box([0,714,506],[520,82,12],tone(deal,1.25),wood)
  tube([[0,714,512],[0,714,528],[0,714,540]],[8,8,15],brass,metal,9)
  // Suitcase and a tied bundle of papers pushed underneath.
  box([-150,112,40],[640,200,430],'5a3522',fabric)
  for(const x of [-440,140])for(const z of [-150,232])box([x,112,z],[70,206,60],tone('5a3522',.6),fabric)
  box([-150,128,40],[646,8,436],steel,metal)
  for(const x of [-330,30])box([x,128,258],[52,46,8],brass,metal)
  tube([[-220,132,256],[-214,132,290],[-86,132,290],[-80,132,256]],9,dark,fabric,6)
  for(let i=0;i<9;i++)box([360+4*sin(i*2.1),16+i*22,60+5*cos(i*1.7)],[250,20,330],tone(i%3?'9b927a':'857b63',.85+.04*(i%4)),paper)
  for(const x of [300,420])box([x,102,60],[6,208,346],'6f5f43',fabric)
})

asset('rack',()=>{
  box([0,1740,12],[1000,120,24],deal,wood);box([0,1905,120],[1040,20,230],tone(deal,1.1),wood)
  for(const x of [-440,440])beam([x,1720,20],[x,1895,200],20,18,deal,wood)
  for(const x of [-400,-200,0,200,400]){
    tube([[x,1740,24],[x,1732,64],[x,1752,88],[x,1776,92]],7,brass,metal,6);lathe(x,92,[[1770,7],[1778,12],[1788,6]],brass,metal,7)
  }
  // Heavy overcoat with a fur collar.
  const coat='3b3a34'
  shell([[-200,560,140,232,92],[-200,900,136,214,90],[-200,1220,134,196,88],[-200,1500,132,204,84],[-200,1640,122,176,66],[-200,1712,108,84,44]],coat,fabric,16,([x,y,z],t)=>[x,y,Math.max(16,z+9*sin(t*5)*(y<1300?1:.2))])
  for(const s of [-1,1])tube([[-200+s*150,1630,124],[-200+s*226,1440,132],[-200+s*244,1180,140],[-200+s*236,1010,146]],[58,62,56,54],tone(coat,.9),fabric,9)
  shell([[-200,1590,140,118,86],[-200,1650,136,136,92],[-200,1716,122,104,68]],'2a211a',fabric,14)
  for(let i=0;i<5;i++)tube([[-190,1500-i*170,222+(i>2?6:0)],[-190,1500-i*170,234+(i>2?6:0)]],13,dark,glass,8)
  for(const s of [-1,1])box([-200+s*120,1080,222],[120,16,14],tone(coat,.7),fabric)
  // String bag with an empty bottle and a checked scarf.
  let last
  for(let i=0;i<=14;i++){
    const y=1770-i*62,row=[360,400,440].map((x,k)=>[x+6*sin(i*.9+k),y,96+10*cos(i*1.1+k)])
    if(last)bridge(last,row,tone(i%3?'6d2c26':'a08c62',.95),fabric,false)
    last=row
  }
  for(let i=0;i<7;i++){
    const a=PI*i/7
    tube([[200,1740,96],[200+66*cos(a),1500,96+60*sin(a)],[200+92*cos(a),1390,96+78*sin(a)],[200,1300,100],[200-92*cos(a),1390,96-70*sin(a)],[200-66*cos(a),1500,96-54*sin(a)],[200,1740,96]],2.5,'7d7a4c',fabric,3)
  }
  lathe(200,96,[[1312,36],[1440,36],[1490,14],[1560,14]],'3d5236',glass,10)
  // Fur hat and a folded cap on top.
  shell([[-260,1915,130,122,98],[-260,1960,130,132,106],[-260,2030,130,122,98],[-260,2064,130,70,56]],'33271d',fabric,14)
  shell([[-260,1918,130,136,110],[-260,1968,130,138,112]],'463628',fabric,14)
  shell([[170,1915,130,118,92],[170,1950,130,124,96],[170,1978,126,90,70]],'4a4b45',fabric,12);box([170,1922,236],[150,8,70],'2d2e2a',fabric)
})

asset('hallstand',()=>{
  // Tarnished mirror.
  box([0,1420,12],[620,960,24],deal,wood)
  box([0,1420,26],[540,880,4],'56656a',glass)
  for(const x of [-296,296])box([x,1420,24],[34,968,30],tone(deal,1.2),wood)
  for(const y of [944,1896])box([0,y,24],[626,34,30],tone(deal,1.2),wood)
  for(const [x,y,r] of [[-226,1038,42],[-196,1012,30],[232,1792,38],[214,1826,26],[238,1010,24]])
    tube([[x,y,28],[x,y,30]],r,'2f322f',fabric,9)
  // Low shoe shelf.
  for(const y of [70,290])box([0,y,145],[700,18,270],plank,wood)
  for(const x of [-344,344])box([x,160,145],[18,320,280],tone(plank,.8),wood)
  box([0,322,148],[720,20,290],tone(plank,1.1),wood)
  const shoe=(x,y,c,h,k=0)=>{
    box([x,y+7,150],[84,14,248],dark,fabric)
    shell([[x,y+14,196,40,74],[x,y+46,190,38,66],[x,y+64,170,30,48]],c,fabric,12)
    shell([[x+k,y+14,80,38,50],[x+k,y+70,80,37,48],[x+k*2,y+h,76,40,50]],c,fabric,12)
    lathe(x+k*2,76,[[y+h-2,30],[y+h+1,28]],dark,fabric,10)
  }
  for(const s of [-1,1]){shoe(-190+s*50,79,'2c2119',150);shoe(170+s*50,79,'4a2b1c',110)}
  for(const s of [-1,1])shoe(-150+s*54,332,'262724',250,s*5)
  // Brush, polish tin and keys.
  box([110,344,120],[150,24,50],plank,wood);box([110,362,120],[140,14,44],dark,fabric)
  lathe(240,170,[[332,40],[352,40],[354,37]],'8f2a1f',metal,14)
})

asset('clock',()=>{
  const at=z=>Array.from({length:20},(_,i)=>[cos(PI*i/10),sin(PI*i/10),z])
  const ring=(r,z)=>at(z).map(([x,y])=>[x*r,y*r,z])
  bridge(ring(150,0),ring(156,30),'3a2418',wood);bridge(ring(156,30),ring(134,46),'52331f',wood)
  bridge(ring(134,46),ring(128,34),brass,metal);face(ring(130,34),bone,paper)
  for(let i=0;i<12;i++){
    const a=PI*i/6,u=[sin(a),cos(a),0]
    beam(add(mul(u,i%3?106:96),[0,0,36]),add(mul(u,118),[0,0,36]),i%3?4:8,2,dark,fabric)
  }
  // Stopped at ten past three.
  for(const [a,l,w] of [[1.66,68,9],[1.05,100,6]])beam([-14*sin(a),-14*cos(a),39],[l*sin(a),l*cos(a),39],w,2,dark,metal)
  tube([[0,0,36],[0,0,44]],8,brass,metal,8)
})

asset('switch',()=>{
  tube([[0,0,0],[0,0,9],[0,0,24],[0,0,28]],[44,44,38,30],'b9ae8c',fabric,16)
  box([0,4,31],[18,34,12],dark,fabric,[X,[0,.94,.34],[0,-.34,.94]])
  for(const s of [-1,1])tube([[s*8,40,8],[s*8,700,8],[s*8,1310,8]],4,tone(bone,.55),fabric,5)
  for(const y of [230,620,1010])tube([[0,y,0],[0,y,16]],[14,10],'d5d2c4',glass,8)
})
asset('socket',()=>{
  tube([[0,0,0],[0,0,10],[0,0,26],[0,0,30]],[44,44,40,33],'2a241e',fabric,16)
  for(const s of [-1,1])tube([[s*11,0,30],[s*11,0,31.5]],4,'0a0a09',fabric,8)
  // Scorch mark above.
  tube([[4,62,1],[4,62,2]],30,'4a3f30',fabric,9)
})

// Window dressing around the existing glass pane: 1850 x 1540, centred at 1650 above the floor.
// deep: a table may stand under the sill, so it and the right-hand curtain can be shortened.
function curtains(name,cloth,deep=330,rest=600){
  asset('window_'+name,()=>{
    const paint='bdb8a3',at=95
    const bar=(x,y,w,h,z=at,d=60,k=1)=>box([x,y,z],[w,h,d],tone(paint,k),fabric)
    for(const x of [-930,930])bar(x,1650,84,1624)
    for(const y of [872,2428])bar(0,y,1944,84)
    bar(-300,1650,70,1560);bar(-610,1990,560,60)
    // Inner sashes with a shadow line and flaking lower rails.
    for(const [x,y,w,h] of [[-613,1420,540,1040],[-613,2210,540,350],[312,1650,1130,1480]]){
      for(const s of [-1,1]){
        bar(x+s*(w/2-24),y,46,h,at+26,30,.93);bar(x,y+s*(h/2-24),w,46,at+26,30,.93)
        bar(x+s*(w/2-50),y,7,h-90,at+22,24,.45);bar(x,y+s*(h/2-50),w-90,7,at+22,24,.45)
      }
    }
    for(const [x,w] of [[-700,160],[-480,60],[120,210],[640,120]])bar(x,925,w,18,at+42,3,.5)
    for(const [x,y] of [[-370,1400],[-370,2210],[-226,1500]]){
      box([x,y,at+46],[24,88,8],brass,metal);tube([[x,y+8,at+48],[x,y+8,at+72],[x,y-66,at+76]],7,brass,metal,6)
    }
    // Cotton wool and paper tape for the winter.
    box([-613,890,at+50],[520,16,18],'cfccc0',fabric);box([-300,1650,at+34],[34,1440,3],'aea58a',paper)
    box([0,826,20+deep/2],[2120,40,deep],tone(paint,1.04),fabric);box([0,802,10+deep],[2120,14,12],tone(paint,.7),fabric)
    for(const x of [-880,880])beam([x,800,deep-30],[x,690,30],28,20,tone(paint,.7),fabric)
    // Cast iron radiator, chipped to the primer on its ribs.
    const iron='9c9885'
    for(let i=0;i<7;i++){
      const x=-520+i*94
      for(const z of [82,168])tube([[x,150,z],[x,190,z],[x,620,z],[x,660,z]],[24,30,30,24],tone(iron,.9+.05*(i%3)),metal,8)
      for(const y of [168,642])tube([[x-47,y,125],[x-40,y,125],[x+40,y,125],[x+47,y,125]],[24,36,36,24],tone(iron,.85),metal,8)
      box([x,405,125],[16,440,88],tone(iron,.62),metal)
      if(i%3===1)box([x,300+i*40,200],[20,44,3],oxide,metal)
    }
    for(const y of [168,642]){
      tube([[-567,y,125],[-700,y,125],[-960,y,70]],14,tone(iron,.8),metal,8)
    }
    tube([[-960,0,70],[-960,900,70],[-960,2820,70]],19,tone(iron,.8),metal,8)
    tube([[-655,642,125],[-655,692,125]],[9,9],steel,metal,6);tube([[-655,692,125],[-655,708,125]],26,'8f2a1f',metal,8)
    // Sagging wire rail, rings and gathered cloth.
    tube([[-1180,2560,40],[-1180,2560,200],[-600,2550,200],[0,2543,200],[600,2550,200],[1100,2560,200],[1100,2560,40]],8,steel,metal,6)
    for(const [a,b,low,n] of [[-1090,-560,560,26],[610,860,rest,14]]){
      let last
      for(let i=0;i<=n;i++){
        const t=i/n,x=a+(b-a)*t,fold=sin(t*n*1.25)*30+sin(t*n*.5)*9
        const col=[[2536,.45],[2380,.8],[1800,1],[1200,1.1],[low+16*sin(i*1.1),1.2]].map(([y,k])=>[x+(y<1500?9*sin(i*.7):0),y,206+fold*k+(y<1500?8:0)])
        if(last)bridge(last,col,tone(cloth,i%5===2?1.45:fold>12?1.05:fold<-12?.6:.82),fabric,false)
        last=col
      }
      for(let i=0;i<=n;i+=3){const x=a+(b-a)*i/n;tube([[x,2528,204],[x,2552,200],[x,2562,200]],[5,7,4],brass,metal,5)}
    }
  })
}
curtains('8','6b5a3a');curtains('12','5d4a44',165,868);curtains('16','4c5647')

// Low sideboard. Fronts are [kind, from, to], the top stays level with the block it replaces.
function sideboard(name,w,h,d,fronts,stock,spread){
  asset(name,()=>{
    const F=d-22,foot=h>700?120:70
    box([0,h-14,d/2],[w,28,d],tone(stock,1.18),wood);box([0,h-16,d+1],[w,20,3],tone(stock,.7),wood)
    box([0,(h-28+foot)/2,F/2+6],[w-30,h-28-foot,F-12],tone(stock,.5),wood)
    for(const s of [-1,1])for(const z of [70,F-50])tube([[s*(w/2-90),foot,z],[s*(w/2-62),0,z+(z>200?14:-14)]],[24,14],tone(stock,.7),wood,8)
    box([0,foot+12,F],[w-34,24,16],tone(stock,.85),wood)
    for(const [kind,a,b] of fronts){
      const y0=foot+30,y1=h-36,n=kind==='drawers'?3:1
      for(let i=0;i<n;i++){
        const x=(a+b)/2,ph=(y1-y0)/n,y=y0+ph*(i+.5),q=b-a
        box([x,y,F+9],[q-7,ph-7,18],tone(stock,.94+.09*((i+a/100|0)&1)),wood)
        for(const s of [-1,1]){
          box([x+s*(q/2-34),y,F+20],[7,ph-62,6],tone(stock,1.5),wood);box([x,y+s*(ph/2-34),F+20],[q-62,7,6],tone(stock,1.5),wood)
        }
        if(kind==='drawers')tube([[x-44,y,F+18],[x-44,y-6,F+38],[x+44,y-6,F+38],[x+44,y,F+18]],5,brass,metal,6)
        else{
          const k=x+(kind==='left'?1:-1)*(q/2-58)
          box([k,y+40,F+20],[20,56,3],brass,metal);tube([[k,y+48,F+20],[k,y+48,F+40]],[8,13],brass,metal,9)
          box([k,y+24,F+22],[4,12,2],dark,fabric)
        }
      }
    }
    // Water rings and a cigarette burn in the lacquer.
    for(const [x,z,r] of [[w*.31,d*.62,44],[w*.36,d*.5,40]])
      bridge(...[r,r-6].map(q=>Array.from({length:14},(_,i)=>[x+q*cos(PI*i/7),h+.8,z+q*sin(PI*i/7)])),tone(stock,2),fabric)
    if(spread){
      box([-500,h+3,500],[470,6,560],tone(bone,.8),paper,[[.995,0,.1],Y,[-.1,0,.995]])
      box([-520,h+7,300],[380,2,34],'8f2a1f',paper,[[.995,0,.1],Y,[-.1,0,.995]])
      for(let i=0;i<12;i++)box([-500-i*2.6+(i%4?0:-90),h+7,346+i*32],[i%4?380:190,2,7],'575143',paper,[[.995,0,.1],Y,[-.1,0,.995]])
      tube([[-420,h+12,420],[-330,h+12,470]],4,'35506b',fabric,6)
    }
  })
}
sideboard('sideboard_8',1770,800,940,[['left',-860,-250],['drawers',-250,250],['right',250,860]],'5a3322',true)
sideboard('sideboard_16',1770,800,940,[['left',-860,0],['right',0,860]],'4b2f22',true)
sideboard('tvstand',1660,620,820,[['left',-806,-270],['drawers',-270,270],['right',270,806]],'63402a',false)

asset('sofa',()=>{
  const cloth='6a5a34',trimc='4a3322'
  box([0,190,500],[2560,150,900],tone(cloth,.55),fabric)
  box([0,120,936],[2560,60,24],trimc,wood)
  for(const x of [-1220,0,1220])for(const z of [90,900])tube([[x,95,z],[x,0,z]],[30,20],trimc,wood,8)
  // Three seats, the middle one sat through, with piping along the front.
  for(const [i,x] of [-846,0,846].entries()){
    const y=i===1?328:346
    cushion([x,y,560],[848,170,800],tone(cloth,.95+.06*(i%2)),fabric,[X,[0,.997,-.04],[0,.04,.997]])
    tube([[x-392,y+62,936],[x,y+(i===1?48:60),950],[x+392,y+62,936]],8,tone(cloth,.6),fabric,6)
    cushion([x,660,206],[846,520,210],tone(cloth,i===2?.9:1),fabric,[X,[0,.978,-.2],[0,.2,.978]])
    for(const dx of [-210,0,210])for(const dy of [-90,90]){
      const at=[x+dx,660+dy*.98,316-dy*.2]
      tube([at,add(at,[0,3,12])],[24,12],tone(cloth,.42),fabric,8)
    }
  }
  // Split seam with the foam showing.
  face([[-1010,428,820],[-930,440,700],[-900,441,640],[-930,436,800],[-980,424,900]],'b39a4c',fabric)
  for(const s of [-1,1]){
    const x=s*1318
    box([x,330,500],[70,470,900],tone(cloth,.72),fabric)
    extrude([x,0,60],[x,0,960],X,[[-62,560],[-70,585],[-50,606],[50,606],[70,585],[62,560]],trimc,wood)
    box([x,300,955],[84,540,22],trimc,wood)
  }
  // Embroidered pillow and a knitted throw over the back.
  cushion([-1010,585,420],[440,150,420],'6d2c26',fabric,[[.96,.26,0],[-.2,.75,.63],[.16,-.6,.78]])
  let last
  for(let i=0;i<=10;i++){
    const x=420+i*72,w=10*sin(i*1.7)
    const row=[[x+w,300+30*sin(i*2.1),14],[x,900,44],[x,946,90],[x,944,176],[x-w,760,344],[x,556+34*sin(i*1.3),392]]
    if(last)for(let k=0;k<5;k++)face([last[k],last[k+1],row[k+1],row[k]],['4f4a38','40302b','333d3a'][(i+k)%3],fabric)
    last=row
  }
})

// Wall units over the sink. One has lost its door.
asset('cupboards',()=>{
  const f='9c9468',D=430
  for(const [i,x] of [-640,0,640].entries()){
    for(const s of [-1,1])box([x+s*311,335,D/2],[18,670,D],tone(f,.7),fabric)
    for(const y of [9,661])box([x,y,D/2],[620,18,D],tone(f,.7),fabric)
    box([x,335,6],[620,660,12],tone(f,.5),fabric)
    if(i===2){
      box([x,330,D/2],[604,14,D-20],tone(f,.8),fabric)
      for(const y of [120,540])box([x+298,y,D+4],[14,46,10],steel,metal)
      for(let k=0;k<6;k++)lathe(x-150,230,[[18+k*14,60],[22+k*14,66],[32+k*14,118]],tone(bone,.75+.06*(k%3)),glass,14)
      for(const [q,r] of [[60,46],[170,46]])lathe(x+q,240,[[18,r*.7],[24,r*.8],[110,r],[112,r-3]],q>100?'5e7f8a':bone,glass,12)
      lathe(x-140,220,[[337,96],[350,104],[470,104],[474,98]],'3f5a78',metal,16);lathe(x-140,220,[[474,100],[486,96],[494,30],[512,22]],'3f5a78',metal,14)
      for(const [q,c] of [[60,'8f2a1f'],[160,'a98549'],[236,'4d6b52']])lathe(x+q,230,[[337,40],[470,40],[474,43],[488,43]],c,metal,12)
      continue
    }
    for(const s of [-1,1]){
      const cx=x+s*154
      box([cx,335,D+9],[300,652,18],tone(f,.93+.08*(s>0)),fabric);box([cx,335,D+19],[236,588,4],tone(f,.78),fabric)
      tube([[cx-s*112,70,D+16],[cx-s*112,70,D+40],[cx-s*112,130,D+40],[cx-s*112,130,D+16]],5,steel,metal,6)
      box([cx-s*110,28,D+19],[52,22,3],tone(plank,.5),wood)
    }
  }
  box([0,684,D/2],[1950,28,D+30],tone(plank,.7),wood)
  // Dusty boxes and a coil on top.
  box([-700,758,220],[360,120,280],'7d6a4a',paper);box([-700,820,220],[366,6,60],'a59a78',paper)
  for(let i=0;i<4;i++)lathe(300,220,[[700+i*16,96],[708+i*16,104],[715+i*16,96]],dark,fabric,14)
})

// "Stenka": deep base, set-back shelves, crystal nobody drinks from.
asset('stenka',()=>{
  const v='5b3020',D=752,U=440
  box([0,46,(D-60)/2],[2440,92,D-60],dark,fabric);box([0,430,D/2-14],[2490,680,D-28],tone(v,.5),wood)
  box([0,784,D/2],[2500,30,D],tone(v,1.25),wood)
  for(let i=0;i<4;i++){
    const x=-930+i*620
    box([x,430,D-16],[610,664,20],tone(v,.95+.09*(i%2)),wood)
    for(const s of [-1,1]){box([x+s*262,430,D-3],[10,560,8],tone(v,1.7),wood);box([x,430+s*286,D-3],[534,10,8],tone(v,1.7),wood)}
    const k=x+(i%2?-1:1)*230
    tube([[k,480,D-6],[k,480,D+14],[k,560,D+14],[k,560,D-6]],7,brass,metal,6)
  }
  box([0,1490,10],[2490,1390,20],tone(v,.42),wood)
  for(const x of [-1240,-415,415,1240])box([x,1490,U/2],[24,1390,U],v,wood)
  for(const y of [1200,1640,2168])box([0,y,U/2],[2500,24,U],tone(v,1.1),wood)
  box([0,2140,U-4],[2500,36,12],tone(v,1.5),wood)
  // Library with a gap where one volume is missing.
  const spines=['6b2b22','3f5a55','44403a','4f3126','3d3f58','7b6a3c','2f4a3a']
  for(const [y,n,seed] of [[1212,17,2],[1652,15,5]]){
    let x=-1205
    for(let i=0;i<n;i++){
      const w=34+((i*seed*7)%5)*5,h=230+((i*seed*5)%6)*17,d=180+((i*3)%4)*14
      if(i===9){x+=58;continue}
      const lean=i===10?.2:0,u=[cos(lean),-sin(lean),0],q=[sin(lean),cos(lean),0],p=[x+w/2+lean*110,y+h/2,150+d/2]
      box(p,[w-3,h,d],spines[(i*seed)%7],fabric,[u,q,Z]);box(add(p,mul(q,h/2-3)),[w-9,8,d-10],bone,paper,[u,q,Z])
      for(const t of [.3,-.33])box(add(add(p,mul(q,h*t)),[0,0,d/2]),[w-6,i%3?5:14,3],brass,metal,[u,q,Z])
      x+=w+lean*250
    }
  }
  // Goblets, a decanter and the good plates.
  for(let r=0;r<2;r++)for(let i=0;i<6;i++){
    const x=-340+i*136,z=210+r*95+(i%2)*14
    if(r&&i===3)continue
    lathe(x,z,[[1652,34],[1656,32],[1662,7],[1732,6],[1742,16],[1766,40],[1822,46],[1850,42]],r?'93a8a4':'7d918e',glass,10)
  }
  for(const [i,x] of [-280,-20,240].entries()){
    const at=[x,1326,96],n=[0,.24,.97]
    tube([at,add(at,mul(n,8)),add(at,mul(n,16))],[78,112,114],i===1?'5d6870':tone(bone,.62),glass,18)
    tube([add(at,mul(n,17)),add(at,mul(n,18))],[74,74],i===1?tone(bone,.6):'2c3750',glass,18)
  }
  lathe(330,280,[[1212,60],[1300,66],[1330,30],[1420,20],[1440,30]],'8aa39c',glass,10);lathe(330,280,[[1440,14],[1462,26],[1486,4]],'8aa39c',glass,8)
  // Right: porcelain fish, matryoshkas and a framed photo turned to the wall.
  for(const [x,k] of [[560,1],[690,.8],[800,.62],[890,.46]]){
    lathe(x,250,[[1212,46*k],[1212+20*k,60*k],[1212+90*k,64*k],[1212+130*k,42*k],[1212+175*k,46*k],[1212+215*k,34*k],[1212+232*k,6]],'44241f',fabric,12)
    lathe(x,250+3,[[1212+30*k,61*k],[1212+86*k,65*k]],'5c4d30',fabric,12)
    oval([x,1212+170*k,250+34*k],[30*k,34*k,14*k],'857661')
  }
  box([1080,1330,210],[190,236,14],tone(v,.8),wood,[X,[0,.97,-.22],[0,.22,.97]]);box([1080,1328,222],[150,196,6],tone(plank,.5),paper,[X,[0,.97,-.22],[0,.22,.97]])
  box([820,1890,230],[640,440,20],tone(v,1.1),wood)
  for(const s of [-1,1])box([820+s*200,1890,U-8],[396,456,18],tone(v,1.05+.08*s),wood)
  for(const s of [-1,1])tube([[820+s*36,1860,U+2],[820+s*36,1860,U+26]],[8,14],brass,metal,9)
  // On the ledge: cut-glass bowl and dried flowers.
  lathe(-120,600,[[800,60],[806,56],[830,50],[880,120],[886,122]],'8fa5a0',glass,12)
  lathe(900,610,[[800,46],[880,60],[960,36],[1000,42]],'4a5a78',glass,12)
  for(let i=0;i<9;i++){
    const a=i*2.4,r=60+i*9,tip=[900+r*cos(a),1170+18*(i%4),610+r*.7*sin(a)]
    tube([[900,990,610],[900+r*.4*cos(a),1090,610+r*.3*sin(a)],tip],3,'5a5230',fabric,4);tube([tip,add(tip,[0,34,0])],[14,8],i%2?'6d4a34':'7d6a3c',fabric,6)
  }
})

// A mirror veiled for a death in the house. The cloth has slipped off one lower corner.
asset('mirror',()=>{
  const w='3b2619'
  box([0,0,10],[600,880,20],tone(w,.6),wood);box([0,0,22],[500,780,4],'4d5a5a',glass)
  for(const s of [-1,1]){
    box([s*276,0,26],[52,884,34],w,wood);box([0,s*416,26],[604,52,34],w,wood)
    box([s*254,0,40],[8,790,8],tone(w,1.7),wood);box([0,s*394,40],[516,8,8],tone(w,1.7),wood)
  }
  let last
  for(let i=0;i<=22;i++){
    const t=i/22,x=-338+676*t,fold=sin(i*1.35)*11+sin(i*.62)*8
    const low=-470+(t>.55?(t-.55)*760:0)+14*sin(i*.9)
    const row=[[x*.97,428,8],[x*.98,462+3*sin(i*1.9),26],[x,440,60]]
    for(let k=1;k<=5;k++)row.push([x+k*1.6*sin(i*.8),440+(low-440)*k/5,64+fold*(.35+k*.17)])
    if(last)for(let k=0;k<row.length-1;k++)face([last[k],last[k+1],row[k+1],row[k]],tone('26252a',fold>6?1.35:fold<-6?.55:.9),fabric)
    last=row
  }
})

// Family photograph. Four people came out on it, and only three of them have faces.
asset('portrait',()=>{
  const tilt=.03,u=[cos(tilt),sin(tilt),0],v=[-sin(tilt),cos(tilt),0],at=(x,y,z)=>add(add(mul(u,x),mul(v,y)),[0,0,z])
  const put=(x,y,z,w,h,d,c,m)=>box(at(x,y,z),[w,h,d],c,m,[u,v,Z])
  let z=20
  const plate=(pts,c)=>face(pts.map(([x,y])=>at(x,y,z)),c,paper)
  const ring=(x,y,rx,ry)=>Array.from({length:16},(_,i)=>[x+rx*cos(PI*i/8),y+ry*sin(PI*i/8)])
  put(0,0,8,590,470,16,'1c1613',wood)
  for(const s of [-1,1]){
    put(s*283,0,20,34,474,28,'33221a',wood);put(0,s*222,20,598,34,28,'33221a',wood)
    put(s*263,0,28,6,412,8,brass,metal);put(0,s*202,28,530,6,8,brass,metal)
  }
  put(0,0,17,532,410,2,'9c9076',paper);put(0,0,18,486,364,2,'6f6652',paper)
  // Studio curtain.
  for(let i=0;i<9;i++)plate([[-236+i*54,-182],[-212+i*54,-182],[-215+i*54,182],[-233+i*54,182]],i%2?'83785f':'776d56')
  z=21.5
  plate([[-243,-182],[243,-182],[243,-150],[-243,-138]],'4a4234')
  // The tall one stands behind and has moved during the exposure.
  z=23
  plate([[-62,-182],[66,-182],[72,44],[56,84],[18,98],[-14,98],[-52,84],[-66,44]],'1b1a19')
  plate([[-12,90],[14,90],[12,122],[-10,122]],'1f1e1c');plate(ring(1,138,25,38),'2a2723')
  z=24.5
  plate(ring(6,139,20,33),'1b1a19')
  for(const s of [-1,1])for(const d of [0,9])mark(at(s*(22+d),92-d*.4,z),at(s*(60+d*.6),62-d,z),3.5,'8c846e',paper)
  // Parents, then the child in front.
  const person=(x,y,k,coat,collar,hair,long)=>{
    const q=(a,b)=>[x+a*k,y+b*k]
    if(long)plate([q(-46,46),q(-50,-6),q(-40,-46),q(40,-46),q(50,-6),q(46,46),q(22,62),q(-22,62)],hair)
    z+=1.5
    plate([[x-86*k,-182],[x+86*k,-182],q(84,-104),q(60,-72),q(20,-58),q(-20,-58),q(-60,-72),q(-84,-104)],coat)
    z+=1.5
    plate([q(-22,-58),q(0,-96),q(22,-58)],collar);plate([q(-13,-66),q(13,-66),q(12,-28),q(-12,-28)],'76694f')
    z+=1.5
    plate(ring(x,y,33*k,42*k),'8b7e62')
    z+=1.5
    plate([q(-35,16),q(-30,36),q(-12,50),q(14,50),q(31,35),q(35,16),q(22,31),q(-16,34)],hair)
    for(const s of [-1,1]){
      mark(at(...q(s*13-5,2),z),at(...q(s*13+5,2),z),6*k,'241f1a',paper)
      mark(at(...q(s*10,-21),z),at(...q(0,-24),z),4*k,'4a3027',paper)
    }
    z-=4.5
  }
  z=26;person(-138,30,1,'3e342d','857a60','231b15',true)
  z=26;person(140,46,1.04,'2e2c28','94896c','1d1916',false)
  z=32.5;person(2,-66,.8,'7c735c','4f3a2c','2b2119',false)
  // His hands: on both parents and on the child.
  z=39.5
  for(const s of [-1,1]){
    mark(at(s*64,58,z-13),at(s*92,-22,z-13),25,'1f1e1c',paper)
    for(let i=0;i<4;i++)mark(at(s*(86+i*8),-24,z),at(s*(94+i*9),-60-(i%2)*9,z),5,'8a806a',paper)
  }
  for(let i=0;i<4;i++)mark(at(-52+i*8,-112,z),at(-44+i*8,-152-(i%3)*7,z),5,'8a806a',paper)
  tube([at(0,235,8),at(0,275,6)],3,steel,metal,5)
})

// Fringed cloth shade. Origin on the ceiling. One panel has torn off its wire.
asset('lampshade',()=>{
  const c='5a3020'
  lathe(0,0,[[-26,12],[-20,46],[0,50]],'4a3a2c',wood,10)
  tube([[0,-20,0],[2,-200,1],[0,-392,0]],6,dark,fabric,5);tube([[0,-380,0],[0,-440,0],[0,-470,0]],[14,22,20],brass,metal,8)
  const at=(i,r,y)=>[r*cos(PI*i/6),y,r*sin(PI*i/6)]
  for(let i=0;i<12;i++){
    const rows=[[70,-400],[118,-418],[196,-500],[226,-584],[222,-606]]
    for(let k=0;k<4;k++){
      if(i===7&&k>1)continue
      const [a,b]=rows[k],[p,q]=rows[k+1]
      face([at(i,a,b),at(i+1,a,b),at(i+1,p,q),at(i,p,q)],tone(c,(i%2?.86:1.05)*(k===3?.6:1)),fabric)
    }
    tube(rows.map(([a,b])=>at(i,a+1,b)),3,tone(c,.45),metal,4)
    if(i!==7)for(const t of [.12,.37,.62,.87]){
      const p=at(i+t,219,-604),l=46+((i*7+t*40|0)%3)*7
      tube([p,add(p,[0,-l,0])],5,tone('8a6a3c',.75),fabric,4)
    }
  }
  face([at(7,196,-500),at(8,196,-500),[150*cos(PI*7.7/6),-690,150*sin(PI*7.7/6)],[190*cos(PI*7.1/6),-664,190*sin(PI*7.1/6)]],tone(c,.7),fabric)
  oval([0,-505,0],[31,40,31],'d8bd8a',fabric,10)
})
// Enamel dish with a wire guard for the refuse room. Hangs around the glowing glass of service.tscn.
asset('lampdish',()=>{
  const c='2f423c'
  tube([[0,164,0],[0,-330,0]],8,'4d5550',metal,6);lathe(0,0,[[140,12],[146,42],[164,46]],'4d5550',metal,10)
  lathe(0,0,[[-452,208],[-440,204],[-400,120],[-366,54],[-326,40],[-318,20]],c,metal,18)
  for(let i=0;i<18;i++){const p=(r,y,k)=>[r*cos(PI*k/9),y,r*sin(PI*k/9)];face([p(198,-451,i),p(198,-451,i+1),p(46,-374,i+1),p(46,-374,i)],'b9b49f',fabric)}
  for(let i=0;i<4;i++){const a=PI*i/4;tube([[62*cos(a),-430,62*sin(a)],[76*cos(a),-505,76*sin(a)],[0,-552,0],[-76*cos(a),-505,-76*sin(a)],[-62*cos(a),-430,-62*sin(a)]],3.5,steel,metal,4)}
})

// What a removed picture leaves: a nail, dust along the top edge, and the picture itself facing the wall.
asset('absent',()=>{
  for(let i=0;i<9;i++)mark([-380+i*92,283,2.5],[-330+i*92+(i*31)%40,283,2.5],4+i%3,'6b604a',fabric)
  tube([[0,250,0],[2,254,34]],[4,3],steel,metal,6);tube([[2,254,34],[2,254,37]],7,steel,metal,7)
  const n=[0,.21,.978],q=[0,.978,-.21],o=[430,-650,96]
  const put=(x,y,z,w,h,d,c,m)=>box(add(o,add([x,0,0],add(mul(q,y),mul(n,z)))),[w,h,d],c,m,[X,q,n])
  put(0,0,0,560,400,10,'6d5a3e',wood)
  for(const s of [-1,1]){put(s*268,0,-2,28,404,22,'33221a',wood);put(0,s*190,-2,564,28,22,'33221a',wood)}
  put(0,40,7,480,3,3,steel,metal);put(-90,-40,6,150,70,2,'8d846c',paper);put(160,70,6,4,250,2,tone('6d5a3e',.5),wood)
})

// Pencil marks of a growing child. The last two are far above any child.
asset('growth',()=>{
  const pencil='2c2a27'
  for(const [i,y] of [742,828,905,972,1046,1121,1178,1236,1893,2262].entries()){
    const w=i>7?210:120+(i*37)%50,d=(i*5)%9-4
    mark([-w/2,y-d,1.5],[w/2,y+d,1.5],i>7?13:9,pencil,fabric)
    for(let k=0;k<(i>7?0:3);k++)mark([w/2+22+k*17,y-13,1.5],[w/2+22+k*17+(k-1)*5,y+15,1.5],7,pencil,fabric)
  }
  for(let i=0;i<7;i++)mark([-30+i*9,1250+i*88,1.5],[-26+i*8,1306+i*88,1.5],7,pencil,fabric)
})
