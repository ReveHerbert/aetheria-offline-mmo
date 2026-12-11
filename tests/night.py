"""Inspect the cold-blue presentation, terrain bounds and resource gauges in the offline build."""
from preview import browser, root, sync_playwright
import sys

with sync_playwright() as pw:
    b=browser(pw)
    pg=b.new_page(viewport={'width':1440,'height':810},offline=True)
    pg.set_default_timeout(16500)
    errors=[]
    pg.on('pageerror',lambda e:errors.append(str(e)))
    pg.goto((root/(sys.argv[1] if len(sys.argv)>1 else 'Aetheria.html')).as_uri())
    pg.wait_for_function('loaded',polling=120)
    def shot(label,wait=600):
        pg.wait_for_timeout(wait)
        pg.screenshot(path=str(root/'Previews'/(label+'.jpg')),quality=94)
    shot('32 Nocturne',1250)
    pg.click('[data-act=new]')
    shot('33 Mage selection')
    pg.click('[data-act=mage-0]')
    pg.wait_for_timeout(2670)
    pg.keyboard.press('q')
    shot('34 Sunfall',320)
    pg.keyboard.down('f')
    pg.wait_for_timeout(600)
    pg.keyboard.up('f')
    pg.keyboard.press('Escape')
    assert pg.evaluate("screenName==='pause'")
    pg.keyboard.press('Escape')
    pg.evaluate("""()=>{window.requestAnimationFrame=()=>0}""")
    pg.wait_for_timeout(150)
    pg.evaluate("""()=>{
       window.enterAct=(wave)=>{
         startWave({wave,school:2,tier:1,kills:22,relics:[2,1,4],time:15,spent:false});
         for(let i=0;i<185;i++)tick(1/60);
         p.hp=Math.floor(p.max*.46);p.mp=68;updateHUD();draw()
       };enterAct(4)
    }""")
    shot('35 Cold shore')
    assert pg.evaluate("""()=>$('hp').style.getPropertyValue('--loss').startsWith('54')&&$('mp').style.getPropertyValue('--loss')==='32%'""")
    pg.evaluate("enterAct(8)")
    shot('36 Crown')
    for w,h in [(1920,1080),(1024,768),(844,390),(390,844),(360,640)]:
        pg.set_viewport_size({'width':w,'height':h})
        pg.evaluate("()=>{resize();draw()}")
        pg.wait_for_timeout(120)
        bad=pg.evaluate("""()=>[...document.querySelectorAll('#belt,.skill,.globe,#quest,#pause')].filter(e=>{
         const b=e.getBoundingClientRect();return b.width<1||b.left<0||b.right>innerWidth||b.top<0||b.bottom>innerHeight
        }).map(e=>e.className||e.id)""")
        if bad:errors.append([w,h,bad])
        if w==390:shot('37 Portrait HUD')
    print('Nocturne browser checks',errors,flush=True)
    assert not errors,errors
    b.close()
