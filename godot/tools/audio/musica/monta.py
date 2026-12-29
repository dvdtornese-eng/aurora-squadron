"""Dagli originali (brani.py) agli Ogg del gioco: trova la griglia delle battute, sceglie il giro che si richiude meglio, lo cuce, lo porta
alla sonorità giusta e scrive musica.json. Uso: monta.py [brano...]"""
import os
LAVORO=os.environ.get('AURORA_AUDIO','/tmp/aurora-audio')  # cartella di lavoro: registrazioni, modelli, prove
PROGETTO=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../..'))  # radice del progetto Godot
import json,math,os,sys,subprocess,numpy as np,soundfile as sf,librosa,pyloudnorm
from scipy import signal
from pedalboard import Pedalboard,HighpassFilter,Limiter,time_stretch
import brani
SR=44100; D=os.environ.get('MUSICA',PROGETTO+'/assets/audio/musica')
VOL={'teatro':-16.5,'boss':-15.5,'menu':-18.,'hangar':-19.,'finale':-17.,'vittoria':-15.5,'sconfitta':-19.,'allarme':-15.5}
DURATA={'allarme':10.,'vittoria':7.2,'sconfitta':14.5}  # al massimo: poi sfuma
MINIMO,MASSIMO=36.,58.  # secondi di un giro: più lunghi pesano troppo sul telefono
Q=2
PASSO=128; SA=22050  # griglia di analisi: 5,8 ms

def leggi(nome):
    """Il brano a 44,1 kHz, alla velocità di brani.py e nel solo tratto che brani.py permette di usare."""
    x,sr=sf.read(brani.sorgente(nome),always_2d=True,dtype='float32'); v=brani.voce(nome); x=x if x.shape[1]==2 else x[:,[0,0]]; m=math.gcd(SR,sr)
    x=signal.resample_poly(x,SR//m,sr//m,axis=0).astype('float32')
    if 'svelto' in v: x=time_stretch(x.T,SR,stretch_factor=v['svelto'],high_quality=True).T   # più veloce, stesso tono
    return x[int(v.get('da',0)*SR):int(v['a']*SR) if 'a' in v else None]
def picco(x): return 20*np.log10(np.abs(signal.resample_poly(x,4,1,axis=0)).max()+1e-9)
def lufs(x): return pyloudnorm.Meter(SR).integrated_loudness(np.concatenate([x,x[:SR]]) if len(x)<SR*3 else x)

# ---- la griglia ----
def attacchi(x):
    y=librosa.resample(x.mean(1),orig_sr=SR,target_sr=SA); return librosa.onset.onset_strength(y=y,sr=SA,hop_length=PASSO,n_fft=1024),y
def griglia(o,bpm):
    """Tempo vero (può scostarsi di un soffio da quello dichiarato) e istante del primo battito."""
    t=np.arange(len(o))*PASSO/SA; o=o-o.mean(); f=bpm/60*np.linspace(.97,1.03,2401)
    forza=sum(np.abs(np.exp(-2j*np.pi*k*f[:,None]*t[None,::1])@o)*p for k,p in((1,1.),(2,1.),(4,.7)))
    b=f[int(np.argmax(forza))]; fase=[(o*np.cos(2*np.pi*b*(t-q))).sum()+(o*np.cos(4*np.pi*b*(t-q))).sum()*.5 for q in np.linspace(0,1/b,64,endpoint=False)]
    return b*60,float(np.linspace(0,1/b,64,endpoint=False)[int(np.argmax(fase))])
def tratti(y,bpm,q0,n=2):
    """Accordi e timbro di ogni mezzo battito, per confrontare i punti del brano."""
    p=60/bpm/n; C=librosa.feature.chroma_cqt(y=y,sr=SA,hop_length=512); M=librosa.power_to_db(librosa.feature.melspectrogram(y=y,sr=SA,hop_length=512,n_mels=40),ref=1.)
    k=int((len(y)/SA-q0)/p); e=[(int((q0+i*p)*SA/512),int((q0+(i+1)*p)*SA/512)+1) for i in range(k)]
    c=np.array([C[:,a:b].mean(1) for a,b in e]); m=np.array([M[:,a:b].mean(1) for a,b in e]); c/=np.linalg.norm(c,axis=1,keepdims=True)+1e-9
    return c,m
def accosta(o,s,N,battito):
    """La fine del giro si sposta di qualche millesimo finché gli attacchi cadono dove cadono all'inizio. Il voto dice quanto il ritmo prima e
    dopo la giuntura è lo stesso. Fra una sezione e l'altra può esserci un battito in più o in meno: si prova anche uno in più o in meno,
    ma vince soltanto se è nettamente meglio delle battute intere."""
    p=PASSO/SA; t=np.arange(-2/p,4/p,.1); q=np.arange(len(o)); u=np.interp(s/p+t,q,o); K=np.concatenate([(j*battito+np.arange(-.03,.03,.2*p))/p for j in(0,-1,1)])
    voti=[np.corrcoef(u,np.interp((s+N)/p+k+t,q,o))[0,1] for k in K]; m=int(np.argmax(np.array(voti)-.12*(np.abs(K*p)>battito/2)))
    return (N+K[m]*p if voti[m]>.4 else N),float(voti[m])
def giro(x,bpm):
    """Inizio (secondi), battute, tempo e voto del giro che si richiude meglio. Una giuntura non si sente in due casi: quello che viene dopo
    la fine somiglia all'inizio (e viceversa), oppure inizio e fine cadono tutti e due dove il brano cambia sezione da solo. In più il ritmo di
    batteria deve proseguire uguale, e a pari cucitura vince il tratto più pieno e più lungo."""
    o,y=attacchi(x); b,q0=griglia(o,bpm); c,m=tratti(y,b,q0); bat=8; liv=m.mean(1); pieno=liv>np.median(liv)-9
    fine=np.where(pieno)[0][-1]-2   # il finale che sfuma non entra
    basso=m[:,:6].mean(1); prim=int(np.argmax([basso[i::bat][:len(basso)//bat].mean()+4*np.mean(1-(c[bat+i::bat][:len(c)//bat-1]*c[bat+i-1::bat][:len(c)//bat-1]).sum(1)) for i in range(0,bat,2)]))*2
    f=np.concatenate([c,(m-m.mean(0))/25],1); svolta=np.array([np.linalg.norm(f[i:i+4*bat].mean(0)-f[max(0,i-4*bat):i].mean(0)) if 0<i<len(f)-bat else 0 for i in range(len(f))]); svolta/=svolta.max()
    meglio=None; giri=[g for g in range(8,80,4) if MINIMO<=g*240/b<=MASSIMO]; forte=np.percentile(np.convolve(liv,np.ones(8*bat)/8/bat,'valid'),90)
    for g in giri:
        for a in range(prim+bat,len(c)-g*bat,bat):
            z=a+g*bat; w=2*bat
            if z+4>fine: break
            d=min(w,fine-z); dopo=(c[a:a+d]*c[z:z+d]).sum(1).mean()-np.abs(m[a:a+d]-m[z:z+d]).mean()/25
            prima=(c[a-bat:a]*c[z-bat:z]).sum(1).mean()-np.abs(m[a-bat:a]-m[z-bat:z]).mean()/25
            corpo=np.mean(pieno[a:z]); v=max(dopo+prima*.6,.7+.8*min(svolta[a],svolta[z]))+corpo*.5+g*240/b/MASSIMO*1.5+(liv[a:z].mean()-forte)*.15
            N,ritmo=accosta(o,q0+a*30/b,g*240/b,60/b); v+=min(.75,ritmo)*2-.5*(abs(N-g*240/b)>30/b)   # meglio un giro di battute intere
            if meglio is None or v>meglio[0]: meglio=(v,a,g)
    if meglio is None: raise ValueError('nessun giro')
    v,a,g=meglio; return q0+a*30/b,g,b,v,o
def anello(x,s,N,sfuma):
    """Taglia N campioni da s e scioglie la fine in quello che precede l'inizio: il punto di giunzione resta quello suonato."""
    c=x[s:s+N].copy(); t=(np.arange(sfuma)/sfuma)[:,None]*np.pi/2; pre=x[s-sfuma:s]; r=np.corrcoef(pre.mean(1),c[-sfuma:].mean(1))[0,1]
    k=2 if r>.5 else 1   # due onde uguali si sommano, due diverse no
    c[-sfuma:]=c[-sfuma:]*np.cos(t)**k+pre*np.sin(t)**k; return c.astype('float32'),float(r)
# ---- finitura ----
def finitura(x,v,ciclo):
    k=len(x); n=min(k,SR*4); y=np.concatenate([x[-n:],x,x[:n]]) if ciclo else x
    b=Pedalboard([HighpassFilter(28)])(y.T.astype('float32'),SR); y=b.T
    for _ in range(3):
        z=y[n:n+k] if ciclo else y; g=v-lufs(z); y=y*10**(g/20)
        if picco(y)>-1.2: y=Pedalboard([Limiter(threshold_db=-2.0,release_ms=120)])(y.T.astype('float32'),SR).T; m=picco(y); y=y*10**(min(0,-1.2-m)/20)
    return y[n:n+k] if ciclo else y
def brano(nome,dettagli=True):
    """Il brano finito e la sua voce in musica.json."""
    x=leggi(nome); bpm=brani.voce(nome)['bpm']; v=VOL[nome.split('_')[0]]
    if nome in brani.UNA_VOLTA:
        a=np.abs(x).max(1); m=np.where(a>.01)[0]; y=x[max(0,m[0]-64):m[-1]+1][:int(DURATA[nome]*SR)].copy(); q=min(len(y)//4,int(.8*SR)); y[-q:]*=(np.cos(np.arange(q)/q*np.pi/2)**2)[:,None]
        y=finitura(y,v,False).astype('float32'); y[:64]*=np.linspace(0,1,64)[:,None]; d=len(y)/SR; nota='una volta'
        voce=dict(bpm=bpm,battute=round(d*bpm/240,3),strati=['base'],ciclo=False,durata=round(d,6))
    else:
        s,g,b,voto,o=giro(x,bpm); N,spicca=accosta(o,s,g*240/b,60/b); g=round(N*b/60)/4; y,r=anello(x,int(round(s*SR)),int(round(N*SR)),int(30/b*SR)); y=finitura(y,v,True).astype('float32'); d=len(y)/SR
        nota=f'tempo {b:.2f} (dichiarato {bpm}) giro da {s:.1f} s, {g:g} battute, voto {voto:.2f}, attacchi {spicca:.2f}, onda {r:.2f}'
        voce=dict(bpm=round(g*240/d,3),battute=int(g) if g%1==0 else g,strati=['base'],ciclo=True,durata=round(d,6))
        if nome.startswith('teatro'): voce['calma']=True   # il gioco la vela finché non ci sono nemici
    if dettagli: print(f'{nome:14s} {d:5.1f} s LUFS {lufs(y):.1f} picco {picco(y):.1f} | {nota}',flush=True)
    return y,voce
def scrivi(nome,x):
    w=f'/tmp/{nome}.wav'; o=f'{D}/{nome}.ogg'; sf.write(w,x,SR,subtype='PCM_24'); subprocess.run(['ffmpeg','-v','error','-y','-i',w,'-map_metadata','-1','-fflags','+bitexact','-c:a','libvorbis','-q:a',str(Q),o],check=True); os.remove(w)
    i=sf.info(o); assert i.frames==len(x),(nome,i.frames,len(x)); return os.path.getsize(o)/1e6
def fai(nome):
    y,voce=brano(nome); return nome,voce,scrivi(f'{nome}_base',y)
def indice(D,nuovi):
    F=D+'/musica.json'; M=json.load(open(F)) if os.path.exists(F) else {}; M.update(nuovi); json.dump({k:M[k] for k in brani.NOMI if k in M},open(F,'w'),indent='\t',ensure_ascii=False)
if __name__=='__main__':
    from concurrent.futures import ProcessPoolExecutor as PP
    os.makedirs(D,exist_ok=True); L=[n for n in brani.NOMI if (not sys.argv[1:] or n in sys.argv[1:]) and os.path.exists(brani.sorgente(n))]
    with PP(int(os.environ.get('FILI',4))) as ex: R=list(ex.map(fai,L))
    indice(D,{n:v for n,v,_ in R}); print(round(sum(m for *_,m in R),1),'MB')
