// Run node art/src/resident.mjs from Play. Character faces -Z.
import {part,save,face,bridge,shell,oval,tube,box,beam,tone,skin,metal,eye,glass,paper,fabric} from './mesh.mjs'
const {sin,cos,PI,abs,max,min,exp,sqrt}=Math
const sides=[-1,1],navy='262d3c',blue='394458',pale='ada389',rust='793f31',hair='292425'
const flesh='988879',hand='96816b',lip='693e3b',black='151419'
const bump=(x,a,w)=>exp(-(((x-a)/w)**2))
const lens=(x,y,a,b,w,h)=>bump(x,a,w)*bump(y,b,h)
function faceMesh(){
  // Each section includes the temples and back of the skull. The mouth uses
  // paired rim loops that open into a dark recessed strip during the lunge.
  const sections=[
    [1659,17,29,-199,.83],[1667,43,55,-194,1],[1682,64,82,-179,1],
    [1701,77,85,-173,.98],[1714,83,91,-170,.96],[1725,85,97,-166,.94],
    [1731,86,98,-165,.94],[1736,86,98,-165,.93],
    [1739,86,98,-165,0],[1744,86,98,-165,0],[1749,87,98,-164,0],
    [1755,89,99,-161,0],[1765,91,101,-157,0],[1776,97,101,-152,0],
    [1786,103,104,-149,0],[1798,107,106,-147,0],[1807,108,107,-146,0],
    [1816,108,109,-145,0],[1823,108,109,-145,0],[1832,108,110,-145,0],
    [1843,109,111,-145,0],[1853,110,112,-144,0],[1864,110,113,-143,0],
    [1875,110,113,-143,0],[1896,106,110,-142,0],[1920,92,98,-140,0],
    [1949,68,69,-140,0],[1961,12,15,-140,0]]
  const count=76
  let last
  for(const [row,[h,w,d,z0,weight]] of sections.entries()){
    const ring=Array.from({length:count},(_,i)=>{
      const t=i*PI*2/count,f=cos(t),x=-sin(t)*w,b=abs(x)
      let y=h,z=z0-f*d,k=.92,color=flesh,jaw=weight
      if(f>0){
        const socket=lens(b,y,44,1821+x*.036,35,23)
        const brow=lens(b,y,43,1841+b*.08,41,12)
        const bone=lens(b,y,66,1792,26,15)
        const hollow=lens(b,y,69,1757,22,29)
        const under=lens(b,y,47,1804,36,10)
        const bridge=lens(b,y,0,1808,15,42)
        const nose=lens(b,y,0,1782,17,16)
        const fold=lens(b,y,22+max(0,1779-y)*.56,1756,5.6,29)
        const muzzle=lens(b,y,0,1749,46,25)
        const corner=lens(b,y,43,1737,7,13)
        z+=22*socket-17*brow-14*bone+19*hollow-31*bridge-28*nose+6*fold-9*muzzle+7*corner
        k=1.0-1.22*socket-.53*under+.11*brow+.17*bone-.55*hollow-.63*fold-.59*corner
        k*=1-.55*bump(y,1870,18)
        if(y<1770 && b<78){
          const span=max(0,1-(b/46)**2)
          const beard=min(1,max(0,(1752-y+b*.35)/21))
          k*=1-.52*beard
          if(beard>.5)color='776d60'
          y+=(x*.062-b*b*.0024)*bump(h,1739,19)
          if(row>=5 && row<=10 && span>0){
            z-=span*[2,10,2,2,9,0][row-5]
            if(row>=6&&row<=9){color=lip;k=.55+span*.49}
            if(row===7||row===8)y+=(row===7?-1:1)*span*(1.26+.9*sin(.16*x))
          }
          if(row>=5&&row<=10)jaw=weight*span+(1-span)*(10-row)/5
        }
        if(row===8 && b<45)jaw=0
        if(row===7 && b<45)jaw=.97-.37*(b/46)**2
        if(row>=5&&row<=10 && b>44)jaw=(10-row)/5
      }else jaw=weight*.18
      const p=[x+1.7*sin(h*.06),y,z,jaw*max(.05,f)]
      return {p,c:tone(color,max(.024,k)*(.94+.09*cos(i*13.7+h)))}
    })
    if(last)for(let i=0;i<count;i++){
      const j=(i+1)%count,v=[last[i],last[j],ring[j],ring[i]]
      const throat=row===8 && abs(v[0].p[0]+v[1].p[0])<88 && v[0].p[2]<-200
      if(throat){
        const inside=[v[0],v[1],v[2],v[3]].map(({p:[x,y,z,w]},j)=>[x,y+(j<2?1:-1),z+16,w])
        for(const e of [0,2]){
          face([v[e].p,v[e+1].p,inside[e+1],inside[e]],'34171a',skin)
        }
        for(const [a,b] of [[0,3],[1,2]]){
          if(abs(v[a].p[0])>39)face([v[a].p,v[b].p,inside[b],inside[a]],'190f10',skin)
        }
        face(inside,'100a0c',skin)
      }else face(v.map(a=>a.p),i=>v[i].c,skin)
    }
    last=ring
  }
  for(const s of sides){
    for(let j=0;j<22;j++){
      const a=j*.095, x=s*sin(a)*108,z=-139+cos(a)*110
      tube([[x,1878,z],[x*1.035,1832+sin(j*25)*17,z+5],[x*.98,1771+sin(j*15)*29,z+11]],[11,8,.6],j%4?hair:'514942',fabric,4)
    }
    // Folded ear, sideburn, under-eye bag and broken arch of the brow.
    oval([s*105,1796,-138],[17,39,21],'805e51',skin)
    oval([s*114,1798,-153],[8,23,8],'412f2b',skin,7)
    tube([[s*107,1774,-158],[s*119,1801,-161],[s*115,1822,-155],[s*104,1827,-148]],[2,4,4,2],flesh,skin)
    shell([[s*101,1804,-167,6,9],[s*106,1833,-161,7,20],[s*106,1883,-147,11,38]],hair,fabric,7)
    const y=1820+s*2
    const orbit=(u,v,z)=>[s*(44+u),y+v,-241+.41*u+z]
    const path=a=>a.map(p=>orbit(...p))
    tube(path([[-31,14,-22],[-16,19,-25],[3,20,-22],[21,21,-19],[43,12,-10]]),[1,3,4,3,1],hair,skin)
    tube(path([[-28,-6,-12],[-14,-16,-10],[4,-20,-8],[22,-16,-6],[32,-11,-4]]),[.6,1.4,1.7,1.4,.4],'55403d',skin)
    // The whites are a curved sliver inset into the socket, under heavy lids.
    const curve=(u,v,d)=>orbit(u,v,d+u*u*.014)
    let top=[],bottom=[],mid=[]
    for(let i=-5;i<=5;i++){
      const u=i*4.6,p=1-(i/5)**2,tilt=u*.066
      top.push(curve(u,tilt+(.5+p*(5+s)),-10))
      mid.push(curve(u,tilt,-10-p*2))
      bottom.push(curve(u,tilt-(.5+p*4),-10))
    }
    bridge(bottom,mid,'6c6351',eye,false);bridge(mid,top,'483938',eye,false)
    tube(top,[1,2,3,3,4,4,4,3,3,2,1],'241816',skin,5)
    tube(bottom,2,'332420',skin,5)
    oval(orbit(-1,.5,-12.5),[6,5.3,2.3],'19161a',eye,8)
    oval(orbit(-2.5,2,-15),[1.5,1.4,1],'e2dfc5',eye,6)
    oval([s*15,1778,-277],[11,9,12],'936958',skin)
    oval([s*12,1773,-289],[6,3,4],'251718',skin,8)
    tube([[s*24,1774,-266],[s*30,1764,-255],[s*38,1750,-245]],[.8,1.6,.3],'533a33',skin,4)
  }
  for(let i=-4;i<=4;i++){
    if(i===-2 || i===4)continue
    const x=i*8.7
    box([x,1738+x*.055-x*x*.002,-266+x*x*.018],[7.6,12+sin(i*14)*3,6],i===2?'795b41':'baa27c',paper)
  }
  // Soft crown with a bent peak and stitched panel seams.
  shell([[0,1861,-137,117,124],[0,1872,-135,123,131],[2,1923,-124,122,133],
    [6,1955,-118,102,110],[7,1978,-119,58,66],[6,1983,-120,17,21]],'343435',fabric,16,
    ([x,y,z],t,k)=>[x+3*sin(t*5+k),y+x*.051+3*cos(3*t),z])
  shell([[0,1859,-140,117,126],[0,1864,-140,122,132],[0,1884,-140,122,131,'46433e'],[0,1888,-140,119,129]],'242427',fabric,18,([x,y,z])=>[x,y+x*.05,z])
  const brim=d=>Array.from({length:17},(_,i)=>{
    const u=(i-8)/8
    return [116*u,1872+6*u-24*u*u-d*8,-169-sqrt(1-u*u)*(83+98*d)-8*d]
  })
  const edge=brim(1)
  bridge(brim(0),edge,'393a39',fabric,false)
  bridge(edge,edge.map(([x,y,z])=>[x,y-6,z+1]),'211f20',fabric,false)
  tube(edge,1.6,'6d6457',fabric,4)
  for(const s of sides)tube([[65*s,1886+3*s,-249],[65*s,1924,-236],[52*s,1961,-215],[10*s,1984,-128]],2,'514e46',fabric,5)
  oval([7,1984,-120],[13,5,13],hair,fabric,8)
}

function bottle(x,z){
  shell([[x,396,z,40,40],[x,401,z,47,47],[x,411,z,48,48],[x,566,z,48,48],
    [x,593,z,44,44],[x,615,z,30,30],[x,626,z,21,21],[x,713,z,17,17],
    [x,718,z,21,21],[x,730,z,21,21]],'34472b',glass)
  shell([[x,435,z,49,49],[x,443,z,49,49,'964734'],[x,516,z,49,49],[x,523,z,49,49,'884632']],'ac995f',paper)
  oval([x,484,z-48],[28,23,3],'763b2e',paper)
  box([x,484,z-52],[41,5,1],'ccb880',paper)
  tube([[x,726,z],[x,737,z]],22,'977348',metal,12)
}
part('Pelvis',[0,990,0],null,()=>shell([[0,877,0,163,119],[0,955,0,201,156],[0,1060,0,183,137]],navy))
part('Spine',[0,1040,0],'Pelvis',()=>{
  // The chevrons follow the same cross sections as the jacket.
  const rows=[[958,186,149,-6],[970,206,163,-8],[1011,210,162,-10],[1028,231,176,-14],
    [1056,222,171,-17],[1086,234,186,-25],[1162,236,191,-34],[1256,212,176,-23],
    [1360,218,161,-8],[1444,237,154,-1],[1516,269,142,3],[1552,240,132,2],[1594,126,102,-19]]
  const section=(i,t)=>{
    const [y,w,d,z]=rows[i]
    const f=sin(5*t+i*.8)*.025+cos(9*t-i)*.019
    return [sin(t)*w*(1+f),y+sin(t*3+i)*7, z-cos(t)*d*(1+f)]
  }
  const colors=[navy,'1d2531',navy,'435066',navy,blue,'3e4857','344052',blue,blue,blue,navy,navy]
  let prev
  for(let i=0;i<rows.length;i++){
    const ring=Array.from({length:24},(_,j)=>section(i,-PI*j/12))
    if(prev)bridge(prev,ring,colors[i])
    else face([...ring].reverse(),navy)
    prev=ring
  }
  face(prev,navy)
  function onChest(j,y,depth=6){
    let i=1
    while(i<rows.length-1&&rows[i][0]<y)i++
    const t=j*PI/12,a=section(i-1,t),b=section(i,t)
    const f=(y-a[1])/(b[1]-a[1])
    return [a[0]+(b[0]-a[0])*f+depth*sin(t),y,a[2]+(b[2]-a[2])*f-depth*cos(t)]
  }
  for(const s of sides){
    const trim=y=>Array.from({length:6},(_,j)=>onChest(s*j,y+29*j,8))
    bridge(trim(1356),trim(1393),rust,fabric,false)
    bridge(trim(1395),trim(1409),pale,fabric,false)
    tube([onChest(2*s,1064,7),onChest(2.6*s,1112,12),onChest(3*s,1173,10)],[9,10,7],navy)
    tube([onChest(2*s,1064,11),onChest(2.6*s,1112,16),onChest(3*s,1173,14)],2.5,'867862',metal)
  }
  shell([[0,1533,-33,90,92],[0,1648,-65,76,83],[0,1749,-108,67,76]],'695447',skin)
  shell([[0,1551,-20,157,135],[0,1622,-39,135,123],[0,1634,-45,137,122,'505665'],[0,1644,-46,130,118]],navy)
  const zip=rows.slice(1,11).map(([y])=>onChest(0,y,10))
  zip.push([0,1560,-163],[0,1622,-169])
  tube(zip,9,'21232a')
  tube(zip.map(([x,y,z])=>[x,y,z-7]),3.8,'ac9b78',metal,5)
  box([1,1602,-182],[16,41,6],'948570',metal)
  box([1,1595,-186],[7,15,3],navy)
})
for(const s of sides){
  const k=s<0?'L':'R',x=112*s
  part('Thigh'+k,[x,955,0],'Pelvis',()=>{
    shell([[x,475,-15,78,84],[x,532,-18,88,97],[x,575,-14,84,93],[x,735,1,99,118],[x,951,0,109,144]],navy)
    tube([[x+s*86,535,-13],[x+s*99,735,1],[x+s*108,952,0]],7,pale,fabric,5)
  })
  part('Shin'+k,[x,525,-14],'Thigh'+k,()=>{
    shell([[x,70,0,54,61],[x,146,3,58,66],[x,156,4,62,69,'615648'],[x,189,7,61,69],[x,231,5,55,67]],'938572',fabric,10)
    shell([[x,190,9,65,74],[x,211,9,72,79],[x,220,10,85,90,'374151'],[x,244,8,77,81],
      [x,265,12,84,90,'374151'],[x,302,11,72,80],[x,379,4,81,87],[x,474,-9,77,86],[x,566,-12,79,85]],navy,fabric,10,
      ([a,y,z],t,i)=>[a,y+sin(t*2+i)*9,z])
    tube([[x+s*76,211,1],[x+s*83,246,4],[x+s*72,302,3],[x+s*80,379,0],[x+s*78,524,-13]],7,pale,fabric,5)
  })
  part('Foot'+k,[x,95,0],'Shin'+k,()=>{
    shell([[x,3,-64,77,153],[x,14,-64,84,163],[x,24,-64,84,163,'5f594e'],[x,36,-64,81,161]],black)
    shell([[x,29,-64,69,146],[x,57,-69,71,145],[x,76,-74,67,122],[x,105,-23,57,89]],'938572')
    shell([[x,31,-99,85,70],[x,78,-101,81,70],[x,110,-96,61,61]],'242924')
    for(let i=-1;i<=1;i++)box([x,111,-93+i*21],[93,4,10],i?'6c6c60':'948972')
  })
  const a=252*s,w=291*s
  part('Arm'+k,[a,1505,0],'Spine',()=>{
    shell([[w,1099,3,65,72],[w,1141,7,79,87],[w,1164,6,70,81,navy],[w,1201,8,84,92],
      [s*268,1386,0,87,104],[a,1507,0,96,104],[a,1555,1,68,72],[a,1575,1,36,41]],blue,fabric,12)
    tube([[s*196,1573,-12],[s*264,1575,0],[s*316,1554,2],[s*348,1508,0],[s*355,1386,0],[s*375,1202,7],[s*366,1141,4]],9,pale,fabric,5)
  })
  part('Wrist'+k,[w,1153,0],'Arm'+k,()=>{
    const u=310*s
    shell([[u,812,-54,48,50],[u,858,-52,51,54,navy],[u,877,-45,72,76],
      [u,908,-44,62,70,navy],[u,944,-36,74,80],[w,1061,-14,78,86],[w,1090,-6,69,75,navy],[w,1173,5,67,74]],blue)
    tube([[s*380,877,-45],[s*374,908,-44],[s*383,944,-36],[s*369,1061,-14],[s*359,1155,2]],8,pale,fabric,5)
    shell([[u,693,-76,26,46],[u,725,-74,38,58],[u,775,-63,35,57],[u,806,-57,29,43],[u,835,-51,32,39]],hand,skin,10)
    if(s<0)bottle(u+24,-103)
    for(let j=0;j<4;j++){
      const z=-114+j*26,h=579+abs(j-1.3)*20,y=738-j*22
      const path=s<0?[[u-18,y+27,-96],[u-8,y,-127],[u+18,y-5,-140],[u+46,y-4,-126],[u+49,y,-101]]:
        [[u,735,z],[u+5,691,z],[u,645,z-4],[u-17,h+18,z-7],[u-33,h,z-6]]
      tube(path,[14,13,11,10,6],hand,skin,7)
      oval(path[2],[11,12,12],'865f4f',skin,6)
      tube([[u+s*24,793,-60],[u+s*36,749,z*.8],[u+s*20,711,z]],[1,3,1],'735c4c',skin,4)
    }
    tube([[u-s*16,782,-93],[u-s*39,737,-119],[u-s*44,696,-139],[u-s*29,681,-149]],[18,17,13,7],hand,skin,7)
  })
}
part('Skull',[0,1718,-122],'Spine',faceMesh)
part('Jaw',[0,1744,-132],'Skull',()=>{
  for(let i=-4;i<=4;i++){
    if(i===2)continue
    const x=i*7.8
    box([x,1737+x*.05-x*x*.002,-257+x*x*.018],[7,9+cos(i*5)*2,5],'897558',paper)
  }
  oval([0,1738,-241],[28,8,10],'492127',skin)
})
save('monster/resident.glb')
