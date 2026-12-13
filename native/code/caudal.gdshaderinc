// The root remains fixed to the hips. Move the tip first, then carry
// it into the previous segment's frame. Blend only around each joint.
// Both surfaces of the fine translucent sail follow the same spine.
instance uniform vec4 rudder = vec4(0.);

void caudal_hinge(inout vec3 p, inout vec3 n, vec3 origin, float sweep, float lift, float weight) {
	if (weight <= 0.) return;
	float c=cos(sweep), s=sin(sweep), h=cos(lift), v=sin(lift);
	mat2 lateral=mat2(vec2(c,-s),vec2(s,c));
	mat2 vertical=mat2(vec2(h,v),vec2(-v,h));
	vec3 r=p-origin;
	vec3 normal=n;
	r.yz=vertical*r.yz;
	r.xz=lateral*r.xz;
	normal.yz=vertical*normal.yz;
	normal.xz=lateral*normal.xz;
	p=mix(p,origin+r,weight);
	n=mix(n,normal,weight);
}

void caudal(inout vec3 p, inout vec3 n, float root_z, float span, float y) {
	if (rudder.w <= 0. || p.z >= -root_z) return;
	float f=(-p.z-root_z)/span;
	caudal_hinge(p,n,vec3(0.,y-.46,-root_z-.66*span),rudder.z,-.10*rudder.w,smoothstep(.57,.75,f));
	caudal_hinge(p,n,vec3(0.,y-.29,-root_z-.37*span),rudder.y,-.11*rudder.w,smoothstep(.28,.46,f));
	caudal_hinge(p,n,vec3(0.,y,-root_z-.10*span),rudder.x,.155*rudder.w,smoothstep(.0,.2,f));
	n=normalize(n);
}
