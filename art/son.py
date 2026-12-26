# Sons fabriques : moteurs (impulsions d'echappement + resonances), pluie, tonnerre, vent, pneu, trou.
import numpy as np, wave
from scipy.signal import lfilter,butter,sosfilt
S=32000;O='../jeu/son/'
def w(n,x,p=.85):
    x=x-x.mean();x=x/np.abs(x).max()*p;f=wave.open(O+n,'wb');f.setnchannels(1);f.setsampwidth(2);f.setframerate(S);f.writeframes((x*32767).astype('<i2').tobytes());f.close()
r=np.random.default_rng(4)
bp=lambda x,a,b:sosfilt(butter(2,[a,b],'band',fs=S,output='sos'),x)
lpf=lambda x,a:sosfilt(butter(2,a,'low',fs=S,output='sos'),x)
def moteur(rpm,cyl,tubes,rugueux,meca,dur=1.6,charge=1.):
    cyc=120/rpm;n=int(round(dur/cyc));n=max(n,4);N=int(round(n*cyc*S));t0=[]
    ordre=np.arange(cyl)/cyl
    if cyl==2:ordre=np.array([0,.375])      # bicylindre cale a 270 degres
    x=np.zeros(N*3)
    for k in range(n*3):
        for o in ordre:
            p=(k+o)*cyc*S;a=1+rugueux*r.standard_normal();L=int(S*min(.012,cyc*.35));tt=np.arange(L)/L;e=a*(np.sin(np.pi*tt)**.6*np.exp(-3.2*tt)-.35*np.exp(-((tt-.55)/.18)**2))
            i=int(p)
            if i+L<len(x):x[i:i+L]+=e+.22*a*r.standard_normal(L)*np.exp(-4*tt)
    y=np.zeros_like(x)
    for L,g in tubes:                       # echappement : peigne avec retour amorti
        d=int(S*2*L/500);b=np.zeros(d+2);b[0]=1;a_=np.zeros(d+2);a_[0]=1;a_[d]=g*.6;a_[d+1]=g*.4;y+=lfilter(b,a_,x)
    y=np.tanh(y/np.abs(y).max()*(2.6 if charge>.5 else 1.1));y=lpf(y,(5200 if charge>.5 else 1900));m=bp(r.standard_normal(len(x)),1800,6500)*(.5+.5*np.sin(2*np.pi*np.arange(len(x))/(cyc*S/(2*cyl)))**2)
    y=y+meca*m;y=y[N:2*N+800];f=np.linspace(0,1,800);z=y[:N].copy();z[:800]=y[:800]*f+y[N:N+800]*(1-f);return z
T={'mono':(1,[(.95,.62),(.36,.45)],.10,.05,[1600,3600,6200,8600]),'scoot':(1,[(.55,.5),(.22,.4)],.05,.09,[1800,4000,6500,8800]),'twin':(2,[(.8,.6),(.3,.42)],.07,.05,[1500,3800,6800,9800]),'four':(4,[(.7,.66),(.26,.5),(.12,.3)],.035,.035,[1600,4600,8600,13000])}
for n,(c,t,ru,me,rp) in T.items():
    for i,q in enumerate(rp):w(f'm_{n}_{i}.wav',moteur(q,c,t,ru,me))
    w(f'm_{n}_off.wav',moteur(rp[1],c,t,ru*2.2,me*1.3,charge=0))
def boucle(x,L,f=6000):
    y=x[:L].copy();k=np.linspace(0,1,f);y[:f]=x[:f]*np.sqrt(k)+x[L:L+f]*np.sqrt(1-k);return y
N=S*6;p=r.standard_normal(N+9000);pl=bp(p,900,9000)*.55+bp(p,250,900)*.25
for _ in range(1500):
    i=r.integers(0,N+8000);L=int(r.integers(60,260));tt=np.arange(L)/S;f=r.uniform(1400,5200);pl[i:i+L]+=(r.uniform(.2,1.4)*np.sin(2*np.pi*f*tt)*np.exp(-tt*600))[:len(pl)-i]
w('pluie.wav',boucle(pl,N),.6)
N=S*4;v=lpf(r.standard_normal(N+9000),700)*1.;v*=1+.25*np.sin(2*np.pi*np.arange(len(v))/N*3);w('vent.wav',boucle(v,N),.7)
N=S*2;k=bp(r.standard_normal(N+9000),700,2600);tt=np.arange(len(k))/S;k=k*.6+np.sign(np.sin(2*np.pi*880*tt+6*lpf(r.standard_normal(len(k)),30)*20))*.12;w('pneu.wav',boucle(k,N),.6)
tt=np.arange(int(S*4.5))/S;th=lpf(r.standard_normal(len(tt)),170)*(np.exp(-tt*1.1)+.7*np.exp(-((tt-.9)/.35)**2)+.5*np.exp(-((tt-2)/.5)**2))+.25*lpf(r.standard_normal(len(tt)),1500)*np.exp(-tt*9);w('tonnerre.wav',th*np.minimum(1,tt*60))
tt=np.arange(int(S*.45))/S;w('trou.wav',np.sin(2*np.pi*(95-90*tt)*tt)*np.exp(-tt*13)+.5*lpf(r.standard_normal(len(tt)),900)*np.exp(-tt*22)+.18*np.sin(2*np.pi*640*tt)*np.exp(-tt*26))
tt=np.arange(int(S*.7))/S;w('eclab.wav',bp(r.standard_normal(len(tt)),500,6000)*np.exp(-tt*6)*np.minimum(1,tt*50))
tt=np.arange(int(S*.35))/S;w('passe.wav',lpf(r.standard_normal(len(tt)),3000)*np.sin(np.pi*tt/.35)**2)
tt=np.arange(int(S*.12))/S;w('rapport.wav',(bp(r.standard_normal(len(tt)),900,5000)+.6*np.sin(2*np.pi*180*tt))*np.exp(-tt*55),.6)
tt=np.arange(int(S*3))/S;g=np.zeros(len(tt))
for i in np.cumsum(r.uniform(.05,.13,24)):
    a=int(i*S);L=int(S*.09);q=np.arange(L)/S;g[a:a+L]+=np.sin(2*np.pi*(r.uniform(420,900)+900*q)*q)*np.exp(-q*38)*r.uniform(.5,1)
w('plein.wav',g+.1*bp(r.standard_normal(len(tt)),600,3000)*(tt<2.6),.7)
