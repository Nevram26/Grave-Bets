"""Silas "The Sinker" Vance: drowned, still dripping, still chained to the dice."""
from kit import *
W,H,GX,GY=139,98,60,86; T=math.tau; L1,L2=18,23; K=5
REST=((-24.5,0,0),(-43,0,0))   # home: both dice on the floor behind his heels. Everything starts and ends here
# a1, a2: where each die hangs from the one before, in degrees (0 right, 90 down, 180 behind, 270 up)
# at: where the chain hand is, as (x from his feet, height); None uses hr, measured from the shoulder
# fix: or both dice placed outright, as (x from his feet, height off the floor, tilt)
BASE=dict(hip=(0,11),lean=3,head=(0,0),tilt=0,hl=(4,9.6),hr=(-6,8.6),at=(-10,12.4),fl=(-3.5,0),fr=(3.2,0),hem=0,a1=90,a2=90,b1=0,b2=0,ph=0.,up=0,trail=0,drip=0,pud=1,eyes=1,mouth=0,glow=0,orb=None,arc=None,splash=0,sx=0,sink=0,pool=0,bub=0,reach=0,fix=REST,n1=3,n2=5,tw=10,px=2,front=False)
def chain(c,a,b,L,bow):
    """Links from a to b. Spare length sags to the floor; bow bends a taut one in flight."""
    dx,dy=b[0]-a[0],b[1]-a[1]; d=math.hypot(dx,dy) or 1; sag=math.sqrt(max(0,3*d*(L-d)/8)); n=40
    m=((a[0]+b[0])/2-dy/d*bow*2,(a[1]+b[1])/2+dx/d*bow*2+sag*2); q=[lerp(lerp(a,m,i/n),lerp(m,b,i/n),i/n) for i in range(n+1)]; q=[(x,min(y,max(GY-1.5,a[1],b[1]))) for x,y in q]
    c.group(lambda:c.limb(q[::4],[1.05]*11,R('I3'))); d=0
    for u,v in zip(q,q[1:]): d+=math.hypot(v[0]-u[0],v[1]-u[1]); k=int(d)%5; c.dot(v,('I6','I6','I5','##','I4')[k])
PIP={1:[(0,0)],2:[(-3,-3),(3,3)],3:[(-3,3),(0,0),(3,-3)],5:[(-3,-3),(-3,3),(0,0),(3,3),(3,-3)],6:[(-3,-3),(-3,0),(-3,3),(3,-3),(3,0),(3,3)]}
def die(c,o,deg,n,glow):
    deg=(deg+45)%90-45; F=Frame(o,deg); Q=[(-K,-K),(-K,K),(K,K),(K,-K)]
    def f():   # a sliver of the next side, then the face
        for i in(2.4,1.2): c.poly([(x+i,y-i*.6) for x,y in F.all(*Q)],R('B1'),smooth=False)
        c.poly(F.all(*Q),R('B34'),smooth=False,bias=.45); c.seg(F(K-.4,-K+.6),F(K-.4,K-.6),'B2')
        for v in(-2,2): x,y=F(K,v); c.dot((x+1.4,y-.8),'R0')
    c.group(f)
    if n==1: x,y=o; c.dot((x-1.5,y-1.5),'F1' if glow>.5 else 'R2',4,4); c.dot((x-.5,y-.5),'F3' if glow>.5 else 'R1',2,2); return
    for u,v in PIP[n]: x,y=F(u,v); c.dot((x-.5,y-.5),'R1',2,2)
def low(deg): return GY+.5-K*(abs(math.cos(math.radians(deg)))+abs(math.sin(math.radians(deg))))   # centre of a die resting on the floor
def rig(p):
    sk=p['sink']; hip=(GX+p['hip'][0],GY-p['hip'][1]+sk); B=Frame(hip,p['lean'])
    HD=Frame(B(.8+p['head'][0],14+p['head'][1]),p['lean']*.7+p['tilt']); sl,sr=B(-5.8,10.4),B(5.2,10); sr=(sr[0]-p['tw'],sr[1])
    g=(GX+p['at'][0],GY-p['at'][1]) if p['at'] else (sr[0]+p['hr'][0],sr[1]+p['hr'][1]); e2,hr=max((ik(sr,g,6,5.8,b) for b in(1,-1)),key=lambda q:min(0,q[0][0]-sr[0])*3+q[0][1]*.5)
    sl=(sl[0]-p['reach']*.25,sl[1]-p['reach'])
    # the two dice, never further apart than the chain and never in the floor
    def tie(a,q,l):
        d=math.hypot(q[0]-a[0],q[1]-a[1]); return q if d<=l else (a[0]+(q[0]-a[0])*l/d,a[1]+(q[1]-a[1])*l/d)
    def hang(a,l,deg):
        r=math.radians(deg); return (a[0]+l*math.cos(r),min(a[1]+l*math.sin(r),low(deg-90)))
    over=p['front']   # True: the chain, dice and chain arm pass in front of him
    if p['orb'] is not None:
        o=p['orb']; q=o-.4; over=math.sin(q)>0; r1,r2=math.degrees(o)*.5,math.degrees(q)*.5+20
        d1=tie(hr,(hr[0]+14*math.cos(o),hr[1]-12+2*math.sin(o)),L1); d2=tie(d1,(d1[0]+22*math.cos(q),d1[1]-21.5*math.sin(q)**2),L2)   # rides up over the near die as it passes, so they never cross
    elif p['fix']:
        (x1,y1,r1),(x2,y2,r2)=p['fix']; d1=tie(hr,(GX+x1,low(r1)-y1),L1); d2=tie(d1,(GX+x2,low(r2)-y2),L2)
    else: d1=hang(hr,L1,p['a1']); d2=hang(d1,L2,p['a2']); r1,r2=p['a1']-90,p['a2']-90
    return sk,hip,B,HD,sl,sr,e2,hr,d1,d2,r1,r2,over
def draw(p):
    c=Canvas(W,H); sk,hip,B,HD,sl,sr,e2,hr,d1,d2,r1,r2,over=rig(p); lag=p['hem']; ph=p['ph']
    def flail():
        if p['arc']:   # water flung off the last die
            q0=[];q1=[]; cx=lerp(sr,hr,.5); a1=math.degrees(math.atan2(d2[1]-cx[1],d2[0]-cx[0])); a0=a1-p['arc']; z=math.hypot(d2[0]-cx[0],d2[1]-cx[1])+2
            for i in range(13): a=math.radians(lerp(a0,a1,i/12)); w=i/12; q0.append((cx[0]+z*math.cos(a),cx[1]+z*math.sin(a))); q1.append((cx[0]+(z-1-8*w)*math.cos(a),cx[1]+(z-1-8*w)*math.sin(a)))
            c.poly(q0+q1[::-1],R('T23'),smooth=False,bias=.2)
        chain(c,d1,d2,L2,p['b2']); chain(c,hr,d1,L1,p['b1']); die(c,d2,r2,round(p['n2']),p['glow']); die(c,d1,r1,round(p['n1']),p['glow'])
    # water he never stops losing
    if p['pud'] and not p['pool']:
        w=p['pud']; c.oval((GX,GY+.6),11*w,2,R('T01')); c.oval((GX-2,GY+.3),7*w,.9,R('T1')); c.dot((GX-6*w+2*math.sin(ph),GY),'T2',3,1)
    if p['pool']: w=p['pool']; X=GX+p['px']; c.oval((X,GY),w,min(5,w*.17),R('I0')+R('T0')); c.oval((X,GY-.3),w*.8,min(3.4,w*.11),R('I0'))
    wet=c.a.copy()
    def lock(pts,ws,rp): c.group(lambda:c.limb(pts,ws,rp))
    def strand(u,v,n,k,w=1.7):
        """Hair that drifts as though the water were still round it."""
        a=HD(u,v); o=[a]; L=2.6
        for i in range(1,n+1): f=i/n; o.append((a[0]+(-.35*(1 if u<1 else -.3)-p['trail']*.35)*i*1.2+math.sin(ph-i*.9+k)*1.5*f,a[1]+L*i*(1-1.5*p['up'])+math.cos(ph-i*.8+k)*.7*f-abs(p['trail'])*.3*i))
        return o,[w]+[w*(1-.65*i/n) for i in range(1,n+1)]
    for u,v,n,k in((4.6,5,5,3.),(-1.6,6,7,2.),(-3.4,6,7,1.),(-5,5.6,6,0)): o,w=strand(u,v,n,k,1.7); lock(o,w,R('I012'))
    if p['splash']>0:
        s=p['splash']; x0=GX+p['sx']
        for i in range(9):
            a=math.pi*(i+.5)/9; v=(7+3*(i%2))*s; x=x0+math.cos(a)*v*1.5; y=GY-2-math.sin(a)*v*1.6+s*s*3.2
            if y<GY: c.dot((x,y),'T3' if i%2 else 'T2',1 if s>1.4 else 2,2)
    if not over: flail()
    def leg(hx,foot,rp,sk2):
        h=B(hx,.5); f=(GX+foot[0],GY-1.4-foot[1]+sk); k,e=ik(h,f,5.6,5.4,-1); m=lerp(k,e,.25)
        c.group(lambda:(c.limb([k,e],[1.7,1.4],sk2),c.limb([(e[0]-.6,e[1]+.5),(e[0]+3,e[1]+.9)],[1.4,1.1],sk2)))
        c.group(lambda:(c.limb([h,k,m],[2.7,2.3,2.2],rp),c.dot((m[0]-1,m[1]+2),rp and 'I1'),c.dot((m[0]+1,m[1]+1),'I1')))
    leg(2.2,p['fr'],R('I0123'),R('S012')); leg(-2.2,p['fl'],R('I1234'),R('S0123'))
    def arm(s,e,h,cloth,skin,far):
        m=lerp(s,e,.75); cuff=lerp(e,h,.72)
        c.group(lambda:(c.limb([s,e,h],[2.2,1.9,1.6],skin),c.oval(h,2,2,skin),c.limb([s,m],[2.7,2.5],cloth),c.dot((m[0]-1.5,m[1]+2),'T0' if far else 'T1'),c.dot((m[0]+1,m[1]+2.4),'T0')))
        c.dot((cuff[0]-1,cuff[1]-.4),'I5',1,2); c.dot((cuff[0],cuff[1]-.4),'R1',1,2); c.dot((cuff[0]+1,cuff[1]-.4),'I3',1,2)   # worn raw by the iron
    if not p['front']: arm(sr,e2,hr,R('T012'),R('S012'),True)   # the far arm: its shoulder is under the shirt
    def torso():
        c.poly([B(-6.8,10.4),B(-5,12.8),B(0,13.4),B(5.2,12.8),B(6.8,10.2),B(4.8,4),B(4.8,1),B(5.8+lag*.4,-1.4),B(3.4+lag*.3,.2),B(1.6+lag*.4,-1.8),B(-.4+lag*.3,0),B(-2.4+lag*.6,-3.2),B(-3.6+lag*.4,-.4),B(-6.2+lag,-2.6),B(-5.2,1),B(-4.8,4)],R('T0112'),smooth=False,bias=-.05)
        c.poly([B(-2.2,13.2),B(4.6,13),B(4,8),B(2,2.8),B(0,3.4),B(-.8,8)],R('S0123'),smooth=False,bias=-.05)   # shirt torn open
        c.seg(B(.2,9.4),B(2.6,9.2),'S0'); c.seg(B(.6,7),B(2.2,6.8),'S0'); c.seg(B(-2.2,12.6),B(1,3),'T0'); c.seg(B(-4.4,9),B(-3.6,2),'T0'); c.dot(B(4.4,6),'T0',1,2)
        for i in range(12): c.dot(B(-5+i*.95,2-.5*math.sin(i*.6)),'I6' if i%2 else 'I4')
        c.dot(B(3.6,.8),'I6'); c.dot(B(3.8,-.2),'I4'); c.dot(B(4,-1.2),'I6')
    c.group(torso)
    e1,h1=ik(sl,(sl[0]+p['hl'][0],sl[1]+p['hl'][1]),6,5.8,1)
    arm(sl,e1,h1,R('T0112'),R('S0123'),False)
    if p['front']: arm(sr,e2,hr,R('T012'),R('S012'),True)
    # weed over one shoulder, barnacles on the other
    w0=B(-5.4,12.6); c.group(lambda:c.limb([w0,(w0[0]-1.2,w0[1]+3),(w0[0]-.4+.7*math.sin(ph),w0[1]+6),(w0[0]-1.4+math.sin(ph-1),w0[1]+9)],[1,.9,.9,.6],R('N012')))
    for u,v,k in((4.6,11.6,'B3'),(6,10.4,'B2'),(5.4,9,'B3')): c.dot(B(u,v),k)
    def head():
        c.poly([HD(-4.6,8),HD(-4.4,1.6),HD(-1.4,-1.4),HD(2.6,-1.7),HD(5,.6),HD(5.4,4),HD(5.2,8.6),HD(0,10)],R('S0123'),smooth=False,bias=.4)
        c.poly([HD(-3,.8),HD(-1.4,-1.4),HD(1,-1.6),HD(-.6,2)],R('S0'),smooth=False); c.dot(HD(4.6,1.4),'S0',1,2)
        on=p['eyes']>.5; 
        for u in(-.4,3.4):   # sunken sockets, lit from inside
            c.dot(HD(u,4.9),'##',2,1); c.dot(HD(u-1,3.8),'S0'); c.dot(HD(u,3.8),'##',2,1); c.dot(HD(u,2.8),'S0',2,1)
        c.dot(HD(2.4,2.4),'S0'); [c.dot(HD(u,v),'S0') for u,v in((-2.4,1.4),(-1.6,-.2),(0,-.8),(2,-1),(3.8,-.4),(4.8,.8))]; c.seg(HD(.6,.6),HD(3.4,.6),'##'); p['mouth']>.5 and c.dot(HD(1.4,-.5),'##',2,1)
    c.group(head)
    # wet strands from a parting, each its own shape; ragged ends
    def cap(): c.poly([HD(-5.4,5.6),HD(-5,9),HD(-2.6,11.2),HD(1,11.6),HD(4,10.6),HD(5.6,8),HD(5.6,6),HD(5,7),HD(3.6,7),HD(2.4,8),HD(1.4,9),HD(.4,7),HD(-1.4,6.2),HD(-3,5.2)],R('I123'),smooth=False)
    c.group(cap); c.dot(HD(1.4,10),'S0')
    c.group(lambda:c.limb([HD(1.6,10.6),HD(4.6,9.2),HD(6,6.4)],[1.2,1.3,.9],R('I234'))); c.group(lambda:c.limb([HD(.8,10.8),HD(-2.2,8.8),HD(-3.8,5.4),HD(-3.4,2.6)],[1.2,1.5,1.2,.6],R('I234')))
    c.seg(HD(-.4,9.2),HD(-1.6,6),'I2'); c.dot(HD(-1.8,5.6),'I2')   # stuck to his brow and cheek
    c.seg(HD(-2,3),HD(-1.2,.8),'I2'); c.seg(HD(5.2,3),HD(4.8,.8),'I2')
    for u,v,n,k in((5.8,7,4,2.2),(-5.6,7.4,5,.6),(-4.4,5.6,3,1.7)): o,w=strand(u,v,n,k,1.4); lock(o,w,R('I123'))
    if p['eyes']>.5 and HD(0,3.8)[1]<GY-1:
        for u in(-.4,3.4): c.dot(HD(u,3.8),'T3' if p['glow']<=.5 else 'F3',2,1)   # after the hair, so both always show
    if over: flail()
    # drops off hair, cuffs and dice
    if p['drip'] is not None and not p['pool']:
        for i,(x,y) in enumerate((HD(-6,-3),(h1[0],h1[1]+3),(hr[0],hr[1]+3),B(-4,-7))):
            if x>GX-9: continue   # never on his own feet
            f=(p['drip']+i*.27)%1; q=y+f*f*26
            if q<GY-1: c.dot((x,q),'T3',1,2 if f>.4 else 1)
            elif f<.95: c.dot((x-1,GY),'T2'); c.dot((x+1,GY),'T2')
    if p['sink'] or p['pool']:   # the floor has let him through
        below=(c.Y>GY-1)&(abs(c.X-X)<p['pool']); c.a[below]=wet[below]
        w=p['pool']
        if w>3:
            for i in range(-9,10):
                x=X+i*w/11; y=GY-.5+min(4,w*.13)*math.sqrt(max(0,1-(i/9)**2)); c.dot((x,y),'T2' if i%4 else 'T3',2,1)
    if p['bub']>0:
        for i in range(5):
            f=p['bub']-i*.5
            if 0<f<1.6: r=1+f*.9; x=GX+p['px']+(-5,4,0,-8,7)[i]; c.group(lambda:c.oval((x,GY-r*.5),r,r,R('T12')),ink=None); c.dot((x-.6,GY-r),'T3')
    return c.image()
def run(t,stride,lift): return dict(fl=step(t,stride,lift),fr=step(t+.5,stride,lift))
def drag(k,x1,x2,big=1.,off=0):
    """Dice hauled along behind: they catch, tip on an edge, jump and drop, out of step with each other. k: 0-1, one loop, two pulls."""
    b=lambda f:max(0,math.sin(T*2*f))**2; w=.7+.3*math.sin(T*k); j=k-.17
    return ((x1+2*math.sin(T*2*(k-.2))+math.sin(T*k),2.2*big*b(k-.02)*w,(13*math.sin(T*2*(k+.08))+5*math.sin(T*k))*big),
            (x2+1.7*math.sin(T*2*(j-.2)),2.6*big*b(j)*(1.4-w),(15*math.sin(T*2*(j+.06)+.6)-4*math.sin(T*j))*big))
def poses(track,F,**kw):
    """Key poses eased between, with the dice placed frame by frame; F: (die 1, die 2[, pips 1, pips 2]) or None to use a1 and a2."""
    o=keys({**BASE,'pud':0,'drip':None,**kw},track,len(F))
    for q,f in zip(o,F):
        q['fix']=f and f[:2]
        if f and len(f)>2: q['n1'],q['n2']=f[2:]
    return o
def anims():
    A={}; n=12; tug=(0,0,0,0,0,0,.6,1.6,1.2,.5,0,0)
    A['idle']=([{**BASE,'hip':(.3*math.sin(T*t)+.3*tug[i],11-.5*math.sin(T*t)**2),'lean':3+1.5*tug[i],'head':(0,-.4*math.sin(T*(t-.12))**2),'tilt':1.5*math.sin(T*(t-.2)),'at':(-10+.5*math.sin(T*t)+tug[i],12.4+.5*math.sin(T*t)+.4*tug[i]),'hl':(4+.4*math.sin(T*(t-.2)),9.6),'ph':T*t,'drip':t,'hem':.6*math.sin(T*(t-.2)),'eyes':0 if i==4 else 1} for i in range(n) for t in[i/n]],[110]*n,True)
    w=[]
    for i in range(n):
        t=i/n; b=math.cos(2*T*(t+.05)); pull=math.sin(2*T*(t-.1))
        w.append({**BASE,'at':None,**run(t,5,3),'hip':(2,10.2-.7*b),'lean':14+1.5*pull,'tilt':-6+2*math.sin(T*(t-.1)),'head':(.4,-.4*math.cos(2*T*(t-.05))),'tw':10,'hr':(-9+1.2*pull,6.4-.6*pull),'hl':(4-4*math.cos(T*t),9.4),'fix':drag(t,-24,-43),'ph':T*t,'trail':1,'drip':(2*t)%1,'hem':-1.6+1.1*math.sin(2*T*(t-.12)),'pud':0})
    A['walk']=(w,[85]*n,True)
    H=REST; a=poses([(0,{}),
        (2,dict(hip=(1,9),lean=10,fl=(-6,0),fr=(6,0),at=(-9,13.5),hl=(4,8),tilt=4,ph=1.)),      # plants his feet
        (4,dict(hip=(4,8.6),lean=26,at=(-7,15.5),tilt=-8,hl=(7,5),trail=.8,hem=-1.5,mouth=1,ph=2.)),   # leans his whole weight on it; the chain is taut
        (5,dict(hip=(4.4,8.4),lean=28)),
        (6,dict(hip=(3,9.4),lean=14,tw=8,at=(-9,24),tilt=0)),
        (7,dict(hip=(1,10.6),lean=2,tw=4,at=(-7,28),a1=190,a2=140,b2=2,hem=1,trail=.3)),
        (8,dict(hip=(1,11),lean=2,tw=1,at=(0,34),a1=235,a2=190,b1=1.5,b2=3)),
        (9,dict(hip=(2,10.8),lean=6,tw=0,at=(9,33),a1=290,a2=245,fr=(7,2),hl=(-4,7))),
        (10,dict(hip=(3,10),lean=14,at=(15,26),a1=335,a2=300,fr=(9,0),hl=(-7,4),trail=2)),
        (11,dict(hip=(4,8.2),lean=25,at=(18,12),tilt=-8,hem=-3,splash=.4,sx=44,ph=3.4)),
        (13,dict(hip=(4.2,8),lean=26,splash=1.3,trail=.6,hem=-1)),
        (14,dict(splash=2.1,mouth=0)),
        (15,dict(hip=(1,9.4),lean=2,at=(15,13),tilt=0,trail=0,splash=0,hl=(-3,8),ph=4.)),
        (16,dict(hip=(-1.5,9),lean=-9,at=(9,13),tw=3,fr=(8,0),fl=(-7,0),hem=1)),                      # hangs back off it
        (17,dict(at=(-3,14),tw=3,lean=-8,hl=(-6,5))),                                                   # hauls them past his feet
        (18,dict(hip=(-1,9.6),at=(-9,18),tw=5,lean=-5,fr=(6,0))),
        (19,dict(at=(-10,16),tw=7,lean=-3,hl=(-4,7))),
        (20,dict(at=(-10,13.5),tw=10,hl=(2,9))),
        (22,{**{k:BASE[k] for k in('hip','lean','at','fr','fl','hl','hem')},'ph':T})],
        [H,H,H,((-23.5,0,0),H[1]),((-22,0,-5),(-44,0,0)),((-21.5,1.5,-12),(-43.5,0,3)),((-22,10,-25),(-41,2,-14))]+[None]*4+
        [((33,0,0),(54,1,20)),((33,1.5,-14),(54,3,-25)),((33,0,4),(54,0,9)),((33,0,0),(54,0,0)),((29,0,0),(51,0,-5)),((20,0,-6),(42,0,8)),((8,0,6),(29,1,-10)),((-6,0,-4),(13,3,6)),
         ((-20,0,-4),(0,8,-15)),((-24,0,3),(-20,18,-60)),((-24.5,0,0),(-40,10,-85)),H])   # the far die swings low over the near one and drops behind it
    for i,x in((8,45),(9,55),(10,60),(11,65)): a[i]['arc']=x
    for q in a[15:]: q['splash']=0
    for q in a[17:20]: q['front']=True
    A['attack']=(a,[70,80,90,100,120,120,70,50,40,40,40,130,60,80,100,90,80,70,70,60,60,80,90],False)
    # spin: 0-3 haul, 4-13 the whirl (loop these ten), 14-18 let go
    u=poses([(0,{}),(1,dict(hip=(2,8.8),lean=18,at=(-8,14.5),fl=(-6,0),fr=(6,0),hl=(6,6))),(2,dict(hip=(2,9.4),lean=10,at=(-7,22),tw=8,mouth=1)),(3,dict(hip=(0,10.4),lean=-2,at=(-6,30),tw=3,hl=(-6,6),up=.2))],
        [H,((-23,0,-4),(-44,0,0)),((-20,11,-22),(-40,5,-10)),((-22,25,-50),(-42,20,-35))])
    v=[{**BASE,'fix':None,'orb':T*t+math.pi,'at':None,'tw':0,'hip':(.9*math.cos(T*t+5),10.4-.5*math.sin(T*t)),'lean':-5*math.cos(T*t+2.4),'tilt':4*math.cos(T*t+2),'hr':(3-1.6*math.cos(T*t-.5),-11),'hl':(-8+math.cos(T*t),6+math.sin(T*t)),'hem':1.6*math.sin(T*t),'fl':(-5,0),'fr':(5,0),'ph':T*t,'up':.25,'mouth':1,'drip':None,'pud':0,'b1':1.5,'b2':1.8} for i in range(10) for t in[i/10]]
    e=poses([(0,dict(hip=(0,10.6),lean=-6,at=(-6,30),tw=4,fl=(-5,0),fr=(5,0),hl=(-5,7),up=.2,mouth=1)),(1,dict(hip=(-1,9.6),lean=-10,at=(-10,20),tw=8,hl=(2,8),up=.4)),(2,dict(hip=(-.6,9),lean=-4,at=(-10,13),tw=10,up=0,mouth=0,splash=.5,sx=-32)),(3,dict(splash=1.3,hip=(-.3,10))),(5,{**{k:BASE[k] for k in('hip','lean','at','fr','fl','hl')},'splash':2.2})],
        [((-20,29,-60),(-37,38,-70)),((-24,12,-30),(-44,18,-40)),((-24.5,0,0),(-45,0,0)),((-24.5,1.5,8),(-45,2,-12)),H,H])
    e[-1]['splash']=0
    A['spin']=(u+v+e,[70,100,80,60]+[55]*10+[60,60,90,70,80,90],False)
    s=poses([(0,{}),
        (1,dict(hip=(2,9),lean=16,at=(-8,14.5),fl=(-6,0),fr=(6,0),hl=(6,6))),
        (2,dict(hip=(1,10),lean=6,at=(-7,23),tw=8)),                            # snatches them into the air behind him
        (4,dict(hip=(0,10.4),lean=-2,at=(-9,21),hl=(1,9),ph=1.5)),
        (6,dict(hip=(-.5,9.8),lean=-3,at=(-10,13),tw=10,glow=1,splash=.8,sx=-35,ph=2.6)),
        (7,dict(hip=(-1,9.6),lean=-10,tilt=-18,hl=(8,-3),at=(-13,14),hem=2,up=.5,mouth=1,splash=1.6)),  # it hurts him
        (9,dict(hip=(-1.2,9.2),lean=-12,tilt=-20,hl=(9,-5),up=.6,splash=2.4,ph=4.)),
        (10,dict(hip=(2,8.4),lean=18,tilt=-12,at=(-9,13),hl=(2,8),up=0,trail=1.4,splash=0,ph=5.))],
        [H,((-23,0,-4),(-44,0,0)),((-19,10,-25),(-40,3,20),3,5),((-20,19,-60),(-40,15,50),6,2),((-22,14,-120),(-42,18,115),2,6),((-24.5,4,-20),(-44,8,25),1,3)]+[(*H,1,1)]*5,pud=1)
    for i,q in enumerate(s): q['glow']=float(i>=6); q['splash']=q['splash'] if i in(6,7,8) else 0
    for i in range(12):
        t=(i%6)/6; k=2*T*(t+.05); s.append({**BASE,**run(t,8,4.6),'at':None,'hip':(3,9-.9*math.cos(k)),'lean':25,'tilt':-15,'head':(.6,0),'hl':(4+4*math.cos(T*t),6),'hr':(-10+math.sin(k),3+math.sin(k)),'fix':drag(t,-25,-44,3.),'n1':1,'n2':1,'glow':1,'mouth':1,'ph':T*t*2,'trail':2.6,'hem':-3+math.sin(k),'drip':(t*2)%1,'pud':0})
    s+=poses([(0,dict(hip=(0,8.8),lean=4,tilt=2,at=(-11,13),trail=.5,fl=(-6,0),fr=(7,0),hem=1)),(1,dict(hip=(-.6,9.4),lean=-3,trail=-1)),(4,{**{k:BASE[k] for k in('hip','lean','tilt','at','trail','fl','fr','hem')},'ph':T})],
        [((-22,3,-40),(-41,2,30),1,1),((-23,8,-70),(-42,7,70),2,6),((-25,5,-20),(-45,3,20),6,2),((-24.5,.8,6),(-44.5,1,-6),3,5),H])
    A['special']=(s,[80,110,70,60,60,60,170,120,80,80,90]+[50]*12+[70,70,70,70,90],False)
    d=poses([(0,{}),(1,dict(hip=(1,8.6),lean=24,tilt=-10,at=(-10,13),hl=(2,8),fl=(-7,1.5),fr=(5,.5),hem=-2.5,trail=2,splash=.5,sx=-6)),(2,dict(hip=(3,7.8),lean=32,tilt=-20,at=(-9,13),hl=(7,5),fl=(-10,3.5),fr=(8,1.5),hem=-4,trail=3,splash=1.2)),(3,dict(splash=1.9)),(4,dict(hip=(1,9),lean=8,tilt=0,at=(-10,12.4),hl=(2,9),fl=(-6,0),fr=(6,0),hem=1,trail=0,splash=0)),(5,{**BASE,'pud':0,'drip':None,'ph':1.6})],
        [H,((-25,0,8),(-45.5,0,0)),((-24.5,3,-20),(-46,2,16)),((-24,2,14),(-44.5,5,-24)),((-22.5,0,-6),(-42.5,1,8)),H])
    A['dash']=(d,[40,50,50,50,60,60],False)
    h=poses([(0,{}),(1,dict(hip=(-2.6,10),lean=-15,tw=5,head=(-.6,0),tilt=-12,hl=(7,1),at=(-14.5,19.5),hem=2.6,fr=(5,1),mouth=1,trail=-1.4,splash=.8,sx=-2)),(2,dict(hip=(-3,9.8),lean=-12,splash=1.6)),(3,dict(hip=(-1.5,9.6),lean=-4,tw=9,at=(-11,14),tilt=-4,hl=(5,7),fr=(4,0),splash=0,trail=0,hem=0)),(5,{**BASE,'drip':None})],
        [H,((-24.5,1,-10),H[1]),((-24.5,.6,-5),H[1]),((-24.5,0,3),H[1]),H,H],pud=1)
    A['hurt']=(h,[40,70,80,80,70,80],False)
    d=poses([(0,{}),
        (2,dict(hip=(-.6,10),lean=-4,tilt=-6,at=(-11,11.5),hl=(5,8),pool=19,px=-35,mouth=1)),                    # the floor opens under the dice
        (4,dict(hip=(-2,8.8),lean=-12,tilt=-10,at=(-16,6),hl=(8,1),fr=(6,1),fl=(-5,0),pool=22,px=-32,hem=-1,ph=1.2)),   # the chain runs out: he is pulled over backwards
        (6,dict(hip=(-6,7),lean=-16,at=(-19,0),hl=(9,-3),fr=(2,0),fl=(-9,0),pool=36,px=-20,sink=3,ph=2.)),
        (9,dict(hip=(-11,8),lean=-12,tilt=-10,at=(-22,-8),fr=(-8,0),fl=(-14,0),sink=16,hl=(6,-8),up=.7,pool=33,px=-16,ph=3.)),
        (12,dict(hip=(-12,9),lean=-4,tilt=-20,sink=27,hl=(1.5,-11),reach=9,at=(-20,-20),pool=28,px=-13,ph=4.6)),
        (14,dict(sink=37,reach=16,ph=5.6)),(16,dict(sink=48,reach=14,mouth=0,ph=6.)),(19,dict(sink=60,pool=18,ph=8.))],
        [H,H,((-24.5,0,4),(-44.5,-2,-10)),((-24.5,-3,14),(-44,-7,-24)),((-25.5,-8,24),(-40,-14,-30)),((-26,-14,30),(-36,-22,0))]+[((-26,-30,0),(-30,-44,0))]*14,pud=1,px=-35)
    for i,q in enumerate(d):
        q['pool']=q['pool'] if i else 0; q['bub']=(i-14)*.7 if i>14 else 0
    A['death']=(d,[70,100,90,90,90,80,80,80,80,90,90,90,110,110,120,100,100,110,130,700],False)
    return A
def check():
    """Every move starts and ends at home, the chain never stretches, and nothing sinks into the floor."""
    pts=lambda p:rig(p)[7:10]; far=lambda p:max(math.dist(a,b) for a,b in zip(pts(p),home)); home=pts(BASE); A=anims(); D=math.dist
    for a,(ps,_,_) in A.items():
        g=[rig(p) for p in ps]; s1=max(D(q[7],q[8]) for q in g); s2=max(D(q[8],q[9]) for q in g); print(f"{a}: {len(ps)} frames, from home first {far(ps[0]):.1f} last {far(ps[-1]):.1f}, chain {s1:.1f}/{L1} {s2:.1f}/{L2}")
        assert s1<L1+.01 and s2<L2+.01,a
        if a=='death': assert far(ps[0])<1; continue
        assert max(max(q[8][1]-low(q[10]),q[9][1]-low(q[11])) for q in g)<.01,(a,'die in the floor')
        assert far(ps[0])<2 and (a=='walk' or far(ps[-1])<2),a
        for i,p in enumerate(ps):   # a die asked to rest must not be lifted by a short chain
            if p['fix']: assert all(f[1] or abs(q[1]-low(f[2]))<.6 for f,q in zip(p['fix'],g[i][8:10])),(a,i,'lifted')
    assert all(D(rig(p)[k],home[k-7])<.01 for p in A['idle'][0] for k in(8,9)),'idle dice move'
if __name__=='__main__': check()
