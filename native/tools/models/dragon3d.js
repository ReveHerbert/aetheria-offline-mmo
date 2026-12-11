// Vaelora's skull, lower jaw, and throat articulate around separate pivots.
// The mouth marker is also the origin of the frost that crosses the court.
function sculptVaeloraHead({T,parent,pivot,spine,shape,sweep,oval,shaft,glow}){
 const neck=pivot(parent,0,1.20,.69);
 const skull=pivot(neck.node,0,.62,.56);
 const jaw=pivot(skull.node,0,-.12,-.045);
 const hide=0x465b68, ridge=0x7d8b8b, horn=0x867969, ivory=0xbcb59d;
 const mouth=0x392c39;
 spine(neck,[[0,-.17,-.23,.34,.33],[0,.05,.01,.32,.31],[0,.25,.13,.27,.25],
             [0,.45,.26,.23,.22],[0,.61,.51,.22,.21],[0,.62,.67,.15,.13]],hide,20);
 spine(skull,[[0,.03,-.21,.17,.18],[0,.035,-.08,.32,.245],[0,.06,.12,.343,.215],
              [0,.017,.33,.262,.15],[0,-.019,.52,.194,.106],[0,-.023,.71,.173,.091],
              [0,-.037,.765,.097,.046],[0,-.039,.773,.003,.003]],hide,22);
 spine(jaw,[[0,-.04,-.11,.193,.137],[0,-.091,.085,.244,.108],
            [0,-.087,.30,.191,.069],[0,-.054,.53,.144,.054],[0,-.044,.735,.12,.046],
            [0,-.032,.765,.005,.006]],ridge,18);
 oval(jaw,[0,-.028,.315],[.166,.033,.401],mouth,-.02);
 oval(skull,[0,-.121,.336],[.167,.035,.373],mouth,-.018);
 const throat=glow(jaw.node,[0,.034,.084],0x77cced,.087);
 throat.material.transparent=true;throat.material.depthWrite=false;
 const socket=new T.Object3D();socket.position.set(0,-.158,.742);skull.node.add(socket);

 // Elliptical sections follow the hook of each horn. Narrow growth rings
 // break the specular reflection along its length without separate meshes.
 function curvedHorn(points,radius,color){
  const curve=new T.CatmullRomCurve3(points.map(point=>new T.Vector3(...point)));
  const rings=25,sides=10,frames=curve.computeFrenetFrames(rings,false);
  const positions=[],indices=[];
  for(let i=0;i<=rings;i++){
   const t=i/rings,center=curve.getPointAt(t);
   const width=radius*(.009+Math.pow(1-t,.78))*(1+.07*Math.sin(t*89));
   for(let j=0;j<sides;j++){
    const theta=j*2*Math.PI/sides;
    const v=center.clone().addScaledVector(frames.normals[i],Math.cos(theta)*width)
     .addScaledVector(frames.binormals[i],Math.sin(theta)*width*.79);
    positions.push(v.x,v.y,v.z);
    if(i){
     const a=(i-1)*sides+j,b=(i-1)*sides+(j+1)%sides;
     indices.push(a,b,a+sides,b,b+sides,a+sides)
    }
   }
  }
  const geometry=new T.BufferGeometry();
  geometry.setAttribute('position',new T.Float32BufferAttribute(positions,3));
  geometry.setIndex(indices);geometry.computeVertexNormals();shape(skull,geometry,color)
 }
 for(const side of [-1,1]){
  const mirror=points=>points.map(([x,y,z])=>[side*x,y,z]);
  curvedHorn(mirror([[.187,.19,.031],[.282,.29,-.116],[.383,.397,-.362],
                     [.438,.47,-.606],[.411,.581,-.817]]),.126,horn);
  curvedHorn(mirror([[.279,-.006,.032],[.4,.039,-.102],[.524,.13,-.29],
                     [.603,.183,-.47]]),.091,ridge);
  curvedHorn(mirror([[.208,-.111,.128],[.333,-.206,-.024],[.441,-.201,-.279]]),.058,horn);
  const eye=glow(skull.node,[side*.288,.067,.246],0xb0deea,.033);eye.scale.set(.74,.67,1.38);
  sweep(skull,mirror([[.104,.092,.606],[.18,.135,.39],[.273,.155,.238],[.293,.18,.11],
                      [.223,.215,.014]]),.046,ridge);
  sweep(skull,mirror([[.161,-.041,.668],[.209,-.024,.43],[.249,-.044,.276],
                      [.322,-.01,.087]]),.023,0x697778);
  oval(skull,[side*.115,.044,.645],[.044,.016,.063],0x1e2b34,-.16);
  for(let i=0;i<7;i++){
   const z=.209+i*.073,x=side*(.205-i*.011),length=i===2?.122:.053+.012*Math.sin(2*i);
   shaft(skull,[x,-.098,z],[x*.95,-.098-length,z-.014],i===2?.024:.014,.001,ivory,7);
   if(i%2===0)shaft(jaw,[x*.88,-.037,z+.033],[x*.86,.019,z+.024],.014,.001,ivory,7)
  }
  sweep(neck,mirror([[.27,-.015,-.17],[.24,.123,.064],[.188,.268,.193],[.17,.48,.384]]),.045,ridge);
  for(let i=0;i<6;i++){
   const z=i*.083,y=.074+i*.084;
   oval(neck,[side*(.163-.009*i),y,z],[.107,.046,.138],i%2?hide:ridge,-.67)
  }
 }
 function pose(time,motion,inhale,release){
  const rest=motion?Math.sin(time*1.52):0;
  neck.node.rotation.x=-.19*inhale+.215*release+rest*.016;
  skull.node.rotation.x=-.08*inhale+.094*release;
  jaw.node.rotation.x=.038+.25*inhale+.512*release+rest*.013;
  throat.visible=inhale+release>.03;
  throat.material.opacity=Math.min(.91,.70*inhale+.87*release);
  throat.scale.set(.91,.52+.49*release,1.21)
 }
 return {socket,pose}
}

// A continuous frost volume follows the dragon's locked aim.
// Longitudinal and circumferential variation prevent a uniform cone silhouette.
function createWhiteBreath(T){
 const geometry=new T.CylinderGeometry(1,1,1,26,38,true);
 geometry.translate(0,.5,0);geometry.rotateX(Math.PI/2);
 const uniforms={elapsed:{value:0},mouthHeight:{value:2},opacity:{value:0},reach:{value:18}};
 const material=new T.ShaderMaterial({
  uniforms,transparent:true,side:T.DoubleSide,depthWrite:false,forceSinglePass:true,
  vertexShader:`
   uniform float elapsed,reach,mouthHeight;
   varying float distanceAlong,around,wave;
   void main(){
    float u=position.z;
    float angle=atan(position.y,position.x);
    float drift=u*23.0-elapsed*39.0;
    float fold=sin(drift+angle*3.0)*.10+sin(2.07*drift-angle*5.0)*.045;
    float radius=.07+1.57*pow(u,.74);
    vec3 local=vec3(position.xy*radius*(1.0+fold),u*reach);
    local.y*=.54;
    local.y-=(mouthHeight-.31)*(1.0-exp(-u*5.4));
    local.y+=sin(drift*.47)*.12*u;
    local.x+=sin(drift*.35)*.24*u;
    distanceAlong=u;around=angle;wave=drift;
    gl_Position=projectionMatrix*modelViewMatrix*vec4(local,1.0);
   }`,
  fragmentShader:`
   uniform float opacity;
   varying float distanceAlong,around,wave;
   void main(){
    float u=distanceAlong;
    float folds=sin(wave+sin(around*3.0)*1.8)*.5+.5;
    float grain=sin(wave*2.7-around*6.0+cos(wave*.8))*.5+.5;
    float density=(.28+.47*folds+.25*grain)*(1.0-smoothstep(.57,1.0,u));
    vec3 color=mix(vec3(.32,.54,.67),vec3(.85,.96,1.0),folds*.65+.31*(1.0-u));
    gl_FragColor=vec4(color,opacity*density);
   }`
 });
 const jet=new T.Mesh(geometry,material);
 jet.frustumCulled=false;jet.renderOrder=3;jet.visible=false;
 function update(socket,frost,motion){
  jet.visible=false;
  if(!socket||!frost)return;
  const elapsed=frost.max-frost.life;
  if(elapsed<0||elapsed>=.58)return;
  socket.getWorldPosition(jet.position);
  jet.rotation.y=Math.atan2(frost.ux,frost.uy);
  uniforms.elapsed.value=motion?elapsed:0;
  uniforms.mouthHeight.value=jet.position.y;
  uniforms.reach.value=4.2+19*Math.min(1,elapsed/.12);
  uniforms.opacity.value=.83*(1-Math.max(0,(elapsed-.24)/.34));
  jet.visible=true
 }
 return {mesh:jet,update}
}
