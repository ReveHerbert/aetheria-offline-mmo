
"""Exercise actual combat ticks with repeatable pseudo-input, from all three starting classes."""
from preview import *
import json
with sync_playwright() as pw:
    b=browser(pw)
    page=b.new_page(viewport={'width':1366,'height':768},offline=True)
    errors=[]
    page.on('pageerror',lambda err:errors.append(str(err)))
    page.goto((root/(sys.argv[1] if len(sys.argv)>1 else 'Aetheria.html')).as_uri())
    page.wait_for_function('loaded')
    report=page.evaluate("""()=>{
    let report=[];
    for(let school=0;school<3;school++){
        let seed=21317+school,random=Math.random;
        Math.random=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296);
        const info={school,played:[],picks:[],failed:0,spells:0};
        startWave({wave:0,school,relics:[],kills:0,time:0,spent:false});
        let wave=-1,phase=0,lowest=1000;
        for(let i=0;i<60*450;i++){
            if(screenName==='reward'){
                let pick=[2,0,3,4,5,1].find(n=>choiceList.includes(n));
                info.picks.push(pick);run.relics.push(pick);advance()
            }
            if(screenName==='defeat'){info.failed++;if(info.failed>3)break;startWave(structuredClone(save))}
            if(screenName==='win')break;
            if(wave!==run.wave){wave=run.wave;info.played.push({wave,hp:p.max,low:p.max});}
            if(!isFinite(p.hp+p.x+p.y+p.mp+p.charge)||foes.some(f=>!isFinite(f.x+f.y+f.hp)))throw Error('Non-finite game state');
            let row=info.played.at(-1);row.low=Math.min(row.low,p.hp);
            keys.add('KeyF');
            if(i%6===0&&foes.length){
             if(p.cd[1]<=0&&p.mp>=28){use(1,true);info.spells++}
             if(p.cd[2]<=0&&p.mp>=40&&foes.some(f=>f.mark>0||f.kind>=3))use(2,true);
             if(p.hp<p.max*.37&&p.potions)use(5);
             if(p.charge>=100&&(foes.length>=3||foes.some(f=>f.kind>=3)))use(3);
             if(hazards.some(h=>h.enemy&&h.life<.3&&dist(h,p)<h.r)&&p.cd[4]<=0)use(4);
            }
            tick(1/60);
            row.duration=Math.max(row.duration||0,+age.toFixed(1));
        }
        info.state=screenName;info.elapsed=+run.time.toFixed(1);info.kills=run.kills;report.push(info);Math.random=random;
    }
    return report
    }""")
    print(json.dumps(report),flush=True)
    if report[-1]['state']=='win':
        page.wait_for_timeout(1200)
        page.screenshot(path=str(root/'Previews'/'15 Ending.jpg'),quality=92)
    assert all(r['state']=='win' and len(r['played'])==9 for r in report),report
    page.evaluate("""()=>{startWave({wave:8,school:0,relics:[],kills:0,time:0,spent:false});
                   for(let i=0;i<60*100&&screenName==='play';i++)tick(1/60)}""")
    assert page.evaluate('screenName')=='defeat'
    page.click('[data-act=continue]:visible')
    assert page.evaluate('screenName==="play"&&run.wave===8&&p.hp===p.max')
    assert not errors,errors
    (root/'tests'/'last-results.json').write_text(json.dumps(report,indent=2))
    print("All campaigns, defeat and retry passed without page errors",flush=True)
    b.close()

