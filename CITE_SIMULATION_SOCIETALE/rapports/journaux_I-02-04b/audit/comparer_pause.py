# Compare les états écrits par sonde_pause.gd (user://pause/<étiquette>.json).
# python3 comparer_pause.py <étiquette> [<autre étiquette>] ; dossier : variable PAUSE_DIR.
import json,sys,re,os
U = os.environ.get("PAUSE_DIR", os.path.expanduser("~/.local/share/godot/app_userdata/CITE/pause/"))
if not U.endswith("/"): U += "/"
def load(n): return json.load(open(U+n+".json"))
def walk(x,y,p,out):
    if type(x)!=type(y): out.append("TYPE "+p); return
    if isinstance(x,dict):
        for k in sorted(set(x)|set(y)):
            if k not in x or k not in y: out.append("CLE "+p+"/"+k); continue
            walk(x[k],y[k],p+"/"+k,out)
    elif isinstance(x,list):
        if len(x)!=len(y): out.append("LEN %s %d %d"%(p,len(x),len(y)))
        for i,(u,v) in enumerate(zip(x,y)): walk(u,v,p+"[%d]"%i,out)
    elif x!=y: out.append("VAL %s %s | %s"%(p,str(x)[:50],str(y)[:50]))
def cmp(A,B,titre):
    print("==",titre)
    for j,(a,b) in enumerate(zip(A,B)):
        out=[]; walk(a,b,"",out)
        grp={}
        for l in out:
            k=re.sub(r"\[\d+\]","[]",l.split()[1]); grp.setdefault(k,[]).append(l)
        print(" jour +%d : %d écarts, %d chemins"%(j,len(out),len(grp)))
        for k,v in sorted(grp.items())[:25]: print("   %4d %s   ex: %s"%(len(v),k,v[0][:140]))
x=load(sys.argv[1])
cmp(x[0],x[1],sys.argv[1]+" passe 1 / passe 2 (même processus)")
if len(sys.argv)>2:
    y=load(sys.argv[2])
    cmp(x[0],y[0],"passe 1 de %s / passe 1 de %s (processus neufs)"%(sys.argv[1],sys.argv[2]))
