
// The codex reuses the full-resolution character art from combat.
const codex=[
 ['Hollow Raven','Sunfall Priory','A dead king trained his ravens to remember every face in the valley. His line is gone. His ravens are still hunting.','They dive in close groups. Step away from each red mark or catch the flock in a single spell.',0],
 ['Veilkeeper','The Frozen Mere','The lake froze in a single night. Beneath the ice, its wardens are still singing the final note of their oath.','Look for three bolts in a fan. When a golden thread binds a keeper to Vaelora, break the link by defeating the keeper.',1],
 ['Redmane','Sunfall Priory','Gold plates hide the brands of the royal kennels. Listen for the quick scrape of metal against stone.','A crouch signals a leap. Wait until the circle appears, then dodge sideways. The wolf lands where you stood.',2],
 ['Cairn Walker','Sunfall Priory','Each walker bears the stones of a ruined sanctuary. Orun carries the priory’s last bell in his chest. It still rings for the morning watch.','Leave the circle when a walker raises its fists. Orun strikes twice. After the first toll, step back inside the pale ring.',3],
 ['The Gilded King','The Frozen Mere','The crown remembers its first master. With every toll of the drowned bells, it builds him again from empty armor.','His echoes cast bolts and curses. When the king raises his hands, walk between the gold lines. At half health, the ice moves faster and the gap narrows.',4],
 ['Vaelora','Crown of Heaven','Once the first light over Aetheria, now chained to a crown she swore to guard. Her brother Aurel has spent a thousand winters searching for her.','Watch the two marks on her health bar. Each one calls guardians. Follow the golden threads and defeat them to expose her again.',4,'dragons'],
 ['Aurel','The Ivory Dragon','When his sister disappeared, Aurel tore a star from the sky. It burns in the hand of every mage who takes his oath.','He attacks at your side. Charge Dragonsong by dealing damage, then call him to sweep the entire court with fire.',0,'dragons']
];
let entry=0;
function bestiary(n=0){
 if(!loaded)return;
 entry=(n+codex.length)%codex.length;
 modal='bestiary';
 const [name,realm,lore,fight,index,atlasName]=codex[entry];
 const sp=sprites[atlasName||'legion'][index];
 $('overlay').innerHTML=`<section class="panel codex">
 <div class="eyebrow">Bestiary &nbsp; · &nbsp; 0${entry+1} / 07</div>
 <div class="leaf"><div class="plate"><canvas width="540" height="540" aria-label="${name}"></canvas></div>
 <div class="copy"><small>${realm}</small><h2>${name}</h2><p>${lore}</p><p class="tactic">${fight}</p></div></div>
 <footer>${link('guide','Field guide','back')}<div><button class="round" data-act="prev" aria-label="Previous entry">${ico('back')}</button><button class="round" data-act="next" aria-label="Next entry">${ico('back')}</button></div></footer>
 </section>`;
 const b=document.querySelector('.plate canvas').getContext('2d');
 const s=490/Math.max(sp.w,sp.h);
 b.drawImage(images[sp.key],sp.x,sp.y,sp.w,sp.h,(540-sp.w*s)/2,(540-sp.h*s)/2,sp.w*s,sp.h*s)
}

