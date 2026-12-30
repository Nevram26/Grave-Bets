from kit import *
W,H,GX,GY=132,84,46,72; T=math.tau
# ga: way the slot machine points. lv: lever, 90 = up, 0 = pulled forward. reels: symbols, or None while spinning. sp: spin phase
BASE=dict(hip=(0,12.6),lean=0,head=(0,0),tilt=0,hl=(-1.5,-11),hr=(10,-6.5),bl=0,br=0,fl=(-5,0),fr=(5,0),br_=0,ga=6,lv=100,reels=('cherry','bar','gem'),sp=0,blaze=0,em=0.,coins=None,eyes=1,smear=None,jaw=0,hit=0,cap=None,pa=0,shake=0,dust=0,tw=0,grab=0,ba=(0,0))
SYM=dict(cherry=('R3','R2'),bar=('I1','I1'),gem=('N2','N1'),seven=('R2','R2'),bust=('I0','V1'))
blend=keys
def keys(base,track,n):
    """kit's keys cannot blend words, so the reels sit it out."""
    b=dict(base); r=b.pop('reels'); return [{**p,'reels':r} for p in blend(b,track,n)]
def bent(s,t,l1,l2):
    """Same bend always: the elbow is behind a hanging arm and under a reaching one, so it can never flip."""
    return ik(s,(s[0]+t[0],s[1]-t[1]),l1,l2,1)
def shoulders(p):
    B=Frame((GX+p['hip'][0]+p['shake'],GY-p['hip'][1]-1),p['lean']); q=p['br_']; return B(-8.6+p['tw'],12.9+q),B(8.4-p['tw']*.7,12.3+q)
def lever(h,p): return Frame(Frame(h,p['ga'])(4,6.2),p['ga']-p['lv'])
def arms(p):
    """Shoulder, elbow, hand of the bare arm, then of the loaded one."""
    sl,sr=shoulders(p); e2,h2=bent(sr,p['hr'],7,7.4); t=p['hl']
    if p['grab']>0: g=lever(h2,p)(3.6,0); t=lerp(t,(g[0]-sl[0],sl[1]-g[1]),p['grab'])
    return (sl,)+tuple(bent(sl,t,7.5,7.5)),(sr,e2,h2)
def machine(c,h,p):
    G=Frame(h,p['ga']); hot=p['blaze']
    # lever pivots on the back of the case, away from the face
    q=lever(h,p); c.group(lambda:c.limb([q(-1,0),q(5.6,0)],[.7,.7],R('I456'))); c.group(lambda:c.oval(q(6.6,0),1.9,1.9,R('R123')+R('F1')))
    c.group(lambda:(c.poly(G.all((-7,-6),(-7,5),(-4.5,7.4),(5.5,7.4),(8,5),(8,-6),(6.5,-7.2),(-5.5,-7.2)),R('G1234'),smooth=False,bias=.1),
        c.poly(G.all((-7,-4.6),(-7,-7),(8,-7),(8,-4.6)),R('G012'),smooth=False)))
    c.group(lambda:c.poly(G.all((-7.4,-3.4),(-7.4,3.4),(-5.6,3.4),(-5.6,-3.4)),R('I234'),smooth=False))     # iron cuff it shut with
    c.poly(G.all((-5.4,-3.6),(-5.4,4),(7,4),(7,-3.6)),[ID['##']],smooth=False)
    won=p['reels'] and set(p['reels'])=={'seven'}
    if won: c.poly(G.all((-4.8,-3.2),(-4.8,3.6),(6.6,3.6),(6.6,-3.2)),[ID['B4']],smooth=False)     # one clean white face behind 7 7 7
    for i in range(3):
        u=-3.4+i*4.1; r=p['reels'][i] if p['reels'] else None
        if not won: c.poly(G.all((u-1.6,-3),(u-1.6,3.4),(u+1.7,3.4),(u+1.7,-3)),[ID['B4']] if r=='seven' else R('B34'),smooth=False)
        if r is None:
            for k in range(3): v=((p['sp']*3.1+i*1.7+k*1.9)%5.6)-2.5; v<2.4 and c.seg(G(u-1,v),G(u+1,v),('R2','B1','N1')[k])
        elif r=='seven': o=G(u,.2); X,Y=round(G(.7,0)[0])-5+i*4,round(G(.7,.2)[1]-2); [c.dot((X+x,Y+y),'R3') for x,y in((0,0),(1,0),(2,0),(2,1),(1,2),(1,3),(1,4))]
        elif r=='bar': c.seg(G(u-1,.9),G(u+1,.9),'I1'); c.seg(G(u-1,-.6),G(u+1,-.6),'I1')
        else: c.dot(G(u-.4,.8),SYM[r][0],2,2); c.dot(G(u,-.8),SYM[r][1],1,1)
    for i in range(4): on=(i+int(p['sp']*2))%2==0; c.dot(G(-3.6+i*3,5.4),('F4' if on else 'F2') if hot else ('V4' if on else 'V2'),1 if not hot else 2,1)
    c.seg(G(2.6,-5.8),G(6,-5.8),'##'); c.dot(G(4,-5.8),'G4')
    c.dot(G(7,1),'R1'); c.dot(G(7,-1),'R2')     # dried blood on the striking edge
def coin(c,x,y,f):
    w=(1.9,1.2,.5,1.2)[int(f)%4]; c.group(lambda:c.oval((x,y),w,1.9,R('G234') if w>1 else R('G34')))
def draw(p):
    c=Canvas(W,H); sh=p['shake']; hip=(GX+p['hip'][0]+sh,GY-p['hip'][1]-1); B=Frame(hip,p['lean']); q=p['br_']; HD=Frame(B(1.6+p['head'][0],17+q+p['head'][1]),p['lean']*.55+p['tilt'])
    (sl,el,hl),(sr,er,h)=arms(p); tw=p['tw']
    if p['smear']:
        a0,a1,r,o=p['smear']; o=(sr[0]+o[0],sr[1]-o[1]); f=[math.radians(lerp(a0,a1,i/12)) for i in range(13)]
        c.poly([(o[0]+r*math.cos(a),o[1]+r*math.sin(a)) for a in f]+[(o[0]+(r-9*i/12)*math.cos(a),o[1]+(r-9*i/12)*math.sin(a)) for i,a in reversed(list(enumerate(f)))],R('F12') if p['blaze'] else R('G34'),smooth=False,bias=.2)
    def leg(u,foot,ramp,bt,ba=0):
        h=B(u,1 if ba<70 else -2); f=(GX+foot[0]+sh,GY-2-foot[1]); k,e=ik(h,f,6,6,-1 if ba<70 else 1)
        c.group(lambda:c.limb([h,k,lerp(k,e,.8)],[4.6,3.7,3.1],ramp)); c.group(lambda:(c.limb([lerp(k,e,.5),lerp(k,e,.8)],[2.8,2.6],bt),c.poly(Frame(e,ba).all((-3,-2.6),(-3,1),(1.6,1.6),(4.6,-.2),(5.2,-2.6)),bt,smooth=False)))
        c.dot((e[0]-1,e[1]-1.6),'B3',2,1)
    leg(4.2,p['fr'],R('I0123'),R('G012'),p['ba'][1]); leg(-4.2,p['fl'],R('I1234'),R('G123'),p['ba'][0])
    def torso():
        c.poly([B(-8.5,-2),B(-11,4),B(-11.4,11+q*.5),B(-9.6,14.8+q),B(-4.5,17.2+q),B(4,17.2+q),B(9.4,14.4+q),B(11.2,10+q*.5),B(11,4),B(8.4,-2)],R('B0123'),bias=.25)
        c.poly([B(-4,17.6+q),B(5.4,17.6+q),B(3.6,13.6+q),B(.6,12.2+q),B(-2.2,14+q)],R('S123'),smooth=False)      # chest above the vest
        for u,v,k in((-8,9,'B0'),(-5,3.6,'B0'),(.6,10.6,'R1'),(1.4,9.8,'R1'),(1,8.4,'R0'),(2.4,7,'R1'),(7.6,3.4,'B0'),(-1.6,10.4,'B1')): c.dot(B(u,v+q*.6),k,2,1)
        # singed edge: the vest burnt up from the belt on one side
        c.poly([B(-6,-1),B(-6,3.6),B(-4.4,2.8),B(-3,6),B(-1.4,3.4),B(.2,4.6),B(1.8,1.8),B(3.4,2.6),B(4.4,-1)],R('I01'),smooth=False)
        for i,(u,v) in enumerate(((-5.6,3.8),(-3.2,6),(-1.6,4),(0,4.8),(2.8,2.8))): c.dot(B(u,v),('F1','F2','R3','F1')[(i+int(p['em']*4))%4])
        for a,b in(((-4.6+tw*.8,16.8+q),(-5.6,1)),((6-tw*.6,16.2+q),(5.2,1))): c.limb([B(*a),B((a[0]+b[0])/2-(.9 if a[0]<0 else -.9),9),B(*b)],[1.3]*3,R('R123'))
        c.limb([B(-9,.4),B(0,-.9),B(9,.2)],[1.5]*3,R('B01')); c.poly([B(-1.4,1),B(2.6,1),B(2.6,-2.2),B(-1.4,-2.2)],R('G234'),smooth=False)
    c.group(torso)
    def strap(o,side):
        """The vest's armhole and the brace, laid back over the root of the arm."""
        F=Frame(o,p['lean']); k=side; c.group(lambda:(c.poly(F.all((-k*.2,4.6),(k*2.2,4.4),(k*5.6,4),(k*4.6,-1),(k*3.4,-4.6),(k*2.2,-1.4),(k*1.2,1.6)),R('B123'),smooth=False,bias=.1),c.limb([F(k*3,4),F(k*3.4,-.4),F(k*3.2,-4)],[1.2,1.2,1],R('R123'))))
    def bare():
        c.group(lambda:c.limb([sl,el,lerp(el,hl,.85)],[3.9,3.4,2.8],R('S123'))); strap(sl,1)
        w=lerp(el,hl,.55); c.group(lambda:(c.limb([w,hl],[2.9,3],R('B123')),c.oval(hl,3.5,3.3,R('B1234')))); d=lerp(w,hl,.35)
        c.seg((w[0]-1.4,w[1]),(w[0]+1.6,w[1]+.8),'B1'); c.seg((d[0]-1.8,d[1]+.4),(d[0]+1.8,d[1]+1),'B1'); c.dot((hl[0]+1,hl[1]),'R2',2,1); c.dot((hl[0]+.4,hl[1]+1.4),'R1',2,1)
        t=[(w[0]-2,w[1]),(w[0]-3.6,w[1]+2.2+math.sin(p['em']*T)*.6),(w[0]-3.4+math.sin(p['em']*T),w[1]+4.6)]; c.seg(t[0],t[1],'B2'); c.seg(t[1],t[2],'B1')     # loose end of the tape
    def loaded(): c.group(lambda:c.limb([sr,er,Frame(h,p['ga'])(-5.5,0)],[3.9,3.5,3],R('S0123'))); strap(sr,-1); machine(c,h,p)
    if p['bl']==2: loaded(); bare()
    else: bare(); loaded()
    if p['grab']>.9: q=lever(h,p); c.group(lambda:c.oval(q(6.6,0),1.9,1.9,R('R123')+R('F1')))     # the knob stands clear of the fist
    def head():
        c.poly([HD(-6,1),HD(-6.2,10),HD(6.4,10),HD(6.8,2),HD(6,-1.4),HD(3.6,-3),HD(-1.6,-3),HD(-4.6,-1.4)],R('S123'),smooth=False,bias=.3)
        c.poly([HD(-4.8,.2),HD(-1.6,-.8),HD(6.4,-.2),HD(5.8,-1.6),HD(3.6,-3),HD(-1.6,-3),HD(-4.4,-1.6)],R('S0'),smooth=False)     # stubble jaw
        c.dot(HD(-5.4,4),'S3',2,3); c.dot(HD(-5.6,4.4),'R2',1,2); c.dot(HD(-4,3),'S0',1,2)        # cauliflower ear
        c.dot(HD(4,6.8),'V2',3,2); c.dot(HD(4,5),'V1',3,1)                                   # the eye that never opened again
        c.dot(HD(-1.8,6.8),'##',4,1); c.dot(HD(1,5.8),'##',2,1)
        c.dot(HD(-1.8,5.4),'S0',4,3)
        if p['eyes']>.5: c.dot(HD(-1,5),'F3',2,2); c.dot(HD(4.2,5),'F1',2,1)
        else: c.dot(HD(-1,4.4),'S0',2,1)
        c.dot(HD(2.4,3.8),'S3',2,2); c.dot(HD(2.4,2),'S0',2,1); c.dot(HD(6,3),'R2',1,2)
        k=2 if p['jaw']>.5 else 1; c.dot(HD(-.6,.4),'##',6,k); c.dot(HD(.4,.4),'B4'); c.dot(HD(4,.4),'B4')
    c.group(head)
    N=Frame(HD(0,8.8),p['lean']*.55+p['tilt']) if p['cap'] is None else Frame((GX+p['cap'][0],GY-p['cap'][1]),p['cap'][2])
    def cap():
        c.poly([N(-6.6,0),N(-6.6,4.6),N(-4.6,6.6),N(4,6.6),N(6.6,4.4),N(6.8,0)],R('R123'),smooth=False,bias=.05); c.poly([N(-6.8,-.6),N(-6.8,1),N(6.9,1),N(6.9,-.6)],[ID['R0']],smooth=False)
        c.poly([N(2,1),N(7,1.4),N(10.8,.2),N(10.4,-1),N(2,-.8)],R('R12'),smooth=False); c.dot(N(-6,4.6),'I0',3,2); c.dot(N(-5,3),'I0',2,1); c.dot(N(-3.6,4.6),'F1' if int(p['em']*4)%2 else 'R3')
    c.group(cap)
    # embers of the gym still come off him
    for i in range(3):
        f=(p['em']+i/3)%1; x=B(-10,5)[0]-2.5*f-i+math.sin((f+i)*5)*1.2; y=B(-10,5)[1]-3-15*f; f<.85 and c.dot((x,y),('F3','F2','F1','R2')[int(f*4.6)])
    if p['blaze']:
        G=Frame(h,p['ga'])
        for i in range(7): a=i*T/7+p['sp']*.35; r=(15 if p['reels'] and None not in p['reels'] else 12)+1.8*math.sin(p['sp']*2+i*2); o=(h[0]+r*math.cos(a),h[1]+r*math.sin(a)*.95-1); o[0]>HD(9,0)[0] and c.dot(o,('F3','F2','F4')[i%3],2,2)
    if p['hit']>.5:
        G=Frame(h,p['ga']); m=G(12,0); c.group(lambda:(c.poly([(m[0]+math.cos(i*T/16)*(8 if i%4==0 else 5.5 if i%2==0 else 3),m[1]+math.sin(i*T/16)*(9 if i%4==0 else 6 if i%2==0 else 3)) for i in range(16)],R('F1'),smooth=False),c.oval(m,3.4,4,R('F3')),c.oval(m,1.8,2,R('F4'))),ink=None)
    if p['coins'] is not None:   # (start x, start y above ground, age, how many, spread, throw)
        x0,y0,t,n,sp,up=p['coins']
        for i in range(n):
            d=(i*.47)%2.6; a=t-d
            if a<0: continue
            vx=sp*(((i*7)%n)/max(n-1,1)-.12+(i*i%5)*.05); y=y0+(up+(i%3))*a-4.2*a*a; tl=((up+(i%3))+math.sqrt((up+(i%3))**2+16.8*y0))/8.4; land=y<=2.2; x=x0+vx*min(a,tl)
            if x<GX+W: 
                if land: c.group(lambda:c.oval((GX+x,GY-1+i%3),2,1.1,R('G234')))
                else: coin(c,GX+x,GY-y,a*3+i)
    if p['dust']>0:
        for i in range(7): d=p['dust']; a=math.pi*(i+.5)/7; r=6+d*4.5; z=2.4-d*.55; z>.5 and c.group(lambda:c.oval((GX+p['hip'][0]+math.cos(a)*r*1.5,GY-1-math.sin(a)*r*.35),z+.3,z,R('B12')),ink=None)
    return c.image()
def spin(ps,a,b,land):
    """Reels turn on frames a..b, then stop one at a time, left to right."""
    for i,p in enumerate(ps):
        if a<=i: p['sp']=i*1.3
        if a<=i<=b: p['reels']=None
        elif b<i: k=i-b; p['reels']=tuple(land[j] if k>j else None for j in range(3))
def anims():
    A={}; n=12
    A['idle']=([{**BASE,'hip':(.5*math.sin(T*t),12.3-.5*math.cos(T*t)),'br_':-.95*math.cos(T*(t-.08)),'head':(.2*math.sin(T*(t-.1)),-.5*math.cos(T*(t-.2))),'tilt':2*math.sin(T*(t-.2)),'hl':(-1.8-.6*math.cos(T*(t-.1)),-11.2-.4*math.sin(T*t)),'hr':(10+.4*math.sin(T*(t-.2)),-6.6+.7*math.cos(T*(t-.25))),'ga':7+2.5*math.sin(T*(t-.25)),'lv':102+4*math.sin(T*(t-.35)),'em':t,'sp':i//3,'eyes':0 if i==8 else 1} for i in range(n) for t in[i/n]],[115]*n,True)
    w=[]
    for i in range(n):
        t=i/n; b=math.cos(2*T*(t+.05)); s=math.cos(T*t)
        w.append({**BASE,'hip':(.8*math.sin(T*(t+.08)),12.1-.9*b),'lean':7+1.5*math.sin(T*t),'br_':-.6*math.cos(2*T*(t-.05)),'head':(.4,-.6*math.cos(2*T*(t-.08))),'tilt':-3+2*math.sin(T*(t-.1)),'hl':(.6-4.8*s,-10.9-.7*s),'hr':(9.4+1.6*s,-6.6+.9*math.cos(2*T*(t-.12))),'ga':8+5*math.sin(T*(t-.2)),'lv':108+9*math.sin(2*T*(t-.2)),'em':t,'sp':i//3,
          'fl':(lambda a:(a[0]-3,a[1]))(step(t,6,4)),'fr':(lambda a:(a[0]+3,a[1]))(step(t+.5,6,4))})
    A['walk']=(w,[70]*n,True)
    G=dict(hl=(5,1),bl=0)   # bare fist up by the chest, elbow down
    a=keys(BASE,[(0,{}),(2,dict(hip=(-2.4,11),lean=-9,br_=-.6,hr=(4,-9),ga=0,lv=118,hl=(4,-9),tilt=5,fl=(-8,0),head=(-.3,-.4),tw=-1)),(4,dict(hip=(-3.4,10.6),lean=-13,hr=(2,-9),ga=-4,lv=126,tw=-2)),(5,dict(hip=(.4,10.6),lean=2,hr=(8,-6),ga=-3,lv=120,hl=(0,-10.4),fr=(9,1.6),tilt=-2,tw=0)),
        (6,dict(hip=(4.6,10.8),lean=15,br_=.4,hr=(13.8,-1),ga=0,lv=40,hl=(-6,-9),tilt=-9,fr=(12,0),fl=(-9,0),head=(.6,0),jaw=1)),(8,dict(hip=(5,10.6),lean=17,lv=20,hr=(13.8,-1.8),ga=3)),(10,dict(hip=(3.6,11.4),lean=9,hr=(12,-5),ga=8,lv=85,jaw=0,hl=(-4,-10))),(13,dict(hip=(0,12.6),lean=0,br_=0,hr=(10,-6.5),ga=6,lv=100,hl=(-1.5,-11),tilt=0,fr=(5,0),fl=(-5,0),head=(0,0)))],14)
    for i,p in enumerate(a): p['em']=i/14
    spin(a,2,7,('cherry','cherry','gem')); a[6]['hit']=1
    for i in range(7,13): a[i]['coins']=(36,20,(i-6)*.62,4,9,6)
    A['attack']=(a,[70,70,80,60,100,35,45,75,60,60,70,70,70,80],False)
    k=keys(BASE,[(0,{}),(1,dict(hip=(-1.6,10.6),lean=-6,hl=(2,-7),hr=(7,-8),ga=8,tilt=2)),(3,dict(hip=(3.6,10.8),lean=10,hl=(14,.6),hr=(3,-11),ga=22,tilt=-6,fr=(9,0),lv=120,head=(.4,0),jaw=1,tw=12)),(4,dict(hl=(13.6,.2))),
        (6,dict(hip=(1.4,8.2),lean=13,br_=-1.4,hl=(4,-9),hr=(5,-12),ga=30,lv=130,tilt=-4,jaw=0,tw=0)),(7,dict(hip=(1,8),lean=14)),(8,dict(hip=(4,12.6),lean=2,br_=1,hr=(14,-1),ga=-38,lv=60,hl=(-6,-9.5),tilt=-8)),(9,dict(hip=(5,14.6),lean=-6,hr=(11.4,9),ga=-72,lv=20,br_=1.4,fl=(-4,1.4),fr=(8,1),jaw=1,tilt=-10)),(11,dict(hip=(4.6,13.4),lean=-6,hr=(11,8),ga=-68,lv=45,fl=(-5,0),fr=(8,0))),(13,dict(hip=(2,10.6),lean=4,br_=-.6,hr=(11,-4),ga=0,lv=110,jaw=0,tilt=0,hl=(-3,-10))),(15,dict(hip=(0,12.6),lean=0,br_=0,hr=(10,-6.5),ga=6,lv=100,hl=(-1.5,-11),fl=(-5,0),fr=(5,0),head=(0,0)))],16)
    for i,p in enumerate(k):
        p['em']=i/16
        if 2<=i<=4: p['bl']=2
    spin(k,6,10,('bar','bar','bar')); k[9]['hit']=1; k[8]['smear']=(75,-15,19,(3,-2))
    for i in range(10,16): k[i]['coins']=(27,42,(i-9)*.7,5,10,5)
    A['combo']=(k,[60,60,45,70,60,60,80,90,40,80,70,70,70,70,80,80],False)
    # The chain: jab, cross, body blow, then the haymaker above. Each picks up where the one before leaves his weight.
    home=dict(hip=(0,12.6),lean=0,br_=0,hr=(10,-6.5),ga=6,lv=100,hl=(-1.5,-11),tilt=0,fl=(-5,0),fr=(5,0),head=(0,0),tw=0,jaw=0)
    k=keys(BASE,[(0,dict(hip=(-1.4,11.2),lean=-5,hl=(1,-6),hr=(8,-8),ga=10,tilt=2,tw=2)),(1,dict(hip=(2.6,11.2),lean=8,hl=(12,-.6),hr=(5,-9.6),ga=16,fr=(8,1),tilt=-4,tw=10)),(2,dict(hip=(3.8,11),lean=11,hl=(14.4,.8),hr=(3,-10.6),ga=20,fr=(9,0),tw=12,jaw=1,lv=122)),(3,dict(hl=(14,.4))),(5,dict(hip=(2,11.6),lean=4,hl=(5,-8),hr=(7,-8),tw=4,jaw=0,ga=10)),(7,home)],8)
    for p in k[1:5]: p['bl']=2
    for i,p in enumerate(k): p['em']=i/8
    A['jab']=(k,[45,35,45,55,50,55,60,60],False)
    k=keys(BASE,[(0,dict(hip=(1.4,11),lean=0,hl=(6,-7),hr=(4,-8),ga=4,fr=(8,0),tw=2,lv=122)),(1,dict(hip=(.6,10.6),lean=-5,hr=(2.4,-8.4),ga=0,hl=(3,-9),tw=-1,tilt=4,lv=126)),(2,dict(hip=(4,11),lean=8,hr=(11,-3),ga=0,hl=(-3,-10),tilt=-4,lv=70)),(3,dict(hip=(5.6,11),lean=12,hr=(14,-.6),ga=-3,hl=(-6,-8),tilt=-6,lv=40,jaw=1,fr=(10,0),fl=(-7,0),tw=-2)),(4,dict(hr=(13.8,-1))),(6,dict(hip=(3,11.6),lean=5,hr=(11,-5),ga=4,lv=86,hl=(-4,-10),jaw=0)),(8,home)],9)
    k[3]['hit']=1
    for i,p in enumerate(k): p['em']=i/9
    A['cross']=(k,[50,60,30,55,60,55,55,60,60],False)
    k=keys(BASE,[(0,dict(hip=(1,10),lean=4,hl=(-6,-8),hr=(9,-8),ga=8,tilt=2,tw=-2,fr=(8,0))),(1,dict(hip=(.4,8.6),lean=6,hl=(-9,-6),tw=-4,tilt=4,hr=(7,-9),ga=12)),(2,dict(hip=(3.6,8.4),lean=15,hl=(8,-9),tw=8,tilt=-2,hr=(4,-10.4),ga=18)),(3,dict(hip=(5,8.8),lean=18,hl=(13,-4),tw=13,tilt=-8,jaw=1,fr=(10,0),fl=(-7,0),hr=(2,-11),ga=22,lv=124)),(4,dict(hl=(13.4,-2.6),hip=(5,9.2))),(6,dict(hip=(3,10.6),lean=8,hl=(5,-9),tw=4,jaw=0,hr=(7,-8),ga=10,tilt=0)),(8,home)],9)
    for p in k[2:6]: p['bl']=2
    for i,p in enumerate(k): p['em']=i/9
    A['body']=(k,[45,60,35,50,60,55,55,60,60],False)
    # Right click again after the uppercut: everything comes down.
    k=keys(BASE,[(0,dict(hip=(3,13.4),lean=-4,hr=(10,7),ga=-62,lv=60,hl=(-4,-8),fr=(7,0),tilt=-6)),(2,dict(hip=(1,15),lean=-13,hr=(5,14),ga=-98,lv=120,br_=1.2,hl=(-6,-4),tilt=-12,head=(-.4,0),fl=(-6,1),fr=(6,2))),(3,dict(hip=(1,15.4),lean=-15)),(4,dict(hip=(5,12.4),lean=8,hr=(14,3),ga=-14,lv=60,hl=(-7,-5),fr=(11,1),tilt=-4)),(5,dict(hip=(7,7.8),lean=27,br_=-1,hr=(13,-4.4),ga=44,lv=30,hl=(-9,-2),tilt=-14,jaw=1,fr=(13,0),fl=(-7,0),head=(.6,0))),(7,dict(hip=(7,8),lean=25,lv=50)),(9,dict(hip=(4,10),lean=12,hr=(11,-7),ga=20,jaw=0,tilt=0,hl=(-4,-9),fr=(9,0))),(11,home)],12)
    k[4]['smear']=(-100,-25,20,(2,0)); spin(k,3,6,('bar','bar','bar')); k[5]['hit']=1
    for i in range(5,10): k[i]['dust']=(i-4)*.9
    for i in range(6,12): k[i]['coins']=(34,6,(i-5)*.5,9,10,7)
    for i,p in enumerate(k): p['em']=i/12
    A['slam']=(k,[60,60,70,90,35,70,80,80,70,70,70,70],False)
    q=keys(BASE,[(0,{}),(3,dict(hip=(-.6,12),lean=-4,hr=(6.6,-12),ga=0,tilt=6,head=(-.6,.4),lv=78,tw=7,grab=1)),(5,dict(lv=74,hr=(6.8,-11.8))),(8,dict(hip=(.2,11),lean=3,lv=168,tilt=9,br_=-.8,hr=(6.6,-12))),(9,dict(lv=170)),(12,dict(hip=(0,12),lean=0,hl=(-4,-10),lv=80,tilt=0,hr=(11,-5),tw=0,grab=0,head=(0,0))),(15,dict(hip=(-.4,11.4),lean=-3,br_=-.8)),(17,dict(hip=(.4,13.6),lean=-8,br_=1.4,hr=(12.4,2),ga=0,hl=(-8,-8),tilt=-8,jaw=1,fl=(-7,0),fr=(7,0))),(21,dict(hip=(.4,13.4),lean=-7)),(24,dict(hip=(0,12.6),lean=0,br_=0,hr=(10,-6.5),ga=6,lv=100,hl=(-1.5,-11),tilt=0,jaw=0,fl=(-5,0),fr=(5,0)))],25)
    for i,p in enumerate(q):
        p['em']=(i/12)%1
        if 1<=i<=11: p['bl']=2
        if 10<=i<17: p['shake']=(-1)**i*.6
        if i>=10: p['blaze']=1
        if i>=19: p['coins']=(38,30,(i-18)*.6,8,10,8)
    spin(q,8,12,('seven','seven','seven'))
    A['special']=(q,[60,60,70,80,80,80,70,60,70,90,60,60,60,60,110,110,70,90,120,120,90,80,70,70,80],False)
    A['dash']=(keys({**BASE,'em':.2},[(0,dict(hip=(0,9.6),lean=18,tilt=-9,hl=(-8,-4),hr=(9,-5),ga=4,fl=(-9,1),fr=(6,0),lv=130)),(1,dict(hip=(1.4,8.8),lean=27,tilt=-15,hl=(-11,-2),hr=(11,-3),ga=0,fl=(-13,3),fr=(8,1),lv=150,em=.5)),(3,dict(hip=(0,10.4),lean=9,tilt=-4,hl=(-4,-10),hr=(10,-6),fl=(-6,0),fr=(6,0),lv=100,em=.8))],4),[45,60,50,50],False)
    A['hurt']=(keys({**BASE,'em':.1},[(0,dict(hip=(-2.6,10.6),lean=-13,tilt=-13,head=(-.8,.4),hl=(-8,-8),hr=(12,-3),ga=-14,lv=70,jaw=1,eyes=0,fr=(6,1),br_=-1)),(1,dict(hip=(-3,10.4),lean=-10,lv=125,em=.4)),(4,dict(hip=(0,12.6),lean=0,tilt=0,head=(0,0),hl=(-1.5,-11),hr=(10,-6.5),ga=6,lv=100,jaw=0,eyes=1,fr=(5,0),br_=0,em=.8))],5),[70,70,70,70,80],False)
    d=keys({**BASE},[(0,dict(hip=(-2.6,10.6),lean=-13,tilt=-13,head=(-.8,.4),hl=(-8,-8),hr=(12,-3),ga=-14,lv=70,jaw=1,eyes=0)),(2,dict(hip=(-1,10.8),lean=3,tilt=6,hl=(-4,-11),hr=(9,-8),ga=20,lv=110,eyes=1,jaw=0)),(4,dict(hip=(.6,11),lean=-3,tilt=-5,hl=(-3,-11.5),hr=(9,-9),ga=34)),(6,dict(hip=(0,8),lean=8,tilt=12,fl=(-9,0),fr=(5,0),hr=(10,-7),ga=30,lv=60)),(8,dict(hip=(-1,5),lean=12,tilt=16,fl=(-12,0),fr=(3,0),hr=(11,-7),ga=16,lv=20,br_=-1)),(11,dict(hip=(-1,5),lean=14,tilt=20,br_=-1.5)),(14,dict(hip=(-3,9.6),lean=74,tilt=-6,fl=(-14,1),fr=(-14,0),ba=(50,60),hl=(9,-6),hr=(15,-.4),ga=8,eyes=0,cap=None)),(15,dict(hip=(-4,11.6),lean=88,tilt=-14,fl=(-22,1),fr=(-21,6),ba=(75,85),hl=(12,-7),hr=(15,1),ga=0,br_=-1.5)),(20,{})],21)
    for i,p in enumerate(d):
        p['em']=(i/9)%1
        if i>=5: p['coins']=(31,9,(i-5)*.42,12,15,7)
        if i in(15,16,17): p['dust']=(i-14)*1.2
    spin(d,0,9,('bust','bust','bust'))
    A['death']=(d,[70,80,90,110,110,90,90,90,90,110,110,110,80,60,50,60,70,80,90,90,800],False)
    return A

if __name__=='__main__':   # the bare elbow stays on its own side; no jumps in the loops
    for a,(ps,_,_) in anims().items():
        J=[arms(p)[0] for p in ps]
        for i,(o,e,h) in enumerate(J): assert (h[0]-o[0])*(e[1]-o[1])-(h[1]-o[1])*(e[0]-o[0])>0,(a,i,'elbow flipped')
        n=len(J); m=[max(math.dist(J[i][k],J[(i+1)%n][k]) for i in range(n if a in('idle','walk') else n-1)) for k in(1,2)]; print(f'{a}: biggest step, elbow {m[0]:.1f} px, fist {m[1]:.1f} px, longest reach {max(math.dist(o,h) for o,_,h in J):.1f} of 15')
        if a in('idle','walk'): assert max(m)<4,(a,m)
