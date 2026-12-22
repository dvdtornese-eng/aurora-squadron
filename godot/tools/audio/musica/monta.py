"""Dai FLAC generati agli Ogg del gioco: allinea alla griglia, chiude il ciclo, porta alla sonorita' giusta, esporta e scrive musica.json.
Uso: monta.py [brano...]"""
import os
LAVORO=os.environ.get('AURORA_AUDIO','/tmp/aurora-audio')  # cartella di lavoro: registrazioni, modelli, prove
PROGETTO=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../..'))  # radice del progetto Godot
import json,os,sys,subprocess,numpy as np,soundfile as sf,librosa,pyloudnorm
from scipy import signal
from pedalboard import Pedalboard,HighpassFilter,Limiter
SR=44100; D=os.environ.get('MUSICA',PROGETTO+'/assets/audio/musica'); os.makedirs(D,exist_ok=True)
VOL={'base_t':-18.,'eroico':-16.,'ritmo':-20.,'boss':-15.5,'menu':-18.,'hangar':-19.,'finale':-17.,'vittoria':-15.5,'sconfitta':-19.,'allarme':-15.5}
UNA_VOLTA=('vittoria','sconfitta','allarme')  # senza ciclo
FIG={2:'tribale',4:'gelo',5:'galoppo',7:'galoppo',8:'galoppo',9:'notte',10:'tribale',11:'galoppo'}
def onde(x,sr=22050,h=64):
    y=librosa.resample(x.mean(1),orig_sr=SR,target_sr=sr); return librosa.onset.onset_strength(y=y,sr=sr,hop_length=h,n_fft=1024),h/sr
def sfasamento(x,g):
    """Ritardo dell'esecuzione sulla guida (secondi) e quanto il picco spicca. L'esecuzione parte dalla guida: oltre 50 ms non e' un ritardo vero."""
    a,p=onde(x); b,_=onde(g); n=min(len(a),len(b)); a=a[:n]-a[:n].mean(); b=b[:n]-b[:n].mean(); c=signal.fftconvolve(a,b[::-1])/(np.linalg.norm(a)*np.linalg.norm(b)); m=n-1; w=int(.05/p); s=c[m-w:m+w+1]; i=int(np.argmax(s)); return (i-w)*p,float(s[i]-np.median(s))
def picco(x): return 20*np.log10(np.abs(signal.resample_poly(x,4,1,axis=0)).max()+1e-9)
def lufs(x): return pyloudnorm.Meter(SR).integrated_loudness(np.concatenate([x,x[:SR]]) if len(x)<SR*3 else x)
def finitura(x,v,ciclo):
    k=len(x); n=min(k,SR*4); y=np.concatenate([x[-n:],x,x[:n]]) if ciclo else x
    b=Pedalboard([HighpassFilter(28)])(y.T.astype('float32'),SR); y=b.T
    for _ in range(3):
        z=y[n:n+k] if ciclo else y; g=v-lufs(z); y=y*10**(g/20)
        if picco(y)>-1.2: y=Pedalboard([Limiter(threshold_db=-2.0,release_ms=120)])(y.T.astype('float32'),SR).T; m=picco(y); y=y*10**(min(0,-1.2-m)/20)
    return y[n:n+k] if ciclo else y
def liv(x): return 10*np.log10((x**2).mean()+1e-10)
def anello(x,s,N,bat):
    """Taglia N campioni da s e cuce il ciclo con la battuta suonata prima (levare) o con quella dopo (coda)."""
    c=x[s:s+N].copy(); f=int(bat*.5); t=(np.arange(f)/f)[:,None]; su,giu=np.sin(t*np.pi/2),np.cos(t*np.pi/2); op={}
    if s-f>=0: pre=x[s-f:s]; op['levare']=(abs(liv(pre)-liv(c[-2*f:-f])),pre)
    if len(x)>=s+N+f: cod=x[s+N:s+N+f]; op['coda']=(abs(liv(cod)-liv(c[f:2*f])),cod)
    k=min(op,key=lambda q:op[q][0])
    if k=='levare': c[-f:]=c[-f:]*giu+op[k][1]*su
    else: c[:f]=c[:f]*su+op[k][1]*giu
    return c,k,op[k][0]
# Qualita' Ogg per strato: il primo scaricamento sul web deve restare piccolo. Percussioni e archi alti suonano sopra la base, che li copre.
Q={'base':2,'eroico':1.5,'ritmo':.5}
def scrivi(nome,x):
    w=f'/tmp/{nome}.wav'; o=f'{D}/{nome}.ogg'; sf.write(w,x,SR,subtype='PCM_24'); subprocess.run(['ffmpeg','-v','error','-y','-i',w,'-map_metadata','-1','-fflags','+bitexact','-c:a','libvorbis','-q:a',str(Q[nome.rsplit('_',1)[1]]),o],check=True); os.remove(w)
    i=sf.info(o); assert i.frames==len(x),(nome,i.frames,len(x)); return os.path.getsize(o)/1e6
def strato(j,N):
    """Dal FLAC generato alla traccia finita, lunga N campioni se e' un ciclo (N=0: suona una volta sola)."""
    nome,bpm=j['nome'],j['bpm']; x,sr=sf.read(j['out'],always_2d=True,dtype='float32'); x=signal.resample_poly(x,147,160,axis=0).astype('float32'); g,_=sf.read(j['guida'],always_2d=True,dtype='float32'); g=signal.resample_poly(g,147,160,axis=0)
    d,c=sfasamento(x,g); d0=d; d=d if c>.06 else 0.
    v=VOL['eroico'] if j['strato']=='eroico' else VOL.get(nome,VOL['boss'] if nome.startswith('boss') else VOL['base_t'])
    if N: y,come,salto=anello(x,int(round(j['pre']*SR*240/bpm+d*SR)),N,round(SR*240/bpm))
    else:
        s=max(0,int(d*SR)); y=x[s:]; m=np.where(np.abs(y).max(1)>.004)[0]; y=y[:min(len(y),m[-1]+1)].copy(); q=min(len(y)//4,SR); y[-q:]*=np.cos(np.arange(q)/q*np.pi/2)[:,None]; come,salto='-',0
    y=finitura(y,v,N>0).astype('float32'); y[~np.isfinite(y)]=0
    if not N: y[:64]*=np.linspace(0,1,64)[:,None]
    return y,d0,c,come,salto
def main(sel):
    L=json.load(open(LAVORO+'/lavori.json')); P=os.environ.get('STATO',LAVORO+'/musica_stato.json'); M=json.load(open(P)) if os.path.exists(P) else {}
    B={}; [B.setdefault(j['nome'],[]).append(j) for j in L]; from ritmo import rendi; import brani
    for nome,js in B.items():
        if sel and nome not in sel: continue
        js=[j for j in js if os.path.exists(j['out'])]
        if len(js)<len(B[nome]): continue
        bpm=js[0]['bpm']; ciclo=nome not in UNA_VOLTA; N=round(js[0]['battute']*SR*240/bpm); strati=[]; mb=0
        for j in js:
            y,d0,c,come,salto=strato(j,N if ciclo else 0)
            mb+=scrivi(f"{nome}_{j['strato']}",y); strati.append(j['strato']); print(f"{nome}_{j['strato']:7s} sfasam {d0*1000:6.1f} ms (spicca {c:.2f}) cucitura {come} ({salto:.1f} dB) LUFS {lufs(y):.1f} picco {picco(y):.1f} {len(y)/SR:.2f}s",flush=True); dur=len(y)/SR
        if nome.startswith('teatro'):
            n=int(nome[-2:]); t=brani.TEATRI[nome]; z=rendi(t[0],bpm,js[0]['battute'],FIG.get(n,'marcia'),seme=n,forma=brani.forme(nome)[1]); assert len(z)==N,(len(z),N)
            z=finitura(z,VOL['ritmo'],True).astype('float32'); mb+=scrivi(f'{nome}_ritmo',z); strati.append('ritmo')
        M[nome]=dict(bpm=bpm,battute=js[0]['battute'] if ciclo else round(dur*bpm/240,3),strati=[s for s in('base','ritmo','eroico') if s in strati],ciclo=ciclo,durata=round(dur,6)); print(nome,'fatto',round(mb,1),'MB')
        json.dump(M,open(P,'w')); json.dump({k:M[k] for k in B if k in M},open(D+'/musica.json','w'),indent='\t',ensure_ascii=False)
if __name__=='__main__': main(sys.argv[1:])
