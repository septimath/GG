float hash(vec2 p){return fract(sin(dot(p,vec2(21.17,54.93)))*1527.15);}
float inset(vec2 p, vec2 wh,vec2 edge){
	vec2 a = 1.0-smoothstep(wh-edge,wh+edge,abs(p));
	return a.x*a.y;
}
