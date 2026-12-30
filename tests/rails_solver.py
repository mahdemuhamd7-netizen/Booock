"""Book 2's secret room (worlds/books/side/dust_rails.gd): searches every state of the rails for the fewest
touches that pass the three marks and reach the ledge. `easy` jumps are what the room asks for; `hard` also
allows wide leaps and leaving a board, or catching the one that rolls home, anywhere on its way.
Run: python3 tests/rails_solver.py"""
import re
from collections import deque
R,C=4,7
def cols(a,b): return range(min(a,b),max(a,b)+1)
def hop(c,r,c2,r2,L):
    if r2==r+1:return abs(c-c2)<=1
    if r2==r:return 0<abs(c-c2)<=(2 if L else 1)
    return r2<r and abs(c-c2)<=(2 if L else 1)
def solve(P,g,M,L):
    n=len(P);pos=lambda i,h:P[i][2] if i==h else P[i][1]
    full=(1<<len(M))-1
    lit=lambda r,cs:sum(1<<k for k,m in enumerate(M) if m[0]==r and m[1] in cs)
    D={};q=deque()
    for h in range(-1,n):           # from the ground he may begin with anything already sent back
        for i in range(n):
            if P[i][0]==0:
                t=(i,h,lit(0,(pos(i,h),)));
                if h==-1 or L or h==i: 
                    D[t]=(0 if h==-1 else 1,None)
    q=deque(sorted(D,key=lambda t:D[t][0]))
    while q:
        s=q.popleft();w,h,m=s;d=D[s][0]
        r=P[w][0];c=pos(w,h);out=[]
        if m==full and hop(c,r,g[1],g[0],L):
            p=[]
            while s:p.append(s);s=D[s][1]
            return d,p[::-1],len(D)
        for i in range(n):
            if i!=w and hop(c,r,pos(i,h),P[i][0],L):out.append(((i,h,m|lit(P[i][0],(pos(i,h),))),0))
        if h!=w:
            tr=list(cols(P[w][1],P[w][2]));out.append(((w,w,m|lit(r,tr)),1))
            if L:
                for k in tr:
                    mm=m|lit(r,cols(P[w][1],k))
                    if mm==full and hop(k,r,g[1],g[0],L):return d+1,None,len(D)
                    for i in range(n):
                        if i==w:continue
                        xs=cols(P[i][1],P[i][2]) if i==h else [P[i][1]]
                        xs=[x for x in xs if hop(k,r,x,P[i][0],L)]
                        if xs:out.append(((i,w,mm|lit(P[i][0],cols(min(xs),max(xs)) if i==h else xs)|(lit(P[i][0],cols(P[i][1],P[i][2])) if i==h else 0)),1))
        for t,k in out:
            if t not in D or D[t][0]>d+k:
                D[t]=(d+k,s);(q.append if k else q.appendleft)(t)

src=open("worlds/books/side/dust_rails.gd").read()
take=lambda n:eval(re.search(r"const "+n+r" := (.*?)(?:  +#|\n)",src)[1])
P=[tuple(b) for b in take("BOARDS")];M=[tuple(m) for m in take("MARKS")];g=tuple(take("TOP"))
P.append((g[0],g[1],g[1]))      # the ledge itself, which he can also drop from
easy,hard=(solve(P,g,M,L)[0]+1 for L in (False,True))
print("touches: easy",easy,"hard",hard)
assert (easy,hard)==(12,9)
