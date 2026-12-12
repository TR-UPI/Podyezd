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
