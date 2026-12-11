// The local profile is independent of the original campaign's checkpoints.
const realm=(()=>{
 const appearances=['The Wanderer','The Winter Queen','The Stargazer','The Blind Oracle','The Fen Pilgrim','The Faceless Exile'];
 const steeds=['Ivory Drake','Veil Manta','Obsidian Seadrake'];
 const shades=['Moonstone','Pale gold','Ghostfire'];
 const gleam=['#afdfff','#f3d89d','#a5fbdf'];
 const citizens=['Aveline','Corven','Miriel','Theon','Isolde','Silas','Lirien','Edran','Yvaine','Rowan','Veyra','Berenice','Elyan','Orla','Luthen','Cerys'];
 const roles=['Warden','Mender','Evoker','Invoker'];
 const stats={C:[3,37,108,90,198],J:[1,28,97,206,138],S:[2,34,116,134,179],D:[5,51,134,184,230],W:[4,38,117,216,162]};
 const limits=[0,1,2,0,1,2];
 const hero={name:'Aster',look:0,aura:0,mount:0,clears:{},...read('lysmer',{})};
 let crew=[],site,room,tab=0,selected=0,draft,menu='',mountPage=0,focus=null,previous='',lastAttack='',delay=0;
 const profile=()=>stored=write('lysmer',hero);
 const completions=()=>Object.keys(hero.clears).map(Number);
 const owned=i=>!i||completions().some(n=>i===1?n<10:n>=10);
 const safe=s=>String(s).replace(/[^a-zA-Z '-]/g,'').slice(0,16).trim()||'Aster';
 hero.name=safe(hero.name);
 const field=(name,i)=>`<div class="effigy" aria-hidden="true" style="background-image:url('${art[name]}');background-position:${i%3*50}% ${i>2?100:0}%"></div>`;
 const btn=(id,name,extra='')=>`<button data-act="${id}" ${extra}>${name}</button>`;
 const writeText=(id,s)=>{if($(id).textContent!==s)$(id).textContent=s};
 function home(){
  menu='';refreshPrefs();
  document.body.classList.remove('inCity');
  $('menu').innerHTML=act('enter','Enter Lysmer',true)+act('dress','Customize Wizard')+act('how','Field Guide')+act('settings','Settings')+
   `<span class="saveText">${hero.name} &nbsp; · &nbsp; Wizard &nbsp; · &nbsp; Level 80</span>`
 }
 function open(which,content,style=''){
  const saved=$('overlay').querySelector('.routes')?.scrollTop||0;
  if(run){switchTo('pause')}else{release();$('home').inert=$('corners').inert=true}
  menu=modal=which;$('overlay').hidden=false;
  $('overlay').innerHTML=`<section class="folio ${style}">${content}</section>`;
  if(which==='find')$('overlay').querySelector('.routes').scrollTop=saved
 }
 function close(){
  menu=modal='';if(run)switchTo('play');else homeScreen()
 }
 function homeScreen(){switchTo('home');run=null;home()}
 function wardrobe(reset=false){
  if(reset)draft={look:hero.look,name:hero.name,aura:hero.aura};
  else draft.name=safe($('wizardName').value);
  open('dress',`<div class="illustration" style="--tone:${gleam[draft.aura]}">${field('wizards',draft.look)}</div>
   <div class="binding"><div class="eyebrow">Wizard &nbsp; · &nbsp; Level 80</div>
   <h2>${appearances[draft.look]}</h2>
   <label class="personal">Name <input aria-label="Wizard name" id="wizardName" maxlength="16" spellcheck="false" autocomplete="off" value="${draft.name}"></label>
   <div class="portraits">${appearances.map((a,i)=>btn('look'+i,field('wizards',i),`aria-label="${a}" title="${a}" aria-pressed="${i===draft.look}"`)).join('')}</div>
   <p>Staff light</p><div class="choicesLine">${shades.map((s,i)=>btn('tone'+i,s,`aria-pressed="${draft.aura===i}"`)).join('')}</div>
   ${act('wear',run?'Save Appearance':'Enter Lysmer',true)}${link('dismiss','Cancel')}</div>`,'wardrobe')
 }
 function stable(i=hero.mount){
  mountPage=i;
  open('stable',`<div class="illustration">${field('abyss',i)}</div><div class="binding">
   <div class="eyebrow">Lysmer &nbsp; · &nbsp; Stables</div><h2>${steeds[i]}</h2>
   <p>${['Bred in the high passes, these dragons know the way home through any blizzard.','Moonlight moves through its wings like a tide across glass.','An ancient current bears the oldest of the drakes to shore.'][i]}</p>
   <div class="portraits beasts">${steeds.map((s,j)=>btn('steed'+j,field('abyss',j),`aria-label="${s}" title="${s}" aria-pressed="${i===j}"`)).join('')}</div>
   ${owned(i)?act('equip',p.mount===i?'Dismount':'Ride in Lysmer',true):'<p>Complete any '+(i===1?'dungeon':'raid')+' to unlock.</p>'}
   ${link('dismiss','Back to the harbor')}</div>`,'wardrobe')
 }
 function finder(id=selected){
  selected=id;tab=id>=10?1:0;
  const q=voyages[id],bosses=q.rooms.filter(m=>m.name),victory=hero.clears[id];
  const first=tab?10:0;
  const list=voyages.slice(first,tab?18:10).map((v,i)=>btn('route'+(first+i),
    `<small>${String(i+1).padStart(2,'0')}</small>${v.name}<em>${hero.clears[first+i]?'✓':''}</em>`,
    `aria-pressed="${first+i===id}"`)).join('');
  open('find',`<div class="ledger">
    <div class="choicesLine">${btn('route0','Dungeons · 10',`aria-pressed="${!tab}"`)}${btn('route10','Raids · 8',`aria-pressed="${!!tab}"`)}</div>
    <div class="routes">${list}</div></div>
    <div class="destination" style="--place:url('${art[maps[bosses.at(-1).map]]}')">
    <div class="eyebrow">${tab?'Raid':'Dungeon'} &nbsp; · &nbsp; ${bosses.length} ${bosses.length===1?'boss':'bosses'}</div>
    <h2>${q.name}</h2><p>${q.lore}</p>
    <div class="lineup">${bosses.map(b=>b.name).join(' &nbsp; · &nbsp; ')}</div>
    <p class="fine">5 Wizards &nbsp; · &nbsp; You + 4 AI companions<br>${victory?'Best time '+timeText(victory.best)+' &nbsp; · &nbsp; '+victory.count+' clears':'Mount reward &nbsp; · &nbsp; '+steeds[tab+1]}</p>
    ${act('join','Join Instantly',true)}${link('dismiss','Back to Lysmer')}</div>`,'atlas')
 }
 function guide(){
  previous=menu;
  open('how',`<div class="eyebrow">Level 80 &nbsp; · &nbsp; Wizard</div><h2>Field Guide</h2>
  <p>Move with WASD, the arrow keys, or a right-click. Scroll to zoom. Click a traveler to inspect their mount. Press M to ride and J to open the group finder.</p>
  <p>Hold F to target nearby enemies or hold the left mouse button to aim. Q freezes and marks a group. E calls down a star for double damage on marked foes. R summons Aurel at full charge.</p>
  <p>Press Space to dodge and 1 to drink a tonic. Leave red fractures before they fill. Cross the moving wall through its golden opening.</p>
  <p>Your Warden draws attacks. Your Mender heals the weakest Wizard. Both casters focus fire. Survive to the next chamber to revive fallen companions.</p>
  ${act('howBack','Back',true)}`,'parchment')
 }
 function pause(){
  if(!run?.realm||!['play','pause'].includes(screenName))return;
  open('rest',`<div class="eyebrow">${run.town?'Lysmer':site.name}</div><h2>Paused</h2>
   ${act('resumeWorld','Resume',true)}${act('how','Field Guide') +act('settings','Settings')}
   ${run.town?act('dress','Customize Wizard'):act('returnCity','Leave for Lysmer')}
   ${act('home','Title Screen')}<p class="fine">${stored?'Your collection is saved locally.':'Changes are available in this tab only.'}</p>`,'parchment')
 }
 function back(){
  if(menu==='result')return true;
  if(modal==='settings')return false;
  if(menu==='how'&&previous==='rest'){pause();return true}
  if(menu){close();return true}
  return false
 }
 const maps=['vigil','deep','starcourt','lysmer','reef','eclipse'];
 const city=()=>startWave({realm:true,town:true,wave:0,school:0,tier:1,time:0,kills:0,relics:[],map:3});
 function enter(id,stage=0){
  selected=id;site=voyages[id];room=site.rooms[stage];
  startWave({realm:true,town:false,site:id,stage,map:room.map,wave:limits[room.map]*3,school:0,tier:1,spent:false,
   kills:stage?run.kills:0,time:stage?run.time:0,relics:[0,2,3]})
 }
 function key(e){
  if(screenName!=='play'||!run?.town||e.repeat)return false;
  const a={KeyJ:'find',KeyM:'ride',KeyC:'dress',KeyB:'stable'}[e.code];
  if(!a)return false;
  e.preventDefault();action(a);return true
 }
 function action(a){
  const t=a.match(/^(look|tone|steed|route)(\d+)$/);
  if(t){
   const n=Number(t[2]);
   if(t[1]==='route')finder(n);
   else if(t[1]==='steed')stable(n);
   else {draft[t[1]==='tone'?'aura':'look']=n;wardrobe()}
   return true
  }
  if(!['enter','dress','wear','how','howBack','dismiss','find','join','stable','equip','ride','returnCity','repeatRun','resumeWorld'].includes(a))return false;
  music.unlock();sfx('select');
  switch(a){
   case 'enter':case 'returnCity':city();break;
   case 'dress':wardrobe(true);break;
   case 'wear':
    Object.assign(hero,draft,{name:safe($('wizardName').value)});profile();
    if(run?.town){p.look=hero.look;p.aura=hero.aura;p.mount=-1;writeText('heroName',hero.name);close()}else city();
    break;
   case 'how':guide();break;
   case 'howBack':if(previous==='rest')pause();else close();break;
   case 'dismiss':case 'resumeWorld':close();break;
   case 'find':finder();break;
   case 'join':case 'repeatRun':enter(selected);break;
   case 'stable':stable();break;
   case 'equip':
    if(owned(mountPage)){hero.mount=mountPage;profile();p.mount=p.mount===mountPage?-1:mountPage;close()}
    break;
   case 'ride':p.mount=p.mount<0?hero.mount:-1;break
  }
  return true
 }

 function start(){
  menu=modal=lastAttack='';focus=null;crew=[];delay=0;
  document.body.classList.toggle('inCity',!!run.town);
  Object.assign(p,{x:run.town?789:570,y:run.town?600:562,max:320,hp:320,charge:100,
   mount:-1,look:hero.look,name:hero.name,aura:hero.aura});
  bound(p);dragon.x=p.x-142;dragon.y=p.y-44;
  setupHUD();writeText('heroName',hero.name);writeText('level','Wizard  ·  80 MAX');$('buffs').replaceChildren();
  $('company').replaceChildren();$('cityMenu').replaceChildren();
  if(run.town){
   $('quest').innerHTML='<b>Lysmer</b>Harbor of the Veil';
   $('cityMenu').innerHTML=btn('dress','Wizard <kbd>C</kbd>')+btn('stable','Stables <kbd>B</kbd>')+btn('ride','Mount <kbd>M</kbd>')+btn('find','Group Finder <kbd>J</kbd>');
   const spots=[[385,533,0],[590,409,-1],[1056,431,1],[1261,620,2],[334,761,-1],[934,769,-1],[664,759,-1],[1183,734,-1],[862,391,-1],[501,584,-1],[226,657,-1],[1358,501,-1]];
   crew=spots.map(([x,y,mount],i)=>({x,y,name:citizens[i],look:(i+1)%6,mount,aura:i%3,face:x<805?1:-1,
    hp:1,wait:i===7||i===10?.08:2+i*.26,walk:0,home:{x,y},seed:i*.71}));
   hint('Right-click to move   ·   Select a traveler to inspect   ·   J opens the Group Finder',6);
   return
  }
  $('quest').innerHTML=`<b>${site.name}</b>${run.site>=10?'Raid':'Dungeon'} &nbsp; · &nbsp; Chamber ${run.stage+1} of ${site.rooms.length}`;
  const offset=run.site*3%citizens.length;
  crew=roles.map((role,i)=>{
   const max=i===0?395:221,a={role,i,name:citizens[(offset+i)%citizens.length],look:(hero.look+1+i)%6,mount:-1,aura:i%3,
    x:[707,355,581,382][i],y:[556,625,735,476][i],hp:max,max,walk:0,hurt:0,cast:0,face:1,cd:.54+i*.21,immune:0,seed:i*.84};
   bound(a);return a
  });
  $('company').innerHTML=crew.map(a=>`<div><span>${a.name}</span> ${a.role}<i><b></b></i></div>`).join('');
  for(const [i,s] of [...room.roster].entries())summon(s,i);
  announce(run.stage?'Chamber '+(run.stage+1):site.name,room.name||'Clear the passage',1.72);
  if(!run.stage)hint('Hold F to cast   ·   Q then E to shatter   ·   Space to dodge   ·   R for Dragonsong',4.5);
  updateHUD()
 }
 function summon(s,i){
  const [kind,r,h,reach,hp]=stats[s],boss=!!room.name&&i===0,raid=run.site>=10;
  const max=Math.round((boss?run.site===17?14750:raid?6950+run.stage*860:3670+run.site*135:hp*(raid?4.5:1.78))*(1+run.wave*.085));
  const f={species:s,boss,kind,id:++uid,hp:max,max,x:[1027,1215,931,1248][i],y:[459,306,704,557][i],
   r:boss?76:r,h:boss?(s==='D'?242:221):h,speed:boss?78:104,reach:boss?198:reach,mark:0,freeze:0,burn:0,dead:false,
   cast:0,phase:0,cycle:0,face:-1,hurt:0,cd:.95+i*.43,seed:rand(0,6.28),slow:0,spawn:.42};
  bound(f);foes.push(f);ring(f,boss?159:74,'#bfd8e5',.89,'seal')
 }
 function move(a,z,speed,dt){
  const d=dist(a,z);
  if(d<4){a.walk=0;return}
  const u=Math.min(1,speed*dt/d);face(a,z);
  a.x+=(z.x-a.x)*u;a.y+=(z.y-a.y)*u;a.walk+=dt*(speed>140?8:5);bound(a)
 }
 function promenade(dt){
  for(const a of crew){
   a.wait-=dt;
   if(a.wait<=0){
    const parading=a.mount>=0;
    const aim=at(a.home,rand(0,TAU),parading?rand(72,184):rand(110,360));bound(aim);
    if(dist(aim,p)>125&&crew.every(b=>a===b||dist(aim,b.to||b)>91))a.to=aim;
    a.wait=rand(5.2,11)
   }
   if(a.to){move(a,a.to,a.mount>=0?97:73,dt);if(dist(a,a.to)<5){a.to=null;a.walk=0}}
  }
  focus=pointer.active?underPointer():null;
  const ride=$('cityMenu').querySelector('[data-act=ride]'),label=p.mount<0?'Mount':'Dismount';
  if(ride.firstChild.nodeValue!==label+' ')ride.firstChild.nodeValue=label+' '
 }
 function underPointer(){
  return realm3d.pick(pointer,crew)
 }
 function inspect(){
  const a=underPointer();if(!a)return false;
  open('inspect',`<div class="illustration">${a.mount>=0?field('abyss',a.mount):field('wizards',a.look)}</div>
   <div class="binding"><div class="eyebrow">Wizard · Level 80 · AI</div><h2>${a.name}</h2>
   <p>${appearances[a.look]}</p><p>${a.mount<0?'On foot':'Riding the '+steeds[a.mount]}</p>${act('dismiss','Back to Lysmer',true)}</div>`,'wardrobe');
  return true
 }
 function hazard(h,dt){
  if(h.type!=='tide'&&h.life>0||h.owner?.dead||h.caster&&!foes.some(f=>f.id===h.caster&&!f.dead))return;
  if(h.type==='tide'&&h.life>h.travel)return;
  for(const a of crew){
   if(h.type==='tide'){
    const pos=clamp(1-h.life/h.travel,0,1),y=100+(H-200)*(h.dir===1?pos:1-pos);
    if(Math.abs(a.y-y)>h.r||Math.abs(a.x-h.x)<=h.gap)continue;
    h.touched??=new Set();if(h.touched.has(a))continue;h.touched.add(a)
   }else if(h.type==='breath'?!dragonBreath.contains(h,a):onFloor(h,a)>=h.r||onFloor(h,a)<(h.inner||0))continue;
   hurtAlly(a,h.n)
  }
 }
 function hurtAlly(a,n){
  if(a.immune>0||a.hp<=0)return;
  a.hp=Math.max(0,a.hp-Math.ceil(n*(a.i?1.24:.88)));a.immune=.5;a.hurt=.3
 }
 function block(s){
  for(const a of crew)if(a.hp>0&&a.immune<=0&&dist(a,s)<s.r+18){hurtAlly(a,s.n);return true}
  return false
 }
 function evade(a){
  for(const h of hazards){
   if(!h.enemy)continue;
   if(h.type==='tide'&&Math.abs(h.x-a.x)>h.gap-22)return {x:h.x,y:a.y};
   if(h.type==='breath'){
    if(!dragonBreath.contains(h,a))continue;
    const dir=((a.x-h.x)*h.uy-(a.y-h.y)*h.ux)>0?1:-1;
    return {x:a.x+dir*h.uy*135,y:a.y-dir*h.ux*135}
   }
   const d=onFloor(h,a);
   if(d>h.r+25||d<(h.inner||0)-25)continue;
   if(h.inner)return h;
   return at(h,angle(h,a),h.r*1.3+29)
  }
 }
 function companion(a,dt){
  if(a.hp<=0)return;
  a.cd-=dt;a.cast-=dt;a.hurt-=dt;a.immune-=dt;
  const f=nearest(p);if(!f)return;
  const avoid=evade(a),z=a.i===0?at(f,angle(f,p),114):at(p,[0,2.98,1.09,4.28][a.i],173);
  if(dist(f,z)>508)Object.assign(z,at(f,angle(f,z),435));
  bound(z);move(a,avoid||z,avoid?251:156,dt);
  if(a.cast<=0)face(a,f);
  if(a.cd>0||f.spawn>0)return;
  if(a.i===1){
   const ally=[p,...crew].filter(b=>b.hp>0).sort((u,v)=>u.hp/u.max-v.hp/v.max)[0];
   if(ally.hp<ally.max*.87){
    if(ally===p)heal(28);else ally.hp=Math.min(ally.max,ally.hp+37);
    a.cd=2.15;a.cast=.32;face(a,ally);arc(a,ally,'#95d6c2',.64);return
   }
  }
  if(dist(f,a)>557)return;
  a.cd=[1.29,1.77,1.24,1.57][a.i];a.cast=.21;
  const c=['#accadd','#91dace','#afbdfe','#efd4ae'][a.i];
  arc(a,f,c,.46);
  damage(f,[22,15,35,40][a.i],c,false,'ally')
 }

 const calls={T:'Echoing Bell',W:'Winter Tide',B:'White Breath',K:'Breaking Shell',U:'Undertow',O:'Starburst',X:'Falling Choir',F:'Shard Fan'};
 function enemy(f,dt){
  for(const key of ['hurt','freeze','slow','mark','spawn','cast','cd'])f[key]-=dt;
  if(f.dead||f.spawn>0||f.freeze>0&&!f.boss)return;
  const tank=crew[0],z=tank.hp>0&&(f.cycle%3!==1)&&dist(tank,f)<460?tank:p;
  if(f.cast>0)return;
  const d=dist(f,z),t=angle(f,z);
  face(f,z);
  if(d>f.reach)move(f,z,f.speed*(f.slow>0?.55:1),dt);
  for(const other of foes){
   if(other===f||other.dead)continue;
   const sep=dist(other,f)||1;
   if(sep<f.r+other.r+18){
    const u=dt*112/sep;f.x+=(f.x-other.x)*u;f.y+=(f.y-other.y)*u
   }
  }
  bound(f);
  if(f.cd>0||!f.boss&&d>f.reach+50)return;
  const final=run.site===17,low=f.hp/f.max;
  const phase=final?(low<.32?2:low<.67?1:0):+(low<.48);
  if(phase!==f.phase){f.phase=phase;f.cycle=0;sfx('chime')}
  const score=!f.boss?({C:'K',S:'UF',J:'F',D:'UF',W:'FU'}[f.species]):phase===0?room.score:final&&phase===1?'WBU':room.last;
  const code=score[f.cycle++%score.length];
  if(f.boss)lastAttack=calls[code];
  const n=f.boss?(run.site<10?24:35):15;
  f.cast=.49;f.cd=f.boss?(phase?1.87:2.31):2.64;
  switch(code){
   case 'B':dragonBreath.begin(f,angle(f,p));break;
   case 'T':startToll(f);break;
   case 'W':winterTide(f);break;
   case 'K':circle(z,f.boss?158:86,.92,f.boss?'slam':'claw',n,'#ff7559',true,f);break;
   case 'F':for(const u of [-.32,0,.32])projectile(f,t+u,244,'#ff9b87',n*.72,2,'orb',11);break;
   case 'O':for(let i=0;i<14;i++)projectile(f,t+i*TAU/14,201,'#e17e79',n*.7,2,'orb',12);break;
   case 'X':for(const a of [p,...crew])if(a.hp>0)circle(a,97,1.31,'curse',n,'#ff7559',true);break;
   case 'U':for(let j=-1;j<=1;j++)circle(at(p,t+Math.PI/2,155*j),86,1.09,'curse',n,'#ff7559',true);break
  }
 }
 function slain(f){
  if(!f.boss)return;
  sfx('chime');shake(6);ring(f,262,'#bfdaed',.93,'seal');
  hazards=hazards.filter(h=>!h.enemy);shots=shots.filter(s=>s.owner===1)
 }
 function result(won){
  const before=owned(run.site<10?1:2),old=hero.clears[run.site];
  if(won){
   hero.clears[run.site]={count:(old?.count||0)+1,best:Math.min(run.time,old?.best||Infinity)};
   profile();sfx('win')
  }
  open('result',`<div class="eyebrow">${won?'Expedition complete':'Your party has fallen'}</div>
   <h2>${site.name}</h2><p>${run.kills} defeated &nbsp; · &nbsp; ${timeText(run.time)} &nbsp; · &nbsp; ${completions().length} / 18 cleared</p>
   ${won&&!before?`<p>Mount unlocked &nbsp; · &nbsp; ${steeds[run.site<10?1:2]}</p>`:''}
   ${!stored?'<p>Progress is available in this tab only.</p>':''}
   ${act(won?'returnCity':'repeatRun',won?'Return to Lysmer':'Try Again',true)}
   ${act(won?'repeatRun':'returnCity',won?'Run Again':'Return to Lysmer')}</section>`,'parchment')
 }
 function tick(dt){
  if(run.town){updateMage(dt);promenade(dt);return}
  if(p.hp<=0){
   if((deathTimer+=dt)>1.1)result(false);return
  }
  updateMage(dt);
  if(dragon.flight)updateDragon(dt);
  for(const a of crew)companion(a,dt);
  for(const f of foes)enemy(f,dt);
  updateSpells(dt);foes=foes.filter(f=>!f.dead);
  for(const o of drops){
   o.life-=dt;
   if(dist(p,o)<127&&p.hp<p.max){
    o.x+=(p.x-o.x)*dt*7;o.y+=(p.y-o.y)*dt*7;
    if(dist(p,o)<38){heal(29);o.life=0;sfx('heal')}
   }
  }
  drops=drops.filter(o=>o.life>0);
  if(!foes.length&&p.hp>0){
   if(!clearDelay){shots=[];hazards=[];sfx('rise')}
   clearDelay+=dt;
   if(clearDelay>1.19){if(run.stage+1<site.rooms.length)enter(run.site,run.stage+1);else result(true)}
  }
 }
 function hud(){
  const b=foes.find(isBoss),el=$('boss');
  el.hidden=!b;
  if(b){
   let name=room.name+(run.site===17?'   ·   '+['I','II','III'][b.phase]:'');
   if(lastAttack&&b.cast>0)name+='   ·   '+lastAttack;
   if(name!==el.firstElementChild.textContent)el.firstElementChild.textContent=name;
   el.className='';el.querySelector('i').style.width=clamp(b.hp/b.max*100,0,100)+'%'
  }
  crew.forEach((a,i)=>{
   const line=$('company').children[i];if(!line)return;
   const ratio=Math.round(a.hp*100/a.max);
   if(line.dataset.hp===String(ratio))return;
   line.dataset.hp=ratio;line.querySelector('b').style.width=ratio+'%';line.classList.toggle('fallen',a.hp<=0)
  })
 }
 function actor(a){
  if(a.hp<=0&&a!==p)return;
  const player=a===p,horse=a.mount>=0,ray=a.mount===1;
  const size=horse?(player?211:183):player?142:117;
  const s=horse?sprites.abyss[a.mount]:sprites.wizards[a.look];
  const t=prefs.motion?age*1.73+(a.seed||0):0;
  const stride=a.walk&&prefs.motion?Math.sin(a.walk*2.3):0;
  const bob=(ray?17+Math.sin(t)*6:Math.abs(stride)*4)+(prefs.motion?1.2*Math.sin(t):0);
  const alpha=player?(a.dash>0?.52:a.hp<=0?1-deathTimer:1):a.y>p.y&&a.y-p.y<size&&Math.abs(a.x-p.x)<(horse?125:65)?.45:1;
  shadow(a.x,a.y,horse?90:43,ray);
  if(player||a===focus)glow(a.x,a.y-47,size*.9,gleam[a.aura],player?.26:.34,.9,'screen');
  const anchor=horse?.51:[.59,.57,.59,.56,.57,.57][a.look];
  sprite(s,a.x,a.y-bob,size,a.face,anchor,alpha,(a.hurt||0)*1.7,!ray,stride*.029+(a.cast>0?.077:0));
  if(!horse){
   const dx=[.225,.18,.18,.21,.21,.202][a.look],dy=[.88,.91,.88,.919,.88,.88][a.look];
   const x=a.x+a.face*(dx+(a.cast>0?.063:0))*size,y=a.y-bob-dy*size;
   const col=gleam[a.aura];glow(x,y,a.cast>0?55:21,col,.59+.15*Math.sin(t));
   glow(x,y,a.cast>0?12:6,'#efffff',.91);
   if(player){
    for(let i=0;i<5;i++){
     const u=(t*.25+i*.2)%1;
     glow(x+Math.sin(i*2.8+t)*u*19,y-u*29,3.3,col,.86*(1-u))
    }
   }
  }
 }
 function creature(f,opacity=1){
  const {x,y,species:s,boss}=f,air=s==='W'||s==='J';
  const breath=s==='D'&&!f.dead?dragonBreath.pose(f):null;
  const img=s==='D'?sprites.dragons[breath?4:3]:s==='W'?sprites.dragons[Math.sin(age*5.2)>0?0:1]:sprites.abyss['CJS'.indexOf(s)+3];
  const t=prefs.motion?age*2.7+f.seed:0;
  const h=breath?.height??f.h,base=y+(s==='D'&&boss?(breath?12:20):0)-(air?20+Math.sin(t)*9:Math.abs(Math.sin(t))*3);
  const cover=y>p.y&&y-p.y<h&&Math.abs(x-p.x)<h*.49;
  const alpha=opacity*clamp(1-f.spawn*2,0,1)*(cover?.55:1);
  shadow(x,y,f.r*1.73,air);
  if(f.freeze>0)glow(x,y-h*.46,h,'#9edaff',.41,.93,'screen');
  sprite(img,x,base,h,breath?.dir??f.face,s==='D'?.55:.50,alpha,f.hurt*3,!air,breath?.tilt??Math.sin(t)*.019);
  if(breath)dragonBreath.plume(breath,alpha);
  if(f.dead)return;
  if(f.mark>0)emanations.mark(f,colors[0]);
  if(f.freeze>0)magic(0,x,y-31,100,83,.59);
  if(!boss&&f.hp<f.max){
   const yy=base-h-5;seg(x-30,yy,x+30,yy,'#030508',5);seg(x-29,yy,x-29+58*f.hp/f.max,yy,'#bd6363',2.4)
  }
 }
 function paint(a){
  if(a.species)creature(a);else actor(a)
 }
 function names(){
  if(!run.town)return;
  ctx.save();ctx.textAlign='center';ctx.font='500 15px Cinzel,Georgia,serif';
  ctx.shadowColor='#000';ctx.shadowBlur=5;
  for(const a of [p,...crew]){
   if(a!==p&&a!==focus&&a.mount<0)continue;
   ctx.fillStyle=a===p?'#e7f7ff':'#c1d4e6';
   ctx.fillText(a.name,a.x,a.y-(a.mount<0?(a===p?150:128):(a===p?223:199)))
  }
  ctx.restore()
 }
 return {enabled:true,home,start,pause,back,action,key,inspect,tick,hud,slain,block,hazard,paint,creature,names,party:()=>crew,focus:()=>focus,maps}
})();
