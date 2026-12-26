from lib import *
import lib
# cote droit : X=0 bord de route, +X vers les immeubles, Y avant 0..20. Hauteur trottoir 0
WH=(1,1,1)
def mur(x0,x1,y0,y1,z0,z1,c,m='mur',top=True,H=None):
    H=H or z1;q=lambda a,b,L,n:quad((*a,z0),(*b,z0),(*b,z1),(*a,z1),m,c,(0,z0/H,L/4,z1/H),n)
    nz=max(1,round((z1-z0)/1.2));ny=max(1,round((y1-y0)/1.3));nx=max(1,round((x1-x0)/2.5))
    q((x0,y1),(x0,y0),y1-y0,(ny,nz));q((x0,y0),(x1,y0),x1-x0,(nx,nz));q((x1,y1),(x0,y1),x1-x0,(nx,nz))
    if top:quad((x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1),'beton',(.8,.78,.75),(0,0,(x1-x0)/4,(y1-y0)/4),(2,3))
def fac(x,yc,z0,w,h,n,c=WH,d=.03,cadre=None):  # element de facade tourne vers -X
    quad((x-d,yc+w/2,z0),(x-d,yc-w/2,z0),(x-d,yc-w/2,z0+h),(x-d,yc+w/2,z0+h),'facade',c,atlas(n,4,4),(2,2))
    if cadre:
        for a in(-1,1):box((x-.05,yc+a*(w/2+.05),z0+h/2),(.12,.10,h+.1),'mat',cadre)
        box((x-.07,yc,z0+h+.06),(.18,w+.3,.10),'mat',cadre);box((x-.08,yc,z0-.05),(.2,w+.3,.08),'mat',cadre)
def pign(xa,xb,y,z0,h,n,s=.02):  # enseigne perpendiculaire, lisible des deux sens
    box(((xa+xb)/2,y,z0+h/2),(xb-xa+.06,.07,h+.06),'mat',(.25,.25,.26));u=atlas(n,2,8) if n<12 else ((n-12)/2+.002,.002,(n-12)/2+.498,.248)
    quad((xa,y-.04,z0),(xb,y-.04,z0),(xb,y-.04,z0+h),(xa,y-.04,z0+h),'enseignes',WH,u);quad((xb,y+.04,z0),(xa,y+.04,z0),(xa,y+.04,z0+h),(xb,y+.04,z0+h),'enseignes',WH,u)
def ens(x,yc,z0,w,h,n):
    box((x-.05,yc,z0+h/2),(.08,w+.08,h+.08),'mat',(.22,.22,.23));quad((x-.10,yc+w/2,z0),(x-.10,yc-w/2,z0),(x-.10,yc-w/2,z0+h),(x-.10,yc+w/2,z0+h),'enseignes',WH,atlas(n,2,8))
def tole(x0,x1,y0,y1,z0,z1,c=WH,ep=.04):  # pente le long de X
    L=math.hypot(x1-x0,z1-z0);W=y1-y0
    quad((x0,y1,z0),(x0,y0,z0),(x1,y0,z1),(x1,y1,z1),'tole',c,(0,0,W/2,L/2),(max(2,int(W/1.5)),2));quad((x0,y0,z0-ep),(x0,y1,z0-ep),(x1,y1,z1-ep),(x1,y0,z1-ep),'tole',tuple(v*.45 for v in c),(0,0,W/2,L/2),(2,1));box((x0,(y0+y1)/2,z0-.05),(.06,W,.10),'mat',(.30,.22,.16))
def base(dal=True):
    quad((-.5,0,.0),(16,0,.0),(16,20,.0),(-.5,20,.0),'terre',WH,(0,0,5.5,20/3),(9,10))
    for y in(0,10):box((1.15,y+5,.03),(.18,9.96,.16),'beton',(.95,.93,.9));box((1.75,y+5,.03),(.18,9.96,.16),'beton',(.95,.93,.9))
    quad((1.24,0,.01),(1.66,0,.01),(1.66,20,.01),(1.24,20,.01),'mat',(.10,.085,.07),(0,0,1,8),(1,8))
    if dal:
        for y in(3,8.2,13.5,17.6):box((1.45,y,.10),(.95,1.3,.07),'beton',(.9,.88,.85))
def poteau(y=0,x=.75):
    tube([(x,y,0),(x,y,7.6)],[.13,.085],'mat',(.42,.33,.26),8);box((x,y,7.1),(1.5,.08,.10),'mat',(.35,.28,.22));box((x,y,6.6),(1.0,.07,.08),'mat',(.35,.28,.22))
    for i,(dx,z) in enumerate(((-.65,7.2),(-.25,7.2),(.25,7.2),(.65,7.2),(-.4,6.7),(.4,6.7))):
        cyl((x+dx,y,z),.035,.12,'mat',(.75,.72,.66),'Z',6);tube([(x+dx,y,z+.06),(x+dx,y+5,z-.30),(x+dx,y+10,z-.42),(x+dx,y+15,z-.30),(x+dx,y+20,z+.06)],.012,'mat',(.06,.06,.06),3,1)
    tube([(x-.05,y,5.9),(x-.9,y,6.25),(x-1.7,y,6.2)],.035,'mat',(.45,.45,.45),6);box((x-1.85,y,6.17),(.55,.2,.10),'mat',(.55,.56,.58),bev=.03);box((x-1.85,y,6.11),(.42,.15,.03),'lampe',(1,.80,.52))
def parasol(x,y,c1,c2,h=2.25,r=1.25):
    tube([(x,y,0),(x,y,h+.1)],.025,'mat',(.7,.7,.7),6);n=10
    for k in range(n):
        a,b=2*math.pi*k/n,2*math.pi*(k+1)/n;P=lambda q,rr,z:(x+math.cos(q)*rr,y+math.sin(q)*rr,z);c=c1 if k%2 else c2
        mesh([P(a,r,h-.30),P(b,r,h-.30),P(b,r*.5,h+.0),P(a,r*.5,h+.0),(x,y,h+.13),P(a,r,h-.46),P(b,r,h-.46)],[(0,1,2,3),(3,2,4),(5,6,1,0)],'double',c,smooth=False)
def etal(x,y,n=10,w=1.7):
    for a in(-1,1):
        for b in(-1,1):box((x+a*.38,y+b*(w/2-.08),.36),(.06,.06,.72),'mat',(.40,.26,.15))
    box((x,y,.74),(.95,w,.06),'mat',(.45,.30,.18))
    for i in range(3):yy=y-w/2+(i+.5)*w/3;loft_t=quad((x-.42,yy+w/6-.03,.79),(x-.42,yy-w/6+.03,.79),(x+.38,yy-w/6+.03,1.04),(x+.38,yy+w/6-.03,1.04),'facade',WH,atlas(n,4,4,(i*.25,.1,i*.25+.25,.9)));box((x,yy,.82),(.86,w/3-.04,.10),'mat',(.5,.35,.2))
def caisses(x,y,h=3):
    for k in range(h):
        z=k*.32+.16;box((x,y,z),(.40,.52,.30),'mat',(.5,.1,.08))
        quad((x-.205,y+.26,z-.15),(x-.205,y-.26,z-.15),(x-.205,y-.26,z+.15),(x-.205,y+.26,z+.15),'facade',WH,atlas(9,4,4,((k%3)/3,(k%4)/4,(k%3+1)/3,(k%4+1)/4)));quad((x-.2,y-.265,z-.15),(x+.2,y-.265,z-.15),(x+.2,y-.265,z+.15),(x-.2,y-.265,z+.15),'facade',WH,atlas(9,4,4,((k%3)/3,(k%4)/4,(k%3+1)/3,(k%4+1)/4)))
def pneus(x,y,n):
    for k in range(n):o=tor((x+.02*(k%2),y,.11+k*.19),.23,.095,'mat',(.10,.10,.10),14,6);o.rotation_euler=(0,0,0)
    bpy.context.view_layer.update()
def palmier(x,y,h=7,s=0):
    r=random.Random(s);tx,ty=r.uniform(-.7,.3),r.uniform(-.6,.6);tube([(x,y,0),(x+tx*.35,y+ty*.35,h*.5),(x+tx,y+ty,h)],[.20,.14,.11],'mat',(.46,.37,.28),8,3);t=V((x+tx,y+ty,h))
    for k in range(13):
        a=k*2.4+r.random();L=r.uniform(2.5,3.1);el=r.uniform(-.1,.9);d=V((math.cos(a),math.sin(a),0));sd=V((-d.y,d.x,0));v=[];U=[];f=[]
        for i in range(5):
            q=i/4;p=t+d*(L*q*(1-.18*q))+V((0,0,L*(el*q-(.55+el*.75)*q*q)));w=.62
            for j,sg in enumerate((-1,0,1)):v.append(tuple(p+sd*sg*w-V((0,0,abs(sg)*.22))));U.append((.5+sg*.5,.02+q*.96))
        for i in range(4):
            for j in range(2):q=i*3+j;f.append((q,q+1,q+4,q+3))
        mesh(v,f,'palme',(1,1,1),[[U[i] for i in ff] for ff in f])
    for k in range(5):ball(t+V((math.cos(k*1.26)*.2,math.sin(k*1.26)*.2,-.15)),.12,'mat',(.45,.42,.12),6,5)
def arbre(x,y,h=5,R=2.4,s=0):
    r=random.Random(s);tube([(x,y,0),(x+.1,y,h*.4),(x,y+.1,h*.75)],[.26,.18,.12],'mat',(.33,.25,.19),8)
    for k in range(4):a=k*1.6;tube([(x+.05,y,h*.45),(x+math.cos(a)*R*.5,y+math.sin(a)*R*.5,h*.85)],[.10,.05],'mat',(.33,.25,.19),5)
    for k in range(26):
        u=V((r.gauss(0,1),r.gauss(0,1),r.gauss(.25,.8))).normalized();c=V((x,y,h))+V((u.x*R*.68,u.y*R*.68,u.z*R*.5));w=r.uniform(1.0,1.5);n=(u+V((r.uniform(-.5,.5),r.uniform(-.5,.5),r.uniform(-.2,.6)))).normalized();a=n.orthogonal().normalized();b=n.cross(a);q=.72+.5*max(0,u.z)
        mesh([tuple(c-a*w-b*w),tuple(c+a*w-b*w),tuple(c+a*w+b*w),tuple(c-a*w+b*w)],[(0,1,2,3)],'feuilles',(q,q,q*.9),[[(0,0),(1,0),(1,1),(0,1)]])
def balcon(x,y0,y1,z,c):
    box((x-.6,(y0+y1)/2,z),(1.25,y1-y0,.16),'beton',(.85,.83,.8));box((x-1.18,(y0+y1)/2,z+.95),(.06,y1-y0,.06),'mat',c)
    for k in range(int((y1-y0)/.45)+1):box((x-1.18,y0+.03+k*(y1-y0-.06)/int((y1-y0)/.45),z+.52),(.03,.03,.85),'mat',c)
    for y in(y0,y1):box((x-.6,y,z+.95),(1.2,.05,.05),'mat',c)
def linge(x,y0,y1,z):
    tube([(x,y0,z),(x,(y0+y1)/2,z-.08),(x,y1,z)],.008,'mat',(.8,.8,.8),3,2)
    for i,k in enumerate(((.95,.75,.15),(.15,.4,.7),(.85,.35,.25),(.85,.9,.8))):
        y=y0+.4+i*(y1-y0-.6)/4;quad((x,y+.25,z-.75),(x,y-.25,z-.75),(x,y-.25,z-.05),(x,y+.25,z-.05),'double',k)
def immeuble(x,y0,y1,et,c,rdc,ensg,cad=(.9,.88,.82),bal=True,toit='tole',prof=8,s=0):
    r=random.Random(s);H=3.3+et*3.0;mur(x,x+prof,y0,y1,0,H,c);n=max(1,int((y1-y0)/3.0));w=(y1-y0)/n
    for e in range(et+1):box((x-.03,(y0+y1)/2,3.3+e*3-.06),(.16,y1-y0+.1,.16),'beton',(.92,.9,.86))
    for i in range(n):
        yc=y0+w*(i+.5);k=rdc[i%len(rdc)];fac(x,yc,.08,w-.6,2.35,k,cadre=cad)
        for e in range(et):
            z=3.3+e*3
            if bal and i%2==(e+s)%2:fac(x,yc,z+.08,w-1.0,2.3,8,cadre=cad);balcon(x,yc-w/2+.15,yc+w/2-.15,z+.02,(.18,.20,.22));(linge(x-1.0,yc-w/2+.3,yc+w/2-.3,z+1.95) if r.random()<.6 else None)
            else:fac(x,yc,z+.95,w-1.5,1.35,r.choice([0,0,1]),cadre=cad);(box((x-.22,yc+w*.36,z+.7),(.40,.75,.52),'mat',(.86,.86,.84),bev=.03) if r.random()<.5 else None)
    if toit=='tole':tole(x-1.0,x+prof,y0-.25,y1+.25,H+.15,H+1.15,(.95,.95,.95))
    else:
        mur(x-.02,x+.18,y0,y1,H,H+.8,c,top=True);[cyl((x+3+i*2.2,(y0+y1)/2,H+.9),.62,1.5,'mat',(.10,.12,.14) if i else (.15,.32,.62),'Z',14,bev=.08) for i in range(2)]
        for i in range(4):tube([(x+.3,y0+.6+i*(y1-y0-1)/3.4,H),(x+.3,y0+.6+i*(y1-y0-1)/3.4,H+1.7)],.02,'mat',(.45,.25,.15),4)
    for i,q in enumerate(ensg):
        yc=y0+(y1-y0)*(i+.5)/len(ensg);ens(x-.02,yc,2.62,min(3.9,(y1-y0)/len(ensg)-.4),.62,q)
def auvent(x,y0,y1,z=2.5,p=1.7,c=WH):
    tole(x-p,x,y0,y1,z,z+.45,c)
    for y in(y0+.1,y1-.1):box((x-p+.08,y,z/2),(.07,.07,z),'mat',(.42,.30,.2))
def kiosque(x,y,n,c):  # call-box
    mur(x,x+1.8,y-1.1,y+1.1,0,2.2,c,'mur');fac(x,y,.95,1.6,1.05,7,cadre=c);box((x-.25,y,.92),(.5,2.0,.06),'mat',(.5,.35,.2));tole(x-.7,x+1.9,y-1.35,y+1.35,2.25,2.5,(.9,.9,.9));pign(x-.55,x+1.75,y-1.18,1.45,.58,n);ens(x-.02,y,2.02,2.1,.42,n)
def B0():
    lib.reset();base();immeuble(4.6,.4,9.2,2,(.93,.74,.42),[5,4,6],[9,3],s=1);immeuble(5.2,9.8,19.6,1,(.52,.72,.74),[3,5,4],[7,2],s=2,toit='plat')
    auvent(4.6,.6,5.2);pign(3.0,4.55,9.4,3.6,.62,9);pign(3.6,5.15,19.4,3.5,.62,7);etal(3.1,2.4,10);parasol(3.0,2.4,(.85,.12,.08),(.95,.93,.88));caisses(3.9,6.6,4);caisses(3.9,7.2,3);poteau()
    finish('bloc0',dist=2.2,rot=0,rays=22,coupe=2.5)
def B1():
    lib.reset();base();immeuble(5.0,.4,6.6,0,(.86,.46,.33),[14,5],[0],s=3);immeuble(4.8,7.2,19.5,3,(.90,.87,.78),[4,7,6,5],[10,11,1],s=4,toit='plat')
    auvent(5.0,.4,6.5,2.45,2.2,(.9,.55,.45));pign(2.6,5.0,.35,2.55,.70,0);pign(3.2,4.75,7.1,3.7,.62,10);pign(3.2,4.75,13.6,4.4,.62,11)
    for y in(1.6,3.4,5.2):
        box((3.2,y,.68),(.7,.9,.05),'mat',(.75,.12,.10));box((3.2,y,.34),(.08,.08,.66),'mat',(.7,.7,.7))
        for d in(-.62,.62):box((3.2,y+d,.42),(.42,.40,.05),'mat',(.85,.85,.82),bev=.01);box((3.2,y+d*1.3,.68),(.42,.04,.5),'mat',(.85,.85,.82));[box((3.2+a*.18,y+d+b*.16,.21),(.035,.035,.42),'mat',(.85,.85,.82)) for a in(-1,1) for b in(-1,1)]
    parasol(3.2,10.5,(.95,.72,.05),(.10,.35,.62));etal(3.3,10.5,10);arbre(2.9,18.4,5.6,2.2,5);poteau();finish('bloc1',dist=2.2,rot=0,rays=22,coupe=2.5)
def B2():
    lib.reset();base();kiosque(3.2,2.6,1,(.98,.80,.12));palmier(3.0,6.6,7.5,1);palmier(9,3.5,8.5,2)
    mur(6.0,6.2,0,7.6,0,2.3,(.80,.76,.68));quad((5.97,5.5,.7),(5.97,2.6,.7),(5.97,2.6,2.0),(5.97,5.5,2.0),'facade',WH,atlas(15,4,4),(2,1));immeuble(9,.6,7.2,1,(.75,.58,.45),[3],[],s=8,prof=6)
    immeuble(4.9,8.2,19.4,1,(.36,.60,.42),[4,5,8,5],[4,8],s=6);pign(3.2,4.85,8.1,3.5,.66,4);auvent(4.9,8.3,13.6);pneus(3.2,15.2,6);pneus(3.3,15.85,4);pneus(3.75,15.4,3);pign(2.6,3.9,16.4,.9,.45,8)
    for x in(2.62,3.88):box((x,16.4,.45),(.05,.05,.9),'mat',(.4,.3,.2))
    poteau();finish('bloc2',dist=2.2,rot=0,rays=22,coupe=2.5)
def B3():
    lib.reset();base();immeuble(4.7,.4,7.4,1,(.88,.80,.88),[7,4],[5],s=9,toit='plat');pign(3.0,4.65,.35,3.4,.66,5)
    for y,k in((9.3,(.55,.42,.32)),(12.6,(.42,.50,.55)),(15.9,(.62,.50,.30))):
        mur(4.4,7.4,y-1.45,y+1.45,0,2.5,k,'facade' if 0 else 'mur');fac(4.4,y,.1,2.4,2.1,{9.3:6,12.6:5,15.9:9}[y],cadre=(.4,.28,.18));auvent(4.4,y-1.5,y+1.5,2.3,1.6,(.9,.75,.65))
    quad((3.05,11.4,1.0),(3.05,9.8,1.0),(3.05,9.8,2.2),(3.05,11.4,2.2),'facade',WH,atlas(11,4,4));quad((3.4,8.2,.9),(4.3,8.2,.9),(4.3,8.2,2.2),(3.4,8.2,2.2),'facade',WH,atlas(12,4,4));quad((3.4,14.3,.9),(4.3,14.3,.9),(4.3,14.3,2.2),(3.4,14.3,2.2),'facade',WH,atlas(13,4,4))
    parasol(2.9,13.0,(.10,.45,.28),(.95,.9,.8));etal(3.0,13.0,10,1.9);parasol(2.9,16.6,(.85,.30,.08),(.95,.80,.20));etal(3.0,16.6,10,1.7);arbre(8.5,18.4,6.5,2.8,7)
    immeuble(9.5,8.5,19.5,3,(.80,.70,.55),[3],[],s=11,prof=5,bal=False,toit='plat');poteau();finish('bloc3',dist=2.2,rot=0,rays=22,coupe=2.5)
def B4():
    lib.reset();base();palmier(3.2,2.2,8,4);palmier(3.0,17.5,7,5);arbre(7.5,9.8,6.2,3.2,9);mur(5.6,5.8,0,20,0,2.1,(.93,.90,.82))
    for y in(3.2,16.8):quad((5.57,y+1.3,.6),(5.57,y-1.3,.6),(5.57,y-1.3,1.8),(5.57,y+1.3,1.8),'facade',WH,atlas(15,4,4),(2,1))
    fac(5.6,9.8,.0,3.2,2.3,2,cadre=(.8,.78,.7));immeuble(9.5,1,8.4,2,(.90,.62,.45),[3],[],s=13,prof=5);immeuble(9.2,11.5,19.4,1,(.60,.70,.80),[3],[],s=14,prof=5)
    for x in(2.6,6.4):tube([(x,12.2,0),(x,12.2,4.4)],.09,'mat',(.45,.45,.47),8)
    pign(2.2,6.8,12.15,4.3,2.3,12);kiosque(3.3,6.4,9,(.85,.2,.15));poteau();finish('bloc4',dist=2.2,rot=0,rays=22,coupe=2.5)

def fond(x,y0,y1,H,c):quad((x,y0,0),(x,y1,0),(x,y1,H),(x,y0,H),'mur',c,(0,0,(y1-y0)/4,1),(4,2))
def mince(nom,c,k,rdc,ensg,s):   # bloc peu profond, au bord des carrefours
    lib.reset();quad((-.5,0,0),(4.5,0,0),(4.5,20,0),(-.5,20,0),'terre',WH,(0,0,5/3,20/3),(3,8))
    for y in(0,10):box((1.15,y+5,.03),(.18,9.96,.16),'beton',(.95,.93,.9));box((1.75,y+5,.03),(.18,9.96,.16),'beton',(.95,.93,.9))
    quad((1.24,0,.01),(1.66,0,.01),(1.66,20,.01),(1.24,20,.01),'mat',(.10,.085,.07),(0,0,1,8),(1,8))
    immeuble(2.55,.3,9.8,k[0],c[0],rdc[:3],ensg[:2],bal=False,prof=1.9,toit='plat0',s=s);immeuble(2.6,10.1,19.7,k[1],c[1],rdc[3:],ensg[2:],bal=False,prof=1.85,toit='plat0',s=s+1)
    fond(4.46,.3,9.8,3.3+3*k[0],c[0]);fond(4.46,10.1,19.7,3.3+3*k[1],c[1]);poteau();finish(nom,dist=2.0,rot=0,rays=20,coupe=2.5)
def feu():
    lib.reset();tube([(0,0,0),(0,0,3.3)],.06,'mat',(.35,.36,.38),8);tube([(0,0,3.2),(-.6,0,3.55),(-2.6,0,3.6)],.045,'mat',(.35,.36,.38),6)
    for x,z in((-2.6,3.15),(0,2.35)):
        box((x,0,z),(.30,.22,.86),'mat',(.07,.07,.08),bev=.03)
        for i in range(3):cyl((x,-.115,z+.27-i*.27),.095,.03,'mat',[(.22,.03,.03),(.22,.14,.02),(.02,.16,.06)][i],seg=14)
    finish('feu',rot=0,dist=.4)
def gravats():
    lib.reset();r=random.Random(9)
    for k in range(16):
        a=r.uniform(0,6.28);d=r.uniform(.92,1.18);q=r.uniform(.025,.065);o=box((math.cos(a)*d*.8,math.sin(a)*d,q*.4),(q*2,q*1.6,q),'mat',[(.34,.32,.30),(.24,.23,.22),(.5,.36,.27)][k%3],(r.uniform(-.4,.4),r.uniform(-.4,.4),a))
    finish('gravats',rot=0,dist=.2)
def zoua():   # vendeur de carburant au bord de la route
    lib.reset()
    for a in(-1,1):
        for b in(-1,1):box((a*.42,b*.85,.36),(.06,.06,.72),'mat',(.40,.26,.15))
    box((0,0,.74),(1.0,1.9,.06),'mat',(.45,.30,.18));box((0,0,.32),(.9,1.75,.04),'mat',(.42,.28,.17));r=random.Random(2)
    for i in range(3):
        for j in range(7):
            x,y=-.32+i*.3,-.78+j*.26;k=(.93,.62,.08) if (i+j)%3 else (.80,.22,.10);loft_=tube([(x,y,.77),(x,y,1.0),(x,y,1.05),(x,y,1.12)],[.052,.052,.022,.018],'peinture',k,8,2);cyl((x,y,1.13),.022,.03,'mat',(.9,.9,.88),'Z',8)
    for j in range(3):box((0,-.55+j*.55,.52),(.34,.42,.36),'peinture',[(.10,.25,.60),(.80,.62,.08),(.75,.12,.08)][j],bev=.03)
    parasol(.1,0,(.90,.12,.08),(.98,.78,.10),2.35,1.35);tube([(-.75,1.15,0),(-.75,1.15,1.9)],.03,'mat',(.4,.3,.2),6)
    box((-.75,1.15,1.72),(.62,.05,.42),'mat',(.95,.93,.88))
    for s in(-1,1):
        q=lambda x,z:(-.75+x,1.15+s*.03,1.72+z)
        cyl(q(-.12,-.03),.085,.012,'peinture',(.85,.10,.06),'Y',14);box(q(.12,-.02),(.13,.012,.20),'peinture',(.85,.10,.06));box(q(.20,.05),(.02,.012,.14),'peinture',(.85,.10,.06))
    finish('zoua',rot=0,dist=1.2)
import sys
F={'z':zoua,'0':B0,'1':B1,'2':B2,'3':B3,'4':B4,'m':lambda:(mince('mince0',((.93,.70,.45),(.55,.70,.62)),(1,2),[4,5,3,7,6,4],[7,1,11,8],21),mince('mince1',((.85,.84,.78),(.80,.45,.36)),(2,1),[5,4,14,5,3,4],[5,10,0,4],33),feu(),gravats())}
for k in sys.argv[1]:F[k]()
