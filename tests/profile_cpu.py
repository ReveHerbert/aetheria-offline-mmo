
"""Track long browser frames in the first encounter and in the dragon arena."""
from preview import *
import json
with sync_playwright() as pw:
 b=pw.chromium.launch(channel='chrome',headless=True,args=['--disable-gpu'])
 page=b.new_page(viewport={'width':1366,'height':768},offline=True)
 page.on('pageerror',lambda e: print(e))
 page.goto((root/'Aetheria.html').as_uri())
 page.wait_for_function('loaded')
 page.evaluate("""()=>{
  window.long=[];window.tables=[];
  let obs=new PerformanceObserver(list=>{for(let e of list.getEntries())window.long.push({
   type:e.entryType,at:Math.round(e.startTime),dur:Math.round(e.duration),block:e.blockingDuration,render:e.renderStart,layout:e.styleAndLayoutStart,
   scripts:e.scripts?.map(s=>[s.sourceFunctionName,s.duration,s.forcedStyleAndLayoutDuration])
  })});obs.observe({entryTypes:['long-animation-frame','longtask']});
  let lastTime=0;
  let previous=screenName;const update=(t)=>{let l=performance.now();if(t-lastTime>40||screenName!==previous)tables.push([Math.round(t),screenName,Math.round(t-lastTime),Math.round(l-t),Math.round(age*1000),run?.wave]);lastTime=t;previous=screenName;requestAnimationFrame(update)};
  requestAnimationFrame(update)
 }""")
 page.click('[data-act=new]')
 page.click('[data-act=mage-0]')
 page.keyboard.down('f')
 page.wait_for_timeout(2900)
 page.keyboard.press('q')
 page.keyboard.press('e')
 page.wait_for_timeout(2200)
 page.evaluate("startWave({...run,wave:8})")
 page.wait_for_timeout(2400)
 page.keyboard.press('q')
 page.keyboard.press('e')
 page.wait_for_timeout(2000)
 out=page.evaluate('({long,tables})')
 print(json.dumps(out),flush=True)
 b.close()


