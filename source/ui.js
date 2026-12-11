
const $=id=>document.getElementById(id);
const clamp=(v,l,h)=>Math.max(l,Math.min(v,h));
const read=(k,f)=>{try{return JSON.parse(localStorage.getItem('aetheria.d1.'+k))??f}catch{return f}};
const write=(k,v)=>{try{localStorage.setItem('aetheria.d1.'+k,JSON.stringify(v));return true}catch{return false}};
let prefs={tier:1,music:48,effects:66,muted:false,damage:false,motion:!matchMedia('(prefers-reduced-motion: reduce)').matches,assist:true,...read('preferences',{})};
let save=read('game',null),record=read('record',null),stored=true;
let screenName='home',modal='',run=null,p=null,dragon=null,choiceList=[],hints=0,ann=0;
const iconPaths={
 sound:'M3 9h4l5-4v14l-5-4H3z M16 8q4 4 0 8 M19 5q7 7 0 14',
 mute:'M3 9h4l5-4v14l-5-4H3z M16 9l6 6m0-6-6 6',
 full:'M4 10V4h6 M14 4h6v6 M4 14v6h6 M20 14v6h-6',
 shrink:'M10 4v6H4 M14 4v6h6 M4 14h6v6 M20 14h-6v6',
 book:'M12 6Q7 3 2 5v14q5-2 10 1 5-3 10-1V5q-5-2-10 1v14 M5 9l4 .7 M5 12l4 .7 M15 9.7l4-.7 M15 12.7l4-.7',
 gear:'M10 2h4l.7 2.7 2.2 1.1 2.6-.7 2 3.4-2 2v3l2 2-2 3.4-2.6-.7-2.2 1.1L14 22h-4l-.7-2.7-2.2-1.1-2.6.7-2-3.4 2-2v-3l-2-2 2-3.4 2.6.7 2.2-1.1z M15.5 12a3.5 3.5 0 1 0-7 0 3.5 3.5 0 1 0 7 0',
 back:'M20 12H4 M11 5l-7 7 7 7',
 pause:'M7 5h2v14H7z M15 5h2v14h-2z'
};
const ico=n=>`<svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.55" stroke-linecap="round" stroke-linejoin="round"><path d="${iconPaths[n]}"/></svg>`;
const act=(action,title,prime=false,icon='')=>`<button class="action ${prime?'primary':''}" data-act="${action}"><i class="side"></i>${icon?ico(icon):''}${title}<i class="side"></i></button>`;
const link=(action,title,icon='')=>`<button class="link" data-act="${action}">${icon?ico(icon):''}${title}</button>`;
const sig=n=>`<i class="sig" style="--x:${n%4*100/3}%;--y:${Math.floor(n/4)*100}%"></i>`;
const crest='<svg class="crest" aria-hidden="true"><use href="#crest"/></svg>';
const classes=[
 ['Frostbinder','Freeze enemies in place. Shatter them with a falling star.',1,'#85d5ff','Winter’s Grasp'],
 ['Pyromancer','Set the ground ablaze. Ignite entire packs with one spell.',2,'#ff994f','Cinderfall'],
 ['Stormcaller','Chain lightning between foes. Strike isolated targets twice.',5,'#c7a2ff','Thunderhead']
];
const relics=[
 ['Rime Crown','Your bolts slow enemies and deal 30% more damage.'],
 ['Phoenix Feather','Return once at half health if you fall.'],
 ['Sundered Prism','Each bolt splits into two more at 55% power.'],
 ['Sands of Aion','Spells and dodges recover 30% faster.'],
 ['First Covenant','Your dragon strikes twice as often and gains power faster.'],
 ['Blood Chalice','Gain 45 maximum health and heal 5 with every kill.']
];
const regions=['Sunfall Priory','The Frozen Mere','Crown of Heaven'];
const chapter=['I','II','III'];
const region=()=>Math.floor(run.wave/3);
const timeText=n=>Math.floor(n/60)+'m '+String(Math.floor(n%60)).padStart(2,'0')+'s';
const onTouch=()=>matchMedia('(pointer:coarse)').matches;
const images={};
for(const node of document.querySelectorAll('script[data-art]')){
 const k=node.dataset.art,b64=node.textContent;
 const bytes=Uint8Array.fromBase64?Uint8Array.fromBase64(b64):Uint8Array.from(atob(b64),c=>c.charCodeAt(0));
 const url=art[k]=URL.createObjectURL(new Blob([bytes],{type:'image/'+node.dataset.type}));node.remove();
 const im=images[k]=new Image();im.src=url;
 if(k==='eclipse')document.documentElement.style.setProperty('--ward','url('+url+')');
 if(['orders','relics','grimoire','incised','reliquary'].includes(k))document.documentElement.style.setProperty('--'+k,'url('+url+')');
}
function refreshPrefs(){
 document.body.classList.toggle('reduced',!prefs.motion);
 $('sound').innerHTML=ico(prefs.muted?'mute':'sound');
 $('sound').setAttribute('aria-label',$('sound').title=prefs.muted?'Enable audio':'Mute audio');
 $('full').innerHTML=ico(document.fullscreenElement?'shrink':'full');
 $('pause').innerHTML=ico('pause');music.levels()
}
function switchTo(screen){
 release();screenName=screen;modal='';
 const game=['play','reward','defeat','pause'].includes(screen);
 document.body.classList.toggle('playing',screen==='play');
 $('home').hidden=$('corners').hidden=screen!=='home';
 $('selection').hidden=screen!=='choose';
 $('sky').hidden=$('shade').hidden=game;
 $('hud').hidden=!game||screen!=='play';
 $('overlay').hidden=!['reward','defeat','pause','win'].includes(screen);
 $('home').inert=$('corners').inert=false;if(screen!=='choose')$('selection').replaceChildren();if($('overlay').hidden)$('overlay').replaceChildren();
 $('overlay').className=screen==='win'?'finish':'';
 $('toolTip').hidden=true;
 if(!game)$('sky').style.setProperty('--sky','url('+art[screen==='win'?'horizon':'pilgrim']+')');
 document.activeElement?.blur()
}
function home(){
 switchTo('home');run=null;
 if(realm.enabled){realm.home();return}
 $('menu').innerHTML=(save?act('continue','Continue',true)+act('new','New Journey'):act('new','Begin Journey',true))+act('guide','Field Guide',false,'book')+act('settings','Settings',false,'gear');
 if(save)$('menu').insertAdjacentHTML('beforeend',`<span class="saveText">${classes[save.school][0]} &nbsp;·&nbsp; ${regions[Math.floor(save.wave/3)]} &nbsp;·&nbsp; Wave ${save.wave%3+1}</span>`);
 refreshPrefs()
}
const tiers=['Story','Veteran','Mythic'];
function selectMage(){
 switchTo('choose');
 $('selection').innerHTML=`<div class="eyebrow">The Dragon Pact</div><h2>Choose your magic</h2><p class="lead">Join Aurel, the ivory dragon, and free Vaelora from the Ashen Crown.</p><div class="choices">${classes.map(([name,desc,n,c],i)=>`<button class="choice" style="--x:${i*50}%;--accent:${c}" data-act="mage-${i}"><div class="painting"></div><div class="description">${sig(n)}<h3>${name}</h3><p>${desc}</p></div></button>`).join('')}</div><div class="selectTail">${link('home','Back','back')}<div class="tiers" aria-label="Difficulty">${tiers.map((t,i)=>`<button data-act="tier-${i}" aria-pressed="${i===prefs.tier}">${t}</button>`).join('')}</div></div>`
}
function panel(title,content,tag=''){
 $('overlay').hidden=false;
 $('overlay').innerHTML=`<section class="panel">${tag?`<div class="eyebrow">${tag}</div>`:crest}<h2>${title}</h2>${content}</section>`
}
function submenu(name){
 modal=name;release();$('home').inert=true;$('corners').inert=true;
 const rows=a=>a.map(([k,d])=>`<div class="row"><strong>${k}</strong><span>${d}</span></div>`).join('');
 if(name==='guide')panel('Field Guide',
 rows(onTouch()?[
 ['Move','Drag on the left side of the arena.'],['Cast','Hold Cast for auto-aim or aim on the right side.'],['Other spells','Tap a spell to aim at the nearest enemy.']
 ]:[
 ['Move','WASD, arrows or right-click the ground.'],['Cast','Hold left click to aim, or hold F to target the nearest foe.'],
 ['Q · E','Cast your school spell, then call a falling star.'],['Space','Dodge in your movement direction.'],['R · 1','Call Aurel at full charge, or drink a tonic.'],['Esc','Pause and inspect your relics.']
 ])+'<p>Step clear of red marks before they fill. Your bolts restore mana. Cast Falling Star on marked foes for double damage. Pick up red sparks to heal.</p><div class="guideEnd">'+link('back','Back','back')+act('bestiary','Bestiary',true)+'</div>','The Archmage’s Codex');
 if(name==='settings')panel('Settings',[['music','Music'],['effects','Sound effects'],['muted','Mute all audio'],['motion','Camera shake & motion'],['damage','Damage numbers'],['assist','Assist spell aim']].map(([key,title])=>`<label class="row">${title}<input data-opt="${key}" ${typeof prefs[key]==='number'?`type="range" min="0" max="100" value="${prefs[key]}"`:`type="checkbox" ${prefs[key]?'checked':''}`}></label>`).join('')+act('back','Done',true),'Game options');
 if(name==='relics')panel('Relics',rows(run.relics.map(i=>relics[i]))+act('back','Back',true),'Artifacts of the realm');
 if(name==='replace')panel('New journey',`<p>Beginning a new journey replaces the saved ${classes[save.school][0]} checkpoint when you choose a school.</p>${act('choose','Choose magic',true)}${link('back','Cancel')}`);
}
function pause(){
 if(run?.realm){realm.pause();return}
 if(!run||!['play','pause'].includes(screenName))return;
 switchTo('pause');
 panel('Paused',`<div class="menuStack">${act('resume','Resume',true)}${act('guide','Field Guide')}${run.relics.length?act('relics','Relics'):''}${act('settings','Settings')}${act('home','Title Screen')}</div><p>${stored?'Progress saved at the start of this wave.':'Checkpoint available in this tab only.'}</p>`,regions[region()])
}
function back(){
 if(realm.enabled&&realm.back())return;
 if(modal==='bestiary'){submenu('guide');return}
 if(modal){modal='';if(screenName==='pause')pause();else {$('home').inert=$('corners').inert=false;$('overlay').hidden=true;$('overlay').replaceChildren()}return}
 if(screenName==='play')pause();else if(screenName==='pause')switchTo('play');else if(screenName==='choose')home()
}
function finish(success){
 switchTo(success?'win':'defeat');
 if(!success){
  panel('The veil holds',`<p>Aurel carries you back to the last ward. Your relics are safe.</p>${act('continue','Retry Wave',true)}${link('home','Title screen')}`,regions[region()]);return
 }
 save=null;write('game',null);sfx('win');
 record=read('best'+(run.tier??1),null);const best=(!record||run.time<record.time);if(best){record={time:run.time,school:run.school};write('best'+(run.tier??1),record)}
 $('overlay').innerHTML=`<div class="ending">${crest}<div class="eyebrow">The pact restored</div><h2>Two wings at dawn</h2><p class="lead">The crown falls silent. For the first time in a thousand years, Vaelora flies beside her brother. Every bell in Aetheria rings for their return.</p><div class="stats">${tiers[run.tier??1]}   ·   ${run.kills} fallen  ·  ${timeText(run.time)}<br>${best?'New best time':'Best time · '+timeText(record.time)}</div>${act('choose','New Journey',true)}${link('home','Title screen')}</div>`
}


function offer(){
 switchTo('reward');sfx('rise');
 let pool=relics.map((_,i)=>i).filter(i=>!has(i));choiceList=[];
 while(pool.length&&choiceList.length<3)choiceList.push(pool.splice(Math.floor(Math.random()*pool.length),1)[0]);
  const lore={0:'You hear Aurel’s voice through the smoke. “She still knows my name.”',2:'The priory bells are ringing. Follow the old road north across the ice.',4:'Beneath the ice, you hear a dragon beating her wings.',5:'The king’s empty armor sinks through the ice. Beyond the thawing lake, the citadel still stands.',7:'Vaelora guards the crown. Break its hold before she takes the sky.'};
 $('overlay').innerHTML=`<div class="eyebrow">Wave cleared  ·  Level ${run.wave+2}</div><h2>Choose a relic</h2><p class="lead">${lore[run.wave]||'Choose one blessing to carry through your journey.'}</p><div class="choices">${choiceList.map(i=>`<button class="choice reward" data-act="take-${i}" style="--x:${i%3*50}%;--y:${Math.floor(i/3)*100}%"><div class="painting"></div><div class="description"><h3>${relics[i][0]}</h3><p>${relics[i][1]}</p></div></button>`).join('')}</div>`
}
let skillInfo=[],buttons=[];
function setupHUD(){
 const c=run.realm?['Wizard','Freeze nearby foes and mark them for a double hit with Falling Star.',1,'','Frostbind']:classes[run.school];
 $('level').textContent='Level '+(run.wave+1);$('heroName').textContent=c[0];
 $('buffs').innerHTML=run.relics.map(i=>`<i style="--x:${i%3*50}%;--y:${Math.floor(i/3)*100}%"></i>`).join('');
 $('quest').innerHTML=`<b>${regions[region()]}</b>Act ${chapter[region()]} &nbsp; · &nbsp; ${run.wave===8?'Free Vaelora':'Wave '+(run.wave%3+1)+' of 3'}`;
 skillInfo=[
  ['F',7,'Starbolt','Hold to fire at the nearest foe. Restores mana.'],
  ['Q',c[2],c[4],c[1]+' Costs 28 mana.'],
  ['E',0,'Falling Star','Impact after a short delay. Double damage on marked enemies. Costs 40 mana.'],
  ['R',3,'Dragonsong','Call Aurel to engulf the field in fire. Charge by dealing damage.'],
  ['Space',4,'Mist Step','Dodge through danger. Immune for half a second.'],
  ['1',6,'Crimson tonic','Restore 50% health. Two charges each wave.']
 ];
 $('bar').innerHTML=skillInfo.map(([key,n,name],i)=>`<button class="skill" data-skill="${i}" aria-label="${name}">${sig(n)}<kbd>${onTouch()?['Cast','Seal','Star','Call','Dodge','Heal'][i]:key}</kbd></button>`).join('');
 buttons=Array.from($('bar').children);
 buttons.forEach((b,i)=>{
  b.querySelector('i').insertAdjacentHTML('beforeend','<b></b>');
  b.addEventListener('mouseenter',()=>{if(onTouch())return;$('toolTip').hidden=false;$('toolTip').innerHTML=`<b>${skillInfo[i][2]}</b>${skillInfo[i][3]}`});
  b.addEventListener('mouseleave',()=>$('toolTip').hidden=true)
 });
 $('boss').hidden=true;$('banner').style.opacity=0;$('hint').style.opacity=0;hints=ann=0;updateHUD();
}
function announce(title,sub='',dur=2.6){
 $('banner').innerHTML=title+(sub?`<small>${sub}</small>`:'');$('banner').style.opacity=1;ann=dur
}
function hint(text,dur=2.6){$('hint').textContent=text;$('hint').style.opacity=1;hints=dur}
function updateHUD(){
 if(!run||run.town)return;
 const val=(id,s)=>{if($(id).textContent!==s)$(id).textContent=s};
 function gauge(id,amount,max){
  const bar=$(id),n=clamp(Math.ceil(amount),0,max);
  if(bar.parentElement.getAttribute('aria-valuenow')===String(n)&&bar.parentElement.getAttribute('aria-valuemax')===String(max))return;
  bar.style.setProperty('--loss',(100-n*100/max)+'%');
  bar.parentElement.setAttribute('aria-valuenow',n);
  bar.parentElement.setAttribute('aria-valuemax',max);
  val(id+'Count',n+' / '+max)
 }
 gauge('hp',p.hp,p.max);gauge('mp',Math.floor(p.mp),100);
 for(let i=1;i<6;i++){
  const b=buttons[i],v=i===3?(p.charge>=100?'':Math.floor(p.charge)+'%'):i===5?'×'+p.potions:p.cd[i]>.01?p.cd[i].toFixed(1):p.mp<[0,28,40][i]?'MP':'';
  const t=b.querySelector('b');if(t.textContent!==v)t.textContent=v;
  if(i===3){b.classList.toggle('ready',p.charge>=100);b.style.setProperty('--power',Math.floor(p.charge)+'%')}
 }
 if(run.realm){realm.hud();return}
 const boss=foes.find(isBoss);
 $('boss').hidden=!boss;if(boss){
  const title=boss.keeper?'Orun, Bell of Sunfall':boss.sovereign?'The Gilded King':'Vaelora, the Veiled Sky';
  if($('boss').firstElementChild.textContent!==title)$('boss').firstElementChild.textContent=title;
  $('boss').classList.toggle('keeper',!!boss.keeper);
  $('boss').classList.toggle('sovereign',!!boss.sovereign);
  $('boss').querySelector('i').style.width=clamp(boss.hp/boss.max*100,0,100)+'%';
  $('boss').classList.toggle('warded',boss.shield)
 }
}
function interact(action){
 music.unlock();sfx('select');
 switch(action){
  case 'bestiary':bestiary();break;
  case 'next':bestiary(entry+1);break;
  case 'prev':bestiary(entry-1);break;
  case 'new':if(save)submenu('replace');else selectMage();break;
  case 'choose':selectMage();break;
  case 'guide':case 'settings':case 'relics':submenu(action);break;
  case 'continue':if(save)startWave(structuredClone(save));break;
  case 'home':home();break;
  case 'pause':pause();break;
  case 'resume':switchTo('play');break;
  case 'back':back();break;
  case 'sound':prefs.muted=!prefs.muted;refreshPrefs();write('preferences',prefs);break;
  case 'full':if(document.fullscreenElement)document.exitFullscreen().catch(()=>{});else document.documentElement.requestFullscreen?.().catch(()=>{});break;
  default:{
   let [key,n]=action.split('-');n=Number(n);
   if(key==='tier'&&screenName==='choose'){
    prefs.tier=n;write('preferences',prefs);
    document.querySelectorAll('.tiers button').forEach((b,j)=>b.setAttribute('aria-pressed',j===n));return
   }
   if(key==='mage'&&screenName==='choose')startWave({wave:0,tier:prefs.tier,school:n,relics:[],kills:0,time:0,spent:false});
   if(key==='take'&&screenName==='reward'&&choiceList.includes(n)){run.relics.push(n);advance()}
  }
 }
}

