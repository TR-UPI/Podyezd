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
// Two steel panels per flight, with a folded lozenge in each bay.
function fence(at,length,count){
  const bar=(a,h,b,k,r,c)=>rod(at(a,h),at(b,k),r,c,6);
  for(const h of [.19,.88]) bar(0,h,length,h,.023,iron);
  for(let i=0;i<=count;i++){
    const x=i*length/count;
    const major=i%2===0;
    bar(x,major?-.055:.18,x,.97,major?.033:.019,major?iron:edge);
    if(major){
      bar(x,.062,x,.105,.055,'59524a');
      bar(x,.82,x,.86,.037,'59524a');
    }
    if(i===count) continue;
    const mid=x+length/count*.5;
    for(const dx of [-.15,.15]){
      bar(mid,.22,mid+dx,.54,.015,edge);
      bar(mid,.86,mid+dx,.54,.015,edge);
    }
  }
  bar(0,.96,length,.96,.054,'54301f');
  bar(0,1.003,length,1.003,.02,'6b452f');
}
for(const s of [-1,1]){
  const at=(x,h)=>[.09*s,(s<0?0:1.5)+.025+.5*x+h,s<0?-.05-x:-2.95+x];
  fence(at,2.9,4);
}
// Return around the narrow gap in the slab.
for(const [z,y,dir] of [[-2.95,2.46,-1],[-.05,.96,1]]){
  tube([[-.09,y,z],[-.085,y,z+dir*.095],[0,y,z+dir*.135],[.085,y,z+dir*.095],[.09,y,z]],.054,'54301f',8);
}
save('rails');
fence((x,h)=>[-.09-x,h,.032],1.89,4);
save('guard');

// Old timber casements and a small independently hinged vent.
function frame(x,y,z,w,h,t,d,c){
  for(const s of [-1,1]){
    block([x+s*(w-t)/2,y,z],[t,h,d],c);
    block([x,y+s*(h-t)/2,z],[w-t*2,t,d],c);
  }
}
frame(0,.11,-5.106,2.7,2.075,.096,.145,'787662');
for(const x of [-.62,.62]){
  for(const [y,h] of [[-.175,1.35],[.785,.55]]){
    frame(x,y,-5.085,1.236,h,.065,.113,'aaa689');
    frame(x,y,-5.119,1.119,h-.102,.022,.055,cream);
  }
  for(const y of [-.55,.24,.76]) rod([x*1.91,y,-5.01],[x*1.91,y+.115,-5.01],.024,iron);
  const latch=x<0?-.098:.098;
  block([latch,.025,-5.019],[.049,.155,.029],shade);
  rod([latch,.04,-5.018],[latch,.04,-4.943],.019,brass);
  rod([latch,.045,-4.945],[latch,-.073,-4.945],.016,brass);
}
block([0,-.904,-4.885],[2.83,.052,.06],'a09880');
for(const x of [-1.58,1.58]){
  const end=Math.sign(x)*.38;
  rod([x,-1.5,-5.055],[x,1.5,-5.055],.045,'9e9c85');
  for(const y of [-1.36,-1.025]){
    rod([x,y,-5.055],[end,y,-5.055],.032,'99937e');
    rod([x,y-.062,-5.055],[x,y+.06,-5.055],.058,'71604b');
    rod([end*2,y,-5.055],[end*2.25,y,-5.055],.048,iron);
  }
  for(const y of [-.64,1.21]){
    block([x,y,-5.139],[.072,.076,.136],iron);
    rod([x,y-.031,-5.055],[x,y+.031,-5.055],.057,rust);
  }
}
rod([.81,-1.04,-5.055],[.81,-.915,-5.055],.017,brass);
rod([.81,-.935,-5.055],[.81,-.91,-5.055],.071,'923a28',8);
save('casement');

// Entry notices. Printed rules, torn telephone tabs and overlapping leaflets.
block([0,0,0],[1.42,1.06,.045],shade);
frame(0,0,.034,1.47,1.115,.055,.076,'9c7749');
block([0,0,.025],[1.33,.975,.01],'565b4b');
function leaflet(x,y,z,w,h,angle,paper,ink,tabs){
  const u=[cos(angle),sin(angle),0],v=[-sin(angle),cos(angle),0];
  function mark(a,b,d,l,k,c){
    block(add([x,y,z+d],add(mul(u,a),mul(v,b))),[l,k,.003],c,[u,v,Z]);
  }
  mark(.009,-.013,-.004,w,h,'302f27');
  mark(0,0,0,w,h,paper);
  mark(0,h*.31,.002,w*.78,.028,ink);
  for(let i=0;i<5;i++) mark(-w*(i%3)*.038,h*.14-i*h*.1,.002,w*(.8-i%3*.076),.008,'787164');
  mark(0,h*.43,.004,.026,.018,rust);
  if(tabs)for(let i=0;i<7;i++){
    if(i===2||i===5) continue;
    mark(w*(i-3)/7,-h*.58,.003,w*.123,h*.17,paper);
    mark(w*(i-3)/7,-h*.565,.006,.008,h*.106,ink);
  }
}
leaflet(-.41,.19,.04,.36,.43,.08,'cdc4a1',black,true);
leaflet(.06,.16,.043,.45,.56,-.04,'e1dec4','802c23',false);
leaflet(.45,.21,.046,.28,.39,-.19,'bbac8a',black,true);
leaflet(-.24,-.23,.053,.32,.24,-.16,'c09870',shade,false);
leaflet(.29,-.25,.055,.41,.27,.09,'bec2b1',iron,true);
save('notices');

// A utility bicycle, pushed tight to the wall.
const red='963b2e', chrome='b3b0a2';
const bike=(x,y,z=0)=>[x,y,z];
function hoop(x,y,r,z,w,c,n=24,span=PI*2,offset=0){
  const path=Array.from({length:n+1},(_,i)=>bike(x+r*cos(offset+i*span/n),y+r*sin(offset+i*span/n),z));
  tube(path,w,c,6);
}
for(const x of [-.52,.52]){
  hoop(x,.336,.308,0,.029,'1e2021');
  hoop(x,.336,.28,0,.011,chrome);
  hoop(x,.336,.364,0,.018,'7c817a',12,PI*.92,.19);
  for(let i=0;i<14;i++){
    const t=i*PI/7;
    rod(bike(x,.336,i%2?.033:-.033),bike(x+.28*cos(t),.336+.28*sin(t)),.004,'939891',4);
  }
  rod(bike(x,.336,-.06),bike(x,.336,.06),.031,chrome);
}
const crank=bike(-.09,.31),seat=bike(-.24,.836),head=bike(.34,.83);
for(const s of [-1,1]){
  const rear=bike(-.52,.336,s*.046);
  rod(rear,seat,.013,'38463c');
  rod(rear,add(crank,[0,0,s*.046]),.014,'38463c');
  rod(bike(.52,.336,s*.046),bike(.4,.688,s*.047),.017,'38463c');
}
rod(crank,seat,.023,'38463c');
rod(seat,head,.021,'38463c');
rod(crank,bike(.39,.698),.026,'38463c');
rod(bike(.4,.676),head,.038,'38463c');
rod(head,bike(.302,.994),.018,chrome);
rod(seat,bike(-.269,.938),.016,chrome);
block([-.293,.94,0],[.217,.066,.135],shade);
block([-.55,.748,0],[.347,.028,.127],iron);
rod(bike(-.52,.336,.062),bike(-.657,.74,.062),.01,chrome);
tube([bike(.066,.981,-.11),bike(.36,1.024,-.067),bike(.35,1,.072),bike(.16,.97,.175)],.018,chrome);
for(const s of [-1,1]) rod(bike(.16,.975,.16*s+.032),bike(.055,.961,.165*s+.032),.025,black);
hoop(-.09,.31,.092,.065,.014,chrome,12);
for(const y of [.256,.393]) rod(bike(-.52,.336,.066),bike(-.09,y,.066),.009,'353632');
rod(bike(-.09,.31,.08),bike(.04,.38,.08),.013,chrome);
block([.036,.38,.123],[.083,.033,.106],black);
block([-.737,.736,0],[.04,.065,.068],'5a1f16');
save('bicycle');

// Wooden cross-country skis with straps, upturned tips and two poles.
for(const s of [-1,1]){
  const u=unit([1,-s*.047,0]), v=cross(Z,u);
  const at=(y,z)=>add([s*.075,0,z],mul(v,y));
  block(at(.91,0),[.115,1.82,.035],s>0?'4a312a':'54402f',[u,v,Z]);
  block(at(.91,.019),[.017,1.8,.005],'857d66',[u,v,Z]);
  for(const y of [1.38,1.43,1.52,.3]) block(at(y,.021),[.114,.033,.006],'857d66',[u,v,Z]);
  for(const y of [.7,.94]){
    block(at(y,.047),[.11,.079,.084],iron,[u,v,Z]);
    block(at(y+.044,.066),[.12,.03,.084],chrome,[u,v,Z]);
  }
  block(at(1.88,.022),[.114,.148,.035],'4a3626',[u,add(v,mul(Z,.34)),sub(Z,mul(v,.34))]);
  block(at(1.977,.092),[.085,.105,.03],'5c4630',[u,add(v,mul(Z,.96)),sub(Z,mul(v,.96))]);
  const pole=y=>[s*(.28-.165*y),y,.124];
  rod(pole(0),pole(1.49),.015,chrome);
  rod(pole(1.31),pole(1.51),.026,black);
  rod(pole(.12),pole(.14),.083,shade,8);
}
save('skis');

// Surface wiring follows the walls and sags between clips above the stair opening.
for(let i=0;i<3;i++){
  const path=[];
  for(let k=0;k<=24;k++){
    const x=k/3-4, dip=Math.abs(sin(PI*k/12));
    path.push([x,2.705-i*.037-dip*(.085+.055*i),.047+.03*i+.064*dip]);
  }
  tube(path,.012+i*.002,i===1?'8d8065':black,5);
}
for(const x of [-3.97,3.97,-2.06,2.06]){
  block([x,2.54,.077],[.05,.34,.15],iron);
}
for(const s of [-1,1]){
  const x=s*3.85;
  block([x,2.54,.084],[.224,.232,.14],iron);
  block([x,2.54,.162],[.191,.201,.025],'979474');
  rod([x,2.54,.081],[x,2.54,3.885],.021,'b3a78a');
  rod([x,2.54,3.835],[x,2.54,3.896],.068,iron);
  rod([s*3.945,0,.33],[s*3.945,2.82,.33],.036,'736d57');
  for(const y of [.3,1.55,2.53]) rod([s*3.945,y,.33],[s*3.945,y+.054,.33],.047,iron);
}
// Feed the bare ceiling pendant.
rod([0,2.755,.054],[0,2.755,1.75],.016,black);
rod([0,2.52,.08],[0,2.76,.055],.022,iron);
for(const z of [.14,.88,1.68]) block([0,2.778,z],[.08,.08,.042],edge);
save('wiring');

// Entrance portal, rubber entry grate, metal trunking and bent mail-slot lids.
frame(0,1.082,3.782,1.496,2.268,.089,.196,iron);
block([0,2.254,3.78],[1.6,.074,.205],'56504a');
block([0,.008,3.2],[1.45,.016,.82],'242625');
for(let i=0;i<12;i++) block([0,.021,2.836+.066*i],[1.35,.018,.029],'494a42');
for(const x of [-.55,-.23,.23,.55]) block([x,.023,3.2],[.029,.02,.776],black);
for(const x of [-2.82,-2.65]){
  rod([x,1.64,.079],[x,2.62,.079],.028,edge);
  rod([x,1.65,.079],[x,1.65,.035],.028,edge);
  block([x,2.13,.055],[.078,.053,.102],iron);
}
block([-2.71,1.381,.029],[.565,.69,.042],iron);
block([-2.71,1.381,.05],[.53,.654,.021],'ada483');
for(const y of [1.23,1.63]) for(let k=0;k<5;k++){
  const x=2.33+k*.36;
  block([x,y+.026,.265],[.27,.021,.061],edge);
  if((k===1&&y<1.5)||(k===3&&y>1.5)){
    block([x,y-.049,.293],[.207,.135,.006],cream,[X,[0,.77,-.64],[0,.64,.77]]);
    block([x,y-.047,.301],[.169,.017,.006],'897960',[X,[0,.77,-.64],[0,.64,.77]]);
  }
}
for(const x of [2.24,3.85]) block([x,1.35,.04],[.066,.873,.071],iron);
save('lobby');

// Fifth-floor service hatch above the ladder and refuse stack flanges.
block([3.38,2.784,.59],[1.08,.065,1.08],iron);
block([3.38,2.741,.59],[.93,.042,.93],shade);
for(let i=0;i<6;i++)block([2.996+i*.154,2.714,.59],[.147,.026,.91],i%2?wood:'744832');
for(const x of [3.08,3.68])block([x,2.69,.59],[.066,.038,.952],iron);
tube([[3.29,2.72,.94],[3.29,2.623,.94],[3.47,2.623,.94],[3.47,2.72,.94]],.021,edge);
for(const y of [.094,1.58,2.66]){
  rod([-3.47,y-.052,.55],[-3.47,y+.052,.55],.415,iron,16);
  rod([-3.47,y+.036,.55],[-3.47,y+.066,.55],.431,edge,16);
  block([-3.47,y,.154],[.54,.076,.29],iron);
  for(const x of [-3.58,-3.36]) rod([x,y,.919],[x,y,.977],.024,rust);
}
for(const x of [-1.58,1.58]){
  rod([x,1.5,-5.055],[x,2.82,-5.055],.045,'9e9c85');
  rod([x,2.74,-5.055],[x,2.82,-5.055],.084,iron);
}
save('service');

// The enamel plate moves with the fuse-box door.
for(let i=0;i<4;i++){
  block([0,.165-i*.023,.014],[.25,.012,.008],black);
  block([0,.172-i*.023,.019],[.255,.008,.015],edge);
}
rod([.146,-.071,.011],[.146,-.071,.044],.026,brass,8);
block([.146,-.071,.046],[.006,.022,.005],black);
function warning(r,z,c){
  face([[-r,-.052-r*.54,z],[r,-.052-r*.54,z],[0,-.052+r*1.21,z]],c);
}
warning(.12,.013,black);
warning(.104,.014,'edb736');
face([[.009,.041,.016],[-.037,-.068,.016],[.018,-.05,.016]],black);
face([[-.013,-.062,.016],[-.007,-.095,.016],[.044,-.039,.016]],black);
block([0,-.192,.014],[.159,.036,.007],cream);
block([0,-.192,.019],[.114,.009,.004],shade);
save('fuse');

// Stamped sign, label drawn by the scene.
block([0,0,0],[.416,.475,.024],'203b41');
frame(0,0,.014,.392,.45,.013,.006,'c2bc9a');
for(const x of [-.166,.166])for(const y of [-.185,.185]) rod([x,y,.012],[x,y,.02],.012,brass);
save('sign');

// Apartment 12. Keep the opening clear of the moving leaf.
for(const s of [-1,1]){
  block([s*.609,1.093,.096],[.055,2.187,.067],shade);
  block([s*.543,1.052,.103],[.072,2.1,.032],wood);
  block([s*.748,1.112,.077],[.063,2.224,.047],shade);
}
block([0,2.174,.091],[1.534,.083,.056],shade);
block([0,2.459,.081],[.414,.242,.034],black);
frame(0,2.459,.099,.414,.242,.012,.012,brass);
block([.668,1.39,.137],[.099,.156,.041],'aba180');
rod([.668,1.39,.155],[.668,1.39,.183],.035,black,10);
rod([.668,1.39,.181],[.668,1.39,.194],.021,cream,10);
block([0,.009,.338],[.838,.016,.471],'5a3725');
for(let i=0;i<7;i++)block([0,.021,.134+i*.066],[.8,.012,.027],i%2?'84664e':'a0885c');
save('flat');
