
import fs from 'node:fs';
import {createHash} from 'node:crypto';
import {createRequire} from 'node:module';
import {fileURLToPath} from 'node:url';
process.chdir(fileURLToPath(new URL('.',import.meta.url)));
const read=f=>fs.readFileSync(f,'utf8').replace(/^\uFEFF/,'');
const base=f=>fs.readFileSync(f).toString('base64');
const encode=process.argv.includes('--pack');
const raw=process.argv.includes('--png');
const sharp=encode?createRequire(import.meta.url)('sharp'):null;
const manifestFile='packed/manifest.json';
const manifest=fs.existsSync(manifestFile)?JSON.parse(read(manifestFile)):{};
if(encode)fs.mkdirSync('packed',{recursive:true});
let assets='';
// The standalone campaign already has its own atlases. Only ship the realm's
// menu, equipment, expedition and interface illustrations with the 3D game.
const realmArt=new Set(['pilgrim','incised','grimoire','reliquary','abyss','wizards','vigil','deep','starcourt','eclipse','reef','lysmer']);
for(const file of fs.readdirSync('art').filter(f=>f.endsWith('.png')).sort()){
 const key=file.slice(0,-4),source='art/'+file,packed='packed/'+key+'.webp';
 if(!realmArt.has(key))continue;
 const hash=createHash('sha256').update(fs.readFileSync(source)).digest('hex');
 if(encode&&(!fs.existsSync(packed)||manifest[key]!==hash)){
  // Package at native resolution. The original, editable assets remain canonical.
  await sharp(source).webp({quality:94,alphaQuality:100,effort:5,smartSubsample:true}).toFile(packed);
  manifest[key]=hash;
 }
 const compact=!raw&&manifest[key]===hash&&fs.existsSync(packed);
 const payload=base(compact?packed:source);
 assets+='\n<script type="application/octet-stream" data-art="'+key+'" data-type="'+(compact?'webp':'png')+'">'+payload+'</script>';
}
if(encode)fs.writeFileSync(manifestFile,JSON.stringify(manifest,null,2));
let css=read('style.css')+'\n'+read('night.css')+'\n'+read('realm.css');
for(const font of ['cinzel','sourcesans3'])css=css.replace('@'+font,'data:font/ttf;base64,'+base('fonts/'+font+'.ttf'));
const scripts=['audio','ui','bestiary','game','draw','emanations','fractures','vaelora','instances','realm','court3d','figures3d','spells3d','realm3d','main'].map(n=>read(n+'.js')).join('\n');
const data=read('template.html').replace('/*STYLES*/',()=>css)
 .replace('<!--THREE-MODULE-->',()=>'<script>\n/*\n'+read('vendor/three-LICENSE.txt')+'\n*/\n'+read('vendor/three.min.js')+'\n</script>')
 .replace('<script>/*SCRIPTS*/</script>',()=>assets+'\n<script>\n"use strict";\nconst art={};\n'+scripts+'\n</script>')
 .replace('<!--FONTS-->',()=>'<!--\n'+read('fonts/cinzel.txt')+'\n'+read('fonts/sourcesans3.txt')+'\n-->');
const out=process.argv.slice(2).find(n=>!n.startsWith('--'))||'../Aetheria.html';
const stage=out+'.building';
fs.writeFileSync(stage,data);fs.renameSync(stage,out);
console.log(out,(Buffer.byteLength(data)/1048576).toFixed(2)+' MiB');

