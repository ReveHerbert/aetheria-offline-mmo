
// World coordinates use the unscaled painted floor. y tracks the contact point of each actor.
const W=1586,H=992,TAU=Math.PI*2;
const rand=(l,h)=>l+Math.random()*(h-l),dist=(a,b)=>Math.hypot(a.x-b.x,a.y-b.y);
const onFloor=(a,b)=>Math.hypot(a.x-b.x,(a.y-b.y)/.79);
const angle=(a,b)=>Math.atan2(b.y-a.y,b.x-a.x);
const at=(a,t,d)=>({x:a.x+Math.cos(t)*d,y:a.y+Math.sin(t)*d});
const has=i=>run.relics.includes(i);
const colors=['#8cddff','#ff8a42','#d1a2ff'],gold='#ffdc8d',white='#eafaff';
let foes=[],shots=[],hazards=[],particles=[],labels=[],effects=[],drops=[],queue=[];
let age=0,clearDelay=0,kick=0,slowTime=0,uid=0,dest=null,travel=0,attackMode='',deathTimer=0;
const keys=new Set(),pointer={x:0,y:0,active:false},stick={id:null,x:0,y:0};
const waves=[
 [[0,0,0,2],[0,2,0],[1,0,0]],
 [[2,2,0,1],[0,0,1,1],[2,2,1,0]],
 [[3,0,0,1],[2,0,2],[3,1,0]],
 [[1,1,2,0,0],[1,2,2,0],[1,1,3]],
 [[3,2,2,0,0],[1,1,0,2],[3,2,1,2]],
 [[4,1,0,0],[2,2,1],[4,0,0,1]],
 [[4,2,2,0,1],[3,0,2,1,1],[3,4,0]],
 [[4,4,0,2],[1,1,3,2,0],[3,4,0,2,1]],
 [[5]]
];
// health, walking speed, radius, contact damage, sprite height
const kinds=[[46,124,22,10,83],[84,83,27,13,121],[78,148,30,16,76],[345,58,51,29,150],[445,86,40,20,155],[5170,79,80,31,242]];
const isBoss=f=>f.species!=null?f.boss:f.kind===5||f.keeper||f.sovereign;
function release(){
 keys.clear();castPointer=null;attackMode='';dest=null;stick.id=null;stick.x=stick.y=0;pointer.active=false;
 $('joystick').style.display='none'
}
// Road width and the two slopes on each painting. Clip the sloped edges
// against the mage's horizontal limits once, including their end points.
const ground=[
 [110,-.47,626,-.64,1359],
 [110,-.46,530,-.54,1322],
 [212,.39,-181,.60,558]
].map(([rim,m,b,n,c])=>{
 const edges=[[m,b],[n,c]].map(([slope,offset])=>{
  const a=(218-offset)/slope,z=(814-offset)/slope;
  return {slope,offset,lo:Math.max(rim,Math.min(a,z)),hi:Math.min(W-rim,Math.max(a,z))}
 });
 return {rim,north:x=>m*x+b,south:x=>n*x+c,edges}
});
function bound(a,actor=a){
 if(run.town){a.x=clamp(a.x,155,1415);a.y=clamp(a.y,331+Math.abs(a.x-807)*.17,816);return}
 const k=region(),g=ground[k],{x,y}=a,mage=actor===p;
 const floor=actor.keeper?458:actor.sovereign?432:actor.kind===5?405:mage?218:k===2?195:184;
 a.x=clamp(x,g.rim,W-g.rim);
 a.y=clamp(y,Math.max(g.north(a.x),floor),Math.min(g.south(a.x),mage?814:844));
 if(!mage||a.y===y)return;
 // The box clamp covers flat walls. A nearer point on an incline removes
 // just the blocked part of the stride, so pushing into it cannot add speed.
 let best=(x-a.x)**2+(y-a.y)**2;
 for(const {slope,offset,lo,hi} of g.edges){
  const u=clamp((x+slope*(y-offset))/(1+slope*slope),lo,hi),v=slope*u+offset;
  const d=(x-u)**2+(y-v)**2;
  if(d<best){best=d;a.x=u;a.y=v}
 }
}
function startWave(data){
 run=data;if(!run.realm){save=structuredClone(run);stored=write('game',save)}
 switchTo('play');
 last=performance.now();
 foes=[];shots=[];hazards=[];particles=[];labels=[];effects=[];drops=[];queue=[];
 age=clearDelay=kick=slowTime=travel=deathTimer=0;
 const max=160+(has(5)?45:0)+run.wave*5;
 p={x:run.wave===8?563:W/2,y:run.wave===8?637:554,hp:max,max,mp:100,potions:2,face:1,back:false,walk:0,vx:0,vy:0,stun:0,hurt:0,cast:0,immune:0,charge:run.wave===0?45:55,dash:0,cd:[0,0,0,0,0,0]};
 dragon={x:p.x-154,y:p.y-72,face:1,cd:1.55,cast:0,flight:null,follow:0};
 if(run.realm){realm.start();return}
 const offset=rand(0,TAU);
 waves[run.wave].forEach((pack,idx)=>pack.forEach((kind,n)=>{
  const t=offset+idx*1.7+n*TAU/pack.length;
  if(run.wave===2&&idx===2&&kind===3){
   queue.push({kind,keeper:true,t:.85+idx*5,x:W/2,y:482});return
  }
  if(run.wave===5&&idx===2&&kind===4){
   queue.push({kind,sovereign:true,t:.85+idx*6.25,x:W*.68,y:474});return
  }
  queue.push({kind,t:(run.wave===8?1.8:run.wave===0?1.35:.85)+idx*(run.wave<3?5:6.25)+n*.16,x:kind===5?W*.66:W/2+Math.cos(t)*rand(425,615),y:kind===5?447:510+Math.sin(t)*rand(258,330)})
 }));
 setupHUD();announce(regions[region()],run.wave===8?'Break the Ashen Crown':`Act ${chapter[region()]}   ·   Wave ${run.wave%3+1} of 3`,2.1);
 if(run.wave===0)hint(onTouch()?'Drag left to move   ·   Hold Cast   ·   Tap Seal then Star':'WASD to move   ·   Hold F or left click to cast   ·   Q then E to shatter   ·   Space to dodge',9);
 else if(run.wave===1)hint('Dodge out of red marks before they fill. Red sparks restore health.',6);
 else if(run.wave===2)hint('Press R at full charge to call Aurel’s fire across the field.',5);
 else if(run.wave===8){hint('Watch for the dragon’s breath. Dodge across the red path.',6);sfx('dragon')}
}
function advance(){run.wave++;startWave(run)}
function spawn(kind,x,y,keeper=false,sovereign=false){
 const [hp,speed,r,dmg,h]=kinds[kind],value=hp*(1+run.wave*.084)*(kind===5?1:1.04+run.wave*.09)*[.8,1,1.42][run.tier??1];
 const m={kind,x,y,id:++uid,hp:value,max:value,speed,r,h,dmg,shield:false,boundTo:0,seed:rand(0,10),spawn:.55,cd:rand(.9,1.9),cast:0,hurt:0,freeze:0,mark:0,burn:0,burnTick:0,slow:0,face:x>W/2?-1:1,cycle:0,phase:0,leap:0,dead:false};
 if(keeper){
  Object.assign(m,{keeper:true,h:227,r:78,speed:84,cd:1.05,stride:0,spawn:.76});
  m.hp=m.max=Math.round(value*3.25);
  hint('Leave the first circle. Step inside after the bell.',5.3);
  sfx('bell');ring(m,166,gold,.85,'seal')
 }
 if(sovereign){
  Object.assign(m,{sovereign:true,h:242,r:61,speed:70,cd:.86,spawn:.78});
  m.hp=m.max=Math.round(value*2.62);
  ring(m,147,'#b4eaff',.95,'seal');sfx('chime')
 }
 bound(m);foes.push(m);burst(m.x,m.y-10,kind===5?'#ff8b4f':keeper?gold:'#a2e3e1',18,100);
 ring(m,66,'#cfe1dd',.6,'seal');return m;
}
function nearest(a,max=Infinity,skip=[]){
 let found=null;
 for(const f of foes){if(f.dead||f.shield||skip.includes(f.id))continue;const d=dist(a,f);if(d<max){max=d;found=f}}
 return found
}
function cursorPoint(){
 if(run?.realm&&realm3d.ready())return realm3d.point({clientX:pointer.x,clientY:pointer.y});
 return {x:(pointer.x-view.ox)/view.s,y:(pointer.y-view.oy)/view.s+37}
}
function target(auto=false){
 if(auto||!pointer.active)return nearest(p)||at(p,p.face===1?0:Math.PI,200);
 if(run?.realm){
  const hit=realm3d.pick(pointer,foes);
  if(hit&&!hit.dead&&!hit.shield)return hit
 }
 const z=cursorPoint(),f=nearest(z,prefs.assist?175:46);
 return f||z
}
function face(a,b){
 if(run?.realm&&dist(a,b)>1)a.yaw=Math.atan2(b.x-a.x,b.y-a.y);
 if(Math.abs(b.x-a.x)>3)a.face=b.x>=a.x?1:-1;a.back=b.y<a.y-25
}
function shake(n){if(prefs.motion)kick=Math.max(n,kick)}
function ring(z,size,c,life=.4,type='ring'){effects.push({x:z.x,y:z.y,size,c,life,max:life,type,seed:rand(0,6.28)})}
function arc(a,b,c,width=2.1){
 const points=[{x:a.x,y:a.y-60}];const count=clamp(Math.round(dist(a,b)/20),5,32);
 for(let i=1;i<count;i++)points.push({x:a.x+(b.x-a.x)*i/count+rand(-14,14),y:a.y-60+(b.y-a.y+20)*i/count+rand(-19,19)});
 points.push({x:b.x,y:b.y-40});effects.push({type:'arc',points,c,width,life:.27,max:.27})
}
function burst(x,y,c,n=8,speed=200,fall=195){
 for(let i=0;i<n&&particles.length<530;i++){
  const a=rand(0,TAU),v=rand(.08,1)*speed,life=rand(.18,.67);
  particles.push({x,y,vx:Math.cos(a)*v,vy:Math.sin(a)*v-fall*.19,c,life,max:life,r:rand(.8,2.4),fall})
 }
}
const labelLife=.88;
function label(a,text,c=gold,heavy=false,source=''){
 if(source==='shatter')text=prefs.damage?'Shatter '+text:'Shatter';
 if(typeof text==='number'){
  if(!prefs.damage)return;
  // Combine a split bolt or both strokes of Thunderhead, never separate casts.
  const volley=source==='bolt'||source==='storm';
  const hit=volley&&labels.find(l=>l.id===a.id&&l.source===source&&age-l.born<.085);
  if(hit){
   hit.text+=text;
   if(heavy){hit.heavy=true;hit.c=c}
   hit.font=null;
   return
  }
 }
 const boss=isBoss(a);
 const lift=a===p?148:boss?a.h*.77:a.h+([0,1,4].includes(a.kind)?54:38);
 labels.push({id:a.id,source,x:a.x,y:a.y,lift,side:boss?(a.x>p.x?1:-1):0,
  text,c,heavy,life:labelLife,born:age})
}
function heal(n){
 const actual=Math.min(p.max-p.hp,n);
 if(actual>0){p.hp+=actual;label(p,'+'+Math.ceil(actual),'#8ff5b8');burst(p.x,p.y-40,'#91ffbf',10,95,0)}
}
function damage(f,amount,c,magic=false,source='spell'){
 if(f.dead||f.shield)return;
 const crit=source==='bolt'&&Math.random()<.14;
 const dealt=Math.round(amount*(1+run.wave*.085)*(crit?1.72:1));
 f.hp-=dealt;f.hurt=.11;
 if(!run.realm&&f.kind===5&&f.phase<2){
  const limit=f.max*(f.phase===0?.67:.32);
  if(f.hp<=limit){
   f.hp=limit;f.shield=true;f.phase++;f.freeze=f.mark=f.burn=0;f.cast=1;
   sfx('dragon');hint('Defeat the linked guardians to break Vaelora’s ward.',4.2);
   for(const side of [-1,1]){
    const ward=spawn(f.phase===2&&side===1?4:1,793+side*390,487+side*120);
    ward.boundTo=f.id;ward.max=ward.hp=Math.max(397,ward.hp*.86)
   }
   for(let j=0;j<2;j++)queue.push({kind:f.phase===2?2:0,x:rand(380,1150),y:253,t:age+.5+j*.23})
  }
 }
 if(source!=='dragon'&&source!=='ally')p.charge=Math.min(100,p.charge+Math.min(7,dealt*.034)*(has(4)?1.35:1));
 if(source==='bolt'){p.mp=Math.min(100,p.mp+3);if(has(0))f.slow=1.5}
 if(source!=='ally')label(f,dealt,magic||crit?gold:white,crit||magic,source);
 burst(f.x,f.y-43,c,magic?15:6,magic?190:113);
 sfx('impact');
 if(f.hp>0)return;
 f.dead=true;run.kills++;
 if(f.boundTo&&!foes.some(o=>o.boundTo===f.boundTo&&!o.dead)){
  const boss=foes.find(o=>o.id===f.boundTo);
  if(boss){boss.shield=false;boss.cast=.7;boss.cd=1.6;burst(boss.x,boss.y-90,gold,70,380);hint('The ward breaks. Strike Vaelora!',2.1);sfx('rise')}
 }burst(f.x,f.y-36,c,26,235,0);
 effects.push({type:'fallen',f,c,max:.41,life:.41});
 if(has(5))heal(5);
 if(run.kills%4===0||Math.random()<.13)drops.push({x:f.x,y:f.y,life:14});
 if(run.realm){realm.slain(f);return}
 if(f.kind===5){
  shake(14);sfx('dragon');slowTime=.65;
  effects=effects.filter(e=>e.type!=='hoarfrost');
  for(const other of foes)other.dead=true;
  queue=[];hazards=[];shots=[];
  ring(f,420,gold,1.35,'seal');burst(f.x,f.y-66,gold,110,440)
 }
}
function wound(n){
 if(p.immune>0||p.hp<=0||clearDelay>0)return;
 const v=Math.round(n*(1+run.wave*.048)*[.62,1,1.55][run.tier??1]);p.hp-=v;p.hurt=.32;p.immune=.59;shake(5);
 label(p,'−'+v,'#ff8368',true);burst(p.x,p.y-45,'#ff7948',14);sfx('wound');
 if(p.hp<=0&&has(1)&&!run.spent){run.spent=true;p.hp=Math.round(p.max/2);p.immune=2.5;ring(p,250,gold,.75,'seal');announce('Phoenix Feather','A second breath',1.8);sfx('rise')}
 if(p.hp>0&&p.hp<p.max*.35&&p.potions>0)hint(onTouch()?'Low health · Tap Heal':'Low health · Press 1 to drink a tonic',2)
}
function projectile(a,t,velocity,c,n,owner,kind='bolt',r=10){
 shots.push({x:a.x,y:a.y,vx:Math.cos(t)*velocity,vy:Math.sin(t)*velocity,r,c,n,life:owner===1?1.34:4,owner,kind})
}
function circle(z,r,delay,type,n,c,enemy=false,source=null){
 const bearing=source?Math.atan2((z.y-source.y)/.79,z.x-source.x):undefined;
 hazards.push({x:z.x,y:z.y,r,life:delay,max:delay,type,n,c,enemy,bearing})
}
function imprint({x,y,r,inner=0,type,bearing}){
 // The bell changes its active radius when it rings. Keep the previous
 // impression independent of the live hazard and its owner.
 const max=type==='toll'?1.7:type==='claw'?.83:1.29;
 effects.push({type:'imprint',strike:{x,y,r,inner,type,bearing},max,life:max,seed:rand(0,TAU)})
}
function area(z,r,n,c,extra=()=>{},magic=true,src='spell'){
 for(const f of foes)if(!f.dead&&onFloor(z,f)<r+f.r*.5){extra(f);damage(f,n,c,magic,src)}
}
function marked(f){f.mark=3.4}
function schoolSpell(z){
 const c=colors[run.school];sfx(['frost','fire','storm'][run.school]);
 if(run.school===0){
  area(z,192,50,c,f=>{marked(f);f.freeze=(f.kind>=4||f.keeper) ? .68 : 2.2});
  ring(z,191,c,.82,'ice');burst(z.x,z.y-30,c,40,270);shake(3);
 }else if(run.school===1){
  area(z,165,64,c,f=>{marked(f);f.burn=3;f.burnTick=.55});
  hazards.push({x:z.x,y:z.y,type:'flame',life:3,max:3,c,r:164,tick:.5});
  ring(z,168,c,.6,'nova');burst(z.x,z.y,c,49,294);shake(5)
 }else{
  let z0=p,f=nearest(z,215);const seen=[];
  if(!f){arc(p,z,c);ring(z,82,c,.4)}
  while(f&&seen.length<6){
   seen.push(f.id);arc(z0,f,c,3);marked(f);ring(f,104,c,.41,'plasma');damage(f,81,c,true,'storm');
   const other=nearest(f,355,seen);if(!other&&seen.length===1){arc(p,f,c);damage(f,76,c,true,'storm')}
   z0=f;f=other
  }
  shake(4)
 }
}
function use(i,auto=false){
 if(run?.town)return;
 if(screenName!=='play'||p.hp<=0||p.cd[i]>.001||clearDelay>0||p.dash>0)return;
 const z=target(auto),c=colors[run.school],cd=has(3)?.70:1;
 if(i===5){
  if(p.hp>=p.max){hint('Health is full',1.1);return}
  if(!p.potions){hint('No tonics left this wave',1.4);return}
  p.potions--;heal(Math.ceil(p.max/2));sfx('heal');return
 }
 if(i===4){
  const dx=+(keys.has('KeyD')||keys.has('ArrowRight'))- +(keys.has('KeyA')||keys.has('ArrowLeft'))+stick.x;
  const dy=+(keys.has('KeyS')||keys.has('ArrowDown'))- +(keys.has('KeyW')||keys.has('ArrowUp'))+stick.y;
  const t=dx||dy?Math.atan2(dy,dx):p.vx||p.vy?Math.atan2(p.vy,p.vx):pointer.active?angle(p,cursorPoint()):p.face===1?0:Math.PI;
  ring(p,90,'#a4cff5',.43,'vortex');p.dash=.17;p.dvx=Math.cos(t)*1240;p.dvy=Math.sin(t)*1240;
  p.trail=0;p.walk=0;face(p,at(p,t,287));
  p.immune=.54;p.cd[4]=2.15*cd;dest=null;sfx('dash');return
 }
 if(i===3){
  if(p.charge<100){hint('Deal damage to charge Dragonsong',1.45);return}
  const dir=p.x>W/2?-1:1;
  // Leave room above Aurel's wings when the camera reaches the low bank.
  dragon.flight={time:0,dir,x:dragon.x,y:dragon.y,altitude:546+(p.y-218)*.205,
   stage:'launch',progress:0,embers:0,swept:new Set()};
  dragon.cast=0;dragon.face=-dir;
  p.charge=0;p.immune=1.25;p.cd[3]=songDuration;
  sfx('dragon');announce('Dragonsong','Aurel answers',.92);shake(6);return
 }
 if(auto&&i===0&&z.kind===undefined)return;
 const cost=[0,28,40][i];if(p.mp<cost){hint('Restore mana with Starbolt',1.3);return}
 p.mp-=cost;p.cast=.18;face(p,z);
 const a=angle(p,z);
 if(i===0){
  p.cd[0]=.286;
  for(const s of has(2)?[0,-.17,.17]:[0])projectile(at(p,a+s,20),a+s,935,c,(has(0)?31:24)*(s?.55:1),1);
  sfx('bolt')
 }else if(i===1){p.cd[1]=4.2*cd;schoolSpell(z)}
 else if(i===2){p.cd[2]=5.8*cd;circle(z,184,.53,'star',101,'#ffc578');sfx('warn')}
}


function dashStep(dt){
 const x=p.x,y=p.y;
 p.x+=p.dvx*dt;p.y+=p.dvy*dt;bound(p);
 const dx=p.x-x,dy=p.y-y,length=Math.hypot(dx,dy);
 // Space the frost wake by ground covered, including glancing contact.
 while(p.trail<length){
  const u=p.trail/length,X=x+dx*u,Y=y+dy*u;
  const seed=(.17-p.dash+u*dt)*407;
  if(prefs.motion)effects.push({type:'echo',life:.19,max:.19,x:X,y:Y,face:p.face,back:p.back,
   u:dx/length,v:dy/length,seed});
  burst(X+9*Math.cos(seed),Y-54+Math.sin(seed*2.3)*31,'#95c8fb',prefs.motion?3:1,162,0);
  p.trail+=20
 }
 p.trail-=length;p.dash=Math.max(0,p.dash-dt);p.vx=p.vy=0
}
function walkStep(dt,x,y){
 const X=p.x,Y=p.y;
 if(dest){
  // Interpolate both axes with the same arrival time, using the same
  // oblique ground speeds as the keyboard and stick.
  const dx=dest.x-X,dy=dest.y-Y,time=Math.hypot(dx/287,dy/254);
  if(time<=dt){p.x=dest.x;p.y=dest.y;dest=null}
  else{p.x+=dx*dt/time;p.y+=dy*dt/time}
 }else{
  const rate=dt/(Math.hypot(x,y)||1);
  p.x+=x*287*rate;p.y+=y*254*rate
 }
 bound(p);
 const dx=p.x-X,dy=p.y-Y,distance=Math.hypot(dx/287,dy/254);
 if(distance<1e-7){p.vx=p.vy=p.walk=0;dest=null;return}
 p.vx=dx/dt;p.vy=dy/dt;
 if(p.cast<=0)face(p,{x:p.x+p.vx,y:p.y+p.vy});
 const before=p.walk;
 p.walk+=distance*4.1;
 if(prefs.motion&&Math.floor(before)<Math.floor(p.walk)){
  const side=Math.floor(p.walk)%2?1:-1,q=(Math.floor(p.walk)-before)/(p.walk-before);
  const length=Math.hypot(dx,dy),u=dx/length,v=dy/length;
  const max=region()===1?.74:.48;
  effects.push({type:'step',x:X+dx*q+u*11-v*side*4,y:Y+dy*q+v*6+u*side*3,
   u,v,side,max,life:max,seed:Math.floor(p.walk)*2.31})
 }
}
function updateMage(dt){
 for(let i=0;i<6;i++)p.cd[i]=Math.max(0,p.cd[i]-dt);
 for(const k of ['cast','immune','hurt'])p[k]=Math.max(0,p[k]-dt);
 p.charge=Math.min(100,p.charge+dt*1.72);p.mp=Math.min(100,p.mp+dt*7);
 const x=+(keys.has('KeyD')||keys.has('ArrowRight'))- +(keys.has('KeyA')||keys.has('ArrowLeft'))+stick.x;
 const y=+(keys.has('KeyS')||keys.has('ArrowDown'))- +(keys.has('KeyW')||keys.has('ArrowUp'))+stick.y;
 if(x||y)dest=null;
 if(p.dash>0){
  const time=Math.min(dt,p.dash);dashStep(time);dt-=time;
  if(dt<1e-8)return
 }
 walkStep(run.town&&p.mount>=0?dt*1.57:dt,x,y);
 if(attackMode||keys.has('KeyF'))use(0,attackMode!=='aim')
}
// Aurel banks beyond each edge, turning only when the full wingspan has cleared it.
const songDuration=3,launchEnd=.44,passEnd=2.16;
const songFront=d=>d.x+d.face*165;
function flySong(d,dt,side,ty){
 const a=d.flight,{dir,altitude}=a;
 const start=dir===1?-266:W+266,end=W-start;
 a.time+=dt;
 if(a.time<launchEnd){
  const t=a.progress=a.time/launchEnd,u=t*t*(2-t);
  d.x=a.x+(start-a.x)*u;
  d.y=a.y+(altitude-a.y)*u-94*Math.sin(t*Math.PI);
 }else if(a.time<passEnd){
  const t=a.progress=(a.time-launchEnd)/(passEnd-launchEnd);
  a.stage='pass';d.face=dir;
  d.x=start+(end-start)*t;d.y=altitude+84*Math.sin(t*Math.PI);
  const front=songFront(d);
  if(front>0&&front<W){
   // Emit along the moving front at the same rate on high-refresh displays.
   a.embers+=dt*(prefs.motion?112:36);
   while(a.embers>=1){
    a.embers--;burst(front+rand(-43,43),rand(190,860),'#ffc36c',3,170,0)
   }
  }
  for(const f of foes)if(!f.dead&&!a.swept.has(f.id)&&(front-f.x)*dir>=0){
   a.swept.add(f.id);ring(f,116,gold,.57,'sunfire');burst(f.x,f.y-26,gold,36,342);
   damage(f,f.kind===5?485:258,gold,true,'dragon');shake(4);sfx('fire')
  }
 }else{
  const t=a.progress=Math.min(1,(a.time-passEnd)/(songDuration-passEnd));
  const u=1-(1-t)**2;
  if(a.stage!=='return')a.side=side;
  a.stage='return';d.face=-dir;
  // Follow a moving mage through a dodge, even when crossing the side-switch line.
  a.side+=(side-a.side)*(1-Math.exp(-dt*5));
  const tx=p.x-149*a.side+Math.sin(age*1.35)*30;
  d.x=end+(tx-end)*u;
  d.y=altitude+(ty-altitude)*u-88*Math.sin(t*Math.PI)*(1-t);
  if(t===1)d.flight=null
 }
}
function updateDragon(dt){
 const d=dragon;
 d.cast-=dt;d.cd-=dt;
 if(p.x<305)d.follow=-1;else if(p.x>W-305)d.follow=1;
 else if(run.wave===2||run.wave===5||run.wave===8){
  // Keep the companion on the shoulder away from a nearby guardian.
  const guardian=foes.find(f=>isBoss(f)&&!f.dead);
  if(guardian&&Math.abs(guardian.x-p.x)>77&&dist(p,guardian)<434)d.follow=guardian.x<p.x?-1:1
 }
 const side=d.follow||1,ty=Math.max(248,p.y-76+Math.sin(age*1.2)*28);
 if(d.flight){flySong(d,dt,side,ty);return}
 const z=nearest(p,645);
 const tx=p.x-149*side+Math.sin(age*1.35)*30;
 d.x+=(tx-d.x)*(1-Math.exp(-dt*3));d.y+=(ty-d.y)*(1-Math.exp(-dt*2.7));
 if(d.cast<=0)d.face=z?z.x<d.x?-1:1:side;
 if(z&&d.cd<=0&&clearDelay<=0){
  d.cd=has(4)?.86:1.72;d.cast=.42;d.face=z.x<d.x?-1:1;
  const src={x:d.x+d.face*73,y:d.y-30};
  projectile(src,angle(src,z),665,gold,30,1,'ember',16);burst(src.x,src.y-42,gold,12,100)
 }
}
// The first toll strikes the nave floor. The second leaves its center safe.
const bell={core:190,edge:438,first:1.24,second:1.18};
function startToll(f){
 f.cd=4.15;f.cast=bell.first+bell.second+.34;
 hazards.push({type:'toll',owner:f,x:f.x,y:f.y,r:bell.core,inner:0,life:bell.first,max:bell.first,n:28,enemy:true});
 sfx('warn')
}
function soundToll(h){
 const d=onFloor(p,h);
 if(d>=h.inner&&d<h.r)wound(h.n);
 const edge=h.r;
 imprint(h);
 for(let j=0;j<32;j++){
  const t=j*TAU/32;
  burst(h.x+edge*Math.cos(t),h.y+.79*edge*Math.sin(t),'#ffc899',3,99,220)
 }
 shake(h.inner?5:8);sfx('bell');
 if(!h.inner){
  h.inner=bell.core;h.r=bell.edge;h.life=h.max=bell.second;h.n=24
 }
}
// The opening stays fixed after the cast. Start on the far shore to allow a walking escape.
function winterTide(f){
 const dir=p.y>=H/2?1:-1,side=p.x<468?1:p.x>W-468?-1:p.x<f.x?-1:1;
 const gap=clamp(p.x+side*228,268,W-268),late=f.hp<f.max*.5;
 const travel=late?1.13:1.38,duration=travel+1.05;
 f.cd=duration+.94;f.cast=duration+.18;
 hazards.push({type:'tide',enemy:true,owner:f,x:gap,y:dir>0?100:H-100,
  gap:late?99:119,dir,travel,life:duration,max:duration,r:41,n:27,spent:false});
 if(f.cycle===1)hint('Move between the gold lines to escape the ice.',duration+.32);
 sfx('chime')
}
function updateTide(h,dt){
 if(h.owner.dead){h.life=0;return}
 if(h.life>h.travel)return;
 if(h.life+dt>h.travel){sfx('tide');shake(3)}
 const progress=clamp(1-h.life/h.travel,0,1);
 h.y=100+(H-200)*(h.dir===1?progress:1-progress);
 if(!h.spent&&Math.abs(p.y-h.y)<=h.r&&Math.abs(p.x-h.x)>h.gap){
  h.spent=true;wound(h.n)
 }
}
function enemyAttack(f){
 const t=angle(f,p),n=f.dmg;
 f.cast=.45;f.cycle++;
 switch(f.kind){
  case 0:
   circle(p,57,.49,'claw',n,'#ff553b',true,f);f.cd=1.6;break;
  case 1:
   for(const a of [-.23,0,.23])projectile(f,t+a,211,'#ff735f',n,2,'orb',12);
   f.cd=2.65;break;
  case 2:
   f.aim={x:p.x,y:p.y};f.leap=.68;f.cd=2.4;
   circle(p,86,.68,'claw',n,'#ff553b',true,f);break;
  case 3:
   if(f.keeper){startToll(f);break}
   circle(f,158,.98,'slam',n,'#ff553b',true);f.cast=1.06;f.cd=2.75;sfx('warn');break;
  case 4:
   if(f.sovereign&&f.cycle%2){winterTide(f);break}
   if(f.cycle%2||f.sovereign){
    for(let i=0;i<10;i++)projectile(f,t+i*TAU/10,188,'#ff7450',14,2,'orb',13);
   }else{
    for(let i=-1;i<=1;i++)circle(at(p,t+Math.PI/2,i*140),99,.95,'curse',n,'#ff553b',true)
   }
   f.cd=2.45;sfx('warn');break;
  case 5:{
   const phase=f.hp/f.max<.52;
   f.cd=phase?1.82:2.46;f.cast=1.12;
   if(f.cycle%3===1){
    for(let i=0;i<(phase?5:3);i++)circle(i?at(p,t+i*1.75,171):p,105,1+i*.11,'curse',25,'#ff553b',true)
   }else if(f.cycle%3===2){
    for(let i=0;i<15;i++)projectile(f,t+i*TAU/15,205,'#ff6943',14,2,'orb',14)
   }else{
    dragonBreath.begin(f,t)
   }
   break
  }
 }
}
function updateEnemy(f,dt){
 f.spawn-=dt;f.hurt-=dt;f.mark-=dt;f.slow-=dt;f.freeze-=dt;f.burn-=dt;
 if(f.burn>0){f.burnTick-=dt;if(f.burnTick<=0){damage(f,9,'#ffaf55');f.burnTick=.55}}
 // The guardian's casting pose and the floor warning advance on the same clock.
 if(f.dead||f.spawn>0||f.freeze>0&&!((f.keeper||f.sovereign)&&f.cast>0))return;
 f.cast-=dt;f.cd-=dt;
 if(f.leap>0){
  f.leap-=dt;if(f.leap<.24){f.x+=(f.aim.x-f.x)*dt/(Math.max(0,f.leap)+dt);f.y+=(f.aim.y-f.y)*dt/(Math.max(0,f.leap)+dt)}
  return
 }
 if(f.kind===5&&f.shield){
  if(f.cd<=0){circle(p,128,1.16,'curse',28,'#ff553b',true);f.cd=2.3;f.cast=.85}
  return
 }
 if(f.cast>0)return;
 const d=f.keeper?onFloor(f,p):dist(f,p),t=angle(f,p),desired=f.keeper?188:[55,325,145,106,267,255][f.kind];
 face(f,p);
 const reach=f.sovereign?Infinity:f.keeper?bell.edge-40:desired+40;
 if(f.cd<=0&&d<reach&&p.hp>0){enemyAttack(f);return}
 let direction=d>desired?1:d<desired*.56&&[1,4,5].includes(f.kind)?-.7:0;
 let velocity=f.speed*dt*(f.slow>0?.48:1);
 if(f.keeper&&direction){
  f.stride+=velocity/95*Math.PI;
  velocity*=1-.48*Math.cos(f.stride*2)
 }
 f.x+=Math.cos(t)*velocity*direction;f.y+=Math.sin(t)*velocity*direction;
 if(f.kind===1||f.kind===4||f.kind===5){
  f.x+=Math.cos(t+Math.PI/2)*velocity*.65*Math.sin(age+f.seed);
  f.y+=Math.sin(t+Math.PI/2)*velocity*.65*Math.sin(age+f.seed)
 }
 for(const o of foes){
  if(o===f||o.dead)continue;
  const sep=dist(f,o)||.1;
  if(sep<f.r+o.r){const diff=(f.r+o.r-sep)*Math.min(.4,dt*7)*o.r/f.r;f.x+=(f.x-o.x)*diff/sep;f.y+=(f.y-o.y)*diff/sep}
 }
 bound(f)
}
function updateSpells(dt){
 for(const s of shots){
  s.life-=dt;s.x+=s.vx*dt;s.y+=s.vy*dt;
  if(s.owner===1){
   for(const f of foes)if(!f.dead&&!f.shield&&dist(s,f)<s.r+f.r){
    if(s.kind==='ember'){area(s,79,30,gold,()=>{},false,'dragon');ring(s,73,gold,.34,'nova')}
    else damage(f,s.n,s.c,false,'bolt');
    s.life=0;break
   }
  }else if(run.realm&&realm.block(s)){s.life=0}
  else if(dist(s,p)<s.r+17&&p.immune<=0){wound(s.n);s.life=0}
  if(Math.random()<.54)burst(s.x,s.y-39,s.c,1,39,12);
 }
 shots=shots.filter(s=>s.life>0&&s.x>-40&&s.x<W+40&&s.y>0&&s.y<H+40);
 for(const h of hazards){
  h.life-=dt;
  if(run.realm&&h.enemy)realm.hazard(h,dt);
  if(h.type==='tide'){updateTide(h,dt);continue}
  if(h.type==='toll'){
   if(h.owner.dead)h.life=0;
   else if(h.life<=0)soundToll(h);
   continue
  }
  if(h.type==='flame'){
   h.tick-=dt;
   if(h.tick<=0){area(h,h.r,10,h.c,marked,false);h.tick=.5}
   if(Math.random()<.67){const a=at(h,rand(0,TAU),rand(0,h.r));burst(a.x,a.y,h.c,2,70,-20)}
   continue
  }
  if(h.life>0)continue;
  if(h.enemy){
   if(h.type==='breath'){
    dragonBreath.release(h)
   }else{
    if(onFloor(p,h)<h.r)wound(h.n);
    if(h.type==='curse')arc({x:h.x-60,y:h.y-570},h,'#ff7559',4);
    imprint(h);burst(h.x,h.y,h.type==='curse'?'#e1b6e5':'#ff937a',15,159);
    if(h.type==='slam'){shake(6);sfx('fire')}
   }
  }else if(h.type==='star'){
   shake(7);sfx('fire');burst(h.x,h.y-18,gold,42,415);
   let shattered=false;
   for(const f of foes)if(!f.dead&&onFloor(h,f)<h.r+f.r){
    const chain=f.mark>0&&!f.shield;
    damage(f,h.n*(chain?2:1),gold,true,chain?'shatter':'star');
    if(chain){f.mark=0;shattered=true}
   }
   ring(h,h.r,shattered?colors[run.school]:h.c,.67,shattered?'shatter':'starfall')
  }
 }
 hazards=hazards.filter(h=>h.life>0)
}
function tick(dt){
 age+=dt;run.time+=dt;kick=Math.max(kick-dt*25,0);
 if((ann-=dt)<0)$('banner').style.opacity=0;
 if((hints-=dt)<0)$('hint').style.opacity=0;
 if(run.realm)realm.tick(dt);
 else if(p.hp>0){
  for(const q of queue)if(q.t<=age)spawn(q.kind,q.x,q.y,q.keeper,q.sovereign);
  queue=queue.filter(q=>q.t>age);
  updateMage(dt);updateDragon(dt);
  for(const f of foes)if(!f.dead)updateEnemy(f,dt);
  updateSpells(dt);
  foes=foes.filter(f=>!f.dead);
  for(const o of drops){
   o.life-=dt;const d=dist(p,o);
   if(d<120&&p.hp<p.max){o.x+=(p.x-o.x)*dt*6;o.y+=(p.y-o.y)*dt*6;if(d<39){heal(26);sfx('heal');o.life=0}}
  }
  drops=drops.filter(o=>o.life>0);
  if(!foes.length&&queue.length&&age>2&&queue[0].t>age+.82){
   let gap=queue[0].t-age-.82;queue.forEach(q=>q.t-=gap)
  }
  if(!foes.length&&!queue.length&&p.hp>0){
   if(!clearDelay){shots=[];hazards=[];sfx('rise');announce(run.wave===8?'The crown breaks':'Wave cleared','',1.4)}
   clearDelay+=dt;
   if(clearDelay>(run.wave===8?2.45:1.36)){
    if(run.wave===8)finish(true);else if([0,2,4,5,7].includes(run.wave))offer();else advance();
    return
   }
  }
 }else if((deathTimer+=dt)>1.1){finish(false);return}
 for(const a of particles){a.life-=dt;a.x+=a.vx*dt;a.y+=a.vy*dt;a.vy+=a.fall*dt;a.vx*=1-dt*1.5}
 for(const l of labels)l.life-=dt;
 for(const e of effects)e.life-=dt;
 particles=particles.filter(a=>a.life>0);labels=labels.filter(l=>l.life>0);effects=effects.filter(e=>e.life>0);
 updateHUD()
}

