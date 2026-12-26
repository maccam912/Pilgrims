#version 140
in highp vec2 uv;
out vec4 out_fragColor;
uniform highp sampler2D terrain;
uniform fs_uniforms {
    highp vec4 camera;
    highp vec4 climate;
    highp vec4 valley;
};

// Continuous meadow and river in the same coordinates as sim/world.lua.
// The noise map contains one broad elevation, one fine grain and one flow field.
void main() {
    highp vec2 world=camera.xy+(uv-0.5)*camera.zw;
    highp vec2 grid=vec2(world.x/144.0+world.y/72.0,world.y/72.0-world.x/144.0);
    highp vec2 tex=world*vec2(0.00102,0.00185);
    highp vec3 a=texture(terrain,tex).rgb;
    highp vec3 b=texture(terrain,tex*vec2(0.423,0.36)+0.24).rgb;
    highp vec3 c=texture(terrain,tex*vec2(3.7,3.4)+0.579).rgb;
    highp float day=climate.z;
    highp float t=climate.w;
    highp float phase=climate.x;
    highp float winter=smoothstep(66.0,76.0,day)*(1.0-smoothstep(89.5,96.0,day))+0.0;
    highp float autumn=smoothstep(42.0,61.0,day);
    highp float center=5.42+1.42*sin(grid.y*0.284+phase)+0.67*sin(grid.y*0.571+phase*0.5);
    highp float width=climate.y+0.132*cos(grid.y*0.473+phase);
    highp float extent=smoothstep(8.0,32.0,abs(grid.y));
    center+=extent*(grid.y*valley.x+valley.y*sin(grid.y*.128+phase));
    width+=extent*valley.y*.087*(1.0+cos(grid.y*.201+phase));
    highp float d=abs(grid.x-center)-width+(a.r-0.5)*0.25+(c.r-0.5)*0.1;
    highp float light=0.605*a.r+0.51*b.b+0.202*(a.g-0.5)+0.10*(c.g-0.5);
    highp vec3 grass=mix(vec3(.216,.395,.232),vec3(.683,.755,.359),smoothstep(.071,1.02,light));
    grass=mix(grass,vec3(.718,.693,.356),smoothstep(.58,.89,b.r+.22*(a.r-.5))*.49);
    grass+=vec3(.122,.092,.015)*(b.g-.53)+vec3(.097,.106,.067)*(c.r-.5);
    highp float zone=sin(.156*grid.x+phase)+cos(.193*grid.y-phase*.53)+.74*sin(.111*grid.x+.259*grid.y);
    highp float hills=sin(.182*grid.x-.086*grid.y+phase)+cos(.101*grid.x+.107*grid.y);
    highp float farLand=smoothstep(6.,16.,length(grid));
    grass=mix(grass,grass*vec3(.73,.94,.97),farLand*smoothstep(.72,1.8,zone));
    grass=mix(grass,vec3(.705,.655,.507)*(.68+.44*light),farLand*smoothstep(1.,1.84,hills+.32*a.b)*.62);
    if (valley.z==2.0) grass=grass*vec3(.89,.93,1.09)+vec3(.006,.017,.029);
    if (valley.z==3.0) grass=mix(grass,vec3(.957,.773,.373)*(.64+.51*light),.37+.21*a.r);
    if (valley.z==4.0) grass=grass*vec3(.78,.94,1.)+vec3(.0,.013,.091);
    grass=mix(grass,grass*vec3(1.15,.95,.88)+vec3(.078,-.024,.012),autumn);
    highp float snow=clamp((winter*1.85+.35*b.r+.35*a.g-.49+valley.w)*1.15,0.0,1.0);
    highp vec3 powder=mix(vec3(.57,.739,.802),vec3(.964,.966,.934),clamp(light,0.,1.));
    highp vec3 edge=mix(vec3(.605,.504,.333),vec3(.816,.752,.486),a.g);
    grass=mix(edge,grass,smoothstep(.015,.4,d+.21*(a.g-.44)));
    grass=mix(grass,powder,snow);
    highp float ripple=texture(terrain,tex*vec2(2.1,6.9)+vec2(t*.018,-t*.024)).b;
    highp float eddy=texture(terrain,tex*vec2(1.2,5.1)+vec2(-t*.009,t*.028)).r;
    highp float foam=smoothstep(.69,.91,(ripple+eddy)*.5);
    highp vec3 water=mix(vec3(.083,.342,.406),vec3(.22,.628,.643),.75*a.b+.26*ripple);
    water=mix(water,vec3(.37,.72,.698),smoothstep(-.7,-.018,d)*.71);
    water=mix(water,vec3(.688,.854,.887),winter*smoothstep(-.53,.23,d+.28*a.b)*.8);
    water+=vec3(.43,.39,.28)*foam;
    water+=vec3(.352,.32,.244)*(1.0-smoothstep(.0,.055,abs(d+.08+(ripple-.5)*.072)));
    highp vec3 col=mix(water,grass,smoothstep(-.022,.016,d));
    col*=.965+.091*c.g;
    highp float mist=smoothstep(62.5,66.5,max(abs(grid.x),abs(grid.y))+a.b*.61);
    col=mix(col,vec3(.364,.493,.512),mist);
    out_fragColor=vec4(col,1.0);
}
