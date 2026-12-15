shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Per-instance material only on the driven car. Wheels and traffic share their
// immutable meshes; all panels/settings are encoded in a single surface.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 nav;
uniform vec2 map_half;
uniform vec4 gear;
uniform vec3 hub;
uniform vec2 dash;
uniform vec2 size_xz = vec2(1.0,2.4);
uniform float belt = 1.;
uniform vec4 crease = vec4(0.);
uniform vec4 damage = vec4(0.0); // front, rear, left, right
uniform vec4 lamps = vec4(0.0);  // headlamps, brake, reverse, boost
varying float scuff;
varying vec3 pos;
void vertex() {
    pos=VERTEX;
    if(UV2.x>9.5&&UV2.x<11.5){
        bool steering=UV2.x>10.5;
        vec2 pivot=steering?hub.xy:hub.xy+vec2(.079*sign(pos.x-hub.x),.034);
        float a=steering?dash.x:-dash.y;
        mat2 r=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
        VERTEX.xy=pivot+r*(pos.xy-pivot);
        NORMAL.xy=r*NORMAL.xy;
    }
    scuff=0.;
    if(dot(damage,vec4(1.))>0.) {
        vec2 p = VERTEX.xz / size_xz;
        float low = 1.-smoothstep(.80,1.4,VERTEX.y/belt);
        float from_end = p.x-(p.y<0.?crease.x:crease.y);
        float from_door = p.y-(p.x<0.?crease.z:crease.w);
        float end_weight = 1.-smoothstep(.12,.86,abs(from_end));
        float door_weight = 1.-smoothstep(.05,.57,abs(from_door));
        float nose = (p.y<0.?damage.x:-damage.y)*smoothstep(.51,1.,abs(p.y))*(.27+.73*end_weight);
        float flank = (p.x<0.?damage.z:-damage.w)*smoothstep(.41,1.,abs(p.x))*(.25+.75*door_weight);
        float buckle=sin(VERTEX.x*13.+VERTEX.y*12.+VERTEX.z*5.);
        scuff=low*(abs(nose)+abs(flank));
        VERTEX.xz+=vec2(flank*.225,nose*.354)*low*(.9+.10*buckle);
        VERTEX.y+=scuff*(.036+.063*buckle);
        NORMAL=normalize(NORMAL+vec3(nose*from_end,buckle*.42,flank*from_door)*low);
    }
}
void fragment() {
    float tag=UV2.x;
    vec3 col=COLOR.rgb;
    if(!FRONT_FACING) NORMAL=-NORMAL;
    float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
    vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
    float wave=sin(ray.x*16.+.67*sin(ray.z*26.))*.026;
    float dome=smoothstep(.02,.13,ray.y+wave);
    float zenith=smoothstep(.13,.85,ray.y);
    vec3 ground=mix(vec3(.14,.16,.165),vec3(.048,.078,.071),smoothstep(-.24,.0,ray.y));
    vec3 sky=mix(ground,mix(vec3(.74,.83,.89),vec3(.29,.54,.81),zenith),dome);
    float bright=pow(max(0.,dot(ray,vec3(.431,.526,-.733))),72.0);
    sky+=vec3(.91,.80,.64)*bright;
    float metal=.04;
    float rough=.64;
    vec3 light=vec3(0.);
    if (tag<.5) {
        float clean=smoothstep(.20,.54,pos.y);
        // Clear coat picks up the sky and a narrow reflected street line.
        float horizon=smoothstep(-.07,.07,ray.y+wave);
        float ribbon=1.-smoothstep(.0,.095,abs(ray.y+wave-.21));
        float clear=.058+.24*edge+.078*dome;
        col=mix(col*mix(.55,1.01,clean),sky,clear);
        col*=.85+.15*horizon+.135*bright;
        col+=vec3(.08,.104,.134)*ribbon*(.3+edge);
        metal=.35;
        rough=.158+.24*(1.-clean);
    } else if (tag<1.5) {
        col=mix(col,sky,.164+.22*dome+.22*edge);
        metal=.25;
        rough=.13;
    } else if (tag<2.5) {
        col=mix(col,sky,.38);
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
    } else if(tag>12.5) {
        vec2 d=(pos.yz-vec2(gear.z,mix(gear.x,gear.y,step(0.,pos.z))))/gear.w;
        float ring=length(d);
        float spoke=smoothstep(.17,.44,abs(cos(atan(d.y,d.x)*4.)));
        col=mix(col,vec3(.09,.12,.15),spoke*smoothstep(.18,.27,ring)*(1.-smoothstep(.82,.94,ring)));
        metal=.36;
        rough=.38;
    } else if(tag>11.5) {
        if(map_half.x>0.) {
            vec2 screen=vec2(pos.x/.142,(hub.y+.049-pos.y)/.142);
            vec2 at=nav.xy+mat2(vec2(nav.z,-nav.w),vec2(nav.w,nav.z))*screen*572.;
            vec3 map=texture(atlas,.5+.5*at/map_half).rgb;
            float arrow=1.-smoothstep(.015,.034,max(abs(screen.x)*1.6-screen.y*.61-.062,abs(screen.y)-.085));
            col=mix(map*vec3(.64,.73,.79),vec3(.045,.39,.99),arrow);
            light=col*.65;
        }
        rough=.32;
    } else if(tag>10.5) {
        rough=.52;
    } else if(tag>9.5) {
        light=col*.68;
    } else if(tag>8.5) {
        float around=atan(pos.y,pos.z);
        float groove=smoothstep(.68,.82,cos(pos.x*143.));
        float notch=smoothstep(.42,.74,sin(around*55.+abs(pos.x)*60.));
        col*=1.-.55*max(groove,notch);
        rough=.84;
    } else if(tag>7.5) {
        light=vec3(.09,.49,1.0)*lamps.w*(1.55+.28*sin(TIME*51.));
    }
    if (scuff>.018) {
        float tear=sin(pos.y*191.+pos.x*22.+5.*sin(pos.z*22.));
        float bare=smoothstep(.21,.83,scuff*(1.+.55*tear));
        col=mix(col,mix(vec3(.09,.077,.071),vec3(.51,.53,.54),smoothstep(.59,.97,tear)),bare);
        light*=1.-smoothstep(.16,.57,scuff);
    }
    ALBEDO=col;
    ROUGHNESS=clamp(rough+.24*scuff,.10,.95);
    METALLIC=metal;
    EMISSION=light;
}
