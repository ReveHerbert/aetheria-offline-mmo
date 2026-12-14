// Smoke-test only a local exported Web Lite folder in a disposable browser.
const path = require('node:path')
const fs = require('node:fs')
const http = require('node:http')
const {chromium} = require(require.resolve('playwright', {paths:[__dirname, path.dirname(process.execPath)]}))
const [root, evidence, exe, route = 'arena'] = process.argv.slice(2)
const types = {'.png':'image/png','.wasm':'application/wasm','.html':'text/html','.js':'text/javascript','.pck':'application/octet-stream'}
const server = http.createServer((req, res) => {
  const name = req.url === '/' ? 'index.html' : req.url.slice(1)
  const file = path.join(root,name)
  if (!/^index[.][a-z.]+$/.test(name) || !fs.existsSync(file)) return res.writeHead(404).end()
  res.writeHead(200, {'Content-Type':types[path.extname(name)],'Content-Length':fs.statSync(file).size})
  if (req.method === 'HEAD') return res.end()
  const stream=fs.createReadStream(file)
  res.on('close',()=>stream.destroy())
  stream.pipe(res)
})
const start = Date.now()
let failures=0, lines=0
const log = (...s)=>console.log(((Date.now()-start)/1000).toFixed(2), ...s)
async function run(){
  fs.mkdirSync(evidence,{recursive:true})
  await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve))
  const url = 'http://127.0.0.1:'+server.address().port+'/'
  const browser = await chromium.launch({executablePath:exe, headless:true, args:[
    '--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-background-networking',
    '--disable-dev-shm-usage','--disable-component-update','--no-default-browser-check']})
  try{
    const page = await browser.newPage({viewport:{width:960,height:540}})
    await page.route('**/*',r=>r.request().url().startsWith(url)?r.continue():r.abort())
    page.on('console',m=>{
      if(/SCRIPT ERROR|WebGL.*CONTEXT_LOST|RuntimeError|ERROR:/.test(m.text())) failures++
      if(lines++ < 50 || (lines<150 && m.type()==='error')) log(m.type(), m.text().slice(0,320))
    })
    page.on('crash',()=>{log('page crashed'); failures++})
    page.on('pageerror',err=>{log('Exception',err.message); failures++})
    await page.addInitScript(()=>{
      document.addEventListener('webglcontextlost',()=>console.error('ERROR: WebGL lost'),true)
      let n=0
      function frame(){window.qaFrame=++n;requestAnimationFrame(frame)}
      requestAnimationFrame(frame)
    })
    page.setDefaultTimeout(45000)
    await page.goto(url)
    await page.waitForSelector('#status',{state:'detached'})
    const snap=async label=>{
      const state=await page.evaluate(()=>[window.qaFrame,document.querySelector('canvas')?.width, document.querySelector('canvas')?.height])
      log(label, state)
      await page.screenshot({path:path.join(evidence,label+'.png')})
      return state[0]
    }
    await page.waitForTimeout(1700)
    await snap('menu')
    const trios=route==='trios'
    await page.mouse.click(765,route==='arena'||trios?224:148)
    await page.waitForTimeout(2000)
    const loading=await snap('entry')
    await page.waitForFunction(n=>window.qaFrame>n+27,loading,{timeout:85000})
    await snap('loaded')
    if(route==='arena'||trios){
      if(trios)await page.keyboard.press('Tab')
      else if (exe.includes('msedge')) await page.mouse.click(242,512)
      else await page.keyboard.press('c')
      await page.waitForTimeout(1400)
      await snap(trios?'trios':'flags')
      await page.keyboard.press('Enter')
      await page.waitForTimeout(5300)
      const n=await snap('match')
      await page.waitForFunction(i=>window.qaFrame>i+7,n)
      await snap('fight')
      if (trios){
        await page.keyboard.press('Escape')
        await page.waitForTimeout(1000)
        const paused=await snap('pause')
        await page.mouse.click(480,356)
        await page.waitForTimeout(700)
        await snap('switch')
        await page.keyboard.press('Escape')
        await page.waitForFunction(i=>window.qaFrame>i+7,paused)
        await snap('resume')
        await page.mouse.move(450,240)
        await page.mouse.down()
        await page.waitForTimeout(310)
        await page.mouse.move(630,290,{steps:10})
        await page.mouse.up()
        await page.waitForTimeout(600)
        await snap('orbit')
      }else if (exe.includes('msedge')){
        await page.keyboard.press('Escape')
        await page.waitForTimeout(800)
        await page.keyboard.press('k')
        await page.waitForTimeout(1100)
        await page.keyboard.press('Escape')
        await page.waitForTimeout(4000)
        await snap('town')
      }
    }
    log('Engine errors',failures)
    if(failures) process.exitCode=1
  }finally{await browser.close()}
}
run().catch(e=>{console.error(e);process.exitCode=1}).finally(()=>server.close())
