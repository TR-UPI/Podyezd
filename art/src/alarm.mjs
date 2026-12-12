// node art/src/alarm.mjs — deterministic mono Foley, no external samples.
import {writeFileSync} from 'node:fs'
const rate=22050, pi=Math.PI, tau=2*pi, {exp,sin}=Math
let seed=113
const noise=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/2147483648-1)
function wav(name,seconds,sample){
  let n=Math.floor(seconds*rate), data=Buffer.alloc(44+n*2)
  data.write('RIFF'); data.write('WAVEfmt ',8); data.write('data',36)
  for(const [o,v] of [[4,36+n*2],[16,16],[24,rate],[28,rate*2],[40,n*2]]) data.writeUInt32LE(v,o)
  for(const [o,v] of [[20,1],[22,1],[32,2],[34,16]]) data.writeUInt16LE(v,o)
  let a=0,b=0,c=0
  for(let i=0;i<n;i++){
    const t=i/rate, x=noise()
    a+=.51*(x-a); b+=.16*(x-b); c+=.06*(b-c)
    let ramp=Math.min(1,t*350,(seconds-t)*30)
    data.writeInt16LE(Math.round(29700*ramp*Math.tanh(sample(t,a-b,b-c,c))),44+i*2)
  }
  writeFileSync(new URL('../../audio/'+name+'.wav',import.meta.url),data)
}
wav('spotted',.83,(t,h,m,l)=>{
  const impact=sin(tau*(47*t-2.1*exp(-47*t)))+l*3.4
  const scrape=sin(tau*(522*t+255*t*t)+1.2*sin(173*t))+sin(tau*(551*t+213*t*t))
  return impact*exp(-5*t)+(h+1.4*m)*exp(-12*t)+(.34*scrape+.8*m)*sin(pi*t/.83)*exp(-2.6*t)
})
function beat(t,f){return t<0?0:sin(tau*(f*t-.48*exp(-40*t)))*exp(-31*t)}
wav('pulse',.38,(t,h,m,l)=>1.5*beat(t,64)+.86*beat(t-.142,53)+l*exp(-8*t))
wav('winded',1.61,(t,h,m,l)=>{
  let p=t<.63?t/.63:(t-.63)/.98
  let air=Math.pow(sin(pi*p),1.6)*(.92+.08*sin(28*t))
  return air*(t<.63?1.35*h+1.25*m:2.3*m+1.7*l+.07*sin(tau*(136*t-16*t*t)))
})
wav('television',2.9,(t,h,m,l)=>.35*h+1.3*m+.32*l+.06*sin(100*pi*t)+.09*sin(2*pi*1570*t)*Math.max(0,sin(7*t)))

// Distant, band-limited interior sounds. All events are short one-shots.
function sequence(t,events,voice){
  let sum=0
  for(const [at,gain] of events)if(t>=at)sum+=gain*voice(t-at)
  return sum
}
wav('peephole',5.4,(t,h,m,l)=>sequence(t,[[.15,.31],[.71,.52],[1.14,.74],[1.67,1],[3.3,.88],[3.77,.65],[4.36,.42],[4.94,.22]],u=>{
  const heel=sin(tau*(71*u-.8*exp(-39*u)))*exp(-21*u)
  const sole=(m*.38+2.3*l)*exp(-19*Math.abs(u-.089))
  return heel+sole+.12*sin(792*u)*exp(-9*u)
}))
wav('cough',2.1,(t,h,m,l)=>sequence(t,[[.13,.93],[.59,1],[1.35,.42]],u=>{
  const a=(1-exp(-110*u))*exp(-7.8*u)
  const throat=sin(tau*(142*u+.8*sin(7*u)+.075*sin(126*u)))
  return a*(4.2*l+1.18*m+.78*throat*(1+.45*sin(179*u)))
}))
wav('tap',3.9,(t,h,m,l)=>sequence(t,[[.1,.79],[1.07,.52],[2.8,.73],[3.05,.45]],u=>{
  const drop=sin(tau*(510*u-9*exp(-32*u)))*exp(-35*u)
  return drop+.27*sin(tau*319*u)*exp(-8*u)+.16*m*exp(-37*u)
}))
wav('compressor',5.6,(t,h,m,l)=>{
  const on=Math.min(1,t*8,(5.6-t)*6)
  return on*(.29*sin(tau*50*t)+.45*sin(tau*100.2*t+.21*sin(t*14))+.23*sin(tau*151*t)+.19*l)+
    sequence(t,[[.02,.84],[5.29,.74]],u=>(m+sin(917*u))*exp(-54*u))
})
wav('chute',2.8,(t,h,m,l)=>sequence(t,[[.06,.75],[.23,.38],[.51,.63],[.74,.31],[1.48,.7],[1.62,.29]],u=>{
  return m*exp(-26*u)+(.35*sin(u*974)+.27*sin(u*1653)+.14*sin(u*4511))*exp(-5.1*u)
}))
