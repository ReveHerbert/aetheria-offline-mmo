
"""Real-time run with browser keyboard events, without manipulating combat state."""
from preview import *
import json,time,statistics
errors=[]
with sync_playwright() as pw:
    b=browser(pw)
    page=b.new_page(viewport={'width':1366,'height':768},offline=True)
    page.on('pageerror',lambda e: errors.append(str(e)))
    page.set_default_timeout(12000)
    path=Path(sys.argv[1]) if len(sys.argv)>1 else root/'Aetheria.html'
    page.goto(path.as_uri())
    page.wait_for_selector('#menu button')
    page.wait_for_function('loaded')
    print('Loaded',page.url,flush=True)
    page.click('[data-act=new]')
    page.click('[data-act=tier-1]')
    page.click('[data-act=mage-2]')
    page.evaluate("""()=>{let prev=0;window.framesMs=[];const track=stamp=>{if(screenName==='play'&&prev)framesMs.push([run.wave,stamp-prev]);prev=screenName==='play'?stamp:0;requestAnimationFrame(track)};requestAnimationFrame(track)}""")
    page.keyboard.down('f')
    start=time.monotonic(); wave=-1; tally=[];moves=['a','s','d','w'];turn=0;deaths=0
    while time.monotonic()-start<500:
        page.wait_for_timeout(175)
        state=page.evaluate("""()=>({state:screenName,wave:run.wave,hp:p.hp,max:p.max,mp:p.mp,c:p.charge,cd:p.cd,
         time:run.time,age,enemy:foes.length,mark:foes.some(f=>f.mark>0||f.kind>=3),potions:p.potions,
         danger:hazards.some(h=>h.enemy&&(h.type==='breath'||onFloor(p,h)<h.r+8)&&h.life<.44),picks:choiceList})""")
        if state['state']=='win':
            page.keyboard.up('f');page.wait_for_timeout(1700)
            page.screenshot(path=str(root/'Previews'/'20 Live victory.jpg'),quality=92)
            break
        if state['state']=='reward':
            page.keyboard.up('f')
            pick=next(i for i in [2,0,3,4,5,1] if i in state['picks'])
            page.click(f'[data-act=take-{pick}]')
            page.keyboard.down('f');continue
        if state['state']=='defeat':
            deaths+=1
            if deaths>3:break
            page.keyboard.up('f')
            page.click('[data-act=continue]:visible')
            page.keyboard.down('f');continue
        if state['state']=='pause':page.click('[data-act=resume]');continue
        if state['wave']!=wave:
            wave=state['wave'];tally.append([wave,round(state['time'],1)])
            print('Wave',wave+1,'at',round(state['time'],1),'seconds',flush=True)
            page.keyboard.up('f');page.keyboard.down('f')
        if not state['enemy']:continue
        if state['danger'] and state['cd'][4]<.01:
            key=moves[turn%4];turn+=1
            page.keyboard.down(key);page.keyboard.press('Space');page.keyboard.up(key)
        if state['hp']<state['max']*.47 and state['potions']:page.keyboard.press('1')
        if state['cd'][1]<.01 and state['mp']>=28:page.keyboard.press('q')
        elif state['mark'] and state['cd'][2]<.01 and state['mp']>=40:page.keyboard.press('e')
        if state['c']>=100 and (state['enemy']>=3 or state['mark']):page.keyboard.press('r')
    timing=page.evaluate('framesMs')
    perf=[]
    for i in range(9):
        arr=sorted(dt for w,dt in timing if w==i)
        if arr:perf.append({'wave':i+1,'median_ms':round(statistics.median(arr),2),'p95_ms':round(arr[int(.95*len(arr))],2),'max_ms':round(max(arr),2)})
    result={'state':state['state'],'errors':errors,'retries':deaths,'elapsed':round(time.monotonic()-start,1),'wave_start_times':tally,'render':perf}
    print(json.dumps(result),flush=True)
    (root/'tests'/'live-result.json').write_text(json.dumps(result,indent=2))
    b.close()
    assert state['state']=='win' and wave==8 and not errors

