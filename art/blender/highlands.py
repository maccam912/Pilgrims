"""The outer scree, shoulders and crowns of a range. Render with the village camera."""
import studio as st
from studio import pi, cos, sin, choice, rand, randint, winter, blob, cyl

# Slate, weathered granite, exposed gold seams and moss.
FACES=['666770','76767A','838484','6B7075','746E70','777278','626671']
SUN=['958A7A','878279','9F9587','B0A18B','9F988B','8A8983']
LAP=['D4E5F0','DEEEFC','EDF7FE','DDEAF5','E2ECF6']
MOSS=['697640','626D43','7E8546','565D3D','7A7847']
DARK=['364740','32453D','294641','303C35']
PINE=['365848','345343','3D614A','4B6544','50643B']

def horn(x,y,w,d,h,dx,dy,top,tilt,crest=False,main=False):
    # Triangulated fluting runs from apron to summit. Displacing the level
    # where snow starts down into gullies leaves the projecting ribs darker.
    n=17 if main else 10
    points=[];faces=[];colors=[]
    offset=rand(0,pi)
    ridges=[]
    for j in range(n):
        a=offset+2*pi*(j+rand(-.25,.25))/n
        r=rand(.69,.96) if j%2 else rand(.96,1.06)
        ridges.append((a,r,choice(FACES),choice(SUN),choice(LAP),rand(-.086,.062)))
    for i,(e,rad) in enumerate([(0,1),(.23,.818),(.51,.574),(.71,.336),(.89,.144),(1,0)]):
        for j,(a,r,col,sun,snow,gap) in enumerate(ridges):
            u=e+gap*(1.32 if i==3 else .64)+rand(-.029,.029) if i>0 else 0
            if i==5:u=1+gap*.49+tilt*cos(a)
            if i==3:u+=(r-.94)*.276
            distance=(rad+(1-rad)*top)*r*rand(.92,1.048)
            angle=a+sin(a+u*1.664)*.064+rand(-.081,.081)
            vx=x+dx*e+w*cos(angle)*distance
            vy=y+dy*e+d*sin(angle)*distance
            length=(vx*vx+vy*vy)**.5
            if length>4.57:vx*=4.57/length;vy*=4.57/length
            points.append((vx,vy,h*u))
            if i==0: continue
            p=(i-1)*n+j;q=(i-1)*n+(j+1)%n
            pair=((p,q,p+n),(q,q+n,p+n)) if j%2==0 else ((p,q,q+n),(p,q+n,p+n))
            is_light=j%3==1 or (i==2 and j%2==0)
            for k,tri in enumerate(pair):
                faces.append(tri)
                mass=rand(0,1)
                m=choice(MOSS)
                bare=col if not is_light or mass<.35 else sun
                if i==1 and mass<.24 and not crest:bare=m
                if winter():
                    covered=i>=4 or (i==3 and (r<.85 or k==1)) or i==1 and mass<.42
                else:
                    covered=crest and (i>=5 or (i==4 and (r<.94 or mass<.39 or k==1)) or i==3 and r<.8 and k==1)
                colors.append(snow if covered else bare)
    faces.append(tuple(range(5*n,6*n)))
    colors.append(st.SNOW if winter() or crest else choice(SUN))
    st.model.shape(points,faces,colors)

def needle(x,y,h):
    base=choice(DARK)
    upper=choice(PINE)
    cyl(x,y,h*.37,.057,h*.74,'563F34',6,.032)
    for i in range(4):
        w=h*(.225-i*.041)
        z=h*(.371+i*.163)
        cyl(x,y,z,w,h*.42,upper if i>1 else base,7,.014,off=i*.62)
        cap=choice(LAP)
        if winter():cyl(x,y,z+.056*h,w*.936,h*.367,cap,7,.014,off=i*.62)

def range_tile(i):
    # Different profiles across the skyline. The elevation field determines
    # how often each group can occur. Sides do not share a uniform outline.
    width,depth,height,lean,taper,angle,spurs=[
        (3.8,3.7,8.85,-.89,.042,.008,5),
        (3.7,3.8,7.73,1.19,.147,.064,4),
        (3.8,3.5,8.12,.38,.064,.008,6),
        (3.9,3.8,6.25,-.68,.06,.014,5),
        (3.9,3.6,5.84,.89,.145,.073,4),
        (3.8,3.91,5.23,.11,.208,.021,5),
        (3.7,3.9,5.34,-.5,.116,.078,4),
        (3.4,3.75,3.45,-.64,.152,.015,5),
        (3.81,3.33,3.22,.42,.214,.045,3),
        (3.6,3.4,2.87,.13,.115,.061,6),
        (3.8,3.7,2.67,1.3,.248,.013,3)
    ][i]
    high=i<3
    low=i>=7
    horn(0,0,width,depth,height,lean,lean*.46,taper,angle,i<4,True)
    for j in range(spurs):
        a=(2*pi*j/spurs)+rand(-.42,.41)
        x,y=cos(a),sin(a)
        h=height*rand(.41,.89)
        w=rand(1.25,2.04)
        horn(x*2.11,y*2.11,w,rand(1.36,2.16),h,lean*.5-.81*x,lean*.48-.81*y,rand(.045,.27),.045,h>5.6 and high)
    for j in range(32):
        a=j*2.396
        r=rand(2.21,4.102)
        x,y=cos(a)*r,sin(a)*r
        w=(4.68-r)*rand(.26,.53)
        h=w*rand(.71,1.45)
        col=choice(SUN+FACES+MOSS*(2 if low else 1))
        blob(x,y,.26*h,w,w*.81,h,col,.197,1,a)
        state=st.random.getstate()
        if winter():blob(x,y,h*.928,w*.77,w*.69,h*.36,st.SNOW,.13,1,a)
        st.random.setstate(state)
    for j in range(4 if high else 11 if low else 7):
        a=rand(-2.32,.521)
        r=rand(2.96,4.133)
        needle(r*cos(a),r*sin(a),rand(.67,1.897)+(0 if high else .37))
MOUNTAINS={('ridge' if not i else f'ridge{i}'):lambda i=i:range_tile(i) for i in range(11)}
