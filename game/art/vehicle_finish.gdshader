shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Per-instance material only on the driven car. Wheels and traffic share their
// immutable meshes; all panels/settings are encoded in a single surface.
uniform vec2 size_xz = vec2(1.0,2.4);
uniform vec4 damage = vec4(0.0); // front, rear, left, right
uniform vec4 lamps = vec4(0.0);  // headlamps, brake, reverse, boost
varying float scuff;
void vertex() {
    vec2 p = VERTEX.xz / size_xz;
    float low = (1.0-smoothstep(0.82,1.43,VERTEX.y));
    float nose = (damage.x*step(p.y,0.)-damage.y*step(0.,p.y))*smoothstep(.59,1.0,abs(p.y));
    float flank = (damage.z*step(p.x,0.)-damage.w*step(0.,p.x))*smoothstep(.43,1.0,abs(p.x));
    float crease = sin(VERTEX.x*13.0+VERTEX.y*10.0+VERTEX.z*4.0);
    scuff = low*(abs(nose)+abs(flank));
    VERTEX.xz += vec2(flank*.149,nose*.244)*low*(.91+.09*crease);
    VERTEX.y += scuff*(.025+.055*crease);
}
void fragment() {
    float tag=UV2.x;
    vec3 col=COLOR.rgb;
    if(!FRONT_FACING) NORMAL=-NORMAL;
    float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
    vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
    float dome=smoothstep(-.17,.49,ray.y);
    vec3 sky=mix(vec3(.12,.145,.17),vec3(.62,.79,.93),dome);
    float metal=.04;
    float rough=.64;
    vec3 light=vec3(0.);
    if (tag<.5) {
        col=mix(col,sky,.045+.17*edge);
        metal=.24;
        rough=.25;
    } else if (tag<1.5) {
        col=mix(col,sky,.12+.17*dome+.15*edge);
        metal=.25;
        rough=.13;
    } else if (tag<2.5) {
        col=mix(col,sky,.33);
        metal=.53;
        rough=.24;
    } else if (tag<3.5) {
        light=col*(.24+1.23*lamps.x);
        rough=.17;
    } else if (tag>4.5 && tag<5.5) {
        light=col*(.15+.36*lamps.x+1.65*lamps.y);
        rough=.19;
    } else if (tag>5.5 && tag<6.5) {
        light=col*.25;
    } else if (tag>6.5 && tag<7.5) {
        light=col*lamps.z;
    } else if(tag>7.5) {
        light=vec3(.09,.49,1.0)*lamps.w*(1.55+.28*sin(TIME*51.));
    }
    ALBEDO=mix(col,vec3(.18,.15,.13),.35*clamp(scuff,0.,1.));
    ROUGHNESS=clamp(rough+.24*scuff,.10,.95);
    METALLIC=metal;
    EMISSION=light;
}
