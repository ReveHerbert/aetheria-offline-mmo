// The wake, the lamellae and the solid flukes need the same caudal
// wave. Pose belongs to the individual whale, never to its shared dye.
instance uniform vec2 surge = vec2(0.);
vec3 sound_wave(vec3 p,float time,float barb,float ripple) {
	float tail=smoothstep(.88,3.04,-p.z)*(1.-smoothstep(1.82,2.29,abs(p.x)));
	float crest=.69*sin(time*1.76+1.89*p.z)+.31*sin(time*2.85+p.z*2.05);
	float stroke=1.74*time+1.86*p.z;
	float hull=smoothstep(.51,1.63,p.z);
	float arm=smoothstep(.75,2.14,abs(p.x))*(1.-smoothstep(1.71,2.12,-p.z));
	float fin=arm*(1.-barb);
	float trail=barb*ripple*ripple;
	float flutter=sin(1.64*time+p.z*2.27-3.55*ripple);
	vec3 shift=vec3(.0);
	shift.y+=tail*(.218+.206*surge.x)*crest;
	shift.y+=tail*.096*surge.y*p.x;
	shift.x+=tail*(.129*cos(stroke*.77)-.412*surge.y);
	shift.z+=tail*(.153*sin(1.12*stroke)-.257*surge.x);
	shift.y+=hull*(.041*cos(time*1.18)-.071*surge.x);
	shift.x+=hull*(.037*sin(time*.89)+.156*surge.y);
	shift.z+=hull*(.019*cos(time*1.18)+.039*surge.x);
	// The long flipper twists away from the floor on the loaded side.
	shift.y+=fin*(.104*flutter+.155*surge.x+.36*max(.0,sign(p.x)*surge.y));
	shift.z-=fin*(.23*surge.x+.119*flutter);
	shift.x-=fin*(.185*surge.x+.037*crest)*sign(p.x);
	shift.y+=trail*(.15*cos(1.73*time+1.73*p.z)+.091*flutter+.41*max(.0,sign(p.x)*surge.y));
	shift.z-=trail*.232*surge.x;
	shift.x+=trail*(.18*sin(1.51*time+p.x+p.z)-.34*surge.y);
	return p+shift;
}
