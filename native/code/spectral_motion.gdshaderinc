// The opaque and translucent parts share their position and clocks.
// The same vertical pulse drives both wing sockets, never the rider.
instance uniform vec2 surge = vec2(0.);
instance uniform vec4 vigil = vec4(0.,0.,0.,.19);
instance uniform vec4 temper = vec4(0.);
instance uniform float limb = 0.;
#include "res://code/caudal.gdshaderinc"

vec3 neck_pose(vec3 p) {
	float wind=surge.x;
	float lift=temper.x;
	float flex=max(smoothstep(1.11,2.14,p.y),smoothstep(1.46,2.53,p.z));
	float fore=smoothstep(.15,1.15,p.z);
	float rib=fore*(1.-smoothstep(1.29,1.84,p.y));
	p.x*=1.+.068*lift*rib;
	p.z+=.049*lift*rib;
	// Weight changes at the throat. Everything beyond the poll, even the
	// tip of the swept horn, is a single rigid lever about the same pivot.
	float gaze=(.218*temper.y+.084*surge.y)*flex;
	float incline=(.179*temper.z-.126*wind+.042*lift)*flex;
	vec3 pivot=vec3(0.,1.62,1.317);
	vec3 r=p-pivot;
	r.zy=mat2(vec2(cos(incline),sin(incline)),vec2(-sin(incline),cos(incline)))*r.zy;
	r.zx=mat2(vec2(cos(gaze),sin(gaze)),vec2(-sin(gaze),cos(gaze)))*r.zx;
	r.y+=flex*(.043*lift-.055*wind);
	r.x+=flex*(.09*temper.y+.052*surge.y);
	return pivot+r;
}

vec3 current(vec3 p,float time) {
	if (limb<-.5) {
		float reach=smoothstep(.41,2.81,length(p));
		p.y+=reach*(.104*temper.x-.062*surge.x);
		p.z-=reach*.115*surge.x;
		return p;
	}
	float tail = smoothstep(1.04,4.24,-p.z)*(1.-.84*rudder.w);
	float wave = sin(1.83*time+1.57*p.z);
	p.x += tail*(.245*wave+.75*surge.y-.367*surge.x);
	p.y += tail*(.113*cos(1.61*time+1.19*p.z)+.094*surge.x);
	if(limb>1.5)return p;
	if(limb>.5)return neck_pose(p);
	float poll=smoothstep(1.27,2.5,p.y)*max(smoothstep(.38,1.19,p.z),smoothstep(2.0,2.83,p.y));
	p.y+=poll*(.037*cos(1.59*time)-.167*surge.x);
	p.x+=poll*(.042*sin(1.29*time)+.188*surge.y);
	return p;
}
