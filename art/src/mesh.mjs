// Small batch glTF writer. Model units are mm. UV.x selects the surface finish,
// UV.y is a jaw weight on the skull. Bake occlusion and pigments into COLOR_0.
import {writeFileSync} from 'node:fs'
const {PI,sin,cos,hypot,abs}=Math
export const X=[1,0,0],Y=[0,1,0],Z=[0,0,1]
export const add=(a,b)=>a.map((v,i)=>v+b[i]), mul=(a,k)=>a.map(v=>v*k)
const sub=(a,b)=>add(a,mul(b,-1)), unit=a=>mul(a,1/hypot(...a))
const cross=([x,y,z],[a,b,c])=>[y*c-z*b,z*a-x*c,x*b-y*a]
const linear=c=>typeof c==='string'?[0,2,4].map(i=>(parseInt(c.slice(i,i+2),16)/255)**2.2):c
export const tone=(c,k)=>mul(linear(c),k)
export const fabric=0,skin=1,metal=2,glass=3,paper=4,eye=5,led=6,wood=7
let nodes=[],meshes=[],chunks=[],bufferViews=[],accessors=[],offset=0,triangles=0
let origin,points,normals,colors,indices,uv
export function part(name,p,parent,draw){
  const i=nodes.length,j=nodes.findIndex(n=>n.name===parent)
  if(parent && j<0)throw Error(parent)
  nodes.push({name,translation:mul(sub(p,parent?nodes[j].p:[0,0,0]),.001),p,mesh:i})
  if(parent)(nodes[j].children??=[]).push(i)
  origin=p;points=[];normals=[];colors=[];indices=[];uv=[]
  draw()
  if(points.length/3>=65536 || !indices.length)throw Error(name)
  const base=accessors.length
  for(const [k,v] of [points,normals,colors,uv,indices].entries()){
    const idx=k===4
    if(!v.every(Number.isFinite))throw Error(name+' invalid stream '+k)
    const a=idx?new Uint16Array(v):new Float32Array(v)
    const stride=idx?1:k===3?2:3
    const desc={bufferView:bufferViews.length,componentType:idx?5123:5126,
      count:a.length/stride,type:idx?'SCALAR':'VEC'+stride}
    if(!k)for(const key of ['min','max'])desc[key]=[0,1,2].map(c=>Math[key](...a.filter((_,i)=>i%3===c)))
    bufferViews.push({buffer:0,byteOffset:offset,byteLength:a.byteLength})
    accessors.push(desc)
    const bytes=Buffer.alloc(Math.ceil(a.byteLength/4)*4)
    Buffer.from(a.buffer).copy(bytes);chunks.push(bytes);offset+=bytes.length
  }
  meshes.push({name,primitives:[{attributes:{POSITION:base,NORMAL:base+1,COLOR_0:base+2,TEXCOORD_0:base+3},indices:base+4,material:0}]})
  triangles+=indices.length/3
}
export function save(file){
  const doc={asset:{version:'2.0',generator:'Podyezd / mesh.mjs'},scene:0,scenes:[{nodes:[0]}],
    nodes:nodes.map(({p,...node})=>node),meshes,materials:[{name:'Pigment',doubleSided:true,
    pbrMetallicRoughness:{metallicFactor:0,roughnessFactor:.78}}],bufferViews,accessors,buffers:[{byteLength:offset}]}
  const json=JSON.stringify(doc),data=Buffer.from(json.padEnd(Math.ceil(json.length/4)*4))
  const words=(...a)=>Buffer.from(new Uint32Array(a).buffer)
  writeFileSync(new URL('../../'+file,import.meta.url),Buffer.concat([
    words(0x46546c67,2,28+data.length+offset,data.length,0x4e4f534a),data,words(offset,0x004e4942),...chunks]))
  console.log(file,triangles,'triangles')
  nodes=[];meshes=[];chunks=[];bufferViews=[];accessors=[];offset=triangles=0
}
export function face(verts,c,m=fabric,gain=1){
  const n=unit(cross(sub(verts[1],verts[0]),sub(verts[2],verts[0])))
  const start=points.length/3
  for(const [i,p] of verts.entries()){
    points.push(...mul(sub(p.slice(0,3),origin),.001));normals.push(...n)
    colors.push(...tone(typeof c==='function'?c(i):c,gain).map(v=>Math.min(1,v)))
    uv.push(m,p[3]??0)
  }
  for(let i=2;i<verts.length;i++)indices.push(start,start+i-1,start+i)
}
export function bridge(a,b,c,m,wrap=true){
  for(let i=0;i<a.length-(wrap?0:1);i++){
    const j=(i+1)%a.length
    face([a[i],a[j],b[j],b[i]],c,m)
  }
}
export function box(p,size,c,m,axes=[X,Y,Z]){
  const v=axes.map((a,i)=>mul(a,size[i]/2))
  for(let i=0;i<3;i++)for(const s of [-1,1]){
    const q=add(p,mul(v[i],s)),a=v[(i+1)%3],b=mul(v[(i+2)%3],s)
    face([sub(sub(q,a),b),sub(add(q,a),b),add(add(q,a),b),add(sub(q,a),b)],c,m,.91+.09*axes[i][1]*s)
  }
}
export function beam(a,b,w,d,c,m){
  const u=unit(sub(b,a)),v=unit(cross(u,abs(u[1])>.99?Z:Y))
  box(mul(add(a,b),.5),[hypot(...sub(a,b)),w,d],c,m,[u,cross(v,u),v])
}
// Flat mark on a wall that faces +Z. A beam turns edge-on when it runs straight up.
export function mark(a,b,w,c,m){
  const u=unit(sub(b,a))
  box(mul(add(a,b),.5),[hypot(...sub(a,b))+w*.5,w,1.5],c,m,[u,cross(Z,u),Z])
}
export function tube(path,r,c,m,n=6){
  let last,side
  for(const [i,p] of path.entries()){
    const u=unit(sub(path[Math.min(path.length-1,i+1)],path[Math.max(0,i-1)]))
    const v=unit(cross(u,side??(abs(u[1])>.97?Z:Y))),w=cross(u,v)
    side=mul(w,-1)
    const ring=Array.from({length:n},(_,j)=>{
      const a=2*PI*j/n
      return add(p,mul(add(mul(v,cos(a)),mul(w,sin(a))),Array.isArray(r)?r[i]:r))
    })
    if(last)bridge(last,ring,c,m)
    else face([...ring].reverse(),c,m)
    last=ring
  }
  face(last,c,m)
}
export function shell(rows,c,m,n=12,warp=p=>p){
  let last
  for(const [k,[x,y,z,w,d,color=c]] of rows.entries()){
    const ring=Array.from({length:n},(_,i)=>{
      const t=2*PI*i/n
      return warp([x+sin(t)*w,y,z+cos(t)*d],t,k)
    })
    if(last)bridge(last,ring,color,m)
    else face([...ring].reverse(),color,m)
    last=ring
  }
  face(last,c,m)
}
export function oval([x,y,z],[w,h,d],c,m,n=10){
  shell([.03,.64,1.15,1.65,2.26,2.72,3.11].map(t=>[x,y-cos(t)*h,z,w*sin(t),d*sin(t)]),c,m,n)
}
export function lathe(x,z,rows,c,m,n=12){
  shell(rows.map(([y,r,col])=>[x,y,z,r,r,col]),c,m,n)
}
// Extrude a wall profile of [distance from wall, height] rows from a to b.
export function extrude(a,b,out,rows,c,m){
  const at=p=>rows.map(([d,y])=>add(p,[out[0]*d,y,out[2]*d]))
  const s=at(a),e=at(b)
  bridge(s,e,c,m);face(s,c,m);face([...e].reverse(),c,m)
}
// Boards of uneven length and tone. The gap between them reads as a dark joint.
export function skirting(a,b,out){
  const d=add(b,mul(a,-1)),length=hypot(...d),u=mul(d,1/length),n=Math.ceil(length/1240)
  for(let i=0;i<n;i++){
    const from=length*i/n+(i?3:0),to=length*(i+1)/n-(i<n-1?3:0)
    const lean=(i*7+Math.ceil(length))%3
    extrude(add(a,mul(u,from)),add(a,mul(u,to)),out,
      [[0,0],[24+lean*2,0],[24+lean*2,74],[17,88],[6,96],[0,96]],tone('5b3a2a',.78+.13*lean),wood)
    for(const t of [90,to-from-90])if(to-from>300){
      const p=add(add(a,mul(u,from+t)),[out[0]*(25+lean*2),46,out[2]*(25+lean*2)])
      tube([p,add(p,mul(out,3))],5,'7d4327',metal,5)
    }
  }
}
