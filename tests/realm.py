"""Start every instance on a real offline page and run its actual game loop at fixed dt."""
from preview import browser,root,sync_playwright
import sys
with sync_playwright() as pw:
    b=browser(pw)
    pg=b.new_page(viewport={'width':1440,'height':810},offline=True)
    pg.set_default_timeout(18000)
    errors=[]
    pg.on('pageerror',lambda e:(print('PAGE ERROR',e,flush=True),errors.append(str(e))))
    pg.goto((root/(sys.argv[1] if len(sys.argv)>1 else 'Aetheria.html')).as_uri())
    pg.wait_for_function('loaded',polling=150)
    pg.evaluate("()=>{window.requestAnimationFrame=()=>0}")
    pg.wait_for_timeout(180)
    pg.evaluate("""()=>{
       let seed=48171;Math.random=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296);
       dispatch('enter');prefs.muted=true;
       if(!run.town||realm.party().length!==12||voyages.length!==18)throw Error('Capital');
       if(!voyages.slice(10).every(x=>x.rooms.every(r=>r.name))||voyages.filter((v,i)=>i>=10&&v.rooms.length===1).length!==1)throw Error('Raids');
       if(!voyages[17].rooms[0].roster.match(/^D$/))throw Error('Solo boss');
       window.trial=id=>{
         dispatch('find');dispatch('route'+id);dispatch('join');
         if(run.site!==id||realm.party().length!==4)throw Error('Party '+id);
         const seen=new Set(),bosses=new Set(),patterns=new Set(),stages=new Set();
         let breath=0,phaseCount=0,alliesHurt=false;
         for(let i=0;i<14400&&screenName==='play';i++){
           for(const f of foes){
             if(!'WDSCJ'.includes(f.species))throw Error('Wrong species');
             seen.add(f.id);if(f.boss)bosses.add(f.id);phaseCount=Math.max(phaseCount,f.phase+1)
           }
           if(!stages.has(run.stage)||i%240===0){draw();stages.add(run.stage)}
           keys.add('KeyF');
           if(i%9===0){use(1,true);use(2,true);if(p.hp<153)use(5);if(p.charge>=100&&foes.some(f=>f.boss))use(3)}
           for(const h of hazards)if(h.enemy)patterns.add(h.type);
           if(realm.party().some(a=>a.hp<a.max))alliesHurt=true;
           tick(1/60)
         }
         const outcome={id,kills:run.kills,hp:p.hp,time:+run.time.toFixed(2),bosses:bosses.size,stages:stages.size,phaseCount,patterns:[...patterns],alliesHurt};
         if(id===17&&(seen.size!==1||phaseCount!==3))throw Error('Last encounter '+JSON.stringify(outcome));
         if(!read('lysmer',{}).clears?.[id]||run.kills!==voyages[id].rooms.reduce((n,r)=>n+r.roster.length,0))throw Error('Run '+JSON.stringify(outcome));
         dispatch('returnCity');return outcome
       }
    }""")
    for i in range(18):
        print(pg.evaluate('id=>trial(id)',i),flush=True)
    pg.evaluate("""()=>{
        if(Object.keys(read('lysmer',{}).clears).length!==18)throw Error('Progress');
        dispatch('find');dispatch('join');p.hp=0;
        for(let i=0;i<80&&screenName==='play';i++)tick(1/60);
        if(modal!=='result')throw Error('Defeat');
        dispatch('repeatRun');if(run.stage||p.hp!==p.max||run.site!==17)throw Error('Retry');
        pause();dispatch('returnCity');dispatch('stable');dispatch('steed2');dispatch('equip');
        if(p.mount!==2)throw Error('Reward')
    }""")
    assert not errors,errors
    print('All 18 instances, AI parties, three phases, rewards, defeat and retry passed')
    b.close()
