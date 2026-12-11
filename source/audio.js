
// Generated score. A shared audio clock keeps the low strings, plucks and bells in time.
const music=(()=>{
 let ac,master,score,fx,echo,noise,clock=0,beat=0,lastHit=0;
 function unlock(){
  if(!window.AudioContext)return;
  if(ac){if(ac.state==='suspended')ac.resume().catch(()=>{});return}
  ac=new AudioContext();master=ac.createGain();score=ac.createGain();fx=ac.createGain();
  const comp=ac.createDynamicsCompressor();comp.threshold.value=-16;comp.ratio.value=5;
  master.connect(comp);comp.connect(ac.destination);score.connect(master);fx.connect(master);
  echo=ac.createDelay(2);echo.delayTime.value=.433;
  const g=ac.createGain(),low=ac.createBiquadFilter();g.gain.value=.29;low.frequency.value=1650;
  echo.connect(g);g.connect(low);low.connect(echo);low.connect(master);score.connect(echo);
  noise=ac.createBuffer(1,ac.sampleRate*2,ac.sampleRate);const a=noise.getChannelData(0);
  for(let i=0;i<a.length;i++)a[i]=Math.random()*2-1;
  levels();clock=ac.currentTime+.06;setInterval(sequence,120);
 }
 function levels(){
  if(!ac)return;
  const now=ac.currentTime;
  master.gain.setTargetAtTime(prefs.muted||document.hidden?0:.81,now,.04);
  score.gain.setTargetAtTime(prefs.music/100,now,.07);fx.gain.setTargetAtTime(prefs.effects/100,now,.02)
 }
 function tone(f,d,v,type='sine',offset=0,end=0,attack=.012,bus=fx){
  if(!ac||!bus)return;
  const t=ac.currentTime+offset,g=ac.createGain(),o=type==='noise'?ac.createBufferSource():ac.createOscillator();
  if(type==='noise'){o.buffer=noise;o.loop=true}else o.type=type;
  let filter=ac.createBiquadFilter();filter.type=type==='noise'?'bandpass':'lowpass';filter.frequency.value=type==='noise'?f:Math.min(f*3,2600);filter.Q.value=type==='noise'?.9:.1;
  const freq=type==='noise'?filter.frequency:o.frequency;freq.setValueAtTime(f,t);
  if(end)freq.exponentialRampToValueAtTime(end,t+d*.8);
  g.gain.setValueAtTime(.0001,t);g.gain.linearRampToValueAtTime(v,t+attack);
  g.gain.exponentialRampToValueAtTime(.0001,t+d);o.connect(filter);filter.connect(g);g.connect(bus);o.start(t);o.stop(t+d+.03);
 }
 const chords=[[38,45,53,60,64],[34,41,53,57,62],[29,41,48,57,64],[36,43,52,55,62],[31,43,50,58,65],[34,46,53,60,62],[33,45,52,57,62],[33,40,52,55,61]];
 const motif=[74,76,77,81,79,77,76,72,74,69,70,72,76,74,73,69];
 const hz=m=>440*Math.pow(2,(m-69)/12);
 function sequence(){
  if(!ac||ac.state!=='running')return;
  if(clock<ac.currentTime-.35)clock=ac.currentTime+.03;
  while(clock<ac.currentTime+.32){
   const b=beat%12,i=Math.floor(beat/12)%8,ch=chords[i],at=Math.max(0,clock-ac.currentTime);
   const live=screenName==='play',time=live?.315:.43;
   if(!prefs.muted&&!document.hidden&&prefs.music>0){
    if(!b)ch.forEach((m,k)=>{
     for(let q of [-1,1])tone(hz(m)*(1+q*.0026),time*22,k<2?.085:.049,'triangle',at,0,1.1,score)
    });
    if([0,2,4,7,9].includes(b))tone(hz(ch[({0:1,2:2,4:3,7:4,9:2})[b]]+12),2.65,.083,'triangle',at,0,.026,score);
    if(b===0||b===7){
     let f=hz(motif[i*2+(b?1:0)]);
     tone(f,4.2,.068,'sine',at,0,.21,score);tone(f*2.002,1.5,.015,'sine',at,0,.025,score)
    }
    if(live&&[0,6,9].includes(b)){tone(93,.85,.23,'sine',at,40,.014,score);tone(140,.72,.19,'noise',at,70,.012,score)}
   }
   clock+=time;beat++;
  }
 }
 function sound(which){
  if(!ac||prefs.muted||!prefs.effects)return;
  switch(which){
   case 'hover':tone(880,.2,.024);break;
   case 'select':tone(440,.63,.1,'triangle');tone(660,.85,.06,'sine',.055);tone(155,.3,.11,'noise');break;
   case 'rise':case 'win':[293.66,440,587.33,698.46,880,1174.66].forEach((f,i)=>tone(f,2.4,.09,'triangle',i*(which==='win'?.21:.082)));break;
   case 'bolt':tone(680,.24,.064,'sine',0,230);tone(3700,.27,.078,'noise',0,550);break;
   case 'dash':tone(850,.47,.23,'noise',0,4200,.06);tone(186,.34,.112,'triangle',0,690);break;
   case 'impact':
    if(ac.currentTime-lastHit<.07)break;
    lastHit=ac.currentTime;tone(145,.27,.147,'sine',0,44);tone(1000,.13,.094,'noise',0,125);break;
   case 'wound':tone(150,.5,.21,'triangle',0,39);tone(620,.46,.29,'noise',0,150);break;
   case 'frost':for(let i=0;i<8;i++)tone(820+Math.random()*1800,.57,.036,'sine',.031*i);tone(500,.65,.22,'noise',0,5800);break;
   case 'storm':tone(3720,.18,.28,'noise',0,530);tone(340,1.4,.32,'noise',.07,65);tone(130,.76,.35,'sine',0,39);break;
   case 'fire':tone(135,1,.29,'triangle',0,35);tone(310,1,.48,'noise',0,66);break;
   case 'dragon':tone(126,2.3,.32,'sawtooth',0,36,.25);tone(400,2.4,.53,'noise',0,100,.34);tone(82,2,.29,'triangle',0,39);break;
   case 'inhale':
    tone(76,1.38,.17,'triangle',0,111,.77);
    tone(230,1.22,.43,'noise',0,2330,.92);break;
   case 'exhale':
    tone(132,.94,.26,'triangle',0,34,.026);
    tone(2020,1.9,.49,'noise',0,156,.098);
    tone(5970,.65,.14,'noise',.06,1350,.024);
    for(let i=0;i<4;i++)tone(1027+i*383,.69,.025,'sine',.07+i*.061,942+i*348);
    break;
   case 'heal':tone(523,.9,.09);tone(784,1,.09,'sine',.1);break;
   case 'warn':tone(145,.34,.14,'triangle',0,290);break;
   case 'chime':
    for(const [n,v] of [[62,.11],[69,.082],[76,.053],[86,.034]]){
     tone(hz(n),1.9,v,'sine',.012*(n-62),0,.018)
    }
    tone(430,1,.18,'noise',0,3600,.35);break;
   case 'tide':
    tone(180,1.35,.36,'noise',0,1200,.15);tone(3730,.9,.18,'noise',.12,250,.06);
    tone(108,1.15,.19,'triangle',0,42,.05);break;
   case 'bell':
    tone(109,.92,.29,'sine',0,41,.014);
    tone(360,.72,.29,'noise',0,80,.017);
    for(const [f,v,d] of [[146.83,.17,2.7],[293.66,.11,2.25],[352,.059,1.76],[437,.048,1.32],[601,.031,.96]])
     tone(f,d,v,'sine',.015,0,.009);
    break;
  }
 }
 return{unlock,levels,sound}
})();
const sfx=music.sound;

