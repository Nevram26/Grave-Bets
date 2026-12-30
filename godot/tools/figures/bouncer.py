from kit import *
W,H,GX,GY=150,100,68,88; T=math.tau
# ga: direction of the post's heavy base seen from the hand (90 = down)
BASE=dict(hip=(0,14),lean=0,head=(0,0),tilt=0,hn=(-9,16),hf=(5,20),fl=(-9,0),fr=(8,0),sq=0,ga=92,rope=0,arc=None,dust=0,eyes=1,post=None,pa=0,tie=0)
def draw(p):
    c=Canvas(W,H); hip=(GX+p['hip'][0],GY-p['hip'][1]); B=Frame(hip,p['lean']); q=p['sq']; HD=Frame(B(15+p['head'][0],23+q+p['head'][1]),p['lean']*.6+p['tilt'])
    def leg(u,foot,ramp,sh):
        h=B(u,2); f=(GX+foot[0],GY-3-foot[1]); k,e=ik(h,f,7,7,-1); c.group(lambda:c.limb([h,k,e],[6,5.2,4.4],ramp)); c.group(lambda:(c.poly([(e[0]-4.6,e[1]+3.6),(e[0]-4.6,e[1]),(e[0]-1,e[1]-1.8),(e[0]+3.4,e[1]-1),(e[0]+7.4,e[1]+1.4),(e[0]+7.6,e[1]+3.6)],sh,smooth=False),c.seg((e[0]-4,e[1]+3),(e[0]+7,e[1]+3),'I0')))
    def fist(h,ramp=R('S123'),k=1): c.group(lambda:(c.oval(h,4.6*k,4.3*k,ramp),[c.seg((h[0]-1+i*2,h[1]+.5),(h[0]-1+i*2,h[1]+3),'S0') for i in range(2)],c.dot((h[0]-1,h[1]-1),'R2',2,1),c.dot((h[0]+2,h[1]-1),'R1',1,1)))
    # far arm goes behind the body, so it can never cross the face
    s=B(10,21+q); e,h=ik(s,(s[0]+p['hf'][0],s[1]+p['hf'][1]),11,11,-1); c.group(lambda:c.limb([s,e,lerp(e,h,.8)],[6.4,5.4,4.2],R('I0123'))); fist(h,R('S0123'),.95)
    leg(7,p['fr'],R('I012'),R('I0123')); leg(-7,p['fl'],R('I0123'),R('I01234'))
    def torso():
        c.poly([B(-12,-3),B(-17,5),B(-19.5,15+q*.5),B(-17,25+q),B(-9,32+q),B(1,32.5+q),B(10,28+q),B(15.5,20+q*.7),B(16,9),B(12.5,0),B(0,-5)],R('I1234556'))
        c.poly([B(8,24+q),B(14.6,20+q),B(15.4,9),B(13,1),B(8.6,2),B(10,12)],R('B123'),smooth=False); t=p['tie']; c.poly([B(11.4,20+q),B(13.6,19.4+q),B(14.2+t,8),B(12.6+t*1.4,4),B(11+t,8)],R('R12')+R('F0'),smooth=False)
        c.seg(B(8,24+q),B(9.8,12),'I1'); c.seg(B(9.8,12),B(8.4,1),'I1')
        a=[B(-3,31+q),B(-4.4,22+q),B(-3.6,12),B(-2,-3)]
        for i in range(3): c.seg(a[i],a[i+1],'I1')
        for v in(27,23,19,15,11): x=-3.9 if v>13 else -3.4; c.seg(B(x-2.2,v+q),B(x+2.2,v+q+.6),'B2'); c.dot(B(x-2.2,v+q),'B4')
        c.seg(B(-15,3),B(12,-1.4),'I0'); c.seg(B(-12,20+q),B(-15,12),'I3')
    c.group(torso)
    s=B(-10.5,23.5+q); e,h=ik(s,(s[0]+p['hn'][0],s[1]+p['hn'][1]),13,13,1)
    fx=lerp(e,h,.78); c.group(lambda:c.limb([s,e,fx],[7.4,6.2,4.8],R('I23456')),inner=ID['I1'])
    def pole(o,a):
        G=Frame(o,a); at=lambda d,k=0:G(d,k); top,base=-17,19
        # rope hangs from the collar and drags behind the swing
        r0=at(top+3); drop=p['rope']; r=[r0]
        for i in range(1,7): r.append((r0[0]-7*math.sin(i*.42)+drop*i*i*.13,min(GY-1,r0[1]+i*1.7+i*i*.36-abs(drop)*i*.2)))
        c.group(lambda:c.limb(r,[1.7]*7,R('R12')+R('F01'))); c.group(lambda:c.oval(r[-1],2.1,2.1,R('G234')))
        c.group(lambda:c.limb([at(top+2),at(base-1)],[1.9,1.9],R('G1234')))
        c.group(lambda:(c.limb([at(base-5),at(base-1)],[1.6,4.4],R('G0123')),c.limb([at(base,-6.6),at(base,6.6)],[2,2],R('G0123')))); c.group(lambda:c.limb([at(top+3.6,-1.6),at(top+3.6,1.6)],[1.4,1.4],R('G123')))
        k=at(top-1); c.group(lambda:(c.oval(k,4.2,4.2,R('G1234')),c.dot((k[0]-1.6,k[1]-.4),'G0',1,2),c.dot((k[0]+1.4,k[1]-.4),'G0',1,2),c.seg((k[0]-1,k[1]+2.4),(k[0]+1.4,k[1]+2.4),'G1')))
    if p['arc']:   # smear behind the heavy end
        a0,a1=p['arc']; q0=[]; q1=[]
        for i in range(13): a=math.radians(lerp(a0,a1,i/12)); w=i/12; q0.append((h[0]+23*math.cos(a),h[1]+23*math.sin(a))); q1.append((h[0]+(22-8*w)*math.cos(a),h[1]+(22-8*w)*math.sin(a)))
        c.poly(q0+q1[::-1],R('B34'),smooth=False,bias=.3)
    if p['post'] is None: pole(h,p['ga'])
    else: pole((GX+p['post'][0],GY-p['post'][1]),p['pa'])
    fist(h)
    # head last: always in the clear
    def head():
        c.poly([HD(-5,0),HD(-5.4,5),HD(-4,9),HD(0,10),HD(5,9),HD(6.4,5),HD(6,.5),HD(3.4,-2),HD(-2,-2)],R('S0123'),bias=.12)
        c.oval(HD(-4.8,3.4),1.5,2,R('S12')); c.dot(HD(-1,8.6),'R2',3,1); c.dot(HD(0,7.6),'R1',2,1)
        c.seg(HD(-.6,5.6),HD(6,5.2),'S0'); on=p['eyes']>.5; c.dot(HD(.2,4.4),'F3' if on else 'S0',2,1); c.dot(HD(4.2,4.2),'F2' if on else 'S0',2,1); c.dot(HD(2.8,2.8),'S0',1,1)
        c.seg(HD(-.6,.6),HD(5.4,.8),'##'); [c.dot(HD(u,1.4),'B3',1,2) for u in(.4,2.6,4.6)]
    c.group(head)
    if p['dust']>0:
        d=p['dust']; x0=GX+p['dx'] if 'dx' in p else GX+36
        for i in range(9): a=math.pi*(i+.5)/9; r=5+d*5.5; y=GY-1-math.sin(a)*r*.5; z=(2.7-d*.55)*(1 if i%2 else .75); z>.5 and c.group(lambda:c.oval((x0+math.cos(a)*r*1.25,y),z+.3,z,R('B12')),ink=None)
    return c.image()
def anims():
    A={}; n=10
    A['idle']=([{**BASE,'hip':(.5*math.sin(T*t),13.6-.5*math.cos(T*t)),'sq':-1.1*math.cos(T*(t-.08)),'head':(0,-.5*math.cos(T*(t-.2))),'tilt':2*math.sin(T*(t-.2)),'hn':(-9.5-.5*math.sin(T*t),16.9-1.5*math.cos(T*(t-.06))),'hf':(5+.5*math.sin(T*(t-.2)),19.5-.6*math.cos(T*(t-.2))),'rope':1.2*math.sin(T*(t-.25)),'tie':.4*math.sin(T*(t-.3)),'eyes':0 if i==7 else 1} for i in range(n) for t in[i/n]],[125]*n,True)
    w=[]
    for i in range(12):
        t=i/12; b=math.cos(2*T*(t+.05)); s=math.cos(T*t); w.append({**BASE,'hip':(1.6*math.sin(T*(t+.08)),13.2-1.1*b),'lean':5+2.2*math.sin(T*t),'sq':-.9*math.cos(2*T*(t-.05)),'head':(.5,-.9*math.cos(2*T*(t-.1))),'tilt':-3+2.5*math.sin(T*(t-.12)),'hn':(-9-4*s,13.5-abs(s)),'hf':(6+6.5*s,18.5-1.4*abs(s)),'fl':(lambda a:(a[0]-6,a[1]))(step(t,8,4.5)),'fr':(lambda a:(a[0]+5,a[1]))(step(t+.5,8,4.5)),'ga':102+9*math.sin(T*(t-.2)),'rope':-1.4+2.2*math.sin(T*(t-.3)),'tie':-.8+.9*math.sin(2*T*(t-.2))})
    A['walk']=(w,[90]*12,True)
    K=[(0,{}),(2,dict(hip=(-3,11.4),lean=9,sq=-2,hn=(-16,13),ga=140,hf=(9,17),rope=1)),(4,dict(hip=(-5,12.4),lean=-6,sq=0,hn=(-20,-5),ga=205,rope=4,tilt=-6,hf=(12,12))),(6,dict(hip=(-5,14.6),lean=-13,sq=2,hn=(-10,-23),ga=248,rope=5,hf=(14,9),tilt=-8)),(7,dict(hip=(-4.6,14.8),lean=-14)),(8,dict(hip=(2,13),lean=8,sq=0,hn=(15,-18),ga=330,rope=-5,arc=(255,330),tilt=4,fr=(13,0))),(9,dict(hip=(5,10.4),lean=17,sq=-2,hn=(22,17.5),ga=402,rope=-3,arc=(318,398),tilt=0,hf=(-4,17),dust=.4,tie=2)),(11,dict(hip=(5,10),lean=18,sq=-3,dust=2.6,arc=None,rope=1,tie=0)),(12,dict(dust=3.8,rope=0)),(14,dict(hip=(2,12.4),lean=8,sq=0,hn=(4,17),ga=455,dust=0,hf=(5,19),fr=(10,0))),(16,dict(hip=(0,14),lean=0,hn=(-9,16),ga=452,hf=(5,20),fr=(8,0),tilt=0))]
    a=keys(BASE,[k if 'arc' not in k[1] else (k[0],{**k[1],'arc':None}) for k in K],17); a[8]['arc']=(255,330); a[9]['arc']=(318,398)
    for q in a[13:]: q['dust']=0
    A['attack']=(a,[90,80,80,70,80,70,130,150,40,60,90,70,80,90,90,90,90],False)
    A['hurt']=(keys(BASE,[(0,dict(hip=(-3,13),lean=-9,sq=1,tilt=-10,head=(-1,1),hf=(12,13),hn=(-12,14),rope=3,tie=-1.5)),(1,dict(hip=(-3.4,12.6),lean=-6)),(3,dict(hip=(0,14),lean=0,sq=0,tilt=0,head=(0,0),hf=(5,20),hn=(-9,16),rope=0,tie=0))],4),[80,80,80,90],False)
    d=keys({**BASE,'dx':22},[(0,dict(hip=(-3,13),lean=-9,sq=1,tilt=-10,hf=(12,13),hn=(-12,14),rope=3)),(2,dict(hip=(-1,11),lean=4,sq=-1,tilt=6,hn=(-14,14),hf=(3,18),rope=0)),(5,dict(hip=(0,6),lean=10,sq=-3,tilt=14,fl=(-12,0),fr=(8,0),hn=(-10,20),hf=(6,18))),(7,dict(hip=(0,5.6),lean=16,tilt=18)),(10,dict(hip=(-4,8),lean=66,sq=-3,tilt=-10,fl=(-20,0),fr=(-14,0),hn=(8,20),hf=(18,8))),(11,dict(hip=(-7,14),lean=86,sq=-4,tilt=-34,fl=(-27,0),fr=(-21,0),hn=(18,16),hf=(16,-2),dust=.6,eyes=0)),(12,dict(hip=(-7,15.4),dust=1.8)),(13,dict(hip=(-7,13.6),dust=3)),(14,dict(dust=4.2)),(15,dict(dust=0))],16)
    for i,p in enumerate(d):
        if i>=3: f=min(1,(i-3)/5); p['post']=(-21-15*f,22-14.6*f*f); p['pa']=92-100*f*f; p['rope']=2*(1-f)
    A['death']=(d,[80,80,90,80,80,80,130,130,80,70,60,60,70,70,90,700],False)
    return A
