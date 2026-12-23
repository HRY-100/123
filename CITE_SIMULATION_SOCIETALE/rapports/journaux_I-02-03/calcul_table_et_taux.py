import math, random
B=0.09; A={0:2.2e-5,1:3.6e-5}
def q(a,s):
    if a==0: return 0.004
    return min(0.5, A[s]*math.exp(B*a))
def e0(s):
    l=1.0; e=0.0
    for a in range(0,121):
        d=l*q(a,s); e+=l-d*0.5; l-=d
    return e
print("e0 femmes %.1f, hommes %.1f, moyenne %.1f" % (e0(0), e0(1), (e0(0)*0.488+e0(1)*0.512)))
# structure tirée par draw_people (profils du jeu)
P=[(0.30,[[1,0,0],[2,0,0],[2,1,0],[2,2,0]],0),(0.28,[[1,0,0],[2,0,0],[2,1,0],[2,2,0]],0),(0.10,[[1,0,0],[2,0,0],[2,2,0]],0),
   (0.09,[[1,0,0],[2,0,0]],1),(0.15,[[0,0,1],[0,0,2]],0),(0.08,[[1,1,0],[1,2,0]],0)]
random.seed(1)
pers=[]; hh=[]
while len(pers)<5000:
    r=random.random(); acc=0
    for w,comps,etu in P:
        acc+=w
        if r<=acc: break
    na,nc,ns=random.choice(comps)
    lo,hi=(18,25) if etu else (18,63)
    if nc>0: hi=min(hi,17+45)
    ad=[]
    if na>0:
        a0=random.randint(lo,hi); ad.append(a0)
        if na>=2: ad.append(max(lo,min(hi,a0+random.randint(-5,5))))
    sx=[]
    if na==2:
        if random.random()<0.03: s=random.randint(0,1); sx=[s,s]
        else: s=random.randint(0,1); sx=[s,1-s]
    elif na==1: sx=[random.randint(0,1)]
    se=[]
    if ns>0:
        a0=random.randint(64,90); se.append(a0)
        if ns>=2: se.append(max(64,min(90,a0+random.randint(-5,5))))
    ssx=[]
    if ns==2: s=random.randint(0,1); ssx=[s,1-s]
    elif ns==1: ssx=[random.randint(0,1)]
    kids=[]
    if nc>0:
        pa=min(ad); klo=max(0,pa-45); khi=max(klo,min(17,pa-18))
        kids=[random.randint(klo,khi) for _ in range(nc)]
    h={"ad":list(zip(ad,sx)),"kids":kids,"se":list(zip(se,ssx))}
    hh.append(h)
    for a,s in h["ad"]+h["se"]: pers.append((a,s))
    for a in kids: pers.append((a,random.randint(0,1)))
N=len(pers)
deaths=sum(q(a,s) for a,s in pers)
def fage(a):
    if 25<=a<=37: return 1
    if 18<=a<=24 or 38<=a<=41: return 0.6
    if 42<=a<=44: return 0.2
    return 0
births=0
for h in hh:
    ad=h["ad"]; nk=len(h["kids"])
    if nk>=3: continue
    fk=[1,0.8,0.35][nk]
    if len(ad)==2:
        sxs=sorted(s for a,s in ad)
        if sxs==[1,1]: continue
        fc=0.35 if sxs==[0,0] else 1
        women=[a for a,s in ad if s==0]
        a=min(women)
    elif len(ad)==1:
        if ad[0][1]!=0: continue
        fc=0.10; a=ad[0][0]
    else: continue
    births+=0.14*fc*fage(a)*fk
print("structure tirée : %d personnes, %.0f %% de moins de 18 ans, %.0f %% de 64 ans et plus" % (N, 100*sum(1 for a,s in pers if a<18)/N, 100*sum(1 for a,s in pers if a>=64)/N))
print("taux bruts attendus la première année : natalité %.1f ‰, mortalité %.1f ‰ (sans place pleine ni effort)" % (1000*births/N, 1000*deaths/N))
