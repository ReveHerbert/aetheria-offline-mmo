"""Test independent fingers for a held primary attack, movement and spell activation."""
from preview import *
with sync_playwright() as pw:
    b=browser(pw)
    page=b.new_page(viewport={'width':1366,'height':768},offline=True,has_touch=True)
    page.set_default_timeout(15000)
    errors=[]
    page.on('pageerror',lambda e:errors.append(str(e)))
    page.goto((root/'Aetheria.html').as_uri())
    page.wait_for_function('loaded')
    page.locator('[data-act=new]').tap()
    page.locator('[data-act=mage-0]').tap()
    page.wait_for_function('foes.length>0')
    def touch(i):
        rect=page.locator(f'[data-skill="{i}"]').bounding_box()
        return {'x':rect['x']+rect['width']*.5,'y':rect['y']+rect['height']*.5,'id':i+1}
    session=page.context.new_cdp_session(page)
    def send(t,points):
        session.send('Input.dispatchTouchEvent',{'type':t,'touchPoints':points})
    page.evaluate("""()=>{window.inputs=[];for(let type of ['pointerdown','pointerup','pointercancel'])document.addEventListener(type,e=>inputs.push([e.type,e.pointerId,e.clientX,e.clientY,attackMode,castPointer,p.cd[1]]))}""")
    attack=touch(0)
    send('touchStart',[attack])
    page.wait_for_function("attackMode==='auto'")
    send('touchStart',[attack,touch(1)])
    send('touchEnd',[touch(1)])
    page.wait_for_timeout(120)
    print(page.evaluate("inputs"),flush=True)
    assert page.evaluate("attackMode==='auto'&&p.cd[1]>0")
    send('touchStart',[attack,{'x':200,'y':400,'id':3}])
    send('touchMove',[attack,{'x':280,'y':400,'id':3}])
    page.wait_for_function('p.x>830')
    send('touchEnd',[{'x':280,'y':400,'id':3}])
    print(page.evaluate("inputs"),flush=True)
    assert page.evaluate("attackMode==='auto'&&stick.id===null")
    page.screenshot(path=str(root/'Previews'/'21 Dual controls.jpg'),quality=91)
    send('touchEnd',[])
    page.wait_for_function("!attackMode&&castPointer===null")
    assert not errors,errors
    print('PASS: primary held across spell and movement, released independently')
    b.close()


