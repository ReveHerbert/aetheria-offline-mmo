shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Everything is anchored to the island in metres. The grass, stones and
// gravel beneath the refracted water share the same strata at the waterline.
varying vec3 rest;
varying vec3 world_pos;

float hash2(vec2 p) {
    vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float value_noise(vec2 p) {
    vec2 i=floor(p);
    vec2 t=fract(p);
    t=t*t*(3.-2.*t);
    return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),t.x),
        mix(hash2(i+vec2(0.,1.)),hash2(i+1.),t.x),t.y);
}
float mottling(vec2 p) {
    return .57*value_noise(p)+.29*value_noise(mat2(vec2(1.7,-1.09),vec2(1.09,1.7))*p)
        +.14*value_noise(mat2(vec2(3.21,2.25),vec2(-2.25,3.21))*p);
}
float swell(vec2 p,float t){
    return .009*sin(dot(p,vec2(2.42,1.18))+.73*t)
        +.006*sin(dot(p,vec2(-1.51,3.06))-.89*t)
        +.003*cos(dot(p,vec2(4.3,1.74))+1.16*t);
}
float droplet(vec2 p,float shift) {
    float age=mod(TIME+shift,6.9);
    float d=length(p)-.52*age;
    float envelope=exp(-5.7*d*d)*smoothstep(.0,.43,age)*(1.-smoothstep(2.1,5.3,age));
    return sin(22.*d)*envelope;
}
void vertex() {
    rest=VERTEX;
    if(UV2.x>1.5){
        VERTEX.y+=swell(rest.xz,TIME);
        if(UV2.x>2.5)VERTEX.y+=.003*sin(TIME*.71+UV2.y);
    }
    world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    float k=UV2.x;
    vec3 n=NORMAL;
    if(dot(n,VIEW)<0.)n=-n;
    vec2 p=rest.xz;
    float bank=length(p/vec2(8.5,7.25));
    vec3 tint=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
    vec3 lit=vec3(0.);
    float rough=.82;
    float depth=.0;
    float shine=.25;
    float metal=.0;
    if(k<1.5){
        vec2 st=p+vec2(.31,-.72)*rest.y;
        float soil=mottling(st*.69);
        float pebble=mottling(st*5.7+soil*1.04);
        float footprint=length(fwidth(st));
        float moss=mix(mottling(st*26.7+pebble*.29),.5,smoothstep(.018,.064,footprint));
        float fleck=mix(value_noise(st*97.+moss),.5,smoothstep(.005,.021,footprint));
        float shore=1.-smoothstep(.0,.089,bank-1.+.037*(pebble-.36));
        float vein=1.-smoothstep(.005,.057,abs(pebble-.53+.21*(moss-.44)));
        float wet=1.-smoothstep(-.19,.018,rest.y);
        float cliff=1.-smoothstep(-.33,.0,rest.y);
        vec3 rock=mix(vec3(.026,.043,.053),vec3(.171,.20,.157),pebble)*(.57+.57*moss+.24*fleck);
        rock*=1.-.33*vein;
        float green=smoothstep(.29,.77,soil+.42*(pebble-.49));
        vec3 turf=mix(vec3(.017,.061,.053),vec3(.098,.20,.066),green);
        turf*=.46+.76*moss+.33*fleck;
        turf=mix(turf,vec3(.136,.117,.072)*(.51+.89*pebble),.56*shore);
        if(k<.5){
            // Follow the four clearings and the 1.15-radius walk around the
            // lake. The worn center fades gradually into the surrounding moss.
            float verge=(soil-.5)*.37+(pebble-.5)*.24+(moss-.5)*.17;
            float ring=abs(bank-1.15)*7.8;
            float paths=max(.0,min(abs(p.x),abs(p.y))*.51);
            float arms=smoothstep(1.09,1.17,bank)*(1.-smoothstep(.88,.96,length(p/vec2(15.5,17.))));
            float walk=1.-smoothstep(.12,.67,min(ring,mix(1.,paths,arms))+verge);
            vec3 gravel=mix(vec3(.088,.094,.045),vec3(.263,.208,.129),pebble);
            turf=mix(turf,gravel*(.51+.74*moss+.2*fleck),walk*.79);
            tint=mix(turf,rock,max(cliff,.68*shore*wet));
            depth=.014*pebble+.0022*moss+.0009*fleck;
            lit=turf*.052;
        }else{
            float crust=smoothstep(.34,.79,UV.y+.71*(pebble-.5)+.39*(moss-.5));
            tint=mix(rock*.81+tint*.29,turf*1.16,crust*.89);
            depth=.012*pebble+.0018*fleck-.0036*vein;
        }
        tint*=1.-.43*wet;
        rough=.87-.47*wet;
        shine=.23+.17*wet;
    }else if(k<2.5){
        // Refract the view onto an analytic bed. Its light paths move
        // relative to the shore when either a wave or the viewer moves.
        vec2 slope=.009*vec2(2.42,1.18)*cos(dot(p,vec2(2.42,1.18))+.73*TIME)
            +.006*vec2(-1.51,3.06)*cos(dot(p,vec2(-1.51,3.06))-.89*TIME)
            -.003*vec2(4.3,1.74)*sin(dot(p,vec2(4.3,1.74))+1.16*TIME);
        float wind=mottling(p*vec2(.97,4.7)+vec2(.17,-.27)*TIME);
        float crosswind=mottling(p.yx*vec2(3.7,1.37)-vec2(.34,.12)*TIME);
        float rings=droplet(p-vec2(-3.13,1.08),.34)+droplet(p-vec2(2.7,-2.16),2.57)
            +droplet(p-vec2(4.9,1.97),4.63);
        slope+=.162*(vec2(wind,crosswind)-.5)+vec2(.056,-.037)*rings;
        vec3 normal_world=normalize(vec3(-slope.x,1.,-slope.y));
        vec3 ray=normalize(world_pos-CAMERA_POSITION_WORLD);
        vec3 through=refract(ray,normal_world,.748);
        float shallows=smoothstep(.43,1.0,bank);
        vec2 bed=p+through.xz*mix(1.21,.17,shallows)/max(.37,-through.y);
        float gravel=mottling(bed*4.32+wind);
        float ridge=mottling(bed*.78);
        vec2 lattice=bed*3.2+vec2(sin(bed.y*2.7+.61*TIME),cos(bed.x*2.08-.53*TIME))*.75;
        float beam=sin(lattice.x+.45*TIME+1.6*ridge)+cos(lattice.y-.47*TIME+1.34*wind)
            +.41*cos(lattice.x-lattice.y+2.7*crosswind);
        float caustic=(1.-smoothstep(.009,.186,abs(beam)))*(.23+.77*gravel);
        vec3 water=mix(vec3(.004,.042,.053),vec3(.011,.172,.143),.21+.53*ridge+.23*wind);
        water=mix(water,vec3(.061,.244,.152)*(.32+.81*gravel),shallows);
        vec3 reflected=reflect(ray,normal_world);
        float fres=pow(max(0.,1.-abs(dot(-ray,normal_world))),3.);
        float reeds=mottling(vec2(reflected.x*7.+.29*p.x,reflected.z*9.+.27*p.y));
        vec3 mirror=mix(vec3(.024,.068,.071),vec3(.139,.246,.298),smoothstep(.21,.72,reeds));
        float glimmer=smoothstep(.63,.82,wind*.64+crosswind*.36+.09*rings);
        tint=mix(water,mirror,.13+.52*fres);
        lit=vec3(.069,.292,.202)*caustic*(.27+.66*shallows)
            +vec3(.29,.46,.39)*(glimmer*.3+.068*abs(rings))+.16*water+.1*mirror*fres;
        n=normalize((VIEW_MATRIX*vec4(normal_world,0.)).xyz);
        metal=.24;
        rough=.174+.119*crosswind;
        shine=.49;
    }else if(k<3.5){
        vec2 q=UV-.5;
        float r=length(q);
        float angle=atan(q.y,q.x+.00001);
        float vein=(1.-smoothstep(.014,.092,abs(sin(7.*angle-.5*r))))*(1.-smoothstep(.34,.51,r));
        float film=value_noise(q*37.+UV2.y);
        tint*=.61+.56*film+.29*vein;
        tint+=vec3(.034,.042,.013)*smoothstep(.39,.50,r);
        depth=.0012*vein+.001*film;
        rough=.38+.21*film;
        shine=.37;
    }else if(k<4.5){
        float rib=pow(max(0.,1.-abs(UV.x)),8.);
        float vein=sin(UV.x*24.+UV.y*5.2);
        tint*=.73+.17*rib+.033*vein;
        lit=tint*(.13+.14*UV.y);
        rough=.45;
        shine=.35;
        depth=.0012*rib;
    }else{
        lit=tint*(.65+.083*cos(TIME+UV2.y));
        rough=.34;
    }
    // A tangent-free gradient follows each rock face and the veins of a pad.
    vec3 dx=dFdx(VERTEX);
    vec3 dy=dFdy(VERTEX);
    vec3 a=cross(dy,n);
    vec3 b=cross(n,dx);
    float det=dot(dx,a);
    vec3 g=sign(det)*(dFdx(depth)*a+dFdy(depth)*b);
    NORMAL=normalize(n-g/max(max(1e-10,abs(det)),3.6*length(g)));
    ALBEDO=OUTPUT_IS_SRGB?pow(max(tint,vec3(0.)),vec3(.4545)):tint;
    EMISSION=lit;
    ROUGHNESS=rough;
    SPECULAR=shine;
    METALLIC=metal;
}
