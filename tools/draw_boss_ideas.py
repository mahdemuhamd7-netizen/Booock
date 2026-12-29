"""Three ideas for the Severed Tale, the boss at the end of book 15: python3 tools/draw_boss_ideas.py A|B|C folder/"""
import sys
import numpy as np, draw_art as D
from draw_art import Pic,c3,GOLD,INK,moved,noise,S as K
from PIL import Image
PAGE=(0.86,0.79,0.66); RED=(0.46,0.15,0.13); BLUE=(0.2,0.25,0.42); GREEN=(0.18,0.33,0.28); BROWN=(0.42,0.27,0.18); EMB=(1,0.6,0.22)
def rot(c,pts,a): 
    s,k=np.sin(a),np.cos(a); return [(c[0]+x*k-y*s,c[1]+x*s+y*k) for x,y in pts]
def torn(p,c,w,h,a,col=PAGE,lines=True,rim=1.0):
    r=p.rng; n=max(3,int(w/7))
    low=[(w/2-w*k/n, h/2+r.uniform(-1,1)*h*0.1-(k%2)*h*0.08) for k in range(n+1)]
    m=p.shape(rot(c,[(-w/2,-h/2),(w/2,-h/2+r.uniform(-3,3))]+low,a),c3(col,r.uniform(0.82,1.05)),side=w*0.12,rim=rim,ink=1.7)
    if lines:
        for k in range(int(h/7)-1):
            y=-h/2+7+k*6
            p.line(rot(c,[(-w*.36,y),(w*r.uniform(.05,.36),y)],a),(0.42,0.31,0.26),1.1,0.7,m)
    return m
def book(p,c,w,h,a,col):   # a closed book lying down, its pages to the left
    p.shape(rot(c,[(-w/2,-h/2),(w/2,-h/2),(w/2+3,0),(w/2,h/2),(-w/2,h/2)],a),col,side=w*.16,rim=1.8,ink=2.2)
    m=p.shape(rot(c,[(-w/2-1,-h/2+4),(w/2-10,-h/2+4),(w/2-10,h/2-4),(-w/2-1,h/2-4)],a),PAGE,side=0,under=3,rim=0,ink=1.4)
    for k in range(1,int(h/4)-1): p.line(rot(c,[(-w/2,-h/2+4+k*3.6),(w/2-12,-h/2+4+k*3.6)],a),(0.5,0.38,0.3),0.8,0.6,m)
    for x in (w/2-6,): p.line(rot(c,[(x,-h/2+2),(x,h/2-2)],a),GOLD,2,0.9)
def thread(p,a,b,sag,col=(0.8,0.22,0.16),w=2.0):
    t=np.linspace(0,1,24); pts=[(a[0]+(b[0]-a[0])*u+np.sin(u*9)*1.5,a[1]+(b[1]-a[1])*u+np.sin(u*np.pi)*sag) for u in t]
    p.line(pts,wide=w+2); p.line(pts,col,w)
def eyes(p,x,y,r=5,gap=17):
    for s in (0,1):
        q=(x+s*gap,y); c=[(q[0]+np.cos(v)*r,q[1]+np.sin(v)*r*1.25) for v in np.linspace(0,6.3,20)]
        p.shape(c,EMB,rim=0,ink=0,rough=0); p.shape([(q[0]+(u-q[0])*.5,q[1]+(v-q[1])*.5) for u,v in c],(1,.92,.7),rim=0,ink=0,rough=0)
def blank(p,x0,wide,slope=0):
    """the unfinished side: it goes to bare paper, then to nothing, in torn steps"""
    H,W=p.a.shape; yy,xx=np.mgrid[:H,:W]/K; n=noise(H,W,22*K,77)*13+noise(H,W,7*K,78)*5
    d=(xx+slope*(yy-150)+n-x0)/wide; a0=p.a.copy()
    p.lay((d>0)*1.0*a0,(0.93,0.91,0.87)); 
    e=((d>0)&(d<0.07))*1.0*a0; p.lay(e,INK,0.8)
    p.lay(((d>0.07)&(p.grit<-0.5))*1.0*a0,(0.75,0.72,0.68),0.5)
    p.a=a0*np.where(d>1,0,np.where(d>0.45,(noise(H,W,6*K,79)>(d-0.45)*3.2-0.9)*1.0,1))
def A():
    p=Pic(250,300,301); r=p.rng                      # the tower of broken books
    for k in range(9): torn(p,(45+k*20,283-(k%3)*5),30,24,r.uniform(-.5,.5))
    y=272; cols=[BROWN,BLUE,RED,GREEN,BROWN,RED,BLUE]; ws=[150,132,142,112,124,98,106]; cx=[122,130,114,128,112,124,110]
    for k in range(7):
        h=[30,26,31,24,28,24,24][k]; y-=h
        if k in (2,4): 
            for j in range(4): torn(p,(cx[k]-60+j*34,y+h*.5),30,30,r.uniform(-.9,.9),lines=False)
        book(p,(cx[k],y+h/2),ws[k],h,[.02,-.05,.05,-.08,.06,-.05,.09][k],cols[k])
    # head: a book open on its face, dark within
    p.shape([(46,86),(66,30),(112,18),(164,28),(186,82),(150,96),(110,90),(76,98)],(0.05,0.03,0.05),rim=0,ink=2)
    for a,c in ((-.5,(66,46)),(-.2,(88,30)),(.12,(120,24)),(.4,(150,34))): torn(p,c,38,44,a)
    p.shape([(38,92),(58,20),(72,12),(62,60),(54,100)],RED,side=6,rim=2,ink=2.2); p.shape([(192,90),(170,18),(156,12),(164,60),(176,98)],RED,side=6,rim=2,ink=2.2)
    eyes(p,98,70,5.5,22)
    thread(p,(60,100),(40,190),14); thread(p,(74,104),(150,176),30); thread(p,(150,176),(66,232),22); thread(p,(40,190),(22,262),-8); thread(p,(120,96),(118,214),0,GOLD,1.6)
    blank(p,176,70,.12); p.done(str(OUT+'A.png'))
def B():
    p=Pic(270,300,302); r=p.rng; c=np.array([132,142])   # the ring of pages, cut through
    t=np.linspace(-0.55,2*np.pi-1.25,40)
    for ring,(R,w,h) in enumerate(((104,40,50),(84,36,44))):
        for k,v in enumerate(t[::1 if ring==0 else 2]):
            q=c+np.array([np.cos(v),np.sin(v)])*(R+r.uniform(-7,7)); torn(p,q,w*r.uniform(.8,1.1),h*r.uniform(.8,1.1),v+np.pi/2+r.uniform(-.35,.35),lines=k%2==0)
    for k,v in enumerate(np.linspace(.4,5.1,8)):
        q=c+np.array([np.cos(v),np.sin(v)])*96; book(p,q,46,19,v+np.pi/2+.2,[RED,BLUE,GREEN,BROWN][k%4])
    a=np.linspace(0,6.3,40); core=[(c[0]+np.cos(v)*(43+3*np.sin(v*7)),c[1]+np.sin(v)*(43+3*np.cos(v*5))) for v in a]
    p.shape(core,(0.06,0.035,0.06),rim=0,ink=2.4)
    for v in np.linspace(0,6.28,15)[:-1]:
        q=c+np.array([np.cos(v),np.sin(v)])*43; thread(p,q,c+np.array([np.cos(v+.5),np.sin(v+.5)])*70,3,w=1.6)
    eyes(p,122,140,6,22)
    for k in range(6): thread(p,(178+k*9,52+k*8),(196+k*11,120+k*17+r.uniform(-14,20)),-5,[(.8,.22,.16),GOLD][k%3==0],1.7)
    for k in range(6): torn(p,(40+k*36,282+r.uniform(-8,4)),20,17,r.uniform(-1,1),lines=False)
    blank(p,196,74,-.1); p.done(OUT+'B.png')
def C():
    p=Pic(300,300,303); r=p.rng                      # the great book standing open, half of it cut away
    p.shape([(150,34),(26,14),(10,250),(60,268),(150,276)],RED,side=0,under=8,rim=2.6,ink=2.6)
    p.shape([(150,34),(274,14),(290,250),(240,268),(150,276)],c3(RED,.75),side=20,rim=0,ink=2.6)
    for k in range(6):
        d=k*5
        m=p.shape([(148,42+d*.5),(36+d*1.6,26+d),(24+d*1.7,238-d*.7),(66+d,250-d),(148,262-d)],c3(PAGE,.72+k*.055),rim=1.2,ink=1.5)
        q=p.shape([(152,42+d*.5),(264-d*1.6,26+d),(276-d*1.7,238-d*.7),(234-d,250-d),(152,262-d)],c3(PAGE,.62+k*.05),rim=.6,ink=1.5)
    for k in range(13):
        y=66+k*13
        if not 5<=k<=7: p.line([(68,y),(68+r.uniform(45,68),y+3)],(.38,.27,.24),2,.8,m)
        p.line([(168,y+3),(168+r.uniform(20,56),y)],(.38,.27,.24),2,.7,q)
    gash=[(152,40),(160,80),(146,112),(166,142),(148,176),(160,214),(150,262),(140,214),(128,178),(136,140),(118,112),(138,78)]
    p.shape(gash,(0.05,0.03,0.05),rim=0,ink=2.6)
    p.shape([(74,120),(136,108),(150,140),(132,166),(82,158)],(0.05,0.03,0.05),rim=0,ink=2.4)
    eyes(p,94,138,6,25)
    for k in range(7): thread(p,(132-k%2*6,60+k*28),(168+k%3*4,68+k*28),7,w=2.2)
    for x,y in ((36,248),(74,262),(112,268),(178,266),(224,260)):   # what it stands on: its own torn leaves
        torn(p,(x,y+18),40,30,r.uniform(-.35,.35),lines=False)
    thread(p,(22,240),(4,292),8); thread(p,(276,60),(286,170),10)
    blank(p,206,92,.18); p.done(OUT+'C.png')
OUT=sys.argv[2]
{'A':A,'B':B,'C':C}[sys.argv[1]]()
