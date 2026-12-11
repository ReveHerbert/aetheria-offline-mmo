shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform float elapsed=0.0;
uniform float mouth_height=2.2;
varying vec3 local_eye;
varying vec3 local_point;
void vertex(){
 local_eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
 local_point=VERTEX;
}
float hash3(vec3 p){
 p=fract(p*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yxz+33.33);
 return fract((p.x+p.y)*p.z);
}
float noise3(vec3 p){
 vec3 cell=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(mix(hash3(cell),hash3(cell+vec3(1,0,0)),f.x),
                mix(hash3(cell+vec3(0,1,0)),hash3(cell+vec3(1,1,0)),f.x),f.y),
            mix(mix(hash3(cell+vec3(0,0,1)),hash3(cell+vec3(1,0,1)),f.x),
                mix(hash3(cell+vec3(0,1,1)),hash3(cell+vec3(1,1,1)),f.x),f.y),f.z);
}
void fragment(){
 vec3 dir=normalize(local_point-local_eye);
 vec3 inv=1.0/(dir+vec3(.000001));
 vec3 t0=(-vec3(2.4,2.1,10.)-local_eye)*inv;
 vec3 t1=( vec3(2.4,2.1,10.)-local_eye)*inv;
 vec3 lo=min(t0,t1),hi=max(t0,t1);
 float a=max(0.,max(lo.x,max(lo.y,lo.z))),b=min(hi.x,min(hi.y,hi.z));
 float depth=texture(scene_depth,SCREEN_UV).r;
 vec3 ndc=vec3(SCREEN_UV*2.-1.,depth);
 #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 ndc.z=depth*2.-1.;
 #endif
 vec4 opaque=INV_PROJECTION_MATRIX*vec4(ndc,1.);
 b=min(b,length(opaque.xyz/max(.00001,opaque.w)));
 if(b<=a){discard;}
 float step_distance=max(0.,b-a)/26.;
 vec3 point=local_eye+dir*(a+.5*step_distance);
 float alpha=0.;vec3 scattering=vec3(0.);
 float reach=min(19.8,2.+elapsed*110.);
 for(int i=0;i<26;i++){
  float z=point.z+10.,u=clamp(z/20.,0.,1.);
  float width=.065+1.63*pow(u,.74);
  vec2 center=vec2(.16*sin(14.*u-elapsed*6.)*u,1.8-(mouth_height-.21)*(1.-exp(-5.4*u)));
  vec2 radius=(point.xy-center)/vec2(width,width*.54+.035);
  vec3 gust=vec3(point.x*2.7,point.y*3.1,z*1.35-elapsed*30.);
  float n=.66*noise3(gust)+.34*noise3(gust*2.17);
  float soft=1.-smoothstep(.17,1.05,length(radius)+.62*(.45-n));
  float density=soft*(.2+.9*n)*(1.-smoothstep(reach-3.,reach,z))*smoothstep(-.05,.17,z);
  float w=(1.-alpha)*(1.-exp(-density*step_distance*2.7));
  scattering+=w*mix(vec3(.21,.36,.48),vec3(.76,.90,.96),.28+.58*n+.12*clamp(radius.y,0.,1.));alpha+=w;
  point+=dir*step_distance;
 }
 ALBEDO=scattering/max(alpha,.001);
 ALPHA=clamp(alpha*(1.-smoothstep(.31,.60,elapsed)),0.,.94);
}
