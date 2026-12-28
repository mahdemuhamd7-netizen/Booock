"""Book 1's great clock (worlds/books/stopped_clocks/great_hands.gd): searches every state of the hands and of
where he stands for the fewest wheels. mode 0: never holds time; 1: holds it before a wheel turns; 2: hops at
every beat, by the widest leaps he has. Run: python3 tests/hands_solver.py"""
import json,math,re
from collections import deque
CY=-225;RL=190;RS=100;W=64
def tip(R,p):a=p*math.pi/6;return (R*math.sin(a),CY-R*math.cos(a))
def hop(a,b,hard):
    dx=max(0,abs(a[0]-b[0])-W);up=a[1]-b[1]
    lim=100 if hard else 88
    if up>lim:return False
    if hard:return dx<=(188 if up<=0 else 188-up*0.75)+(max(0,-up)*0.35)
    return dx<=(120 if up<=0 else 120-up*.7)
def conn(l,s,hard):
    L=tip(RL,l);S=tip(RS,s);c={0:{0},1:{1,0},2:{2,0}}
    if -L[1]<=(100 if hard else 88):c[0].add(1)
    if -S[1]<=(100 if hard else 88):c[0].add(2)
    if hop(L,S,hard):c[1].add(2)
    if hop(S,L,hard):c[2].add(1)
    for _ in range(3):
        for k in c:
            for m in list(c[k]):c[k]|=c[m]
    return c
CN={h:{(l,s):conn(l,s,h) for l in range(12) for s in range(12)} for h in(0,1)}
sg=lambda x:(x>0)-(x<0)
def nxt(st,wh,gw,mode):
    # mode: 0 no holding, 1 hold before it turns, 2 hop at every beat (hard)
    l,s,o=st;cn=CN[mode==2];out=[]
    for o1 in cn[(l,s)][o]:
        acts=list(enumerate(gw)) if o1==0 else []
        if o1:
            m=l if o1==1 else s
            if m in wh:acts=[('m%d'%m,wh[m])]
        for nm,(dl,ds) in acts:
            os=cn[(l,s)][o1] if mode else {o1}
            cur={(l,s,x) for x in os};a,b=dl,ds
            while a or b:
                n=set()
                for (x,y,z) in cur:
                    x2=(x+sg(a))%12;y2=(y+sg(b))%12
                    for z2 in (cn[(x2,y2)][z] if mode==2 else {z}):n.add((x2,y2,z2))
                a-=sg(a);b-=sg(b);cur=n
            for c in cur:out.append((c,(o1,nm)))
    return out
def bfs(st,wh,gw,mode):
    D={st:0};P={};q=deque([st]);g=None;ways={st:1}
    while q:
        u=q.popleft()
        for v,a in nxt(u,wh,gw,mode):
            if v not in D:
                D[v]=D[u]+1;P[v]=(u,a);q.append(v)
                if v[0]==0 and v[1]==0 and g is None:g=v
    return D,P,g
def path(P,g):
    r=[]
    while g in P:u,a=P[g];r.append((u,a));g=u
    return r[::-1]

src=open("worlds/books/stopped_clocks/great_hands.gd").read()
take=lambda n:eval(re.search(r"const "+n+r" := (.*?)(?:  +#|\n)",src)[1])
wh,gw=take("MARKS"),take("FLOOR");st=(*take("START"),0)
D,P,g=bfs(st,wh,gw,1);p=path(P,g);d2,_,g2=bfs(st,wh,gw,2);d0,_,g0=bfs(st,wh,gw,0)
print("wheels:",D[g],"by the widest leaps:",d2[g2],"without holding time:",g0)
for u,a in p:print(u,a)
assert D[g]==d2[g2]==11 and g0 is None
assert all(bfs(u,wh,gw,1)[2] for u in d2),"a state with no way on"
print("no dead end in",len(d2),"states")
