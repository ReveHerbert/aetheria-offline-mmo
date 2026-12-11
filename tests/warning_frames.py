"""Walk out of live guardian and dragon attacks and sample their frame intervals."""
from preview import browser, root, sync_playwright
import sys

with sync_playwright() as pw:
    b=browser(pw)
    pg=b.new_page(viewport={'width':1366,'height':768},offline=True)
    pg.set_default_timeout(18000)
    errors=[]
    pg.on('pageerror',lambda e:errors.append(str(e)))
    pg.goto((root/(sys.argv[1] if len(sys.argv)>1 else 'Aetheria.html')).as_uri())
    pg.wait_for_function('loaded')
    pg.click('[data-act=new]')
    pg.evaluate("""()=>{
      window.castTest=([wave,breath])=>{
        startWave({wave,school:0,tier:1,relics:[],kills:0,spent:false,time:0});
        queue=[];dragon.cd=120;ann=hints=0;
        const bell=wave===2;
        p.x=bell?1013:633;p.y=bell?537:596;
        dragon.x=p.x-149;dragon.y=p.y-76;
        const f=bell?spawn(3,793,482,true):spawn(5,886,525);
        f.speed=0;f.spawn=0;f.cd=1.1;
        if(!bell){f.phase=2;f.hp=f.max*.28}
        if(breath)f.cycle=2;
        window.intervals={};
        window.seen=false;
        window.done=false;
      };
      let prev=0,last='';
      function sample(stamp){
        const h=hazards[0];
        const phase=h?.type==='toll'?(h.inner?'outer':'inner'):h?.type==='curse'?'curse':
          h?.type==='breath'?'inhale':effects.some(e=>e.type==='hoarfrost'&&e.max-e.life<.48)?'exhale':'';
        if(phase){
          if(last===phase)(intervals[phase]??=[]).push(stamp-prev);
          seen=true
        }else if(window.seen)done=true;
        prev=stamp;last=phase;requestAnimationFrame(sample)
      }
      requestAnimationFrame(sample);
      window.measures=()=>Object.entries(intervals).map(([phase,frames])=>{
        const values=frames.slice().sort((a,b)=>a-b);
        const quantile=p=>Math.round(values[Math.floor(values.length*p)]*10)/10;
        return {phase,frames:frames.length,median:quantile(.5),p95:quantile(.95),
          slow:frames.flatMap((n,i)=>n>50.1?[[i,Math.round(n)]]:[])}
      });
    }""")
    for wave,breath,trigger,key,stop in [
        (2,False,'hazards[0]?.inner>0','a','p.x<885'),
        (8,False,'hazards.length===5','a','p.x<370'),
        (8,True,"hazards[0]?.type==='breath'&&hazards[0].life<.8",'w','p.y<450')
    ]:
        pg.evaluate('params=>castTest(params)',[wave,breath])
        pg.wait_for_function(trigger)
        pg.keyboard.down(key)
        pg.wait_for_function(stop)
        pg.keyboard.up(key)
        pg.wait_for_function('done')
        result=pg.evaluate("()=>({full:p.hp===p.max,remaining:hazards.length,x:Math.round(p.x),times:measures()})")
        print('Wave',wave,result,flush=True)
        assert result['full'] and not result['remaining'] and len(result['times'])==(2 if wave==2 or breath else 1)
    assert not errors,errors
    b.close()
