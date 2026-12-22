"""Strato "ritmo": percussioni orchestrali da registrazioni CC0 (VSCO 2 Community Edition), sulla stessa griglia della musica.
Un colpo = un campione vero, scelto per forza e alternanza; poi sala (riverbero a convoluzione) e compressione leggera."""
import os
LAVORO=os.environ.get('AURORA_AUDIO','/tmp/aurora-audio')  # cartella di lavoro: registrazioni, modelli, prove
import os,re,glob,random,functools,numpy as np,soundfile as sf
from scipy import signal
from componi import T,acc
V=LAVORO+'/src/vsco/y/VSCO-2-CE-SFZ/Percussion/'; SR=44100
@functools.lru_cache(None)
def leggi(f):
    x,sr=sf.read(f,always_2d=True,dtype='float32'); x=x if x.shape[1]==2 else np.repeat(x,2,1)
    if sr!=SR: x=signal.resample_poly(x,SR,sr,axis=0).astype('float32')
    m=np.abs(x).max(1); i=int(np.argmax(m>.08*m.max())); x=x[max(0,i-20):][:SR*5].copy(); x[-2000:]*=np.linspace(1,0,2000)[:,None]
    return x/np.abs(x).max()
def giri(pre): # {forza: [file...]}
    d={}
    for f in sorted(glob.glob(V+pre)):
        m=re.search(r'_v(\d+)',f); d.setdefault(int(m[1]) if m else 1,[]).append(f)
    return [d[k] for k in sorted(d)]
KIT=dict(cassa=giri('BDrumNewhit_v*'),rull=giri('Snare2-HitSN_v*'),tamb=giri('Snare2-HitNS_v*'),tumba=giri('Tumba-HitN_v*'),conga=giri('Conga-HitN_v*'),quinto=giri('Quinto-HitN_v*'),
 loghi=giri('LogDrumHi_MedM_v*'),loglo=giri('LogDrumLo_MedM_v*'),incud=giri('Anvil_Hit1_v*'),piatto=[[V+'cymbal-crash1_%s_rr%d.wav'%(d,r) for r in(1,2)] for d in('pp','mp','mf','ff')],
 cresc=[glob.glob(V+'susCymb1-cresc-Short*')],gong=[[V+'gongHit_%s.wav'%d] for d in('p','mf','f')])
assert all(all(map(len,g)) and g for g in KIT.values()),{k:len(v) for k,v in KIT.items()}
TIMP=[(42,'Timpani1'),(46,'Timpani2'),(49,'Timpani3'),(52,'Timpani4'),(54,'Timpani5')]
@functools.lru_cache(None)
def timpano(n,v,rr):
    k,nome=min(TIMP,key=lambda t:abs(t[0]-n)); fs=sorted(glob.glob(V+f'Timpani/{nome}_Hit_v*')); d={}
    for f in fs: d.setdefault(int(re.search(r'_v(\d+)',f)[1]),[]).append(f)
    l=[d[q] for q in sorted(d)][min(len(d)-1,int(v*len(d)))]; x=leggi(l[rr%len(l)]); r=2**((n-k)/12)
    if abs(r-1)<1e-3: return x
    t=np.arange(int(len(x)/r)-1)*r; i=t.astype(int); f=(t-i)[:,None]; return x[i]*(1-f)+x[np.minimum(i+1,len(x)-1)]*f
G=dict(cassa=1.0,rull=.34,tamb=.42,tumba=.55,conga=.42,quinto=.36,loghi=.36,loglo=.5,incud=.2,piatto=.3,cresc=.22,gong=.4,timp=.6)
PAN=dict(cassa=.0,rull=-.15,tamb=.2,tumba=.3,conga=-.35,quinto=.45,loghi=.5,loglo=-.45,incud=.35,piatto=-.25,cresc=.25,gong=0,timp=-.1)
# figure in sedicesimi: strumento -> [(passo, forza)]
FIG={
'marcia':dict(cassa=[(0,.9),(8,.75)],timp=[(0,.7),(8,.55)],rull=[(4,.7),(6,.3),(7,.35),(10,.3),(12,.75),(14,.35),(15,.4)],tumba=[(2,.4),(10,.45),(11,.35)]),
'galoppo':dict(cassa=[(0,.95),(6,.6),(8,.8),(14,.6)],timp=[(0,.7),(6,.5),(8,.6)],rull=[(4,.75),(7,.35),(12,.8),(15,.45)],tumba=[(3,.45),(11,.45)],conga=[(2,.35),(10,.4)]),
'tribale':dict(cassa=[(0,.95),(6,.7),(10,.6)],tumba=[(0,.6),(3,.55),(6,.6),(8,.5),(11,.55),(14,.6)],conga=[(2,.5),(4,.35),(7,.5),(10,.45),(13,.4)],quinto=[(5,.4),(12,.55),(15,.45)],loghi=[(4,.55),(9,.4),(12,.5)],loglo=[(0,.6),(7,.5),(8,.45)]),
'gelo':dict(cassa=[(0,.95),(10,.6)],timp=[(0,.75),(10,.5)],incud=[(4,.35),(12,.45)],tamb=[(6,.4),(7,.3),(14,.45),(15,.35)]),
'notte':dict(cassa=[(0,1.),(3,.5),(8,.8)],timp=[(0,.8),(12,.45)],tamb=[(4,.5),(12,.6)],conga=[(2,.3),(6,.35),(10,.3),(14,.4)],loglo=[(7,.4),(15,.4)])}
def sala(rt=1.9,seme=7):
    n=int(SR*rt*1.2); g=np.random.default_rng(seme); t=np.arange(n)/SR; h=g.standard_normal((n,2))*(10**(-3*t/rt))[:,None]
    b,a=signal.butter(1,3800/(SR/2)); h=signal.lfilter(b,a,h,axis=0); b,a=signal.butter(2,90/(SR/2),'high'); h=signal.lfilter(b,a,h,axis=0); h[:int(.018*SR)]=0; return h/np.sqrt((h**2).sum(0))
def rendi(tema,bpm,battute,figura,trasp=0,seme=1,forma=None):
    """Restituisce (campioni,2) lungo esattamente `battute`; la coda dell'ultima battuta rientra all'inizio (ciclo perfetto)."""
    R=random.Random(seme); N=round(battute*240/bpm*SR); C=SR*7; y=np.zeros((N+C,2),'float32'); pas=15/bpm; A={p:acc(T[tema][p]) for p in 'AB'}; F=FIG[figura]; rr={}
    def colpo(k,s,v,nota=None):
        rr[k]=rr.get(k,0)+1; v=min(1,max(.05,v*R.uniform(.9,1.06))); i=max(0,round((s*pas+R.uniform(-.004,.006))*SR))
        if k=='timp': x=timpano(nota,v*.999,rr[k])
        else: g=KIT[k]; l=g[min(len(g)-1,int(v*len(g)))]; x=leggi(l[rr[k]%len(l)])
        a=G[k]*v**1.5; p=(PAN[k]+1)*np.pi/4; n=min(len(x),len(y)-i); y[i:i+n]+=x[:n]*np.array([np.cos(p),np.sin(p)],'float32')*1.414*a
    parti=[(p,b,nb) for p,nb,_ in forma for b in range(nb)]
    for bar,(p,b,nb) in enumerate(parti):
        r=(A[p][b%8][0]+trasp)%12; n0=36+r+(12 if r<5 else 0); B=bar*16; fine=b==nb-1
        for k,e in F.items():
            for s,v in e:
                if fine and s>=8 and k in('rull','tamb','tumba','conga'): continue
                if v<.45 and R.random()<.18: continue
                colpo(k,B+s,v,n0+(7 if k=='timp' and s>8 and n0+7<57 else 0))
        if b==0: colpo('piatto',B,.75 if bar else .6)
        if fine: # rullata verso la sezione dopo
            giro=['tumba','tumba','conga','quinto'] if figura=='tribale' else ['tamb','tumba','rull','rull']
            for i in range(8): colpo(giro[i//2],B+8+i,.35+.07*i)
            for i in range(4): colpo('timp',B+12+i,.4+.1*i,n0)
            colpo('cresc',B+8,.5)
    h=sala(); w=signal.fftconvolve(y,h,axes=0)[:len(y)]; y=y+w*.38
    z=y[:N].copy(); z[:C]+=y[N:N+C]
    # compressione morbida ad anello, cosi' il ciclo non ha salti
    e=np.sqrt(signal.sosfiltfilt(signal.butter(1,12/(SR/2),output='sos'),np.tile((z**2).mean(1),3))[N:2*N].clip(1e-9)); t=np.percentile(e,70); g=np.where(e>t,(t/e)**.35,1); z*=g[:,None]
    return (z/np.abs(z).max()*.7).astype('float32')
if __name__=='__main__':
    import time; t=time.time(); z=rendi('sky',132,40,'marcia',forma=[('A',8,1),('B',8,2),('A',8,3),('B',8,3),('A',8,2)]); sf.write(LAVORO+'/gen/rit_prova.wav',z,SR); print(z.shape,round(time.time()-t,1),'s')
