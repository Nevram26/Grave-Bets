from kit import *
W,H,GX,GY=104,68,38,60; T=math.tau
BASE=dict(at=(0,17),lean=0,head=(0,0),tilt=0,hl=(-5,9),hr=(9,3),ph=0.,trail=0,amp=1,cards=3,fan=0,fly=0,fade=0,hat=None,hr_=0,fall=0,jaw=0)
BAY=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])
def card(c,o,deg,back=False,flip=1):
    F=Frame(o,deg); w=3*max(.3,abs(flip)); c.group(lambda:(c.poly(F.all((-w,-4),(-w,4),(w,4),(w,-4)),R('R01') if back else R('B234'),smooth=False,bias=.15),flip>.6 and (c.dot(F(-.5,.4),'R2' if back else 'R1',2,2))))
def draw(p):
    c=Canvas(W,H); o=(GX+p['at'][0],GY-p['at'][1]); B=Frame(o,p['lean']); ph,tr,am=p['ph'],p['trail'],p['amp']; HD=Frame(B(.8+p['head'][0],14+p['head'][1]),p['lean']+p['tilt'])
    sway=lambda v,k=0:(-tr*(v/14)**1.5+am*1.5*(v/14)*math.sin(ph-v*.22+k))
    def hem(n,x0,x1,ln,k):
        q=[]
        for i in range(2*n+1):
            f=i/(2*n); tip=i%2==1; v=(ln+(2.6 if (i//2)%2 else 0)+1.2*math.sin(ph+i*1.9)) if tip else ln-4.2; q.append(B(x1+(x0-x1)*f+sway(v,k+i*.35),-v))
        return q
    ghost=Canvas(W,H)
    def cloak():
        ghost.poly([B(-6,9),B(-3.6,12.6),B(3.6,12.6),B(6.4,9),B(7+sway(3),-3)]+hem(4,-9.6,9,13,0)+[B(-7.8+sway(3),-3)],R('T0123'),smooth=False,bias=-.12)
        for k,(u,l) in enumerate(((-4.5,10),(-.5,9),(4,9))):
            for v in range(1,l): ghost.dot(B(u*(1+v*.03)+sway(v,k*.7),-v),'T0' if k else 'T1')
    ghost.group(lambda:ghost.poly([B(-5,6)]+[B(5,6)]+hem(3,-6,7.5,14.5,1.3),R('T0'),smooth=False)); ghost.group(cloak)
    def vest():
        ghost.poly([B(-3.8,11.5),B(4.8,11.5),B(4.4,1.4),B(1,-.4),B(-3,1.2)],R('I0123'),smooth=False); ghost.poly([B(-.8,11.5),B(3.2,11.5),B(1.4,5)],R('B34'),smooth=False); ghost.poly([B(.4,10.6),B(2,10.6),B(2,5),B(1.2,3.6),B(.6,5)],R('R12'),smooth=False)
        ghost.dot(B(-1.8,5),'G3'); ghost.dot(B(-1.8,2.4),'G3')
    ghost.group(vest)
    if p['fade']>0:   # cloth thins out from the hem upward
        th=p['fade']*27-(GY-ghost.Y)*.5; ghost.a[BAY[(ghost.Y%4).astype(int),(ghost.X%4).astype(int)]<th]=-1
    m=ghost.a>=0; c.a[m]=ghost.a[m]
    def arm(s,t,bend,far):
        e,h=ik(s,(s[0]+t[0],s[1]+t[1]),6,6,bend); w=lerp(e,h,.72)
        if p['fade']<.35: c.group(lambda:(c.limb([s,e,w],[2.7,2.8,3.3],R('T0123') if far else R('T123')),c.poly([lerp(e,w,.4),w,(w[0]-1.6+sway(6)*.3,w[1]+5.4),(e[0]-.5+sway(5)*.3,e[1]+3)],R('T012') if far else R('T123'),smooth=False)))
        return h
    def bones(h,d):
        q=Frame(h,d); c.group(lambda:(c.oval(h,1.9,1.7,R('B234')),[c.limb([q(k,.6),q(k*1.25,3)],[.75,.65],R('B34')) for k in(-1.6,0,1.6)]))
    sl,sr=B(-5.6,9.6),B(5.8,9.4); hl=arm(sl,p['hl'],1,False)
    if p['fade']<.35:
        card(c,(hl[0]-1.4,hl[1]-4.4),-14,back=True); card(c,(hl[0]+.6,hl[1]-4.6),2)
        bones(hl,0)
    if p['hat'] is None or p['fade']<.8:
        def skull():
            c.oval(HD(.2,4.6),5.8,5.4,R('T123')+R('B4'),bias=.12); c.poly([HD(-2.6,1.6),HD(4.2,1.6),HD(3.6,-1.6-p['jaw']),HD(-1.6,-1.6-p['jaw'])],R('T23'),smooth=False)
            for u in(-.9,3.2): c.oval(HD(u,4.2),1.8,1.9,[ID['##']]); c.dot(HD(u+.3,4.2),'F3')
            c.dot(HD(1.4,2),'##',1,1); c.seg(HD(-1.4,.2),HD(3.8,.2),'##'); [c.dot(HD(u,.2),'B4') for u in(-.6,1.1,2.8)]
        if p['fade']<.85: c.group(skull)
    N=Frame(HD(-.4,8.2),p['lean']+p['tilt']) if p['hat'] is None else Frame((GX+p['hat'][0],GY-p['hat'][1]),p['hr_'])
    def visor():
        c.poly([N(-6.4,0),N(-5.8,3.4),N(-2.6,5.8),N(2,5.7),N(5.4,3.4),N(6.2,0)],R('N012')); c.poly([N(-6.6,-.9),N(-6.6,1.3),N(6.4,1.3),N(6.4,-.9)],R('N01'),smooth=False); c.poly([N(-1,1),N(6,1.4),N(11.4,.6),N(11,-.9),N(4.6,-1),N(-1,-1)],R('N012'),smooth=False,bias=.2)
        for u in(-4.4,-.6,3.4): c.dot(N(u,.4),'G3')
    c.group(visor)
    hr=arm(sr,p['hr'],1,True)
    if p['fade']<.35:
        a=p['fan']; n=round(p['cards'])
        for k in range(n): d=a+(k-(n-1)/2)*34; F=Frame(hr,d); card(c,F(0,6.6),d)
        bones(hr,a)
    if p['fly']>0:
        for k in(-1,0,1): f=p['fly']; r=math.radians(k*13); x=8+f*15; card(c,(GX+8+x*math.cos(r),GY-24+x*math.sin(r)),90+k*13+f*70,flip=math.cos(f*2.2+k))
    if p['fall']>0:
        for k,(x,d,sp) in enumerate(((-23,0,1.),(-13,.5,.8),(14,.2,1.2),(23,.8,.9),(33,.35,1.05))):
            y=max(0,24-(max(0,p['fall']-d)*9*sp)); land=y<=0; q=math.sin(p['fall']*2.2+k*2); card(c,(GX+x+(0 if land else q*3),GY-(1.6 if land else 3.4+y)),90 if land else q*50,back=k%2==1,flip=1 if not land else 1)
    return c.image()
def anims():
    A={}; n=12
    A['idle']=([{**BASE,'at':(.8*math.sin(T*t),17+1.7*math.cos(T*t)),'lean':1.5*math.sin(T*(t-.1)),'head':(0,.6*math.cos(T*(t-.12))),'tilt':3*math.sin(T*(t-.2)),'hl':(-5+.6*math.sin(T*(t-.2)),9+1.1*math.cos(T*(t-.65))),'hr':(9,3+1.2*math.cos(T*(t-.62))),'fan':12+4*math.sin(T*(t-.3)),'ph':T*t} for i in range(n) for t in[i/n]],[100]*n,True)
    A['move']=([{**BASE,'at':(0,18+1.4*math.cos(T*t)),'lean':13+1.5*math.sin(T*t),'head':(.6,.4*math.cos(T*(t-.1))),'tilt':-9+2*math.sin(T*(t-.2)),'hl':(-7+.7*math.sin(T*(t-.2)),8.4+1.2*math.cos(T*(t-.65))),'hr':(7.5,5+1.2*math.cos(T*(t-.6))),'fan':8+5*math.sin(T*(t-.3)),'ph':T*t,'trail':7,'amp':1.4} for i in range(n) for t in[i/n]],[75]*n,True)
    A['attack']=(keys({**BASE,'fan':12},[(0,{}),(2,dict(at=(-2,16),lean=-8,hr=(-2,8),fan=-30,ph=1.,trail=-1.5,tilt=5)),(4,dict(at=(-3.4,16.4),lean=-14,hr=(-6,8.6),fan=-55,ph=2.,trail=-2.5,jaw=1)),(5,dict(at=(3,17),lean=12,hr=(11.5,0),fan=60,cards=0,fly=.6,trail=5,ph=2.6,jaw=2)),(8,dict(at=(3.6,17),lean=13,hr=(11,3),fan=75,fly=2.7,trail=3,ph=4)),(9,dict(at=(2,17),lean=6,hr=(8,6),fan=30,fly=0,jaw=0,trail=0)),(10,dict(at=(1,17),lean=2,hr=(-1,7),fan=0,cards=1,ph=5)),(12,dict(at=(0,17),lean=0,hr=(9,3),fan=12,cards=3,trail=0,ph=T,tilt=0))],13),[70,80,80,90,130,40,50,55,60,70,80,80,80],False)
    for p in A['attack'][0][9:]: p['fly']=0
    A['hurt']=(keys({**BASE,'fan':12},[(0,dict(at=(-4,18),lean=-17,tilt=-12,hl=(-9,-1),hr=(8,-5),fan=30,trail=-5,jaw=2)),(1,dict(at=(-4.5,17.6),lean=-12,trail=-3)),(3,dict(at=(0,17),lean=0,tilt=0,hl=(-5,9),hr=(9,3),fan=12,trail=1.5,jaw=0,ph=2.))],4),[70,70,70,80],False)
    d=keys({**BASE,'fan':12},[(0,dict(at=(-4,18),lean=-17,tilt=-12,hl=(-9,-1),hr=(8,-5),fan=30,trail=-5,jaw=2)),(2,dict(at=(-2,20),lean=-6,tilt=-22,hl=(-10,-4),hr=(10,-5),trail=0,jaw=3,ph=2.)),(3,dict(at=(-2,19),fade=.36,fall=.3)),(7,dict(at=(-1,11),tilt=0,lean=0,fade=1.1,fall=2.4,ph=5.,jaw=2)),(13,dict(fade=1.6,fall=4.4))],14)
    for i,p in enumerate(d):
        if i>=6: f=min(1,(i-6)/3); b=[0,0,0,0,2,0,0,0][i-6]; p['hat']=(0,30-28.6*f*f+b); p['hr_']=[0,8,-10,14,-9,5,0,0][i-6]
    A['death']=(d,[70,80,130,80,80,80,80,70,60,60,70,80,100,700],False)
    return A
