"""Exercise the actual offline WebGL realm in a disposable desktop profile."""
from pathlib import Path
import os
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
work = root / 'work'
work.mkdir(exist_ok=True)
tempfile.tempdir = os.environ['TMP'] = os.environ['TEMP'] = str(work)
from playwright.sync_api import sync_playwright

game = root / (sys.argv[1] if len(sys.argv)>1 else 'Aetheria.html')
with sync_playwright() as pw:
    browser = pw.chromium.launch(channel='chrome',headless=True,args=[
        '--disable-background-networking','--no-first-run','--disable-extensions',
        '--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader',
        '--disable-gpu-shader-disk-cache','--renderer-process-limit=1',
        '--disk-cache-size=1048576','--enable-webgl','--ignore-gpu-blocklist'])
    page=browser.new_page(viewport={'width':1440,'height':810}, offline=True)
    page.set_default_timeout(45000)
    errors=[]
    def error(msg):
        errors.append(str(msg))
        print('ERROR',str(msg)[:550],flush=True)
    page.on('pageerror',error)
    page.on('console',lambda msg: error(msg.text) if msg.type=='error' else None)
    page.goto(game.as_uri(),wait_until='load')
    page.wait_for_function('loaded')
    do=page.evaluate
    def snap(name):
        page.screenshot(path=str(work/('court-'+name+'.png')))
        print(name, do('({town:run.town,map:run.map,visitors:realm.party().length,foes:foes.length,screen:screenName,ready:realm3d.ready()})'),flush=True)
        assert not errors,errors
    do("()=>{prefs.muted=true;dispatch('enter')}")
    page.wait_for_function("realm3d.ready() && screenName==='play'")
    do("()=>{window.requestAnimationFrame=()=>0}")
    page.wait_for_timeout(240)
    do("()=>{window.step=n=>{for(let i=0;i<n;i++)tick(1/60);now+=n/60;draw()};step(3)}")
    assert do("run.town && realm.party().length===12 && !!$('field3d').getContext('webgl2')")
    snap('capital')
    visitor=do("realm3d.project(realm.party()[2],1)")
    page.mouse.click(visitor['x'],visitor['y'])
    assert do("modal==='inspect' && $('overlay').textContent.includes(realm.party()[2].name)")
    page.keyboard.press('Escape')
    dest=do("realm3d.point({clientX:878,clientY:436})")
    page.mouse.click(878,436,button='right')
    assert do("z=>dest && dist(dest,z)<.1",dest)
    do("step(48)")
    assert do("z=>dist(p,z)<1",dest)
    page.mouse.wheel(0,-122)
    page.keyboard.press('m')
    do("step(15)")
    assert do("p.mount===0")
    snap('ride')
    page.keyboard.press('j')
    page.locator('[data-act=join]').click()
    do("step(114)")
    assert do("!run.town && realm.party().length===4 && foes.some(f=>f.species==='C')")
    snap('dungeon')
    page.keyboard.down('f')
    do("step(16)")
    page.keyboard.up('f')
    do("()=>{use(1,true);use(2,true);step(15)}")
    snap('frost')
    do("()=>{pause();dispatch('returnCity');dispatch('find');dispatch('route17');dispatch('join');step(99)}")
    assert do("foes.length===1 && hazards.some(h=>h.type==='breath' && dragonBreath.contains(h,p))")
    snap('vaelora')
    assert do("()=>{const v=realm3d.project(foes[0],1.5);return realm3d.pick(v,foes)===foes[0]}")
    do("step(37)")
    snap('thaw')
    do("()=>{use(3);step(68)}")
    assert do("dragon.flight?.stage==='pass'")
    snap('flight')
    do("()=>{pause();dispatch('returnCity');dispatch('find');dispatch('route10');dispatch('join');step(140)}")
    assert do("hazards.some(h=>h.type==='toll' && h.inner>0 && h.r>h.inner)")
    snap('bell')
    # Break the Prior's shell and follow the group into the Flood Saint's room.
    do("""()=>{
        keys.add('KeyF');
        for(let i=0;i<7200 && run.stage===0 && screenName==='play';i++){
            if(!(i%9)){use(1,true);use(2,true);if(p.hp<153)use(5);use(3)}
            tick(1/60)
        }
        keys.delete('KeyF');step(151)
    }""")
    assert do("run.site===10 && run.stage===1 && screenName==='play'")
    assert do("hazards.some(h=>h.type==='tide' && h.life<h.travel && h.gap>0)")
    snap('tide')
    do("()=>{pause();dispatch('home');draw()}")
    assert do("screenName==='home' && getComputedStyle($('field3d')).display==='none'")
    assert not errors,errors
    print('3D realm, inspection, movement, mount, group, frost, breath, flight, bell, tide and return passed.',flush=True)
    browser.close()
